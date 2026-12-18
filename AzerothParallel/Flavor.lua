-- ==========================================
-- Flavor.lua: 职业流派 (全职业大图鉴 & 无限制预览版)
-- ==========================================
local playerFaction = UnitFactionGroup("player")
-- 职业流派 UI 挂在第 2 个面板（对应顶部“职业流派” Tab），不是第 1 个“设定”页
local p1 = AP_Panels[2]
local LeftPage = p1.LeftPage
local RightPage = p1.RightPage

-- 强制校验数据
AP_DB.flavor = AP_DB.flavor or {}
AP_DB.flavor.rep = AP_DB.flavor.rep or {}
AP_DB.flavor.history = AP_DB.flavor.history or {}
AP_DB.flavor.learnedFactions = AP_DB.flavor.learnedFactions or {}

-- 兼修相关表可能在插件文件执行完之后才随存档注入，读写前再确认一次
local function EnsureLearnTables()
    AP_DB.flavor = AP_DB.flavor or {}
    AP_DB.flavor.learnedFactions = AP_DB.flavor.learnedFactions or {}
end

local _, realClassToken = UnitClass("player")
AP_DB.flavor.currentClass = realClassToken
AP_DB.flavor.previewClass = AP_DB.flavor.previewClass or realClassToken

-- 是否把称谓反映到游戏内的鼠标提示（只改 tooltip 第一行，安全开关）
-- 默认开启一次；旧存档里的 false 会迁移成 true，之后尊重玩家自己的开关。
if AP_DB.flavor.aliasDefaultApplied ~= true then
    AP_DB.flavor.tooltipAlias = true
    AP_DB.flavor.aliasDefaultApplied = true
elseif AP_DB.flavor.tooltipAlias == nil then
    AP_DB.flavor.tooltipAlias = true
end

if not AP_DB.flavor.currentFaction or AP_DB.flavor.currentFaction == "" then
    AP_DB.flavor.currentFaction = "Nightclaw"
end
AP_DB.flavor.previewFaction = AP_DB.flavor.previewFaction or AP_DB.flavor.currentFaction
if not AP_DB.flavor.customName or AP_DB.flavor.customName == "" then
    AP_DB.flavor.customName = UnitName("player")
end

-- 换角色时默认回到自己的职业，避免上次预览别的职业导致“第一页不是自己”；
-- 同一个角色重载时保留上次预览的职业。
if AP_DB.flavor.lastClass ~= realClassToken then
    AP_DB.flavor.lastClass = realClassToken
    AP_DB.flavor.previewClass = realClassToken
    AP_DB.flavor.previewFaction = AP_DB.flavor.currentFaction
end

-- 数据层已经抽到 Data.lua（表名 AP_FlavorData）。
-- 这里保留同名局部引用，下面所有逻辑和 UI 代码不需要改。
local FlavorData = AP_FlavorData

-- ------------------------------------------
-- 英文流派介绍：
--   Locales/FactionText_enUS.lua 提供英文名与正文；没有译文的流派回退 Data.lua 中文原文。
--   第一行是“英文流派名 + 职业后缀”，后面空一行再接四段正文。
-- ------------------------------------------
local function GetFactionIntro(classToken, factionData)
    local localized = AP_FactionText and AP_FactionText[AP_LocaleCode]
    local byClass = localized and localized[classToken]
    local entry = byClass and factionData and byClass[factionData.id]
    if entry and entry.description and entry.description ~= "" then
        return (entry.name or ""), entry.description
    end
    return nil, (factionData and factionData.description) or ""
end

-- 所有职业流派对所有角色开放；跨阵营选择会走“异类”确认，并在成长上减半。

-- 书页是浅色羊皮纸，正文要用深色“墨水”才能看清。
-- 颜色统一从 Core.lua 的 AP_Theme 取；万一 Core 还没定义，就用下面这份兜底。
local THEME = AP_Theme or {
    ink = { 0.20, 0.12, 0.06 }, inkSoft = { 0.36, 0.25, 0.14 },
    accent = { 0.55, 0.15, 0.10 }, cream = { 1, 0.95, 0.82 }, line = { 0.30, 0.20, 0.10 },
}

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- 是否属于“跨阵营流派”：联盟选部落流派，或部落选联盟流派。
-- 中立流派不触发异类惩罚。
local function IsCrossFaction(f)
    if not f then return false end
    if f.reqFaction == "Alliance" and playerFaction == "Horde" then return true end
    if f.reqFaction == "Horde" and playerFaction == "Alliance" then return true end
    return false
end

-- 命运系统 5 级选完流派后，异类判定以 AP_DB.fate.alienFaction 为准；
-- 老存档没有命运记录时，退回原来的跨阵营判断。
local function IsAlienFaction(f)
    if not f then return false end
    local fate = AP_DB.fate
    if fate and fate.factionChosen then
        return fate.alienFaction == f.id
    end
    return IsCrossFaction(f)
end

local function FindFaction(classData, factionID)
    if not classData or not classData.factions then return nil end
    for _, f in ipairs(classData.factions) do
        if f.id == factionID then return f end
    end
    return nil
end

-- 数据自检：保证 previewClass / currentFaction / previewFaction 都指向真实存在的数据
if not FlavorData[AP_DB.flavor.previewClass] then
    AP_DB.flavor.previewClass = FlavorData[realClassToken] and realClassToken or "DRUID"
end

do
    local ownData = FlavorData[AP_DB.flavor.currentClass]
    if ownData then
        local cur = FindFaction(ownData, AP_DB.flavor.currentFaction)
        -- 只有流派 id 失效（例如旧存档）时才回退；不再限制阵营/种族
        if not cur then
            AP_DB.flavor.currentFaction = ownData.factions[1].id
        end
    end

    -- 预览允许看所有流派；转投也不再受阵营/种族限制
    local previewClassData = FlavorData[AP_DB.flavor.previewClass]
    if previewClassData and previewClassData.factions then
        if not FindFaction(previewClassData, AP_DB.flavor.previewFaction) then
            AP_DB.flavor.previewFaction = previewClassData.factions[1].id
        end
    end
end

-- ==========================================
-- 2. 逻辑层 (Manager Layer)
-- ==========================================
local FlavorManager = {}

function FlavorManager.GetCurrentFactionData()
    local classData = FlavorData[AP_DB.flavor.currentClass]
    if not classData or not classData.factions then return nil, nil end

    return FindFaction(classData, AP_DB.flavor.currentFaction) or classData.factions[1], classData
end

function FlavorManager.GetPreviewFactionData()
    local classData = FlavorData[AP_DB.flavor.previewClass]
    if not classData or not classData.factions then return nil, classData end
    return FindFaction(classData, AP_DB.flavor.previewFaction) or classData.factions[1], classData
end

-- 当前实际在加声望的流派：
--   兼修时有当前兼修目标就用它；否则用主流派。
-- 称谓/核心/专武仍然读 currentFaction，不受这里影响。
function FlavorManager.GetRepFactionData()
    EnsureLearnTables()
    local classData = FlavorData[AP_DB.flavor.currentClass]
    local learnID = AP_DB.flavor.learnFaction
    if learnID and classData then
        local learned = FindFaction(classData, learnID)
        if learned then return learned, classData end
    end
    return FlavorManager.GetCurrentFactionData()
end

function FlavorManager.GetTierInfo(selectedData)
    if not selectedData or not selectedData.tiers then return nil, nil, 0 end
    local currentRep = AP_DB.flavor.rep[selectedData.id] or 0
    local currentTier = selectedData.tiers[1]
    local nextTier = nil
    for i, tier in ipairs(selectedData.tiers) do
        if currentRep >= (tier.exp or 0) then
            currentTier = tier
            nextTier = selectedData.tiers[i + 1]
        end
    end
    return currentTier, nextTier, currentRep
end

-- 当前职业是否已有任意流派达到最高阶级（崇拜）。
-- 满足后，转投本职业其他流派不再清零目标流派声望。
function FlavorManager.HasExaltedFaction()
    local classData = FlavorData[AP_DB.flavor.currentClass]
    if not classData or not classData.factions then return false end
    for _, faction in ipairs(classData.factions) do
        local tier, nextTier = FlavorManager.GetTierInfo(faction)
        if tier and not nextTier then return true end
    end
    return false
end

-- 登录重新绑定角色数据后，补跑一次文件加载时的初始化。
-- 插件加载时 UnitName/UnitGUID 可能还没准备好，Core 会先绑到临时角色；
-- 登录后换了新的数据表，currentClass / previewClass 可能是空的，
-- 于是流派页一直显示“预览”，人物卡第一个图标也会变成问号。
function FlavorManager.EnsureCharacterData()
    EnsureLearnTables()
    AP_DB.flavor.rep = AP_DB.flavor.rep or {}
    AP_DB.flavor.history = AP_DB.flavor.history or {}

    local _, classToken = UnitClass("player")
    if classToken then
        local classChanged = (AP_DB.flavor.currentClass ~= classToken)
        AP_DB.flavor.currentClass = classToken

        local classData = FlavorData[classToken]
        if classData then
            -- 当前流派必须是本职业里真实存在的 id
            if not FindFaction(classData, AP_DB.flavor.currentFaction) then
                AP_DB.flavor.currentFaction = classData.factions[1].id
            end

            -- 预览职业失效时回到自己的职业；换角色导致职业变化时也回到自己
            if classChanged or not FlavorData[AP_DB.flavor.previewClass] then
                AP_DB.flavor.previewClass = classToken
            end
            local previewClassData = FlavorData[AP_DB.flavor.previewClass]
            if previewClassData
                and not FindFaction(previewClassData, AP_DB.flavor.previewFaction) then
                AP_DB.flavor.previewFaction = AP_DB.flavor.currentFaction
            end
        end
    end

    if not AP_DB.flavor.customName or AP_DB.flavor.customName == "" then
        AP_DB.flavor.customName = UnitName("player")
    end
end

-- 兼容旧存档：命运第五年已经选过流派，但职业流派页还停在默认流派。
-- 第五年记录会在转投时同步更新，所以它始终代表“当前主流派”；
-- 兼修不会改主流派，也不会改这条记录，因此可以安全地用它修复。
function FlavorManager.SyncFactionFromFate()
    local fate = AP_DB.fate
    local choice = fate and fate.choices and fate.choices[5]
    local fateFaction = choice and choice.faction
    if not fateFaction then return false end

    local classData = FlavorData[AP_DB.flavor.currentClass]
    if not classData or not FindFaction(classData, fateFaction) then return false end

    local oldCurrent = AP_DB.flavor.currentFaction
    if oldCurrent == fateFaction then return false end

    AP_DB.flavor.currentFaction = fateFaction
    -- 只在预览还停在旧主流派（或为空/失效）时对齐，避免打断正在看的其他流派
    local preview = AP_DB.flavor.previewFaction
    if not preview or preview == oldCurrent or not FindFaction(classData, preview) then
        AP_DB.flavor.previewFaction = fateFaction
    end
    return true
end

function FlavorManager.AddHistory(text)
    -- 和上一条完全相同时不重复记录（比如反复进出同一区域）
    if AP_DB.flavor.history[1] == text then return end
    table.insert(AP_DB.flavor.history, 1, text)
    while #AP_DB.flavor.history > 5 do table.remove(AP_DB.flavor.history) end
    if AP_FlavorUI and AP_FlavorUI.RefreshHistory then AP_FlavorUI.RefreshHistory() end
end

function FlavorManager.ConvertFaction(newFactionID)
    if newFactionID == AP_DB.flavor.currentFaction then return end
    -- 本职业下所有流派都可转投；跨阵营的减速在声望/熟练度成长时结算
    local newData = FindFaction(FlavorData[AP_DB.flavor.currentClass], newFactionID)
    if not newData then return end
    -- 天残：只能转投/兼修中立流派
    if AP_IsCrippledTrait and AP_IsCrippledTrait()
        and (not newData.reqFaction or newData.reqFaction ~= "Neutral") then
        print("|cffffd700[AP]|r " .. AP_L["FLAVOR_MSG_CRIPPLED"])
        return
    end

    local oldFactionID = AP_DB.flavor.currentFaction
    local keepRep = FlavorManager.HasExaltedFaction()

    -- ===== 兼修：人还属于原来的满级流派 =====
    -- 只开启/切换一个“第二流派”的声望目标：
    -- 称谓、核心、专武、命运抉择全部不变；目标流派声望不清零。
    if keepRep then
        EnsureLearnTables()
        AP_DB.flavor.learnedFactions[newFactionID] = true
        AP_DB.flavor.learnFaction = newFactionID
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd700[AP]|r " ..
            string.format(AP_L["FLAVOR_MSG_LEARN_START"], newData.name, newData.name))
        UIErrorsFrame:AddMessage(string.format(AP_L["FLAVOR_MSG_LEARN_SHORT"], newData.name), 1, 0.82, 0, 1)
        FlavorManager.AddHistory(string.format(AP_L["FLAVOR_HISTORY_LEARN"], newData.name))
        if AP_FlavorUI and AP_FlavorUI.Refresh then AP_FlavorUI.Refresh() end
        if AP_RefreshCoreEffectChoice then AP_RefreshCoreEffectChoice() end
        return
    end

    -- ===== 未满级：原来的转投流程 =====
    AP_DB.flavor.learnFaction = nil
    AP_DB.flavor.learnedFactions = {}
    AP_DB.flavor.currentFaction = newFactionID
    AP_DB.flavor.rep[newFactionID] = 0
    -- 通知命运系统：记录转投、5 级改成新流派、5 级之后的抉择全部返还
    if AP_Fate and AP_Fate.HandleFactionConvert then
        AP_Fate.HandleFactionConvert(newFactionID, oldFactionID)
    end
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd700[AP]|r " ..
        string.format(AP_L["FLAVOR_MSG_CONVERT"], newData.name))
    UIErrorsFrame:AddMessage(string.format(AP_L["FLAVOR_MSG_CONVERT_SHORT"], newData.name), 1, 0.82, 0, 1)
    FlavorManager.AddHistory(string.format(AP_L["FLAVOR_HISTORY_CONVERT"], newData.name))
    if AP_FlavorUI and AP_FlavorUI.Refresh then AP_FlavorUI.Refresh() end
    if AP_RefreshCoreEffectChoice then AP_RefreshCoreEffectChoice() end
    -- 卡片如果用的是「流派」风格，转投后立刻换成本流派的颜色
    if AP_EmoteUI and AP_EmoteUI.ApplyTheme then
        AP_EmoteUI.ApplyTheme(AP_DB.emote and AP_DB.emote.theme)
    end
end

function FlavorManager.AddReputation(amount)
    -- 神器破碎时暂停声望获取
    if AP_Fate and AP_Fate.IsBroken and AP_Fate.IsBroken() then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff2020[AP]|r " .. AP_L["FLAVOR_MSG_ARTIFACT_BROKEN"])
        return
    end
    local selectedData = FlavorManager.GetRepFactionData()
    if not selectedData then return end

    -- 命运故事带来的声望加速：26~29 选了“流派故事”才生效
    local repBoost = 0
    if AP_DB.fate and AP_DB.fate.choices then
        for _, lv in ipairs({ 26, 27, 28, 29, 30, 31, 32, 33, 34, 36, 37, 38, 39, 41, 42, 43, 44, 45 }) do
            local c = AP_DB.fate.choices[lv]
            if c and c.effect == "rep" then repBoost = repBoost + 0.05 end
        end
    end
    if AP_DB.fate and AP_DB.fate.opportunityRepBoost then
        repBoost = repBoost + AP_DB.fate.opportunityRepBoost
    end
    if AP_DB.fate and AP_DB.fate.extraRepBoost then
        repBoost = repBoost + AP_DB.fate.extraRepBoost
    end
    -- 命中注定：官迷 +5% 流派声望
    repBoost = repBoost + ((AP_GetBirthTraitRepBonus and AP_GetBirthTraitRepBonus()) or 0)

    -- 异类惩罚：异类流派的声望成长减半（只作用于正向收益）
    local gain = amount
    if amount > 0 and IsAlienFaction(selectedData) then
        gain = math.max(1, math.floor(amount * 0.5))
    end
    if gain > 0 and repBoost ~= 0 then
        gain = math.max(1, math.floor(gain * math.max(0.1, 1 + repBoost)))
    end
    -- 兼修目标：声望成长加倍；异类减半和兼修加倍刚好互相抵消
    if amount > 0 and AP_DB.flavor.learnFaction == selectedData.id then
        gain = math.max(1, math.floor(gain * 2))
    end

    local oldTier = FlavorManager.GetTierInfo(selectedData)
    AP_DB.flavor.rep[selectedData.id] = (AP_DB.flavor.rep[selectedData.id] or 0) + gain
    local newTier = FlavorManager.GetTierInfo(selectedData)

    DEFAULT_CHAT_FRAME:AddMessage("|cffffd700[AP]|r |cff0070dd" ..
        string.format(AP_L["FLAVOR_MSG_REP_GAIN"], gain, selectedData.name) .. "|r")
    local repMsg = string.format(AP_L["FLAVOR_MSG_REP_GAIN_NOTIFY"], gain, selectedData.name)
    -- 声望提示不再显示在人物卡上方，改走左侧关键信息悬浮窗
    if AP_Alerts and AP_Alerts.Addon then
        AP_Alerts.Addon(repMsg, 0, 0.5, 1)
    end

    if oldTier and newTier and oldTier.level < newTier.level then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd700[AP]|r " ..
            string.format(AP_L["FLAVOR_MSG_TITLE_UP"], selectedData.name) ..
            "|cffffd700" .. newTier.name .. "|r")
        UIErrorsFrame:AddMessage(string.format(AP_L["FLAVOR_MSG_TITLE_UP_SHORT"],
            selectedData.name, newTier.name), 1, 0.82, 0, 1)
        FlavorManager.AddHistory(string.format(AP_L["FLAVOR_HISTORY_TITLE_CHANGE"], newTier.name))
    end
    if AP_FlavorUI and AP_FlavorUI.Refresh then AP_FlavorUI.Refresh() end
    -- 流派称谓升级后，18/19 级抉择可能刚好满足条件
    if AP_Fate and AP_Fate.RefreshPending then AP_Fate.RefreshPending() end
end

AP_FlavorManager = FlavorManager

-- 转化流派前弹出确认框（未达崇拜：目标流派声望清零）
StaticPopupDialogs["AP_FLAVOR_CONVERT_CONFIRM"] = {
    text = AP_L["FLAVOR_CONFIRM_CONVERT"],
    button1 = ACCEPT,
    button2 = CANCEL,
    OnAccept = function(self, data)
        if data then FlavorManager.ConvertFaction(data) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- 已达崇拜：兼修确认框（不清零目标流派声望）
StaticPopupDialogs["AP_FLAVOR_CONVERT_KEEP_CONFIRM"] = {
    text = AP_L["FLAVOR_CONFIRM_LEARN"],
    button1 = ACCEPT,
    button2 = CANCEL,
    OnAccept = function(self, data)
        if data then FlavorManager.ConvertFaction(data) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- 跨阵营转投：额外弹“异类”确认，之后声望/熟练度成长减半
StaticPopupDialogs["AP_FLAVOR_HERETIC_CONFIRM"] = {
    text = AP_L["FLAVOR_CONFIRM_HERETIC"],
    button1 = AP_L["FLAVOR_CONFIRM_OK"],
    button2 = CANCEL,
    OnAccept = function(self, data)
        if data then FlavorManager.ConvertFaction(data) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- 跨阵营兼修：已达崇拜，不清零目标流派声望
StaticPopupDialogs["AP_FLAVOR_HERETIC_KEEP_CONFIRM"] = {
    text = AP_L["FLAVOR_CONFIRM_HERETIC_LEARN"],
    button1 = AP_L["FLAVOR_CONFIRM_OK"],
    button2 = CANCEL,
    OnAccept = function(self, data)
        if data then FlavorManager.ConvertFaction(data) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- ==========================================
-- 3. 表现层 (UI Layer)
-- ==========================================
local UI = {}
AP_FlavorUI = UI

-- 职业书签顺序：默认和游戏内一致（战士、圣骑士、猎人、潜行者、牧师、萨满、法师、术士、德鲁伊）。
-- 本职业书签固定留在左页，其余职业全部放到右页右缘（贴图水平翻转，从右侧伸出）。
-- 玩家职业如果在图鉴里没有数据，就退回德鲁伊作为左侧的“本职业”。
local CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local homeClass = FlavorData[realClassToken] and realClassToken or "DRUID"
local classesList = { homeClass }
for _, token in ipairs(CLASS_ORDER) do
    if token ~= homeClass then table.insert(classesList, token) end
end

-- ==========================================
-- 职业书签：完全仿照设定页右侧四个子书签
-- 左 1 永远是本职业；点中的其他职业去左 2；其余留在右页右缘。
-- 默认不写职业名，悬停只显示文字，不拉伸。
-- ==========================================
local RIBBON_TEXTURE = "Interface\\AddOns\\AzerothParallel\\Media\\book\\Ribbon.tga"
local RIBBON_W, RIBBON_H, RIBBON_STEP = 116, 36, 40
local RIBBON_BASE_X = 15
local RIBBON_POP_SELECTED, RIBBON_POP_HOVER = 10, 5
local ribbonButtons = {}

-- 书签在右页时燕尾朝右（翻转），移到左页时恢复朝左，保证尾巴始终朝外
local function SetRibbonDirection(btn, flip)
    if not btn.body then return end
    local l, r = 1, 0
    if not flip then l, r = 0, 1 end
    btn.body:SetTexCoord(l, r, 0, 1)
    if btn.shadow then btn.shadow:SetTexCoord(l, r, 0, 1) end
    if btn.hl then btn.hl:SetTexCoord(l, r, 0, 1) end
end

local function ApplyRibbonLayout(btn)
    local pop = 0
    if btn.isSelected then
        pop = RIBBON_POP_SELECTED
    elseif btn.isHover then
        pop = RIBBON_POP_HOVER
    end
    btn:ClearAllPoints()
    if btn.isHome then
        btn:SetPoint("TOPRIGHT", LeftPage, "TOPLEFT", RIBBON_BASE_X - pop, -24)
        SetRibbonDirection(btn, false)
    elseif btn.isPreview then
        btn:SetPoint("TOPRIGHT", LeftPage, "TOPLEFT", RIBBON_BASE_X - pop, -64)
        SetRibbonDirection(btn, false)
    else
        btn:SetPoint("TOPLEFT", RightPage, "TOPRIGHT", -(RIBBON_BASE_X - pop), btn.baseY)
        SetRibbonDirection(btn, true)
    end

    -- 颜色和设定页右侧四个子书签完全一致
    local c = btn.color
    if btn.body and c then
        if btn.isSelected then
            btn.body:SetVertexColor(c.r, c.g, c.b)
            btn.body:SetAlpha(1)
        else
            btn.body:SetVertexColor(c.r * 0.68 + 0.03, c.g * 0.68 + 0.02, c.b * 0.68 + 0.02)
            btn.body:SetAlpha(btn.isHover and 1 or 0.9)
        end
    end
    if btn.label then
        if btn.isSelected then
            btn.label:SetTextColor(1, 1, 1)
        else
            btn.label:SetTextColor(0.16, 0.09, 0.03)
        end
    end
    btn:SetFrameLevel(p1:GetFrameLevel() + (btn.isSelected and 6 or 3))
end

local rightSlot = 0
for _, classID in ipairs(classesList) do
    local data = FlavorData[classID]
    local c = data.classColor or RAID_CLASS_COLORS[classID] or { r = 0.5, g = 0.5, b = 0.5 }
    local onRight = (classID ~= homeClass)

    local btn = CreateFrame("Button", nil, p1)
    btn:SetSize(RIBBON_W, RIBBON_H)
    btn.color = c
    btn.isHome = (classID == homeClass)
    if onRight then
        -- 右页从上往下排，和设定页子书签一致
        rightSlot = rightSlot + 1
        btn.baseY = -24 - (rightSlot - 1) * RIBBON_STEP
    else
        btn.baseY = -24
    end

    -- 阴影
    local shadow = btn:CreateTexture(nil, "BACKGROUND")
    shadow:SetTexture(RIBBON_TEXTURE)
    shadow:SetVertexColor(0, 0, 0, 0.4)
    shadow:SetPoint("TOPLEFT", btn, "TOPLEFT", -3, -3)
    shadow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, -3)
    if onRight then shadow:SetTexCoord(1, 0, 0, 1) end
    btn.shadow = shadow

    -- 丝带本体
    local body = btn:CreateTexture(nil, "ARTWORK")
    body:SetTexture(RIBBON_TEXTURE)
    body:SetAllPoints()
    if onRight then body:SetTexCoord(1, 0, 0, 1) end
    body:SetVertexColor(c.r * 0.68 + 0.03, c.g * 0.68 + 0.02, c.b * 0.68 + 0.02)
    btn.body = body

    -- 悬停提亮
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(RIBBON_TEXTURE)
    hl:SetAllPoints()
    if onRight then hl:SetTexCoord(1, 0, 0, 1) end
    hl:SetVertexColor(1, 1, 1, 0.25)
    hl:SetBlendMode("ADD")
    btn.hl = hl

    -- 职业名：平时隐藏，悬停显示
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("CENTER", -2, 0)
    text:SetText(data.className)
    text:SetFont(text:GetFont(), 14, "")
    text:SetAlpha(0)
    btn.label = text

    btn:SetScript("OnEnter", function(self)
        self.isHover = true
        ApplyRibbonLayout(self)
        self.label:SetAlpha(1)
    end)
    btn:SetScript("OnLeave", function(self)
        self.isHover = false
        ApplyRibbonLayout(self)
        self.label:SetAlpha(0)
    end)
    btn:SetScript("OnClick", function()
        AP_DB.flavor.previewClass = classID
        local newClassData = FlavorData[classID]
        if newClassData and newClassData.factions then
            -- 预览职业切换时，优先定位到玩家自己当前流派（如果是同一职业），否则第一个
            local target = newClassData.factions[1].id
            if classID == AP_DB.flavor.currentClass then
                target = AP_DB.flavor.currentFaction
            end
            AP_DB.flavor.previewFaction = target
        end
        UI.Refresh()
    end)

    ribbonButtons[classID] = btn
    ApplyRibbonLayout(btn)
end

function UI.RefreshRibbons()
    local preview = AP_DB.flavor and AP_DB.flavor.previewClass
    for classID, btn in pairs(ribbonButtons) do
        btn.isSelected = (classID == preview)
        -- 本职业固定在左 1；被点中的其他职业移到左 2
        btn.isPreview = (classID ~= homeClass and classID == preview)
        ApplyRibbonLayout(btn)
    end
end

-- 左页内容区：统一宽度并相对 LeftPage 水平居中
-- 流派 Tab / 声望条都挂在它上面，左右边缘自然对齐；想整体左右微调就改下面的 offsetX
local CONTENT_WIDTH = 340
local leftContent = CreateFrame("Frame", nil, LeftPage)
leftContent:SetSize(CONTENT_WIDTH, 400)
leftContent:SetPoint("TOP", LeftPage, "TOP", 0, 0)

-- 角色名牌已经搬到「设定 → 命运抉择」页顶部，职业流派左页这里不再显示名字。

-- ★ 流派 Tab 按钮池：按钮只创建一次，之后每次 Refresh 复用
-- 固定预留两行高度：一行放得下时第二行空着，所有职业的排版高度保持一致。
-- 容器比内容区再窄 40：左页书页左右有装订边和书缝，贴边放会被压掉半截。
local TAB_MAX_WIDTH, TAB_HEIGHT, TAB_GAP, TAB_PADDING = 110, 26, 4, 14
local TAB_FONT_SIZE, TAB_MIN_FONT_SIZE = 9, 7
local TAB_ROW_GAP = 4
local TAB_ROWS = 2

local factionTabContainer = CreateFrame("Frame", nil, leftContent)
factionTabContainer:SetSize(CONTENT_WIDTH - 40, TAB_HEIGHT * TAB_ROWS + TAB_ROW_GAP)
factionTabContainer:SetPoint("TOP", leftContent, "TOP", 0, -48)

local tabPool = {}

-- 选中 / 未选中的样式：选中 = 流派主题色底 + 米色字；未选 = 半透明羊皮纸底 + 墨水字
-- 流派主题色（accentR/G/B）来自 Data.lua 的 themeColor；没配时回退原来的暗红。
local function StyleTab(tab, selected, accentR, accentG, accentB)
    if selected then
        if accentR then
            tab:SetBackdropColor(accentR, accentG, accentB, 1)
            tab:SetBackdropBorderColor(accentR * 0.55, accentG * 0.55, accentB * 0.55, 1)
        else
            tab:SetBackdropColor(THEME.accent[1], THEME.accent[2], THEME.accent[3], 1)
            tab:SetBackdropBorderColor(0.30, 0.09, 0.05, 1)
        end
        tab.label:SetTextColor(THEME.cream[1], THEME.cream[2], THEME.cream[3])
    else
        tab:SetBackdropColor(0.80, 0.68, 0.46, 0.35)
        tab:SetBackdropBorderColor(THEME.line[1], THEME.line[2], THEME.line[3], 1)
        tab.label:SetTextColor(THEME.ink[1], THEME.ink[2], THEME.ink[3])
    end
end

local function AcquireTab(index)
    local tab = tabPool[index]
    if not tab then
        -- 匿名按钮 (name = nil)，所以不能用 _G[tab:GetName() .. "Text"]，统一用 label 自己记
        tab = CreateFrame("Button", nil, factionTabContainer, "BackdropTemplate")
        tab:SetHeight(TAB_HEIGHT)
        tab:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })

        local fs = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetPoint("CENTER", 0, 0)
        tab.label = fs
        -- 保持和原按钮一样的用法：tab:SetText / tab:GetFontString
        tab.SetText = function(self, t) self.label:SetText(t) end
        tab.GetFontString = function(self) return self.label end

        tab.apFontPath = fs:GetFont() -- 记下字体路径，后面按需调整字号
        if tab.apFontPath then
            fs:SetFont(tab.apFontPath, TAB_FONT_SIZE, "")
        end
        fs:SetWordWrap(false) -- 不折行

        local hl = tab:CreateTexture(nil, "HIGHLIGHT")
        hl:SetTexture("Interface\\Buttons\\WHITE8x8")
        hl:SetAllPoints()
        hl:SetVertexColor(1, 1, 1, 0.18)

        tabPool[index] = tab
    end
    return tab
end

local levelDisplay = LeftPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
levelDisplay:SetPoint("TOPLEFT", leftContent, "TOPLEFT", 0, -105)
levelDisplay:SetFont(levelDisplay:GetFont(), 14, "")
levelDisplay:SetTextColor(THEME.accent[1], THEME.accent[2], THEME.accent[3])

-- 声望条：暗红进度 + 羊皮纸色底 + 细墨线边框
local repBar = CreateFrame("StatusBar", nil, leftContent, "BackdropTemplate")
repBar:SetSize(CONTENT_WIDTH, 20)
repBar:SetPoint("TOPLEFT", leftContent, "TOPLEFT", 0, -140)
repBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
repBar:SetStatusBarColor(THEME.accent[1], THEME.accent[2], THEME.accent[3])
repBar:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
})
repBar:SetBackdropColor(0.35, 0.24, 0.12, 0.30)
repBar:SetBackdropBorderColor(THEME.line[1], THEME.line[2], THEME.line[3], 0.8)

local repText = repBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
repText:SetPoint("CENTER")
repText:SetFont(repText:GetFont(), 8, "OUTLINE")

local nextTierDisplay = LeftPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
nextTierDisplay:SetPoint("TOP", repBar, "BOTTOM", 0, -5)
nextTierDisplay:SetFont(nextTierDisplay:GetFont(), 10, "")
nextTierDisplay:SetTextColor(THEME.inkSoft[1], THEME.inkSoft[2], THEME.inkSoft[3])

local historyTitle = LeftPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
historyTitle:SetPoint("TOPLEFT", leftContent, "TOPLEFT", 0, -190)
historyTitle:SetText("|cff8c261a" .. AP_L["FLAVOR_HISTORY_LABEL"] .. "|r")

local historyText = LeftPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
historyText:SetPoint("TOPLEFT", leftContent, "TOPLEFT", 0, -210)
historyText:SetWidth(CONTENT_WIDTH)
historyText:SetJustifyH("LEFT")
historyText:SetSpacing(5)
historyText:SetTextColor(THEME.ink[1], THEME.ink[2], THEME.ink[3])

local convertBtn = CreateFrame("Button", nil, leftContent, "UIPanelButtonTemplate")
convertBtn:SetSize(180, 30)
convertBtn:SetPoint("TOP", leftContent, "TOP", 0, -330)
convertBtn:SetText(AP_L["FLAVOR_BTN_CONVERT_OLD"])
convertBtn:SetScript("OnClick", function()
    local data = FindFaction(FlavorData[AP_DB.flavor.currentClass], AP_DB.flavor.previewFaction)
    if not data then return end
    local keepRep = FlavorManager.HasExaltedFaction()

    if keepRep then
        EnsureLearnTables()
        -- 已经兼修过这个流派：直接切换当前培养目标，不弹“转投”确认
        if AP_DB.flavor.learnedFactions[data.id] then
            FlavorManager.ConvertFaction(data.id)
            return
        end
        -- 第一次兼修：只开声望，不动称谓/核心/专武
        if IsCrossFaction(data) then
            StaticPopup_Show("AP_FLAVOR_HERETIC_KEEP_CONFIRM", data.name, nil, data.id)
        else
            StaticPopup_Show("AP_FLAVOR_CONVERT_KEEP_CONFIRM", data.name, nil, data.id)
        end
        return
    end

    -- 未满级：原来的转投确认
    if IsCrossFaction(data) then
        StaticPopup_Show("AP_FLAVOR_HERETIC_CONFIRM", data.name, nil, data.id)
    else
        StaticPopup_Show("AP_FLAVOR_CONVERT_CONFIRM", data.name, nil, data.id)
    end
end)

-- ★ 称谓典籍按钮：点一下，右页从“流派介绍”切换成“技能/天赋称呼对照表”
-- 这个开关只是本插件内部的一页，不会改动游戏里的任何技能名，别人完全看不到。
local showingSpellBook = false
local lastSpellBookPreview = nil -- 上次预览的 职业:流派，用于判断是否要重置右页默认内容
local spellBookBtn = CreateFrame("Button", nil, leftContent, "UIPanelButtonTemplate")
spellBookBtn:SetSize(180, 30)
spellBookBtn:SetPoint("TOP", leftContent, "TOP", 0, -368)
spellBookBtn:SetText(AP_L["FLAVOR_SPELLBOOK"])
spellBookBtn:SetScript("OnClick", function()
    showingSpellBook = not showingSpellBook
    UI.Refresh()
end)

local iconFrame = CreateFrame("Frame", nil, RightPage, "BackdropTemplate")
iconFrame:SetSize(80, 80)
iconFrame:SetPoint("TOP", RightPage, "TOP", 0, -20)
iconFrame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
iconFrame:SetBackdropColor(0, 0, 0, 1)
iconFrame:SetBackdropBorderColor(0.36, 0.22, 0.10, 1)
local badgeIcon = iconFrame:CreateTexture(nil, "ARTWORK")
badgeIcon:SetAllPoints()

local scrollFrame = CreateFrame("ScrollFrame", nil, RightPage, "UIPanelScrollFrameTemplate")
scrollFrame:SetSize(310, 400)
scrollFrame:SetPoint("TOPLEFT", 55, -120)
-- 描述区支持鼠标滚轮；滚动条由 UIPanelScrollFrameTemplate 自带。
scrollFrame:EnableMouseWheel(true)
scrollFrame:SetScript("OnMouseWheel", function(self, delta)
    local bar = self.ScrollBar
    if not bar then return end
    local minValue, maxValue = bar:GetMinMaxValues()
    bar:SetValue(math.max(minValue, math.min(maxValue, bar:GetValue() - delta * 40)))
end)
local scrollChild = CreateFrame("Frame", nil, scrollFrame)
scrollFrame:SetScrollChild(scrollChild)
scrollChild:SetWidth(280)
scrollChild:SetHeight(1)

-- 英文流派名单独一行：用客户端自带的 Morpheus 字体，接近书页标题的中世纪风格。
-- 如果某个客户端没有这个字体，就退回默认大号字体，不影响正文显示。
local descTitle = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
descTitle:SetPoint("TOPLEFT", 0, 0)
descTitle:SetWidth(280)
descTitle:SetJustifyH("LEFT")
local titleFontOk = pcall(descTitle.SetFont, descTitle, "Fonts\\MORPHEUS.TTF", 18, "")
if not titleFontOk or not descTitle:GetFont() then
    descTitle:SetFontObject("GameFontNormalLarge")
end
descTitle:SetTextColor(THEME.accent[1], THEME.accent[2], THEME.accent[3])
descTitle:SetShadowColor(0, 0, 0, 0.35)
descTitle:SetShadowOffset(1, -1)
descTitle:SetText("")

local descText = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
descText:SetPoint("TOPLEFT", descTitle, "BOTTOMLEFT", 0, -8)
descText:SetWidth(280)
descText:SetJustifyH("LEFT")
descText:SetSpacing(12)
descText:SetFont(descText:GetFont(), 13, "")
descText:SetTextColor(THEME.ink[1], THEME.ink[2], THEME.ink[3])

-- “反映到游戏内提示”的开关：勾选后，鼠标悬停技能时第一行显示本流派的称呼。
-- 只包装 tooltip 的显示函数，不碰 GetSpellInfo，别人看不到，也不会影响其他插件。
local tooltipToggle = CreateFrame("CheckButton", "AP_TooltipAliasToggle", RightPage, "ChatConfigCheckButtonTemplate")
-- 标题在 RightPage -10，副标题行是 -46；和右侧「已修习」同一行
tooltipToggle:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 38, -46)
local toggleText = _G[tooltipToggle:GetName() .. "Text"]
toggleText:SetText(AP_L["FLAVOR_APPLY_ALIAS"])
toggleText:SetFont(toggleText:GetFont(), 8, "")
toggleText:SetTextColor(THEME.inkSoft[1], THEME.inkSoft[2], THEME.inkSoft[3])
toggleText:ClearAllPoints()
toggleText:SetPoint("LEFT", tooltipToggle, "RIGHT", 4, 0)
toggleText:SetJustifyH("LEFT")
tooltipToggle:SetChecked(AP_DB.flavor.tooltipAlias and true or false)
tooltipToggle:SetScript("OnClick", function(self)
    local on = self:GetChecked() and true or false
    AP_DB.flavor.tooltipAlias = on
    if AP_TooltipAlias then AP_TooltipAlias.SetEnabled(on) end
end)
tooltipToggle:Hide() -- 只在“称谓典籍”模式下显示

-- 登录后再同步一次：防止存档在 UI 创建之后才注入，导致复选框显示成未勾选
local aliasSyncFrame = CreateFrame("Frame")
aliasSyncFrame:RegisterEvent("PLAYER_LOGIN")
aliasSyncFrame:SetScript("OnEvent", function()
    local fateDB = AP_DB.fate or {}
    local hasIdentity = fateDB.factionChosen
        or (fateDB.choices and fateDB.choices[5])
    if hasIdentity then
        if AP_DB.flavor.aliasDefaultApplied ~= true then
            AP_DB.flavor.tooltipAlias = true
            AP_DB.flavor.aliasDefaultApplied = true
        elseif AP_DB.flavor.tooltipAlias == nil then
            AP_DB.flavor.tooltipAlias = true
        end
    else
        AP_DB.flavor.tooltipAlias = false
    end
    local enabled = (hasIdentity and AP_DB.flavor.tooltipAlias) and true or false
    tooltipToggle:SetChecked(enabled)
    if AP_TooltipAlias then AP_TooltipAlias.SetEnabled(enabled) end
end)

-- 称谓典籍的滚动区：和“流派介绍”共用右页，同一时间只显示其中一个。
-- 顶部要给上面的开关留位置，所以从 -72 开始。
-- ==========================================
-- 称谓典籍（新版排版）：固定头部 + 滚动行池 + 详情卡
-- 只做显示层：词条来自 BuildTermList，熟练度来自 skillProf
-- ==========================================
local SB_CONTENT_W = 324
local SB_ROW_H = 32
local SB_ROW_GAP = 2
local SB_CAT_H = 18
local SB_CAT_GAP = 8
local SB_BAR_W = 76
local SB_BAR_H = 8
local SB_BAR_SEGMENTS = math.floor((SB_BAR_W - 4) / 5)  -- 14 段

-- 颜色：能对上主题的读 AP_Theme，其余按参考图写死
local SB_COL = {
    title = { THEME.accent[1], THEME.accent[2], THEME.accent[3] },
    ink = { THEME.ink[1], THEME.ink[2], THEME.ink[3] },
    soft = { 118/255, 88/255, 56/255 },
    muted = { 176/255, 150/255, 112/255 },
    line = { 170/255, 132/255, 84/255 },
    green = { 46/255, 104/255, 58/255 },
    gold = { 178/255, 128/255, 46/255 },
    rowEven = { 240/255, 208/255, 154/255 },
    coreRow = { 246/255, 199/255, 188/255 },   -- 核心技能行的淡红底
    cardBg = { 250/255, 228/255, 186/255 },
    barBg = { 214/255, 180/255, 126/255 },
    cream = { 255/255, 244/255, 214/255 },
    barEdge = { 51/255, 31/255, 16/255 },
}

-- 头部：标题 + 双分割线 + 副标题
local spellBookHeader = CreateFrame("Frame", nil, RightPage)
spellBookHeader:SetSize(SB_CONTENT_W, 72)
spellBookHeader:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 38, -10)
spellBookHeader:Hide()

local sbTitle = spellBookHeader:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sbTitle:SetPoint("TOPLEFT", 0, 0)
sbTitle:SetJustifyH("LEFT")
sbTitle:SetFont(sbTitle:GetFont(), 12, "")
sbTitle:SetTextColor(SB_COL.title[1], SB_COL.title[2], SB_COL.title[3])

local sbLine1 = spellBookHeader:CreateTexture(nil, "ARTWORK")
sbLine1:SetTexture("Interface\\Buttons\\WHITE8x8")
sbLine1:SetSize(SB_CONTENT_W, 1)
sbLine1:SetPoint("TOPLEFT", 0, -26)
sbLine1:SetVertexColor(SB_COL.line[1], SB_COL.line[2], SB_COL.line[3], 0.9)

local sbLine2 = spellBookHeader:CreateTexture(nil, "ARTWORK")
sbLine2:SetTexture("Interface\\Buttons\\WHITE8x8")
sbLine2:SetSize(SB_CONTENT_W, 1)
sbLine2:SetPoint("TOPLEFT", 0, -29)
sbLine2:SetVertexColor(SB_COL.line[1], SB_COL.line[2], SB_COL.line[3], 0.55)

local sbSubMax = spellBookHeader:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sbSubMax:SetPoint("TOPLEFT", 0, -38)
sbSubMax:SetFont(sbSubMax:GetFont(), 8, "")
sbSubMax:SetTextColor(SB_COL.soft[1], SB_COL.soft[2], SB_COL.soft[3])

local sbSubFormula = spellBookHeader:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sbSubFormula:SetPoint("LEFT", sbSubMax, "RIGHT", 8, 0)
sbSubFormula:SetFont(sbSubFormula:GetFont(), 8, "")
sbSubFormula:SetTextColor(SB_COL.muted[1], SB_COL.muted[2], SB_COL.muted[3])
sbSubFormula:SetText(AP_L["FLAVOR_FORMULA"])

local sbSubLearned = spellBookHeader:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sbSubLearned:SetPoint("TOPRIGHT", spellBookHeader, "TOPRIGHT", 0, -38)
sbSubLearned:SetJustifyH("RIGHT")
sbSubLearned:SetFont(sbSubLearned:GetFont(), 8, "")
sbSubLearned:SetTextColor(SB_COL.green[1], SB_COL.green[2], SB_COL.green[3])

-- 列表滚动区
local spellScrollFrame = CreateFrame("ScrollFrame", nil, RightPage, "UIPanelScrollFrameTemplate")
spellScrollFrame:SetSize(360, 280)
spellScrollFrame:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 20, -88)
spellScrollFrame:Hide()

local spellChild = CreateFrame("Frame", nil, spellScrollFrame)
spellScrollFrame:SetScrollChild(spellChild)
spellChild:SetWidth(SB_CONTENT_W + 18) -- 左侧留 18 的内边距
spellChild:SetHeight(1)

local sbEmpty = RightPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sbEmpty:SetPoint("TOP", RightPage, "TOP", 0, -130)
sbEmpty:SetWidth(SB_CONTENT_W)
sbEmpty:SetJustifyH("CENTER")
sbEmpty:SetFont(sbEmpty:GetFont(), 9, "")
sbEmpty:SetTextColor(SB_COL.soft[1], SB_COL.soft[2], SB_COL.soft[3])
sbEmpty:SetText(AP_L["FLAVOR_EMPTY_TERMS"])
sbEmpty:Hide()

-- 详情卡（列表下方固定区域）
local detailCard = CreateFrame("Frame", nil, RightPage, "BackdropTemplate")
detailCard:SetSize(SB_CONTENT_W, 70)
detailCard:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 38, -376)
detailCard:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
})
detailCard:SetBackdropColor(SB_COL.cardBg[1], SB_COL.cardBg[2], SB_COL.cardBg[3], 1)
detailCard:SetBackdropBorderColor(SB_COL.gold[1], SB_COL.gold[2], SB_COL.gold[3], 1)
detailCard:Hide()

local detailName = detailCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
detailName:SetPoint("TOPLEFT", 10, -5)
detailName:SetFont(detailName:GetFont(), 12, "")
detailName:SetTextColor(SB_COL.ink[1], SB_COL.ink[2], SB_COL.ink[3])

local detailDesc = detailCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
-- 描述紧跟在技能名下面，和“官方”行保持同样的间距
detailDesc:SetPoint("TOPLEFT", detailName, "BOTTOMLEFT", 0, -6)
detailDesc:SetWidth(SB_CONTENT_W - 20)
detailDesc:SetJustifyH("LEFT")
detailDesc:SetFont(detailDesc:GetFont(), 10, "")
detailDesc:SetTextColor(SB_COL.soft[1], SB_COL.soft[2], SB_COL.soft[3])

local detailFoot = detailCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
-- “官方：…”紧跟在描述下面，间距和描述到技能名一致
detailFoot:SetPoint("TOPLEFT", detailDesc, "BOTTOMLEFT", 0, -6)
detailFoot:SetWidth(SB_CONTENT_W - 20)
detailFoot:SetJustifyH("LEFT")
detailFoot:SetFont(detailFoot:GetFont(), 10, "")
detailFoot:SetTextColor(SB_COL.muted[1], SB_COL.muted[2], SB_COL.muted[3])

local SB_RANKS = {
    AP_L["FLAVOR_RANK_NOVICE"],
    AP_L["FLAVOR_RANK_ADEPT"],
    AP_L["FLAVOR_RANK_EXPERT"],
    AP_L["FLAVOR_RANK_MASTER"],
    AP_L["FLAVOR_RANK_GRANDMASTER"],
}
local sbRows, sbCatBars = {}, {}
local sbCollapsed = {}
local sbLastData
local sbDetailDefault

local SB_ShowDetail -- 先声明，行按钮创建时要用

-- 「隐藏未学」开关：默认隐藏还没练过的称谓，点一下可以展开看全部
local sbHideUnlearned = true

local sbHideBtn = CreateFrame("Button", nil, spellBookHeader)
sbHideBtn:SetSize(110, 14)
-- 第二行：在「应用到提示」下面
sbHideBtn:SetPoint("TOPLEFT", spellBookHeader, "TOPLEFT", 0, -58)
local sbHideText = sbHideBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
sbHideText:SetAllPoints()
sbHideText:SetJustifyH("LEFT")
sbHideText:SetFont(sbHideText:GetFont(), 8, "")
sbHideBtn:SetScript("OnClick", function()
    sbHideUnlearned = not sbHideUnlearned
    if sbLastData then UI.RefreshSpellBook(sbLastData) end
end)

local function SB_UpdateHideBtn()
    if sbHideUnlearned then
        sbHideText:SetText(AP_L["FLAVOR_HIDE_LEARNED_ON"])
        sbHideText:SetTextColor(SB_COL.green[1], SB_COL.green[2], SB_COL.green[3])
    else
        sbHideText:SetText(AP_L["FLAVOR_HIDE_LEARNED_OFF"])
        sbHideText:SetTextColor(SB_COL.muted[1], SB_COL.muted[2], SB_COL.muted[3])
    end
end
SB_UpdateHideBtn()

local function SB_CreateRow()
    local row = CreateFrame("Frame", nil, spellChild)
    row:SetSize(SB_CONTENT_W, SB_ROW_H)
    row:EnableMouse(true)

    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8x8")
    bg:SetAllPoints()
    bg:SetVertexColor(SB_COL.rowEven[1], SB_COL.rowEven[2], SB_COL.rowEven[3], 1)
    row.bg = bg

    local mark = row:CreateTexture(nil, "ARTWORK")
    mark:SetTexture("Interface\\Buttons\\WHITE8x8")
    mark:SetSize(3, SB_ROW_H)
    mark:SetPoint("LEFT", 0, 0)
    mark:SetVertexColor(SB_COL.gold[1], SB_COL.gold[2], SB_COL.gold[3], 1)
    row.mark = mark

    local name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    name:SetPoint("LEFT", 8, 0)
    name:SetWidth(80)
    name:SetJustifyH("LEFT")
    name:SetFont(name:GetFont(), 10, "")
    row.name = name

    local official = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    official:SetPoint("LEFT", 92, 0)
    official:SetWidth(60)
    official:SetJustifyH("LEFT")
    official:SetFont(official:GetFont(), 9, "")
    row.official = official

    local bar = CreateFrame("Frame", nil, row, "BackdropTemplate")
    bar:SetSize(SB_BAR_W, SB_BAR_H)
    bar:SetPoint("LEFT", 156, 0)
    bar:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    bar:SetBackdropColor(SB_COL.barBg[1], SB_COL.barBg[2], SB_COL.barBg[3], 1)
    bar:SetBackdropBorderColor(SB_COL.barEdge[1], SB_COL.barEdge[2], SB_COL.barEdge[3], 1)
    bar.segs = {}
    for i = 1, SB_BAR_SEGMENTS do
        local seg = bar:CreateTexture(nil, "ARTWORK")
        seg:SetSize(5, SB_BAR_H - 2)
        seg:SetPoint("LEFT", 3 + (i - 1) * 5, 0)
        seg:SetTexture("Interface\\Buttons\\WHITE8x8")
        bar.segs[i] = seg
    end
    row.bar = bar

    local num = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    num:SetPoint("LEFT", 236, 0)
    num:SetWidth(28)
    num:SetJustifyH("LEFT")
    num:SetFont(num:GetFont(), 9, "")
    row.num = num

    local tier = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tier:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    tier:SetWidth(56)
    tier:SetJustifyH("RIGHT")
    tier:SetFont(tier:GetFont(), 10, "")
    row.tier = tier

    row:SetScript("OnEnter", function(self)
        if self.data and SB_ShowDetail then SB_ShowDetail(self.data) end
    end)
    row:SetScript("OnLeave", function()
        if SB_ShowDetail then SB_ShowDetail(sbDetailDefault) end
    end)

    return row
end

local function SB_CreateCatBar()
    local bar = CreateFrame("Button", nil, spellChild)
    bar:SetSize(SB_CONTENT_W, SB_CAT_H)

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8x8")
    bg:SetAllPoints()
    bg:SetVertexColor(SB_COL.green[1], SB_COL.green[2], SB_COL.green[3], 1)
    bar.bg = bg

    local name = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    name:SetPoint("LEFT", 6, 0)
    name:SetFont(name:GetFont(), 9, "")
    name:SetTextColor(SB_COL.cream[1], SB_COL.cream[2], SB_COL.cream[3])
    bar.name = name

    local function MakeCol(text, xOffset)
        local fs = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetPoint("LEFT", xOffset, 0)
        fs:SetFont(fs:GetFont(), 9, "")
        fs:SetTextColor(SB_COL.cream[1], SB_COL.cream[2], SB_COL.cream[3], 0.9)
        fs:SetText(text)
        return fs
    end
    bar.colName = MakeCol(AP_L["FLAVOR_COL_ALIAS"], 8)
    bar.colOfficial = MakeCol(AP_L["FLAVOR_COL_OFFICIAL"], 92)
    bar.colBar = MakeCol(AP_L["FLAVOR_COL_PROF"], 156)

    local colTier = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    colTier:SetPoint("RIGHT", bar, "RIGHT", -2, 0)
    colTier:SetJustifyH("RIGHT")
    colTier:SetFont(colTier:GetFont(), 9, "")
    colTier:SetTextColor(SB_COL.cream[1], SB_COL.cream[2], SB_COL.cream[3], 0.9)
    colTier:SetText(AP_L["FLAVOR_COL_TIER"])
    bar.colTier = colTier

    bar:SetScript("OnClick", function(self)
        if not self.category then return end
        sbCollapsed[self.category] = not sbCollapsed[self.category]
        if sbLastData then UI.RefreshSpellBook(sbLastData) end
    end)

    return bar
end

function SB_ShowDetail(item)
    if not item then
        detailCard:Hide()
        return
    end
    detailCard:Show()
    detailName:SetText(item.name or "?")
    detailDesc:SetText((item.note and item.note ~= "") and item.note or AP_L["FLAVOR_NO_NOTE"])
    local foot = AP_L["FLAVOR_OFFICIAL_PREFIX"] .. (item.official or "?") ..
        "  ·  " .. (item.prof or 0) .. "/" .. (item.maxProf or 0)
    if item.rankIndex and item.rankIndex >= 5 then
        foot = foot .. "  ·  " .. AP_L["FLAVOR_RANK_MAX"]
    elseif item.nextRankName then
        foot = foot .. "  ·  " .. string.format(AP_L["FLAVOR_RANK_NEXT"],
            item.remainToNext or 1, item.nextRankName)
    end
    detailFoot:SetText(foot)

    -- 框高跟着内容走：“官方：”行下面只留一点内边距，不再留一大块空白
    local nameH = detailName:GetStringHeight() or 14
    local descH = detailDesc:GetStringHeight() or 10
    local footH = detailFoot:GetStringHeight() or 10
    detailCard:SetHeight(5 + nameH + 6 + descH + 6 + footH + 7)
end

-- 称谓典籍 → 核心培养：点一下直接切到第 4 个「核心」页
local coreJumpBtn = CreateFrame("Button", nil, RightPage, "UIPanelButtonTemplate")
coreJumpBtn:SetSize(260, 26)
coreJumpBtn:SetPoint("BOTTOM", RightPage, "BOTTOM", 0, 26)
coreJumpBtn:SetText(AP_L["FLAVOR_GO_CORE"])
coreJumpBtn:Hide()
coreJumpBtn:SetScript("OnClick", function()
    if AP_MainFrame then AP_MainFrame:Show() end
    if AP_SelectTab then AP_SelectTab(4) end
end)

-- 流派介绍 → 特效预览：收起书本，显示当前预览流派的施放特效、头顶特效与奥义动画后恢复
-- 所有玩家都能预览（不再需要 admin / nuliai 调试身份），时长按奥义动画约 3.6 秒安排
-- 按钮文字显示当前专精（「特效预览：平衡」），右键可切换成其他专精；具体脚本在 newUI 按钮创建后统一绑定
local previewAuraSpecOverride = nil
local UpdateAuraPreviewButtons, CycleAuraPreviewSpec
local auraPreviewBtn = CreateFrame("Button", nil, leftContent, "UIPanelButtonTemplate")
auraPreviewBtn:SetSize(180, 30)
auraPreviewBtn:SetPoint("TOP", spellBookBtn, "BOTTOM", 0, -10)
auraPreviewBtn:SetText(AP_L["FLAVOR_AURA_PREVIEW"])

-- ==========================================
-- 德鲁伊新布局（2026-12-04）
-- 左页 = 阶位时间线；右页 = 图标 + 大标题 + 操作行 + 流派正文。
-- 目前只对德鲁伊启用：previewClass == "DRUID" 时显示这套控件；
-- 其他职业继续用上面的旧布局，等德鲁伊在游戏里验证通过后再统一。
-- ==========================================

-- 罗马数字：把 1~10 阶换成 I、II、III……（阶位大标题用）
local function ToRoman(num)
    local map = {
        { 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" },
    }
    local text = ""
    for _, item in ipairs(map) do
        while num >= item[1] do
            text = text .. item[2]
            num = num - item[1]
        end
    end
    return text
end

-- 新布局的所有控件统一收进 newUI 表。
-- 这样 UI.Refresh 只需要捕获 newUI 这 1 个 upvalue，
-- 不会触发 Lua 5.1「单个函数最多 60 个 upvalue」的限制。
local newUI = {}

-- 流派阵营徽记：按 reqFaction 自动分配；中立里的跨阵营合作组织用「共击」。
-- 以后新增流派不需要额外配置，除非它属于「联盟 + 部落携手」这一类。
newUI.emblemTexture = {
    Alliance = "Interface\\AddOns\\AzerothParallel\\Media\\class\\emblem_lm.tga",
    Horde    = "Interface\\AddOns\\AzerothParallel\\Media\\class\\emblem_bl.tga",
    Neutral  = "Interface\\AddOns\\AzerothParallel\\Media\\class\\emblem_neutral.tga",
    Together = "Interface\\AddOns\\AzerothParallel\\Media\\class\\emblem_together.tga",
}
newUI.togetherIDs = {
    EarthenRing = true,      -- 大地之环：跨阵营萨满组织
    TirisfalGuardian = true, -- 提里斯法守护者：跨种族秘密组织
    VoidMonastery = true,    -- 虚空隐修会：收留所有信仰与派系
}

-- ---------- 左页：阶位时间线 ----------
-- 容器挂在流派 Tab 下方；Tab 本身不在这里，仍然复用上面那一排。
newUI.left = CreateFrame("Frame", nil, LeftPage)
newUI.left:SetSize(CONTENT_WIDTH, 440)
-- 挂在两行流派 Tab 下方：Tab 固定占两行，所以阶位区整体下移一行。
-- 让“已加入”和“预览”两种状态的第一个阶位都在同一高度。
newUI.left:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 30, -82)
newUI.left:Hide()

-- 德鲁伊流派插画：没有主流派身份时显示在左页，阶位区右移缩窄。
newUI.BRANCH_TEXTURES = {
    -- 德鲁伊
    Cenarius = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Druid_Cenarius.blp",
    Runetotem = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Druid_Runetotem.blp",
    Loa = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Druid_Loa.blp",
    Nightclaw = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Druid_Nightclaw.blp",
    -- 圣骑士
    SilverHand = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Paladin_SilverHand.blp",
    Sunwalker = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Paladin_Sunwalker.blp",
    UndeadPaladin = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Paladin_UndeadPaladin.blp",
    LoneOath = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Paladin_LoneOath.blp",
    -- 牧师
    HolyChurch = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Priest_HolyChurch.blp",
    MoonPriestess = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Priest_MoonPriestess.blp",
    ShadowPriest = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Priest_ShadowPriest.blp",
    VoodooPriest = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Priest_VoodooPriest.blp",
    VoidMonastery = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Priest_VoidMonastery.blp",
    -- 术士
    ShadowCabalist = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warlock_ShadowCabalist.blp",
    FelTechnician = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warlock_FelTechnician.blp",
    Necromancer = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warlock_Necromancer.blp",
    ShadowCouncil = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warlock_ShadowCouncil.blp",
    StandardWarlock = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warlock_StandardWarlock.blp",
    SuccubusFan = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warlock_SuccubusFan.blp",
    LegionCultist = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warlock_LegionCultist.blp",
    -- 法师
    StandardMage = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Mage_StandardMage.blp",
    VioletEye = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Mage_VioletEye.blp",
    WildMage = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Mage_WildMage.blp",
    TirisfalGuardian = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Mage_TirisfalGuardian.blp",
    Magister = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Mage_Magister.blp",
    MercenaryMage = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Mage_MercenaryMage.blp",
    -- 战士
    StandardWarrior = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warrior_StandardWarrior.blp",
    HordeWarrior = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warrior_HordeWarrior.blp",
    MercenaryWarrior = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warrior_MercenaryWarrior.blp",
    TavernBrawler = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Warrior_TavernBrawler.blp",
    -- 潜行者
    SI7 = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Rogue_SI7.blp",
    Uncrowned = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Rogue_Uncrowned.blp",
    Pirate = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Rogue_Pirate.blp",
    Scoundrel = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Rogue_Scoundrel.blp",
    -- 猎人
    Rifleman = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Hunter_Rifleman.blp",
    Sentinel = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Hunter_Sentinel.blp",
    ShadowHunter = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Hunter_ShadowHunter.blp",
    Ranger = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Hunter_Ranger.blp",
    WildHunter = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Hunter_WildHunter.blp",
    -- 萨满
    Wildhammer = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Shaman_Wildhammer.blp",
    StandardShaman = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Shaman_StandardShaman.blp",
    SpiritWalker = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Shaman_SpiritWalker.blp",
    ShamanPriest = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Shaman_ShamanPriest.blp",
    WitchDoctor = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Shaman_WitchDoctor.blp",
    EarthenRing = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Shaman_EarthenRing.blp",
    Windspeaker = "Interface\\AddOns\\AzerothParallel\\Media\\branch\\Shaman_Windspeaker.blp",
}
newUI.branchArt = LeftPage:CreateTexture(nil, "ARTWORK")
newUI.branchArt:SetSize(170, 254)
newUI.branchArt:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 30, -130)
newUI.branchArt:SetTexCoord(0, 1, 0.126, 0.873)
newUI.branchArt:Hide()

-- 阵营徽记贴在右页右下角，作为底纹；正文文字在它上面，不影响阅读。
-- 主流派与兼修流派不显示（在 UI.Refresh 里控制）。
newUI.factionEmblem = RightPage:CreateTexture(nil, "ARTWORK")
newUI.factionEmblem:SetSize(200, 200)
newUI.factionEmblem:SetPoint("BOTTOMRIGHT", RightPage, "BOTTOMRIGHT", -8, 8)
newUI.factionEmblem:SetAlpha(0.55)
newUI.factionEmblem:Hide()

newUI.tierCaption = newUI.left:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
-- 阶层标题固定回左页左上，不跟随右侧阶位区移动。
newUI.tierCaption:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 30, -82)
newUI.tierCaption:SetFont(newUI.tierCaption:GetFont(), 8, "")
newUI.tierCaption:SetText(AP_L["FLAVOR_CURRENT_TIER"])
newUI.tierCaption:SetTextColor(THEME.inkSoft[1], THEME.inkSoft[2], THEME.inkSoft[3])

newUI.tierTitle = newUI.left:CreateFontString(nil, "OVERLAY", "GameFontNormal")
newUI.tierTitle:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 30, -98)
newUI.tierTitle:SetJustifyH("LEFT")
newUI.tierTitle:SetWidth(CONTENT_WIDTH)
newUI.tierTitle:SetFont(newUI.tierTitle:GetFont(), 15, "")

-- 时间线列表：10 行阶位 + 当前阶进度条，位置在 RefreshNewLayout 里动态摆
newUI.timeline = CreateFrame("Frame", nil, newUI.left)
newUI.timeline:SetSize(CONTENT_WIDTH, 300)
newUI.timeline:SetPoint("TOPLEFT", newUI.left, "TOPLEFT", 0, -56)

-- 当前阶进度条（只在玩家已加入该流派时显示）
newUI.tierBar = CreateFrame("StatusBar", nil, newUI.timeline, "BackdropTemplate")
newUI.tierBar:SetSize(CONTENT_WIDTH - 34, 18)
newUI.tierBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
newUI.tierBar:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
})
newUI.tierBar:SetBackdropColor(0.35, 0.24, 0.12, 0.22)
newUI.tierBar:SetBackdropBorderColor(THEME.line[1], THEME.line[2], THEME.line[3], 0.6)
newUI.tierBarText = newUI.tierBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
newUI.tierBarText:SetPoint("CENTER")
newUI.tierBarText:SetFont(newUI.tierBarText:GetFont(), 8, "OUTLINE")
newUI.tierBar:Hide()

-- 阶位行池：每行包含圆节点（勾 / 数字 / 锁）、阶位名、右侧门槛数值
local TIER_ROW_H = 27
local tierRowPool = {}
local function AcquireTierRow(index)
    local row = tierRowPool[index]
    if not row then
        row = CreateFrame("Frame", nil, newUI.timeline)
        row:SetSize(CONTENT_WIDTH, TIER_ROW_H)

        -- 节点圆底：取客户端单选按钮贴图的第一帧，染色后就是一个小圆
        row.nodeBg = row:CreateTexture(nil, "BACKGROUND")
        row.nodeBg:SetTexture("Interface\\Buttons\\UI-RadioButton")
        row.nodeBg:SetTexCoord(0, 0.25, 0, 1)
        row.nodeBg:SetSize(20, 20)
        row.nodeBg:SetPoint("LEFT", 0, 0)

        row.nodeIcon = row:CreateTexture(nil, "ARTWORK")
        row.nodeIcon:SetSize(13, 13)
        row.nodeIcon:SetPoint("CENTER", row.nodeBg, "CENTER", 0, 0)

        row.nodeNum = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.nodeNum:SetPoint("CENTER", row.nodeBg, "CENTER", 0, 0)
        row.nodeNum:SetFont(row.nodeNum:GetFont(), 8, "OUTLINE")

        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.name:SetPoint("LEFT", 28, 0)
        row.name:SetFont(row.name:GetFont(), 10, "")

        row.value = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.value:SetPoint("RIGHT", 0, 0)
        row.value:SetFont(row.value:GetFont(), 8, "")

        tierRowPool[index] = row
    end
    return row
end

-- ---------- 右页：图标 + 大标题 + 操作行 ----------
-- 图标复用原来的 iconFrame，德鲁伊时缩小放到左上角；标题、状态后缀、按钮是新增的。
newUI.rightTitle = RightPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
newUI.rightTitle:SetPoint("LEFT", iconFrame, "RIGHT", 12, 0)
newUI.rightTitle:SetFont(newUI.rightTitle:GetFont(), 17, "")

newUI.rightState = RightPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
newUI.rightState:SetPoint("LEFT", newUI.rightTitle, "RIGHT", 6, -2)
newUI.rightState:SetFont(newUI.rightState:GetFont(), 9, "")
newUI.rightState:SetTextColor(THEME.inkSoft[1], THEME.inkSoft[2], THEME.inkSoft[3])

-- 标题行右侧：转投 / 兼修按钮（点击逻辑直接复用旧 convertBtn）
newUI.convertBtn = CreateFrame("Button", nil, RightPage, "UIPanelButtonTemplate")
newUI.convertBtn:SetSize(86, 26)
newUI.convertBtn:SetPoint("TOPRIGHT", RightPage, "TOPRIGHT", -24, -26)
newUI.convertBtn:SetScript("OnClick", function()
    local handler = convertBtn:GetScript("OnClick")
    if handler then handler(convertBtn) end
end)
newUI.convertBtn:Hide()

-- 操作区挪到左页最下面：复选框靠左，两个按钮靠右。
-- 勾选后人物名卡的等级外框退回 1 级最素样式（Emotes.lua 读取这个存档字段）。
newUI.hideRankCheck = CreateFrame("CheckButton", "AP_HideRankFrameCheck", LeftPage, "ChatConfigCheckButtonTemplate")
newUI.hideRankCheck:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 20, -458)
local newHideRankText = _G[newUI.hideRankCheck:GetName() .. "Text"]
newHideRankText:SetText(AP_L["FLAVOR_HIDE_RANK_FRAME"])
newHideRankText:SetWidth(80)
newHideRankText:SetWordWrap(false)
newHideRankText:SetFont(newHideRankText:GetFont(), 8, "")
newHideRankText:SetTextColor(THEME.inkSoft[1], THEME.inkSoft[2], THEME.inkSoft[3])
newUI.hideRankCheck:SetScript("OnClick", function(self)
    AP_DB.emote = AP_DB.emote or {}
    AP_DB.emote.hideRankFrame = self:GetChecked() and true or false
    -- 存档写入后立刻刷新人物名卡，不用等下次打开面板
    if AP_EmoteUI and AP_EmoteUI.UpdateNameplate then
        AP_EmoteUI.UpdateNameplate()
    end
end)
newUI.hideRankCheck:Hide()

-- 左页底部右侧：称谓典籍 + 特效预览
newUI.spellBookBtn = CreateFrame("Button", nil, LeftPage, "UIPanelButtonTemplate")
newUI.spellBookBtn:SetSize(86, 26)
newUI.spellBookBtn:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 160, -460)
newUI.spellBookBtn:SetFrameLevel(LeftPage:GetFrameLevel() + 10)
newUI.spellBookBtn:SetScript("OnClick", function()
    showingSpellBook = not showingSpellBook
    UI.Refresh()
end)
newUI.spellBookBtn:Hide()

newUI.auraPreviewBtn = CreateFrame("Button", nil, LeftPage, "UIPanelButtonTemplate")
newUI.auraPreviewBtn:SetSize(112, 26)
newUI.auraPreviewBtn:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 254, -460)
newUI.auraPreviewBtn:SetFrameLevel(LeftPage:GetFrameLevel() + 10)
newUI.auraPreviewBtn:SetText(AP_L["FLAVOR_AURA_PREVIEW"])
newUI.auraPreviewBtn:Hide()

-- ---------- 特效预览按钮：默认显示玩家当前专精，右键切换其他专精 ----------
local function PreviewAuraPlayerClass()
    local ok, _, token = pcall(UnitClass, "player")
    if ok and token then return token end
    return AP_DB.flavor and AP_DB.flavor.currentClass
end
local previewAuraSpecClass = nil
local function GetPreviewAuraSpec()
    local playerClass = PreviewAuraPlayerClass()
    local classToken = (AP_DB.flavor and AP_DB.flavor.previewClass) or playerClass
    -- 切换预览职业时清掉上一次的右键选择，回到该职业的默认专精
    if previewAuraSpecClass ~= classToken then
        previewAuraSpecClass = classToken
        previewAuraSpecOverride = nil
    end
    local count = (AP_HeadAura and AP_HeadAura.GetSpecCount and AP_HeadAura.GetSpecCount(classToken)) or 3
    local current = 1
    if classToken == playerClass then
        -- 预览自己职业：默认取玩家当前天赋点数最多的专精
        current = (AP_HeadAura and AP_HeadAura.GetCurrentSpecIndex and AP_HeadAura.GetCurrentSpecIndex(classToken)) or 1
    end
    if current < 1 or current > count then current = 1 end
    local spec = previewAuraSpecOverride or current
    if spec < 1 or spec > count then spec = current end
    return spec, classToken, count
end
UpdateAuraPreviewButtons = function()
    local spec, classToken = GetPreviewAuraSpec()
    local text = AP_L["FLAVOR_AURA_PREVIEW"]
    if AP_HeadAura and AP_HeadAura.GetSpecName then
        local name = AP_HeadAura.GetSpecName(classToken, spec)
        text = string.format(AP_L["FLAVOR_AURA_PREVIEW_SPEC"], name)
    end
    auraPreviewBtn:SetText(text)
    newUI.auraPreviewBtn:SetText(text)
end
CycleAuraPreviewSpec = function()
    local spec, _, count = GetPreviewAuraSpec()
    previewAuraSpecOverride = (spec % count) + 1
    UpdateAuraPreviewButtons()
end
local function RunAuraPreview()
    local classToken = AP_DB.flavor.previewClass
    local factionID = AP_DB.flavor.previewFaction
    local spec = GetPreviewAuraSpec()
    if AP_MainFrame then AP_MainFrame:Hide() end
    -- AP_Aura.Preview 内部会同时触发 50 级头顶特效；这里统一预览 3.6 秒
    if AP_Aura and AP_Aura.Preview then
        AP_Aura.Preview(classToken, factionID, 3.6, spec)
    end
    -- 奥义动画（原 60 级高光特写）：不再限制 admin，所有人预览流派时都能看到
    if AP_Spotlight and AP_Spotlight.PreviewArt then
        AP_Spotlight.PreviewArt(classToken)
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(3.6, function()
            if AP_MainFrame then AP_MainFrame:Show() end
        end)
    else
        if AP_MainFrame then AP_MainFrame:Show() end
    end
end
local function BindAuraPreviewButton(btn)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            CycleAuraPreviewSpec()
        else
            RunAuraPreview()
        end
    end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(AP_L["FLAVOR_AURA_PREVIEW_TIP"], 1, 0.82, 0.25, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
BindAuraPreviewButton(auraPreviewBtn)
BindAuraPreviewButton(newUI.auraPreviewBtn)
UpdateAuraPreviewButtons()

-- 右页标题行下方的分割线（德鲁伊布局专用）
newUI.rightDivider = RightPage:CreateTexture(nil, "ARTWORK")
newUI.rightDivider:SetTexture("Interface\\Buttons\\WHITE8x8")
newUI.rightDivider:SetSize(340, 1)
newUI.rightDivider:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 30, -68)
newUI.rightDivider:SetVertexColor(THEME.line[1], THEME.line[2], THEME.line[3], 0.8)
newUI.rightDivider:Hide()

-- 分割线下面两行：流派声望 / 核心修炼的速度加成（原本在灵魂武器页显示）
newUI.boostRep = RightPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
newUI.boostRep:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 30, -76)
newUI.boostRep:SetFont(newUI.boostRep:GetFont(), 9, "")
newUI.boostRep:SetTextColor(0.85, 0.65, 0.15)
newUI.boostRep:Hide()

newUI.boostCore = RightPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
newUI.boostCore:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 30, -94)
newUI.boostCore:SetFont(newUI.boostCore:GetFont(), 9, "")
newUI.boostCore:SetTextColor(0.85, 0.65, 0.15)
newUI.boostCore:Hide()

-- 两行加成的鼠标提示区域：悬停时拆成「天赋 / 抉择」显示
local function BoostPercent(v)
    return math.floor(v * 100 + 0.5) .. "%"
end
local function BoostSigned(v)
    return (v > 0 and "+" or "") .. BoostPercent(v)
end

-- 30 级前核心技能还没解锁：同样的加速实际作用在技能熟练度上（汇入核心球池，影响以后的核心等级）
local function IsPreCoreLevel()
    local level = (UnitLevel and UnitLevel("player")) or 1
    return level < (AP_CORE_UNLOCK_LEVEL or 30)
end
local function CoreBoostLabel()
    return IsPreCoreLevel() and AP_L["FLAVOR_SKILL_PROF_LABEL"] or AP_L["FLAVOR_CORE_LABEL"]
end

newUI.boostHit = CreateFrame("Frame", nil, RightPage)
newUI.boostHit:SetSize(240, 42)
newUI.boostHit:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 28, -72)
newUI.boostHit:EnableMouse(true)
newUI.boostHit:Hide()
newUI.boostHit:SetScript("OnEnter", function(self)
    if not AP_GetFateBoostDetail then return end
    local d = AP_GetFateBoostDetail()
    local trait = AP_GetBirthTrait and AP_GetBirthTrait()
    local traitName = (trait and trait.name) or AP_L["FLAVOR_TALENT_FALLBACK"]
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(AP_L["FLAVOR_TOOLTIP_BOOST_TITLE"], 0.85, 0.65, 0.15)
    GameTooltip:AddLine(AP_L["FLAVOR_REP_LABEL"] .. BoostSigned(d.rep.total), 0.85, 0.65, 0.15, true)
    if d.rep.talent ~= 0 then
        GameTooltip:AddLine("  " .. AP_L["FLAVOR_TALENT_PREFIX"] .. traitName .. " " ..
            BoostSigned(d.rep.talent), 0.92, 0.86, 0.72, true)
    end
    if d.rep.fate ~= 0 then
        GameTooltip:AddLine("  " .. AP_L["FLAVOR_FATE_BOOST"] .. BoostSigned(d.rep.fate), 0.92, 0.86, 0.72, true)
    end
    GameTooltip:AddLine(CoreBoostLabel() .. BoostSigned(d.core.total), 0.85, 0.65, 0.15, true)
    if IsPreCoreLevel() then
        GameTooltip:AddLine("  " .. AP_L["FLAVOR_SKILL_PROF_HINT"], 0.92, 0.86, 0.72, true)
    end
    if d.core.talent ~= 0 then
        GameTooltip:AddLine("  " .. AP_L["FLAVOR_TALENT_PREFIX"] .. traitName .. " " ..
            BoostSigned(d.core.talent), 0.92, 0.86, 0.72, true)
    end
    if d.core.fate ~= 0 then
        GameTooltip:AddLine("  " .. AP_L["FLAVOR_FATE_BOOST"] .. BoostSigned(d.core.fate), 0.92, 0.86, 0.72, true)
    end
    GameTooltip:Show()
end)
newUI.boostHit:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

-- 新布局统一取色：优先用流派主题色（Data.lua 里每个流派都配了），
-- 没配的流派回退职业色，并压暗一点，保证在米色书页上看得清。
newUI.GetAccent = function(previewData, previewClassData)
    local color = previewData and previewData.themeColor
    if color then
        return color.r or color[1] or THEME.accent[1],
            color.g or color[2] or THEME.accent[2],
            color.b or color[3] or THEME.accent[3]
    end
    local classColor = previewClassData and previewClassData.classColor
    if classColor then
        -- 牧师白、盗贼黄这类职业色直接放书页上太亮，压暗 35% 再用来写字和画节点
        return classColor.r * 0.65, classColor.g * 0.65, classColor.b * 0.65
    end
    return THEME.accent[1], THEME.accent[2], THEME.accent[3]
end

-- 刷新职业流派页的新布局（所有职业共用）。
-- joined = 当前身份 / 兼修中 / 已兼修，只有 joined 才显示进度和时间线状态；
-- 未加入的流派按“锁着”处理：不显示大标题和进度条，只列锁头 + 阶层名。
newUI.RefreshLayout = function(previewData, previewClassData, isOwn, isLearning, isLearned, isBetrayed, tier, nextTier, rep)
    local cr, cg, cb = newUI.GetAccent(previewData, previewClassData)
    local leftWidth = newUI.left:GetWidth() or CONTENT_WIDTH
    newUI.timeline:SetWidth(leftWidth)
    newUI.tierBar:SetWidth(leftWidth - 34)
    newUI.tierTitle:SetWidth(CONTENT_WIDTH)

    local joined = (isOwn or isLearning or isLearned) and tier ~= nil

    -- 右页标题：流派名 + 状态后缀。
    -- 长名字（提里斯法守护者）会自动缩小字号，避免和右边的转投按钮挤在一起。
    local displayName = previewData.name or ""
    local titleSize = 17
    if #displayName >= 21 then
        titleSize = 13
    elseif #displayName >= 18 then
        titleSize = 15
    end
    newUI.rightTitle:SetFont(newUI.rightTitle:GetFont(), titleSize, "")
    newUI.rightTitle:SetText(displayName)
    newUI.rightTitle:SetTextColor(cr, cg, cb)
    if isOwn then
        newUI.rightState:SetText("")
    elseif isLearning or isLearned then
        newUI.rightState:SetText(AP_L["FLAVOR_STATE_LEARNING"])
    elseif isBetrayed then
        newUI.rightState:SetText(AP_L["FLAVOR_STATE_BETRAYED"])
    else
        newUI.rightState:SetText(AP_L["FLAVOR_STATE_PREVIEW"])
    end
    newUI.rightState:SetTextColor(THEME.inkSoft[1], THEME.inkSoft[2], THEME.inkSoft[3])

    -- 分割线下面两行：声望 / 修炼速度加成（含命中注定的天赋加成）
    if showingSpellBook then
        newUI.boostRep:Hide()
        newUI.boostCore:Hide()
        newUI.boostHit:Hide()
    elseif AP_GetFateBoostDetail and isOwn then
        -- 只有自己的主流派才显示这两行，预览/兼修/叛逃时隐藏
        local boost = AP_GetFateBoostDetail()
        local hasRep = boost.rep.total ~= 0
        local hasCore = boost.core.total ~= 0
        if hasRep then
            newUI.boostRep:SetText(AP_L["FLAVOR_REP_LABEL"] .. BoostSigned(boost.rep.total))
            newUI.boostRep:Show()
        else
            newUI.boostRep:Hide()
        end
        if hasCore then
            newUI.boostCore:SetText(CoreBoostLabel() .. BoostSigned(boost.core.total))
            newUI.boostCore:Show()
        else
            newUI.boostCore:Hide()
        end
        if hasRep or hasCore then
            newUI.boostHit:Show()
        else
            newUI.boostHit:Hide()
        end
    else
        newUI.boostRep:Hide()
        newUI.boostCore:Hide()
        newUI.boostHit:Hide()
    end

    -- 左页大标题：已加入才显示；预览未加入的流派不写阶位
    if joined then
        newUI.tierCaption:Show()
        newUI.tierTitle:Show()
        newUI.tierTitle:SetText(string.format(AP_L["FLAVOR_TIER_TITLE"],
            ToRoman(tier.level or 1), tier.name or ""))
        newUI.tierTitle:SetTextColor(cr, cg, cb)
        newUI.timeline:ClearAllPoints()
        newUI.timeline:SetPoint("TOPLEFT", newUI.left, "TOPLEFT", 0, -48)
        newUI.tierBar:SetStatusBarColor(cr, cg, cb)
    else
        newUI.tierCaption:Hide()
        newUI.tierTitle:Hide()
        newUI.timeline:ClearAllPoints()
        newUI.timeline:SetPoint("TOPLEFT", newUI.left, "TOPLEFT", 0, -48)
        newUI.tierBar:Hide()
    end

    -- 逐行摆阶位；当前行下方要插进度条，所以 y 是累计的
    local tiers = previewData.tiers or {}
    local y = 0
    for i = 1, 10 do
        local data = tiers[i]
        local row = AcquireTierRow(i)
        row:SetWidth(leftWidth)
        row.name:SetWidth(math.max(80, leftWidth - 68))
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", newUI.timeline, "TOPLEFT", 0, y)

        if not data then
            row:Hide()
        else
            row:Show()
            local state
            if not joined then
                state = "locked"
            elseif i == tier.level then
                state = "current"
            elseif rep >= (data.exp or 0) then
                state = "done"
            else
                state = "future"
            end

            row.name:SetText(data.name or "")

            -- 节点：已完成 = 主题色勾；当前 = 主题色圆 + 数字；未来/未加入 = 灰色锁
            if state == "done" then
                row.nodeBg:Show()
                row.nodeBg:SetVertexColor(cr, cg, cb, 0.35)
                row.nodeIcon:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
                row.nodeIcon:SetVertexColor(cr, cg, cb, 1)
                row.nodeIcon:Show()
                row.nodeNum:Hide()
                row.value:Hide()
                row.name:SetTextColor(THEME.ink[1], THEME.ink[2], THEME.ink[3])
            elseif state == "current" then
                row.nodeBg:Show()
                row.nodeBg:SetVertexColor(cr, cg, cb, 1)
                row.nodeIcon:Hide()
                row.nodeNum:SetText(tostring(i))
                row.nodeNum:SetTextColor(1, 1, 1)
                row.nodeNum:Show()
                row.value:Hide()
                row.name:SetTextColor(THEME.ink[1], THEME.ink[2], THEME.ink[3])
            else
                row.nodeBg:Show()
                row.nodeBg:SetVertexColor(0.45, 0.42, 0.38, 0.30)
                row.nodeIcon:SetTexture("Interface\\Buttons\\LockButton-Locked-Up")
                row.nodeIcon:SetVertexColor(0.55, 0.52, 0.48, 1)
                row.nodeIcon:Show()
                row.nodeNum:Hide()
                if state == "future" then
                    row.value:SetText(tostring(data.exp or ""))
                    row.value:SetTextColor(THEME.inkSoft[1], THEME.inkSoft[2], THEME.inkSoft[3])
                    row.value:Show()
                    row.name:SetTextColor(THEME.ink[1], THEME.ink[2], THEME.ink[3])
                else
                    row.value:Hide()
                    row.name:SetTextColor(THEME.inkSoft[1], THEME.inkSoft[2], THEME.inkSoft[3])
                end
            end
        end

        y = y - TIER_ROW_H

        -- 当前阶下面放进度条
        if joined and i == tier.level then
            if nextTier then
                local prevExp = tier.exp or 0
                newUI.tierBar:SetMinMaxValues(prevExp, nextTier.exp)
                newUI.tierBar:SetValue(rep)
                newUI.tierBarText:SetText(string.format("%d / %d", rep, nextTier.exp))
            else
                newUI.tierBar:SetMinMaxValues(0, 1)
                newUI.tierBar:SetValue(1)
                newUI.tierBarText:SetText(AP_L["FLAVOR_EXALTED"])
            end
            newUI.tierBar:ClearAllPoints()
            newUI.tierBar:SetPoint("TOPLEFT", newUI.timeline, "TOPLEFT", 28, y - 1)
            newUI.tierBar:Show()
            y = y - 24
        end
    end
end

-- 未实装职业提示：玩家自己的职业还没有流派数据时，在右页底部说明一句，
-- 避免让人以为插件坏了或者列表空了。默认隐藏，由 UI.Refresh 控制。
local classNotice = RightPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
classNotice:SetPoint("BOTTOM", RightPage, "BOTTOM", 0, 18)
classNotice:SetWidth(340)
classNotice:SetJustifyH("CENTER")
classNotice:SetFont(classNotice:GetFont(), 9, "")
classNotice:SetText(string.format(AP_L["FLAVOR_CLASS_NOTICE"],
    select(1, UnitClass("player")) or AP_L["FLAVOR_UNKNOWN"]))
classNotice:Hide()

-- 记住上一次显示的是哪个流派，切流派时把滚动条拉回顶部
local lastSpellKey

-- 把“职业通用词条”和“流派专属覆盖”合成一份完整列表：
--   AP_Terms[职业]._common = 该职业所有技能/天赋的默认称呼
--   AP_Terms[职业][流派id] = 只写这个流派叫法不同的条目，用来覆盖同名的通用词条
-- 这样不用把同一个技能在 3~5 个流派里各抄一遍，改一个技能也只需要改通用那份。
local function BuildTermList(classToken, factionID)
    local classTerms = AP_Terms and AP_Terms[classToken]
    if not classTerms then return nil end

    local list, byOfficial = {}, {}
    local function Add(term)
        if not term or not term.official then return end
        local existing = byOfficial[term.official]
        if existing then
            -- 同名技能：流派覆盖的那一份只替换称呼/备注
            if term.alias then existing.alias = term.alias end
            if term.note then existing.note = term.note end
            if term.category then existing.category = term.category end
        else
            -- 拷贝一份再放进结果表，避免运行时修改到 AP_Terms 里的原始数据
            local copy = {
                category = term.category,
                official = term.official,
                alias = term.alias,
                note = term.note,
            }
            table.insert(list, copy)
            byOfficial[term.official] = copy
        end
    end

    if classTerms._common then
        for _, term in ipairs(classTerms._common) do Add(term) end
    end
    local factionTerms = classTerms[factionID]
    if factionTerms then
        for _, term in ipairs(factionTerms) do Add(term) end
    end

    if #list == 0 then return nil end
    return list
end

-- 导出给 Overrides.lua 用：它需要知道“当前流派有哪些称呼”，才能改鼠标提示。
AP_FlavorManager.GetTermList = BuildTermList

-- ==========================================
-- 技能熟练度（模仿魔兽自带的武器熟练度）
-- ==========================================
-- 规则：
--   * 每次成功施放技能有概率 +1 点；等级越高、越接近上限越难涨。
--   * 上限 = 角色等级 × 5，60 级就是 300，所以基本要练到 60 级才可能满。
--   * 只统计「称谓典籍」里非天赋的条目，按官方技能名存档。
local playerLevel = 1

local function IsSecret(value)
    if type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret
end

local function RefreshPlayerLevel()
    local ok, level = pcall(UnitLevel, "player")
    if ok and type(level) == "number" and not IsSecret(level) and level > 0 then
        playerLevel = level
    end
end
RefreshPlayerLevel()

local function GetSkillProfTable()
    AP_DB.flavor = AP_DB.flavor or {}
    AP_DB.flavor.skillProf = AP_DB.flavor.skillProf or {}
    return AP_DB.flavor.skillProf
end

local function GetSkillProf(official)
    return GetSkillProfTable()[official] or 0
end

local function GetMaxSkillProf()
    return math.max(5, playerLevel * 5)
end

-- 文字版熟练度条：绿色已练部分 + 灰色未练部分
local function FormatProfBar(current, maxProf)
    local ratio = (maxProf > 0) and (current / maxProf) or 0
    local filled = math.floor(ratio * 10 + 0.5)
    if filled < 0 then filled = 0 end
    if filled > 10 then filled = 10 end
    return "|cff3f6b2e" .. current .. "|r|cff6b5a45/" .. maxProf .. "|r  "
        .. "|cff3f6b2e" .. string.rep("=", filled) .. "|r"
        .. "|cff9a8a72" .. string.rep("-", 10 - filled) .. "|r"
end

-- 当前职业/流派里可以练的条目：官方技能名 -> 词条
local profTermMap, profTermMapKey
local function GetProfTermMap()
    local key = tostring(AP_DB.flavor.currentClass) .. ":" .. tostring(AP_DB.flavor.currentFaction)
    if profTermMapKey == key then return profTermMap end

    profTermMapKey, profTermMap = key, {}
    local terms = BuildTermList(AP_DB.flavor.currentClass, AP_DB.flavor.currentFaction)
    if terms then
        for _, term in ipairs(terms) do
            -- 天赋是被动，不参与熟练度；其余可施放条目都记录
            if term.category ~= "天赋" then
                profTermMap[term.official] = term
            end
        end
    end
    return profTermMap
end

local function GetSpellNameByID(spellID)
    local ok, name
    if C_Spell and C_Spell.GetSpellInfo then
        ok, name = pcall(function()
            local info = C_Spell.GetSpellInfo(spellID)
            return info and info.name
        end)
    else
        ok, name = pcall(GetSpellInfo, spellID)
    end
    if not ok or type(name) ~= "string" then return nil end
    if IsSecret(name) then return nil end
    return name
end

-- 技能典籍开着时，熟练度上涨后延迟刷新，避免每次施法都重排整页文字
local profRefreshPending = false
local function QueueSpellBookRefresh()
    if not showingSpellBook or profRefreshPending then return end
    profRefreshPending = true
    local function DoRefresh()
        profRefreshPending = false
        if showingSpellBook then
            UI.RefreshSpellBook(select(1, FlavorManager.GetPreviewFactionData()))
        end
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(1.0, DoRefresh)
    else
        DoRefresh()
    end
end

-- 施法成功：按概率涨一点熟练度
local profFrame = CreateFrame("Frame")
if profFrame.RegisterUnitEvent then
    profFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
else
    -- 老内核没有 RegisterUnitEvent，退回普通注册，再在回调里过滤单位
    profFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
end
profFrame:SetScript("OnEvent", function(self, event, unit, castGUID, spellID)
    if unit ~= "player" then return end
    if not spellID then return end
    local spellName = GetSpellNameByID(spellID)
    if not spellName then return end

    local term = GetProfTermMap()[spellName]
    -- 新规则：核心熟练度单独记账，核心技能可能不在称谓典籍词条里，
    -- 所以只要这一发是当前核心技能，即使 term 为空也要继续累计核心熟练度。
    local isCore = false
    if AP_Spotlight and AP_Spotlight.IsCoreSpell then
        local okCore, matched = pcall(AP_Spotlight.IsCoreSpell, spellID)
        isCore = okCore and matched and true or false
    end
    if not term and not isCore then return end
    -- 神器破碎时暂停熟练度成长
    if AP_Fate and AP_Fate.IsBroken and AP_Fate.IsBroken() then return end

    local db = GetSkillProfTable()
    local current = term and (db[term.official] or 0) or 0
    local maxProf = GetMaxSkillProf()
    local coreCurrent = 0
    if isCore and AP_DB.spotlight then
        coreCurrent = tonumber(AP_DB.spotlight.coreProf) or 0
    end
    -- 典籍熟练度和核心熟练度都满了才跳过（两者上限都是角色等级 × 5）
    if current >= maxProf and coreCurrent >= maxProf then return end

    -- 越接近上限越难涨：<100 30%，<200 20%，再往上 10%
    -- 不在称谓典籍里的核心技能没有 current，就按核心熟练度本身算难度
    local difficulty = term and current or coreCurrent
    local chance
    if difficulty < 100 then
        chance = 0.30
    elseif difficulty < 200 then
        chance = 0.20
    else
        chance = 0.10
    end

    -- 异类惩罚：异类流派时，熟练度成长概率减半（核心等级由熟练度换算，也会同步变慢）
    local factionData = FlavorManager.GetCurrentFactionData()
    if IsAlienFaction(factionData) then
        chance = chance * 0.5
    end

    -- 命运修炼故事：26~29 选了“修炼故事”才生效
    local coreBoost = 0
    if AP_DB.fate and AP_DB.fate.choices then
        for _, lv in ipairs({ 26, 27, 28, 29, 30, 31, 32, 33, 34, 36, 37, 38, 39, 41, 42, 43, 44, 45 }) do
            local c = AP_DB.fate.choices[lv]
            if c and c.effect == "core" then coreBoost = coreBoost + 0.05 end
        end
    end
    if AP_DB.fate then
        coreBoost = coreBoost + (AP_DB.fate.extraCoreBoost or 0)
        local db = AP_DB.fate.debuffs
        if db and db.lethargy then coreBoost = coreBoost - db.lethargy * 0.1 end
    end
    -- 命中注定：卷王之王 +5% / 魔法天才 +3%
    coreBoost = coreBoost + ((AP_GetBirthTraitSkillBonus and AP_GetBirthTraitSkillBonus()) or 0)
    if coreBoost > 0 then
        chance = math.min(1, chance * (1 + coreBoost))
    end

    if math.random() > chance then return end

    -- 1) 称谓典籍熟练度（只有词条里的技能才记）
    local alertName, alertCurrent
    if term then
        if current < maxProf then
            current = current + 1
            db[term.official] = current
        end
        alertName = term.alias or term.official
        alertCurrent = current
    end

    -- 2) 核心熟练度（独立一本账，换核心时清零）
    if isCore and AP_DB.spotlight then
        if coreCurrent < maxProf then
            coreCurrent = coreCurrent + 1
            AP_DB.spotlight.coreProf = coreCurrent
        end
        if not alertName then
            local coreOfficial = AP_DB.spotlight.coreSpell
            alertName = (AP_Spotlight and AP_Spotlight.GetCoreDisplayLabel
                and AP_Spotlight.GetCoreDisplayLabel(coreOfficial, coreOfficial)) or coreOfficial or ""
            alertCurrent = coreCurrent
        end
        -- 核心页开着时顺手刷新等级显示
        local panel4 = AP_Panels and AP_Panels[4]
        if panel4 and panel4.LeftPage and panel4.LeftPage:IsVisible()
            and AP_Spotlight and AP_Spotlight.RefreshCoreUI then
            AP_Spotlight.RefreshCoreUI()
        end
    end

    -- 熟练度提示不再显示在人物卡上方，改走左侧关键信息悬浮窗
    if alertName then
        local profMsg = string.format(AP_L["FLAVOR_MSG_PROF_UP"],
            alertName, alertCurrent, maxProf)
        if AP_Alerts and AP_Alerts.Addon then
            AP_Alerts.Addon(profMsg, 0, 0.38, 0.78)
        end
    end
    if term then QueueSpellBookRefresh() end
end)

-- 登录 / 升级时更新缓存的角色等级（上限 = 等级 × 5）
local levelFrame = CreateFrame("Frame")
levelFrame:RegisterEvent("PLAYER_LOGIN")
levelFrame:RegisterEvent("PLAYER_LEVEL_UP")
levelFrame:SetScript("OnEvent", function(self, event)
    RefreshPlayerLevel()
    if event == "PLAYER_LEVEL_UP" then QueueSpellBookRefresh() end
end)

-- 阶位：<20% 见习，<50% 熟手，<80% 精通，<100% 大师，=100% 宗师
local function SB_RankInfo(prof, maxProf)
    if maxProf <= 0 then return nil end
    if prof <= 0 then
        return nil, SB_RANKS[1], math.max(1, math.ceil(maxProf * 0.2) - prof)
    end
    local ratio = prof / maxProf
    if ratio >= 1 then return 5 end
    local index, threshold
    if ratio < 0.2 then index, threshold = 1, 0.2
    elseif ratio < 0.5 then index, threshold = 2, 0.5
    elseif ratio < 0.8 then index, threshold = 3, 0.8
    else index, threshold = 4, 1.0 end
    return index, SB_RANKS[index + 1], math.max(1, math.ceil(maxProf * threshold) - prof)
end

function UI.RefreshSpellBook(previewData)
    sbLastData = previewData
    if not previewData then
        sbEmpty:Show()
        sbEmpty:SetText(AP_L["FLAVOR_NO_DATA"])
        spellBookHeader:Hide()
        spellScrollFrame:Hide()
        detailCard:Hide()
        return
    end
    spellBookHeader:Show()

    -- 清空全部抉择后没有“当前身份”，称谓典籍也按预览处理（不显示已修习）
    local hasIdentity = AP_DB.fate and (AP_DB.fate.factionChosen
        or (AP_DB.fate.choices and AP_DB.fate.choices[5]))
    local showProf = hasIdentity and (AP_DB.flavor.previewClass == AP_DB.flavor.currentClass)
    local maxProf = GetMaxSkillProf()
    sbTitle:SetText(string.format(AP_L["FLAVOR_SPELLBOOK_TITLE"], previewData.name))
    -- 等级上限说明不要了，副标题行左边让给「应用到提示」复选框
    sbSubMax:Hide()
    sbSubFormula:Hide()

    -- 回收所有行和分类条，后面按需复用
    for _, row in ipairs(sbRows) do row:Hide() end
    for _, bar in ipairs(sbCatBars) do bar:Hide() end

    local terms = BuildTermList(AP_DB.flavor.previewClass, previewData.id)
    if not terms or #terms == 0 then
        sbEmpty:Show()
        sbEmpty:SetText(AP_L["FLAVOR_EMPTY_TERMS_LONG"])
        spellScrollFrame:Hide()
        detailCard:Hide()
        sbSubLearned:SetText(showProf and string.format(AP_L["FLAVOR_LEARNED_COUNT"], 0, 0) or "")
        return
    end
    sbEmpty:Hide()
    spellScrollFrame:Show()
    SB_UpdateHideBtn()

    local spotlightDB = AP_DB.spotlight
    local coreOfficial = spotlightDB and spotlightDB.coreSpell
    local groups, groupMap = {}, {}
    local learned, total = 0, #terms

    -- 分类条、熟练度读条和阶位文字统一用当前预览流派的代表色；
    -- 分类条与文字要压暗一点，否则亮色（比如圣光金）在书页上不够清楚。
    local previewClassData = AP_FlavorData[AP_DB.flavor.previewClass]
    local accentR, accentG, accentB = newUI.GetAccent(previewData, previewClassData)
    local accentColor = { accentR, accentG, accentB }
    local accentDarkR = accentR * 0.78
    local accentDarkG = accentG * 0.78
    local accentDarkB = accentB * 0.78

    for order, term in ipairs(terms) do
        local official = term.official or "?"
        local prof = showProf and GetSkillProf(official) or 0
        if prof > 0 then learned = learned + 1 end

        local displayName = term.alias or official
        if showProf and coreOfficial == official
            and type(spotlightDB.coreAlias) == "string" and spotlightDB.coreAlias ~= "" then
            displayName = spotlightDB.coreAlias
        end

        local rankIndex, nextRankName, remainToNext = SB_RankInfo(prof, maxProf)
        local item = {
            name = displayName,
            official = official,
            note = term.note,
            prof = prof,
            maxProf = maxProf,
            order = order,
            isCore = showProf and coreOfficial == official,
            rankIndex = rankIndex,
            nextRankName = nextRankName,
            remainToNext = remainToNext,
        }
        local category = term.category or "其他"
        local group = groupMap[category]
        if not group then
            group = { category = category, items = {} }
            groupMap[category] = group
            groups[#groups + 1] = group
        end
        group.items[#group.items + 1] = item
    end

    -- 分类内按熟练度降序；并列时用原顺序（order）做第二关键字，保证稳定
    for _, group in ipairs(groups) do
        table.sort(group.items, function(a, b)
            if a.prof ~= b.prof then return a.prof > b.prof end
            return a.order < b.order
        end)
    end

    -- 德鲁伊的「变形」分类默认放到最后，其他分类保持原顺序
    for i, group in ipairs(groups) do group.order = i end
    if AP_DB.flavor.previewClass == "DRUID" then
        table.sort(groups, function(a, b)
            local am = (a.category == "变形")
            local bm = (b.category == "变形")
            if am ~= bm then return not am end
            return a.order < b.order
        end)
    end

    sbSubLearned:SetText(showProf and string.format(AP_L["FLAVOR_LEARNED_COUNT"], learned, total) or "")

    local y = 0
    local rowCount, catCount = 0, 0
    local firstItem

    for _, group in ipairs(groups) do
        local catLearned = 0
        for _, item in ipairs(group.items) do
            if item.prof > 0 then catLearned = catLearned + 1 end
        end
        local collapsed = sbCollapsed[group.category] and true or false

        -- 隐藏未学时，整个分类都没练过就直接跳过
        if not (sbHideUnlearned and catLearned == 0) then
            catCount = catCount + 1
            local catBar = sbCatBars[catCount]
            if not catBar then
                catBar = SB_CreateCatBar()
                sbCatBars[catCount] = catBar
            end
            catBar.category = group.category
            catBar.bg:SetVertexColor(accentDarkR, accentDarkG, accentDarkB, 1)
            catBar.name:SetText(group.category .. (collapsed
                and ("  " .. catLearned .. "/" .. #group.items) or ""))
            catBar.colName:SetShown(not collapsed)
            catBar.colOfficial:SetShown(not collapsed)
            catBar.colBar:SetShown(not collapsed)
            catBar.colTier:SetShown(not collapsed)
            catBar:SetPoint("TOPLEFT", spellChild, "TOPLEFT", 18, -y)
            catBar:Show()
            y = y + SB_CAT_H + 4

            if not collapsed then
                for _, item in ipairs(group.items) do
                    if not (sbHideUnlearned and item.prof <= 0) then
                        rowCount = rowCount + 1
                        local row = sbRows[rowCount]
                        if not row then
                            row = SB_CreateRow()
                            sbRows[rowCount] = row
                        end
                        row.data = item
                        row:SetPoint("TOPLEFT", spellChild, "TOPLEFT", 18, -y)
                        row:Show()

                        -- 核心技能行用淡红底；其余按偶数行底色
                        if item.isCore then
                            row.bg:SetVertexColor(SB_COL.coreRow[1], SB_COL.coreRow[2], SB_COL.coreRow[3], 1)
                            row.bg:Show()
                        elseif rowCount % 2 == 0 then
                            row.bg:SetVertexColor(SB_COL.rowEven[1], SB_COL.rowEven[2], SB_COL.rowEven[3], 1)
                            row.bg:Show()
                        else
                            row.bg:Hide()
                        end
                        row.mark:SetShown(item.prof > 0)

                        row.name:SetText(item.name or "?")
                        row.name:SetTextColor(
                            item.prof > 0 and SB_COL.ink[1] or SB_COL.soft[1],
                            item.prof > 0 and SB_COL.ink[2] or SB_COL.soft[2],
                            item.prof > 0 and SB_COL.ink[3] or SB_COL.soft[3])

                        row.official:SetText(item.official or "?")
                        row.official:SetTextColor(SB_COL.soft[1], SB_COL.soft[2], SB_COL.soft[3])

                        local ratio = (maxProf > 0) and (item.prof / maxProf) or 0
                        local filled = math.floor(ratio * SB_BAR_SEGMENTS + 0.5)
                        if item.prof > 0 and filled < 1 then filled = 1 end
                        if filled > SB_BAR_SEGMENTS then filled = SB_BAR_SEGMENTS end
                        local fillColor = (item.prof > 0) and accentColor or SB_COL.muted
                        for i = 1, SB_BAR_SEGMENTS do
                            local seg = row.bar.segs[i]
                            if i <= filled then
                                seg:SetVertexColor(fillColor[1], fillColor[2], fillColor[3], 1)
                                seg:Show()
                            else
                                seg:Hide()
                            end
                        end

                        row.num:SetText(tostring(item.prof or 0))
                        row.num:SetTextColor(
                            item.prof > 0 and SB_COL.green[1] or SB_COL.muted[1],
                            item.prof > 0 and SB_COL.green[2] or SB_COL.muted[2],
                            item.prof > 0 and SB_COL.green[3] or SB_COL.muted[3])

                        if item.rankIndex then
                            row.tier:SetText(SB_RANKS[item.rankIndex])
                            row.tier:SetTextColor(accentDarkR, accentDarkG, accentDarkB)
                        else
                            row.tier:SetText("—")
                            row.tier:SetTextColor(SB_COL.muted[1], SB_COL.muted[2], SB_COL.muted[3])
                        end

                        if not firstItem then firstItem = item end
                        y = y + SB_ROW_H + SB_ROW_GAP
                    end
                end
            end
            y = y + SB_CAT_GAP
        end
    end

    for i = rowCount + 1, #sbRows do sbRows[i]:Hide() end
    for i = catCount + 1, #sbCatBars do sbCatBars[i]:Hide() end

    spellChild:SetHeight(math.max(1, y + 6))

    -- 隐藏未学后一个分类都不剩时给个提示，避免以为页面坏了
    if catCount == 0 then
        sbEmpty:Show()
        sbEmpty:SetText(AP_L["FLAVOR_EMPTY_LEARNED"])
    end

    -- 详情卡默认显示排序后的第一项
    sbDetailDefault = firstItem
    if firstItem then
        SB_ShowDetail(firstItem)
    else
        detailCard:Hide()
    end

    local key = tostring(AP_DB.flavor.previewClass) .. ":" .. tostring(previewData.id)
    if lastSpellKey ~= key then
        spellScrollFrame:SetVerticalScroll(0)
        lastSpellKey = key
    end
end

function UI.RefreshHistory()
    local lines = {}
    for _, text in ipairs(AP_DB.flavor.history) do table.insert(lines, "• " .. text) end
    if #lines == 0 then
        historyText:SetText("|cff8a7a62" .. AP_L["FLAVOR_EMPTY_HISTORY"] .. "|r")
    else
        historyText:SetText(table.concat(lines, "\n"))
    end
end

local lastShownFactionID = nil

-- 单独刷新左页的流派 Tab。
-- 从 UI.Refresh 里拆出来，减少 UI.Refresh 捕获的 upvalue 数量
-- （Lua 5.1 单个函数最多 60 个 upvalue）。
local function RefreshFactionTabs(previewData, previewClassData)
    -- 先把池子里的按钮全部隐藏，下面按需 Show
    for _, tab in ipairs(tabPool) do tab:Hide() end

    -- 动态渲染 Tab (复用按钮池，宽度按流派数量自适应，保证不超出容器)
    if previewClassData and previewClassData.factions then
        -- 顶部流派 Tab 一律按「联盟 → 部落 → 中立」排序；
        -- 同一阵营内部保持 Data.lua 里的原始顺序（用原索引做次排序键）。
        local function SortWeight(f)
            if f.reqFaction == "Alliance" then return 1 end
            if f.reqFaction == "Horde" then return 2 end
            return 3
        end
        local sorted = {}
        for i, faction in ipairs(previewClassData.factions) do
            sorted[#sorted + 1] = { faction = faction, index = i }
        end
        table.sort(sorted, function(a, b)
            local wa, wb = SortWeight(a.faction), SortWeight(b.faction)
            if wa ~= wb then return wa < wb end
            return a.index < b.index
        end)

        local count = #sorted
        local selectedID = previewData and previewData.id or AP_DB.flavor.previewFaction
        -- 再留 4px 余量：下面缩放按钮宽度时没有把间距一起缩，避免最后两边各溢出一点
        local containerWidth = (factionTabContainer:GetWidth() or (CONTENT_WIDTH - 40)) - 4

        -- 第一遍：一律用流派全名量宽度，不再用 shortName 截短。
        local widths, textWidths = {}, {}
        for i = 1, count do
            local faction = sorted[i].faction
            local tab = AcquireTab(i)
            local fs = tab:GetFontString()
            if fs and tab.apFontPath then
                -- 先恢复标准字号、自动宽度，再量文字真实宽度
                fs:SetFont(tab.apFontPath, TAB_FONT_SIZE, "")
                fs:SetWidth(0)
            end
            tab:SetText(faction.name)
            textWidths[i] = fs and fs:GetStringWidth() or 60
            -- 宽度取整：1px 的边框落在小数坐标上时，客户端会把那条边舍入掉，
            -- 表现就是个别按钮缺左/右边。所有宽度和坐标统一用整数。
            widths[i] = math.floor(textWidths[i] + TAB_PADDING + 0.5)
        end

        -- 第 from~to 个按钮排成一行的总宽度（含按钮间距）
        local function RowWidth(from, to)
            local width = 0
            for i = from, to do width = width + widths[i] end
            return width + TAB_GAP * math.max(0, to - from)
        end

        -- 分行规则：
        --   1. 一行放得下 → 全部放在第一行，第二行留空；
        --   2. 一行放不下 → 在顺序不变的前提下，找一个左右最平衡的切分点分两行；
        --   3. 两行都还放不下 → 整体等比缩小（字号跟着缩），保证全名不被截断。
        -- 容器高度固定为两行，第二行空着也保留，所以所有职业的排版高度一致。
        local split = count
        if count > 1 and RowWidth(1, count) > containerWidth then
            local bestMax = math.huge
            for k = 1, count - 1 do
                local rowMax = math.max(RowWidth(1, k), RowWidth(k + 1, count))
                if rowMax < bestMax then
                    bestMax = rowMax
                    split = k
                end
            end
            if bestMax > containerWidth then
                local scale = containerWidth / bestMax
                for i = 1, count do
                    widths[i] = math.floor(widths[i] * scale + 0.5)
                end
            end
        end

        -- 第二遍：逐行居中定位、上色、绑定点击
        local rowY = 0
        for row = 1, TAB_ROWS do
            local from, to
            if row == 1 then
                from, to = 1, split
            else
                from, to = split + 1, count
            end

            local rowWidth = 0
            for i = from, to do rowWidth = rowWidth + widths[i] end
            rowWidth = rowWidth + TAB_GAP * math.max(0, to - from)
            local x = math.floor((containerWidth - rowWidth) / 2 + 0.5) -- 每行单独在容器内居中

            for i = from, to do
                local faction = sorted[i].faction
                local tab = tabPool[i]
                tab:SetWidth(widths[i])
                local fs = tab:GetFontString()
                if fs then
                    -- 按钮被压窄时自动缩小字号（最小 TAB_MIN_FONT_SIZE），文字本身不截断
                    local space = widths[i] - 6
                    local size = TAB_FONT_SIZE
                    if textWidths[i] > space then
                        size = math.max(TAB_MIN_FONT_SIZE, math.floor(TAB_FONT_SIZE * space / textWidths[i]))
                    end
                    if tab.apFontPath then fs:SetFont(tab.apFontPath, size, "") end
                    fs:SetWidth(widths[i] - 2)
                end

                tab:ClearAllPoints()
                tab:SetPoint("TOPLEFT", factionTabContainer, "TOPLEFT", x, rowY)
                x = x + widths[i] + TAB_GAP

                -- 选中 = 流派/职业色底 + 米色字；未选 = 半透明羊皮纸底 + 墨水字
                tab:SetText(faction.name)
                local ar, ag, ab = newUI.GetAccent(previewData, previewClassData)
                StyleTab(tab, selectedID == faction.id, ar, ag, ab)

                tab:SetScript("OnClick", function()
                    AP_DB.flavor.previewFaction = faction.id
                    UI.Refresh()
                end)

                tab:Show()
            end

            rowY = rowY - (TAB_HEIGHT + TAB_ROW_GAP)
        end
    end
end

function UI.Refresh()
    -- 所有职业统一使用新布局；下面的旧布局分支保留作回退，当前不会进入
    local useNewLayout = true

    -- 典籍 / 流派介绍按钮的文字，等拿到 previewData 后再统一设置。

    -- 自己的职业没有数据时，右页底部显示“撰写中”提示
    if classNotice then
        if FlavorData[realClassToken] then
            classNotice:Hide()
        else
            classNotice:Show()
        end
    end

    UI.RefreshRibbons() -- 选中的职业书签向外拉出一截
    local previewData, previewClassData = FlavorManager.GetPreviewFactionData()

    -- 主流派默认打开技能熟练度（称谓典籍）；其他流派、兼修流派默认流派介绍。
    -- 没有第五年流派身份时（含清空抉择后），一律按流派介绍处理。
    local fateDB = AP_DB.fate or {}
    local hasIdentity = fateDB.factionChosen
        or (fateDB.choices and fateDB.choices[5])
    local previewKey = tostring(AP_DB.flavor.previewClass) .. ":" .. tostring(previewData and previewData.id)
    if previewKey ~= lastSpellBookPreview then
        lastSpellBookPreview = previewKey
        showingSpellBook = (hasIdentity and previewData ~= nil
            and AP_DB.flavor.previewClass == AP_DB.flavor.currentClass
            and previewData.id == AP_DB.flavor.currentFaction)
    end
    local spellBookText = showingSpellBook and AP_L["FLAVOR_INTRO"] or AP_L["FLAVOR_SPELLBOOK"]
    spellBookBtn:SetText(spellBookText)
    newUI.spellBookBtn:SetText(spellBookText)

    RefreshFactionTabs(previewData, previewClassData)

    local keepRep = FlavorManager.HasExaltedFaction()
    EnsureLearnTables()

    local canConvert = false
    if hasIdentity and AP_DB.flavor.previewClass == AP_DB.flavor.currentClass and previewData
        and previewData.id ~= AP_DB.flavor.currentFaction then
        canConvert = true
    end
    -- 当前正在培养的兼修流派：按钮消失
    if canConvert and keepRep and AP_DB.flavor.learnFaction == previewData.id then
        canConvert = false
    end

    if canConvert then
        if useNewLayout then
            -- 新布局：按钮搬到右页标题行，文字精简成「转投流派 / 兼修流派」
            newUI.convertBtn:SetText(keepRep and AP_L["FLAVOR_BTN_LEARN_SHORT"]
                or AP_L["FLAVOR_BTN_CONVERT_SHORT"])
            newUI.convertBtn:Show()
            convertBtn:Hide()
        else
            if keepRep then
                if AP_DB.flavor.learnedFactions[previewData.id] then
                    convertBtn:SetText(AP_L["FLAVOR_BTN_LEARN_CONTINUE"])
                else
                    convertBtn:SetText(AP_L["FLAVOR_BTN_LEARN"])
                end
            else
                convertBtn:SetText(AP_L["FLAVOR_BTN_CONVERT_OLD"])
            end
            convertBtn:Show()
        end
    else
        convertBtn:Hide()
        newUI.convertBtn:Hide()
    end

    if not previewData then return end
    if UpdateAuraPreviewButtons then UpdateAuraPreviewButtons() end

    -- 只有“当前职业 + 当前激活流派”才显示 tooltip 开关。
    -- 预览别的职业/流派时开关不生效（它永远作用于 AP_DB.flavor.currentFaction），
    -- 显示出来只会误导，所以直接隐藏。
    local canToggleAlias = hasIdentity
        and (AP_DB.flavor.previewClass == AP_DB.flavor.currentClass
            and previewData.id == AP_DB.flavor.currentFaction)
    -- 没有流派身份时，一律不许勾选「应用到技能名」。
    if not hasIdentity then
        AP_DB.flavor.tooltipAlias = false
        tooltipToggle:SetChecked(false)
        tooltipToggle:Disable()
        if AP_TooltipAlias then AP_TooltipAlias.SetEnabled(false) end
    else
        tooltipToggle:Enable()
    end

    -- 右页两种模式二选一：流派介绍（默认） / 称谓典籍
    if useNewLayout then
        -- 新布局：旧左页控件全部收起，换成新时间线
        levelDisplay:Hide()
        repBar:Hide()
        nextTierDisplay:Hide()
        historyTitle:Hide()
        historyText:Hide()
        spellBookBtn:Hide()
        auraPreviewBtn:Hide()
        newUI.left:Show()

        -- 阵营徽记：主流派和兼修流派不显示，预览其他流派时按阵营显示。
        local emblemFaction = previewData.reqFaction
        if emblemFaction == "Neutral" and newUI.togetherIDs[previewData.id] then
            emblemFaction = "Together"
        end
        local isOwnFaction = hasIdentity
            and (AP_DB.flavor.previewClass == AP_DB.flavor.currentClass
                and previewData.id == AP_DB.flavor.currentFaction)
        local isLearnedFaction = (AP_DB.flavor.previewClass == AP_DB.flavor.currentClass
            and (AP_DB.flavor.learnFaction == previewData.id
                or (AP_DB.flavor.learnedFactions and AP_DB.flavor.learnedFactions[previewData.id])))
        if showingSpellBook or isOwnFaction or isLearnedFaction then
            newUI.factionEmblem:Hide()
        else
            newUI.factionEmblem:SetTexture(newUI.emblemTexture[emblemFaction]
                or newUI.emblemTexture.Neutral)
            newUI.factionEmblem:Show()
        end

        -- 流派 Tab 抬到和右页标题同一水平；左右留出书页装订边
        factionTabContainer:ClearAllPoints()
        factionTabContainer:SetPoint("TOP", leftContent, "TOP", 0, -48)

        -- 右页顶部：图标 + 标题 + 状态后缀
        iconFrame:Show()
        iconFrame:ClearAllPoints()
        iconFrame:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 30, -16)
        iconFrame:SetSize(44, 44)
        newUI.rightTitle:Show()
        newUI.rightState:Show()
        newUI.rightDivider:Show()
        -- 只有「自己职业 + 自己当前主流派」才允许控制人物卡的隐藏头衔框；
        -- 预览本职业其他流派或其他职业时隐藏，避免误以为能修改别人的显示。
        if isOwnFaction then
            newUI.hideRankCheck:Show()
            newUI.hideRankCheck:SetChecked(AP_DB.emote and AP_DB.emote.hideRankFrame and true or false)
        else
            newUI.hideRankCheck:Hide()
        end
        newUI.spellBookBtn:Show()
        newUI.auraPreviewBtn:Show()

        if showingSpellBook then
            -- 典籍模式：顶部保留；原“XX·称谓典籍”标题和双分割线都不要
            scrollFrame:Hide()
            newUI.convertBtn:Hide() -- 标题行右侧让给「应用到技能名」
            spellBookHeader:Show()
            sbTitle:Hide()
            sbLine1:Hide()
            sbLine2:Hide()
            sbSubMax:Hide()
            sbSubFormula:Hide()
            spellBookHeader:ClearAllPoints()
            spellBookHeader:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 30, -74)
            -- 「隐藏未学」和「已修习」紧贴分割线下面：左、右各一个，绿色、字号稍大
            sbHideBtn:ClearAllPoints()
            sbHideBtn:SetPoint("TOPLEFT", spellBookHeader, "TOPLEFT", 0, -2)
            sbHideBtn:SetSize(100, 16)
            sbHideText:SetFont(sbHideText:GetFont(), 8, "")
            sbSubLearned:ClearAllPoints()
            sbSubLearned:SetPoint("TOPRIGHT", spellBookHeader, "TOPRIGHT", 0, -2)
            sbSubLearned:SetFont(sbSubLearned:GetFont(), 8, "")
            spellScrollFrame:ClearAllPoints()
            spellScrollFrame:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 20, -112)
            spellScrollFrame:SetSize(360, 300)
            detailCard:ClearAllPoints()
            detailCard:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 38, -426)
            detailCard:Show()
            sbEmpty:Hide()

            -- 「应用到技能名」挪到标题行右侧、分割线上方
            tooltipToggle:ClearAllPoints()
            tooltipToggle:SetPoint("TOPRIGHT", RightPage, "TOPRIGHT", -24, -28)
            toggleText:ClearAllPoints()
            toggleText:SetPoint("RIGHT", tooltipToggle, "LEFT", -4, 0)
            toggleText:SetJustifyH("RIGHT")
            if canToggleAlias then
                tooltipToggle:Show()
            else
                tooltipToggle:Hide()
            end

            UI.RefreshSpellBook(previewData)

            -- 德鲁伊新布局不再显示「核心培养」跳转按钮
            coreJumpBtn:Hide()
        else
            -- 介绍模式：正文从分割线下方开始
            scrollFrame:Show()
            scrollFrame:ClearAllPoints()
            -- 分割线下面留出 3 行：第一行声望、第二行修炼、第三行空，再接正文
            scrollFrame:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 30, -128)
            scrollFrame:SetSize(340, 348)
            scrollChild:SetWidth(300)
            descText:SetWidth(300)
            spellBookHeader:Hide()
            spellScrollFrame:Hide()
            detailCard:Hide()
            sbEmpty:Hide()
            tooltipToggle:Hide()
            coreJumpBtn:Hide()
        end
    else
        -- 非德鲁伊：隐藏新控件，恢复旧布局的尺寸和位置
        factionTabContainer:ClearAllPoints()
        factionTabContainer:SetPoint("TOP", leftContent, "TOP", 0, -48)
        newUI.rightDivider:Hide()
        newUI.boostRep:Hide()
        newUI.boostCore:Hide()
        newUI.boostHit:Hide()
        newUI.left:Hide()
        newUI.rightTitle:Hide()
        newUI.rightState:Hide()
        newUI.convertBtn:Hide()
        newUI.hideRankCheck:Hide()
        newUI.spellBookBtn:Hide()
        newUI.auraPreviewBtn:Hide()
        newUI.tierBar:Hide()

        levelDisplay:Show()
        repBar:Show()
        nextTierDisplay:Show()
        historyTitle:Show()
        historyText:Show()
        spellBookBtn:Show()
        auraPreviewBtn:Show()

        iconFrame:ClearAllPoints()
        iconFrame:SetPoint("TOP", RightPage, "TOP", 0, -20)
        iconFrame:SetSize(80, 80)
        scrollFrame:ClearAllPoints()
        scrollFrame:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 55, -120)
        scrollFrame:SetSize(310, 400)
        scrollChild:SetWidth(280)
        descText:SetWidth(280)
        spellBookHeader:ClearAllPoints()
        spellBookHeader:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 38, -10)
        sbTitle:Show()
        sbLine1:Show()
        sbLine2:Show()
        sbSubMax:Show()
        sbSubFormula:Show()
        sbHideBtn:ClearAllPoints()
        sbHideBtn:SetPoint("TOPLEFT", spellBookHeader, "TOPLEFT", 0, -58)
        sbHideBtn:SetSize(110, 14)
        sbHideText:SetFont(sbHideText:GetFont(), 8, "")
        sbSubLearned:ClearAllPoints()
        sbSubLearned:SetPoint("TOPRIGHT", spellBookHeader, "TOPRIGHT", 0, -38)
        sbSubLearned:SetFont(sbSubLearned:GetFont(), 8, "")
        spellScrollFrame:ClearAllPoints()
        spellScrollFrame:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 20, -88)
        spellScrollFrame:SetSize(360, 280)
        detailCard:ClearAllPoints()
        detailCard:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 38, -376)
        tooltipToggle:ClearAllPoints()
        tooltipToggle:SetPoint("TOPLEFT", RightPage, "TOPLEFT", 38, -46)
        toggleText:ClearAllPoints()
        toggleText:SetPoint("LEFT", tooltipToggle, "RIGHT", 4, 0)
        toggleText:SetJustifyH("LEFT")

        if showingSpellBook then
            iconFrame:Hide()
            scrollFrame:Hide()
            spellBookHeader:Show()
            spellScrollFrame:Show()
            detailCard:Show()
            sbEmpty:Hide()

            if canToggleAlias then
                tooltipToggle:Show()
            else
                tooltipToggle:Hide()
            end

            UI.RefreshSpellBook(previewData)

            -- 只有预览自己职业、且已经选了核心技能时，才显示跳转入口
            local spotlightDB = AP_DB.spotlight
            if spotlightDB and spotlightDB.coreSpell and spotlightDB.coreSpell ~= ""
                and AP_DB.flavor.previewClass == AP_DB.flavor.currentClass then
                coreJumpBtn:SetText(string.format(AP_L["FLAVOR_GO_CORE_WITH"], spotlightDB.coreSpell))
                coreJumpBtn:Show()
            else
                coreJumpBtn:Hide()
            end
        else
            iconFrame:Show()
            scrollFrame:Show()
            spellBookHeader:Hide()
            spellScrollFrame:Hide()
            detailCard:Hide()
            sbEmpty:Hide()
            tooltipToggle:Hide()
            coreJumpBtn:Hide()
        end
    end

    badgeIcon:SetTexture(previewData.icon or FALLBACK_ICON)
    local introTitle, introBody = GetFactionIntro(AP_DB.flavor.previewClass, previewData)
    descTitle:SetText(introTitle or "")
    descText:SetText(introBody or "")
    scrollChild:SetHeight((descTitle:GetStringHeight() or 0) + descText:GetStringHeight() + 40)

    -- 切换到不同流派时，说明文字滚回顶部（声望变化触发的刷新不重置）
    if lastShownFactionID ~= previewData.id then
        scrollFrame:SetVerticalScroll(0)
        lastShownFactionID = previewData.id
    end

    -- 主流派 = 当前身份；兼修目标 = 正在加声望的第二流派。
    -- 预览别的流派/职业时，声望条显示的是那个流派自己的存档数据，并用灰色区分。
    -- 只有真正做过第五年流派抉择（或老存档里有 choices[5]）才算“当前身份”；
    -- 清空全部抉择后回到“预览”状态。
    local hasIdentity = AP_DB.fate and (AP_DB.fate.factionChosen
        or (AP_DB.fate.choices and AP_DB.fate.choices[5]))
    local isOwn = (hasIdentity and AP_DB.flavor.previewClass == AP_DB.flavor.currentClass
        and previewData.id == AP_DB.flavor.currentFaction)
    local isLearning = (hasIdentity and AP_DB.flavor.previewClass == AP_DB.flavor.currentClass
        and AP_DB.flavor.learnFaction == previewData.id)
    local isLearned = (hasIdentity and AP_DB.flavor.previewClass == AP_DB.flavor.currentClass
        and not isOwn and not isLearning
        and AP_DB.flavor.learnedFactions and AP_DB.flavor.learnedFactions[previewData.id])
    local isActiveRep = isOwn or isLearning

    if isActiveRep then
        repBar:SetStatusBarColor(THEME.accent[1], THEME.accent[2], THEME.accent[3])
    else
        repBar:SetStatusBarColor(0.50, 0.44, 0.36)
    end

    -- 「叛逃中」：只对“曾经转投离开过的本职业流派”生效。
    -- 转投记录由 Fate 写在 AP_DB.fate.conversions 里（from = 旧流派）。
    local isBetrayed = false
    if AP_DB.flavor.previewClass == AP_DB.flavor.currentClass
        and not isOwn and not isLearning and not isLearned then
        local conversions = AP_DB.fate and AP_DB.fate.conversions
        if conversions then
            for _, conv in ipairs(conversions) do
                if conv.from == previewData.id then
                    isBetrayed = true
                    break
                end
            end
        end
    end

    local tier, nextTier, rep = FlavorManager.GetTierInfo(previewData)

    -- 没有主流派身份时，德鲁伊左页显示流派插画，阶位区右移缩窄。
    -- 不管有没有选流派，有插画的职业都保持「插画 + 右侧阶位」布局。
    local branchTexture = (previewData and newUI.BRANCH_TEXTURES[previewData.id]) or nil
    if branchTexture then
        newUI.branchArt:SetTexture(branchTexture)
        newUI.branchArt:Show()
        newUI.left:ClearAllPoints()
        newUI.left:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 210, -82)
        newUI.left:SetWidth(190)
    else
        newUI.branchArt:Hide()
        newUI.left:ClearAllPoints()
        newUI.left:SetPoint("TOPLEFT", LeftPage, "TOPLEFT", 30, -82)
        newUI.left:SetWidth(340)
    end

    if useNewLayout then
        -- 新布局：左页阶位时间线 + 右页标题状态
        newUI.RefreshLayout(previewData, previewClassData, isOwn, isLearning, isLearned, isBetrayed,
            tier, nextTier, rep)
    elseif tier then
        if isOwn then
            levelDisplay:SetText("|cff5c3f23" .. AP_L["FLAVOR_IDENTITY_CURRENT"] .. "|r" .. tier.name)
        elseif isLearning then
            levelDisplay:SetText("|cff5c3f23" .. AP_L["FLAVOR_IDENTITY_LEARNING"] .. "|r" ..
                previewData.name .. " · " .. tier.name)
        elseif isLearned then
            levelDisplay:SetText("|cff7a6a55" .. AP_L["FLAVOR_IDENTITY_LEARNED"] .. "|r" ..
                previewData.name .. " · " .. tier.name .. "|cff7a6a55" ..
                AP_L["FLAVOR_IDENTITY_NOT_ACTIVE"] .. "|r")
        else
            levelDisplay:SetText("|cff7a6a55" .. AP_L["FLAVOR_IDENTITY_PREVIEW"] ..
                previewData.name .. " · " .. tier.name .. "|r")
        end
        if nextTier then
            local prevExp = tier.exp or 0
            local nextExp = nextTier.exp
            repBar:SetMinMaxValues(prevExp, nextExp)
            repBar:SetValue(rep)
            repText:SetText(string.format("%d / %d", rep, nextExp))
            if isActiveRep then
                nextTierDisplay:SetText(string.format(AP_L["FLAVOR_NEXT_TIER"],
                    nextTier.name, nextExp - rep))
            else
                nextTierDisplay:SetText("|cff7a6a55" .. string.format(AP_L["FLAVOR_NEXT_TIER_PREVIEW"],
                    nextTier.name, nextExp - rep) .. "|r")
            end
        else
            repBar:SetMinMaxValues(0, 1)
            repBar:SetValue(1)
            repText:SetText(AP_L["FLAVOR_EXALTED"])
            nextTierDisplay:SetText(isActiveRep and AP_L["FLAVOR_MAX_TIER"]
                or ("|cff7a6a55" .. AP_L["FLAVOR_MAX_TIER_PREVIEW"] .. "|r"))
        end
    end
end

-- ==========================================
-- 4. 事件层 (安全版修复)
-- ==========================================
local repFrame = CreateFrame("Frame")
repFrame:RegisterEvent("QUEST_TURNED_IN")
repFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")

repFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "QUEST_TURNED_IN" then
        FlavorManager.AddReputation(100)
        -- 兼容处理：新一点的内核用 C_QuestLog，老内核（1.12 / 3.3.5 私服常见）没有这个接口。
        -- 拿不到名字时退回“未知任务”，绝不让一个报错打断加声望。
        local title = AP_L["FLAVOR_UNKNOWN_QUEST"]
        if C_QuestLog and C_QuestLog.GetTitleForQuestID then
            local ok, t = pcall(C_QuestLog.GetTitleForQuestID, arg1)
            if ok and t then title = t end
        elseif GetQuestLogTitle then
            local ok, t = pcall(GetQuestLogTitle, arg1)
            if ok and t then title = t end
        end
        FlavorManager.AddHistory(string.format(AP_L["FLAVOR_HISTORY_QUEST"], title))
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        local zoneName = GetZoneText()
        if zoneName and zoneName ~= "" and zoneName ~= GetRealZoneText() then
            FlavorManager.AddHistory(string.format(AP_L["FLAVOR_HISTORY_ZONE"], zoneName))
        end
    end
end)

UI.RefreshHistory()
UI.Refresh()

-- 对外接口：从书签进入职业流派页时调用。
-- Core 会先把预览重置为主流派；这里清掉缓存，让右页按主流派默认显示技能熟练度。
function UI.EnterPage()
    lastSpellBookPreview = nil
    UI.Refresh()
end

-- ==========================================
-- 对外接口：从其他模块直接打开「技能典籍（熟练度）」页
-- ==========================================
function UI.OpenSkillBook()
    -- 强制回到自己的当前职业/流派
    AP_DB.flavor.previewClass = AP_DB.flavor.currentClass
    AP_DB.flavor.previewFaction = AP_DB.flavor.currentFaction
    showingSpellBook = true

    if AP_MainFrame then AP_MainFrame:Show() end
    if AP_Tabs and AP_Tabs[2] and AP_Tabs[2].Click then
        AP_Tabs[2]:Click() -- 切到「职业流派」Tab
    end

    UI.Refresh()
end
