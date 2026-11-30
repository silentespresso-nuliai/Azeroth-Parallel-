-- ==========================================
-- Fate.lua: 命运抉择（第四个书签「敬请期待」系列）
-- ==========================================
-- 玩法说明（小白版）：
--   1. 角色升到指定等级时，屏幕中央会压暗并弹出一张「抉择卡片」；
--   2. 卡片里的选项全部来自德鲁伊.xlsx，目前只实装 1 级（大战之后第一年）；
--   3. 1 级抉择按「种族」决定看哪一组：暗夜精灵/牛头人/巨魔/天裔各三选一；
--   4. 选完之后永久记录，不可以改；弹窗不会写进书页；
--   5. 书页第四个书签（现在叫「敬请期待」）：
--        左页 → 给「灵魂武器」留位置；
--        右页 → 记录玩家做过的每一次抉择。
--   6. 以后加 2 级、5 级、8 级……时，只要往 LEVEL_DATA 里补数据即可。
--
-- 注意：弹窗是深色覆盖层，书页是浅色羊皮纸，两套配色不要混用。

AP_DB = AP_DB or {}
AP_DB.fate = AP_DB.fate or {}
AP_DB.fate.choices = AP_DB.fate.choices or {}

-- 有些客户端会在登录后重新加载 SavedVariables，把文件加载时临时建的表覆盖掉。
-- 所以每次用到 fate 之前都再检查一次，避免出现 "attempt to index field 'fate'"。
local function EnsureFateDB()
    AP_DB = AP_DB or {}
    AP_DB.fate = AP_DB.fate or {}
    AP_DB.fate.choices = AP_DB.fate.choices or {}
end

-- 第四个书签对应的面板号是 3（视觉顺序里排最后）。
-- Core.lua 已经按 1~4 建好四个面板，这里直接拿第 3 个来用。
local panel = AP_Panels and AP_Panels[3]
if not panel then return end

local MEDIA = (AP_Theme and AP_Theme.media) or "Interface\\AddOns\\AzerothParallel\\Media\\"

-- ==========================================
-- 1. 数据：种族 → 流派 → 三条渊源
-- ==========================================
-- 1 级时流派还没解锁（5 级才选流派），所以这里按玩家种族决定看到哪一组。
-- 如果以后某个种族不在表里，就按阵营给一个兜底，避免弹窗打不开。
local RACE_TO_FACTION = {
    NightElf = "Cenarius",    -- 暗夜精灵 → 塞纳里奥
    Tauren   = "Runetotem",   -- 牛头人   → 符文图腾
    Troll    = "Loa",         -- 巨魔     → 洛阿德鲁伊
    Tianyi   = "Nightclaw",   -- 天裔（自定义种族的 token 可能不叫 Tianyi）
}

-- 自定义种族的 raceFile 不确定时，用本地化种族名再兜一次。
-- 中文客户端里天裔会显示为「天裔」，这样就不会被误判成部落默认的牛头人。
local RACE_NAME_TO_FACTION = {
    ["暗夜精灵"] = "Cenarius",
    ["牛头人"]   = "Runetotem",
    ["巨魔"]     = "Loa",
    ["天裔"]     = "Nightclaw",
}

local FACTION_NAMES = {
    Cenarius   = "塞纳里奥",
    Runetotem  = "符文图腾",
    Loa        = "洛阿德鲁伊",
    Nightclaw  = "夜爪德鲁伊",
}

-- 文本只写当前等级的背景故事，不提前透露后面会得到的武器或解锁内容。
-- 武器系统以后再做，这里先把文本和选择完整记录下来。
local LEVEL_DATA = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            Cenarius = {
                {
                    title = "海加尔哨兵",
                    icon = "Interface\\Icons\\Spell_Nature_StarFall",
                    text = "你曾是海加尔山防线的一名哨兵，你的家族世代守护着世界之树的根须。",
                },
                {
                    title = "灰谷遗孤",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你是一名在灰谷战火中失去双亲的难民，荒野接纳了孤苦无依的你。",
                },
                {
                    title = "翡翠学者",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你痴迷于翡翠梦境的古籍，是一名隐居的学者，试图读懂树木的语言。",
                },
            },
            Runetotem = {
                {
                    title = "莫高雷之子",
                    icon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02",
                    text = "你在莫高雷辽阔的草原上与科多兽一同长大，感知着大地的震颤。",
                },
                {
                    title = "雷霆崖学徒",
                    icon = "Interface\\Icons\\Spell_Nature_AncestralGuardian",
                    text = "你曾是雷霆崖先祖之魂的学徒，聆听长辈讲述那段波澜壮阔的迁徙史。",
                },
                {
                    title = "石爪寻路者",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你是在石爪山脉流浪的寻路者，那里的风沙让你学会了坚韧。",
                },
            },
            Loa = {
                {
                    title = "暗矛斥候",
                    icon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath",
                    text = "你是暗矛部族的丛林斥候，用你的敏锐和耐心在荆棘谷追踪猎物。",
                },
                {
                    title = "贡克巫医",
                    icon = "Interface\\Icons\\Ability_Druid_TigersRoar",
                    text = "你曾是被贡克选中的巫医学徒，但在一次献祭中，你看到了野兽的真形。",
                },
                {
                    title = "流浪猎手",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你是个失去部族的流浪猎手，洛阿的指引让你在绝境中活了下来。",
                },
            },
            Nightclaw = {
                {
                    title = "泽风隐士",
                    icon = "Interface\\Icons\\Ability_Druid_Rake",
                    text = "你是泽风岛上一名被流放的隐士，无法认同族人分裂为两派的现状。",
                },
                {
                    title = "奥术逃徒",
                    icon = "Interface\\Icons\\Spell_Shadow_Shadowform",
                    text = "你拒绝拥抱奥术，逃离了高阶会的课堂，在荒野中寻找真正的回响。",
                },
                {
                    title = "申多雷看护者",
                    icon = "Interface\\Icons\\INV_Misc_Gem_Stone_01",
                    text = "你是申多雷血脉的看护者，试图唤醒那种几乎断绝的古老本能。",
                },
            },
        },
    },
}

-- 中文数字，用于「第一年 / 第二年」这种标题。
local CN_NUM = { "零", "一", "二", "三", "四", "五", "六", "七", "八", "九" }
local function LevelToYearText(level)
    if level < 10 then
        return "第" .. (CN_NUM[level + 1] or tostring(level)) .. "年"
    end
    return "第 " .. tostring(level) .. " 年"
end

-- 拿到玩家种族对应的流派；找不到时按阵营兜底。
-- 返回：流派 id、本地化种族名、raceFile，后两个用于调试面板显示。
local function GetPlayerRaceInfo()
    EnsureFateDB()
    local raceName, raceFile = UnitRace("player")

    -- 调试面板里可以手动指定；这比猜自定义种族的 token 可靠。
    if AP_DB.fate.raceOverride and FACTION_NAMES[AP_DB.fate.raceOverride] then
        return AP_DB.fate.raceOverride, raceName, raceFile
    end

    -- 自定义种族的 raceFile 可能是 Tauren / CustomRace 之类的奇怪值，
    -- 所以本地化名和 token 都做“包含匹配”，不要求完全相等。
    local lowerName = raceName and tostring(raceName):lower() or ""
    local lowerFile = raceFile and tostring(raceFile):lower() or ""

    local function Match(needles)
        for _, needle in ipairs(needles) do
            local n = needle:lower()
            if lowerName == n or lowerFile == n
                or lowerName:find(n, 1, true) or lowerFile:find(n, 1, true) then
                return true
            end
        end
        return false
    end

    if Match({ "nightelf", "night elf", "暗夜精灵" }) then
        return "Cenarius", raceName, raceFile
    end
    if Match({ "tauren", "牛头人" }) then
        return "Runetotem", raceName, raceFile
    end
    if Match({ "troll", "巨魔" }) then
        return "Loa", raceName, raceFile
    end
    if Match({ "tianyi", "天裔", "skyborn" }) then
        return "Nightclaw", raceName, raceFile
    end

    local factionGroup = UnitFactionGroup("player")
    if factionGroup == "Alliance" then return "Cenarius", raceName, raceFile end
    return "Runetotem", raceName, raceFile
end

local function GetPlayerFaction()
    local faction = GetPlayerRaceInfo()
    return faction
end

-- 只有德鲁伊先实装；其他职业以后补数据后，把这里扩成按职业判断即可。
local function IsDruid()
    local _, classFile = UnitClass("player")
    return classFile == "DRUID"
end

-- ==========================================
-- 2. 书页：左页灵魂武器占位，右页抉择历史
-- ==========================================
local leftPage = panel.LeftPage
local rightPage = panel.RightPage

local function NewPageTitle(page, text)
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("TOP", page, "TOP", 0, -22)
    fs:SetText(text)
    fs:SetFont(fs:GetFont(), 22, "OUTLINE")
    AP_Theme.Paint(fs, "accent")
    return fs
end

local function NewPageBody(page, text, y)
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOP", page, "TOP", 0, y)
    fs:SetWidth(350)
    fs:SetJustifyH("LEFT")
    fs:SetSpacing(4)
    fs:SetText(text)
    fs:SetFont(fs:GetFont(), 13, "")
    AP_Theme.Paint(fs, "inkSoft")
    return fs
end

NewPageTitle(leftPage, "灵魂武器")
NewPageBody(leftPage,
    "（预留）\n\n这里会放你的灵魂武器。\n\n你在大战之后第一年选择的那段过去，将成为它的第一缕轮廓。\n\n——敬请期待。",
    -70)

NewPageTitle(rightPage, "抉择记录")

-- 待选提示：打开书就能看到，不强行弹窗打断玩家。
local pendingText = rightPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
pendingText:SetPoint("TOP", rightPage, "TOP", 0, -56)
pendingText:SetWidth(350)
pendingText:SetJustifyH("CENTER")
pendingText:SetFont(pendingText:GetFont(), 14, "")
AP_Theme.Paint(pendingText, "accent")
pendingText:SetText("你有一个抉择点，可以开启。")
pendingText:Hide()

local openPendingBtn = CreateFrame("Button", nil, rightPage, "UIPanelButtonTemplate")
openPendingBtn:SetSize(180, 30)
openPendingBtn:SetPoint("TOP", rightPage, "TOP", 0, -84)
openPendingBtn:SetText("开启抉择")
openPendingBtn:Hide()

local historyText = rightPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
historyText:SetPoint("TOP", rightPage, "TOP", 0, -64)
historyText:SetWidth(350)
historyText:SetJustifyH("LEFT")
historyText:SetSpacing(5)
historyText:SetFont(historyText:GetFont(), 13, "")

-- 找当前等级里最早的一个“已解锁但还没选”的抉择。
-- 目前 LEVEL_DATA 只有 1 级；以后补 5、8、9 级，这里会自动跟着变。
local function GetPendingLevel()
    EnsureFateDB()
    local playerLevel = UnitLevel("player") or 1
    local best = nil
    for level in pairs(LEVEL_DATA) do
        if level <= playerLevel and not AP_DB.fate.choices[level] then
            if not best or level < best then best = level end
        end
    end
    return best
end

local function RefreshPendingEntry()
    local level = GetPendingLevel()
    if level then
        pendingText:SetText("你有一个抉择点，可以开启。")
        pendingText:Show()
        openPendingBtn:SetText("开启" .. LevelToYearText(level) .. "抉择")
        openPendingBtn:Show()
        historyText:ClearAllPoints()
        historyText:SetPoint("TOP", rightPage, "TOP", 0, -132)
    else
        pendingText:Hide()
        openPendingBtn:Hide()
        historyText:ClearAllPoints()
        historyText:SetPoint("TOP", rightPage, "TOP", 0, -64)
    end
end

openPendingBtn:SetScript("OnClick", function()
    local level = GetPendingLevel()
    if level and AP_Fate and AP_Fate.OpenChoice then
        AP_Fate.OpenChoice(level)
    end
end)

local function RefreshHistory()
    EnsureFateDB()
    local choices = AP_DB.fate.choices
    local lines = {}
    for level = 1, 60 do
        local c = choices[level]
        if c then
            local factionName = c.factionName or FACTION_NAMES[c.faction] or "未知流派"
            table.insert(lines, "【" .. LevelToYearText(level) .. " · " .. factionName .. "】")
            if c.title then table.insert(lines, "「" .. c.title .. "」") end
            table.insert(lines, c.text or "")
            table.insert(lines, "")
        end
    end
    if #lines == 0 then
        historyText:SetText("命运尚未留下痕迹。\n\n当你在旅途中做出第一次抉择，它会被记在这里。")
        AP_Theme.Paint(historyText, "inkSoft")
    else
        historyText:SetText(table.concat(lines, "\n"))
        AP_Theme.Paint(historyText, "ink")
    end
end

RefreshPendingEntry()
RefreshHistory()

-- ==========================================
-- 3. 弹窗：暗幕 + 居中卡片
-- ==========================================
local overlay = CreateFrame("Frame", "AP_FateOverlay", UIParent)
overlay:SetAllPoints(UIParent)
overlay:SetFrameStrata("DIALOG")
overlay:SetFrameLevel(200)
-- 不拦截鼠标：三个框之间可以正常点击游戏界面，关闭窗口也不影响操作
overlay:EnableMouse(false)
overlay:Hide()

-- 进抉择时把背后的书收起来，避免书页文字透出来；关闭后如果书原本开着，再还回去。
local bookWasShownBeforeChoice = false

local function CloseFateOverlay()
    overlay:Hide()
    if bookWasShownBeforeChoice and AP_MainFrame then
        AP_MainFrame:Show()
    end
    bookWasShownBeforeChoice = false
end

-- 不压暗整屏，也不放外层大卡片：三个选项框独立悬浮，
-- 框与框之间直接露出游戏画面。
local card = CreateFrame("Frame", nil, overlay)
card:SetSize(680, 620)
card:SetPoint("CENTER")

-- 右上角 ×：玩家可以关掉稍后再选，书页右页仍会保留入口
local closeFateBtn = CreateFrame("Button", nil, card, "UIPanelCloseButton")
closeFateBtn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -4, -4)
closeFateBtn:SetScript("OnClick", function() CloseFateOverlay() end)

local cardTitle = card:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
cardTitle:SetPoint("TOP", card, "TOP", 0, -28)
cardTitle:SetFont(cardTitle:GetFont(), 26, "OUTLINE")
cardTitle:SetTextColor(0.92, 0.78, 0.42)
cardTitle:SetText("大战之后 · 第一年")

local cardPrompt = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
cardPrompt:SetPoint("TOP", card, "TOP", 0, -60)
cardPrompt:SetFont(cardPrompt:GetFont(), 14, "OUTLINE")
cardPrompt:SetTextColor(0.86, 0.80, 0.66)
cardPrompt:SetText("你的过去，决定你从何处出发。")

-- 三个选项按钮：先建出来，显示时再填文字。
local optionButtons = {}
local selectedIndex = nil
local currentLevel = nil    -- 当前弹窗正在处理的等级（调试面板可跳级打开）
local currentFaction = nil  -- 当前弹窗使用的流派（调试面板可强制预览其他种族）

local function UpdateOptionVisuals()
    for i, btn in ipairs(optionButtons) do
        if i == selectedIndex then
            btn:SetBackdropColor(0.19, 0.15, 0.09, 1)
            btn:SetBackdropBorderColor(0.95, 0.78, 0.40, 1)
            if btn.title then btn.title:SetTextColor(1, 0.88, 0.55) end
            btn.text:SetTextColor(0.96, 0.90, 0.76)
        else
            btn:SetBackdropColor(0.09, 0.08, 0.07, 0.98)
            btn:SetBackdropBorderColor(0.42, 0.36, 0.25, 1)
            if btn.title then btn.title:SetTextColor(0.86, 0.72, 0.40) end
            btn.text:SetTextColor(0.80, 0.76, 0.66)
        end
    end
end

local confirmBtn

local function CommitChoice(level)
    EnsureFateDB()
    local d = LEVEL_DATA[level]
    local faction = currentFaction or GetPlayerFaction()
    local options = d and d.factions[faction]
    if not options or not selectedIndex or not options[selectedIndex] then return end

    AP_DB.fate.choices[level] = {
        faction = faction,
        factionName = FACTION_NAMES[faction] or faction,
        option = selectedIndex,
        title = options[selectedIndex].title,
        text = options[selectedIndex].text,
        time = time(),
    }

    CloseFateOverlay()
    RefreshPendingEntry()
    RefreshHistory()

    DEFAULT_CHAT_FRAME:AddMessage("|cffd4af5a[艾泽拉斯平行宇宙]|r 你已做出抉择：" ..
        (FACTION_NAMES[faction] or faction) .. "。")
end

-- 三张竖卡并排，参考 sample.png：顶部标题、圆形图标、下方正文。
-- 尺寸按 660 宽的卡片算：180×3 + 18×2 = 576，左右各留 42。
local CARD_W, CARD_H, CARD_GAP = 190, 400, 18

for i = 1, 3 do
    local btn = CreateFrame("Button", nil, card, "BackdropTemplate")
    btn:SetSize(CARD_W, CARD_H)
    -- 以卡片水平中心为基准，向左、中、右排开
    btn:SetPoint("TOP", card, "TOP", (i - 2) * (CARD_W + CARD_GAP), -92)
    btn:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 2,
    })

    -- 顶部标题：给玩家一个一眼能记住的渊源名
    local title = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", btn, "TOP", 0, -14)
    title:SetWidth(150)
    title:SetJustifyH("CENTER")
    title:SetFont(title:GetFont(), 18, "OUTLINE")
    btn.title = title

    -- 圆形图标：外圈借用游戏自带的快捷栏圆环，中间是选项图标
    local ring = btn:CreateTexture(nil, "ARTWORK")
    ring:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    ring:SetSize(72, 72)
    ring:SetPoint("TOP", btn, "TOP", 0, -46)
    ring:SetVertexColor(0.85, 0.68, 0.35)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(50, 50)
    icon:SetPoint("CENTER", ring, "CENTER", 0, 0)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    btn.icon = icon

    -- 正文：居中排版，和样本里的说明文字一致
    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("TOP", btn, "TOP", 0, -140)
    text:SetWidth(166)
    text:SetJustifyH("CENTER")
    text:SetJustifyV("TOP")
    text:SetSpacing(2)
    text:SetFont(text:GetFont(), 16, "")
    btn.text = text

    btn:SetScript("OnClick", function()
        selectedIndex = i
        UpdateOptionVisuals()
        if confirmBtn then confirmBtn:SetAlpha(1) end
    end)
    btn:SetScript("OnEnter", function(self)
        if selectedIndex ~= i then
            self:SetBackdropColor(0.13, 0.11, 0.08, 1)
            self:SetBackdropBorderColor(0.65, 0.52, 0.30, 1)
        end
    end)
    btn:SetScript("OnLeave", function()
        UpdateOptionVisuals()
    end)

    optionButtons[i] = btn
end

confirmBtn = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
confirmBtn:SetSize(180, 34)
confirmBtn:SetPoint("BOTTOM", card, "BOTTOM", 0, 28)
confirmBtn:SetText("确认抉择")
confirmBtn:SetAlpha(0.4)
confirmBtn:SetScript("OnClick", function()
    if not selectedIndex or not currentLevel then return end
    CommitChoice(currentLevel)
end)

-- 显示指定等级的抉择。正式流程只会传 1；调试面板可以传入任意已实装等级。
local function ShowChoice(level, factionOverride)
    local d = LEVEL_DATA[level]
    if not d then
        print("|cffffd700[AP]|r 第 " .. level .. " 级抉择尚未实装。")
        return
    end

    local faction = factionOverride or GetPlayerFaction()
    local options = d.factions[faction]
    if not options then return end

    currentLevel = level
    currentFaction = faction
    selectedIndex = nil
    cardTitle:SetText(d.title or ("大战之后 · 第 " .. level .. " 年"))
    cardPrompt:SetText(d.prompt or "")

    for i, btn in ipairs(optionButtons) do
        local opt = options[i]
        if opt then
            btn.title:SetText(opt.title or "")
            btn.text:SetText(opt.text or "")
            btn.icon:SetTexture(opt.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            btn:Show()
        else
            btn:Hide()
        end
    end
    confirmBtn:SetAlpha(0.4)
    UpdateOptionVisuals()

    -- 如果是从书页点进来的，先把书收起来，避免和抉择框叠在一起
    bookWasShownBeforeChoice = AP_MainFrame and AP_MainFrame:IsShown() or false
    if AP_MainFrame and bookWasShownBeforeChoice then
        AP_MainFrame:Hide()
    end

    overlay:Show()
end

-- ==========================================
-- 4. 触发：登录补 1 级，之后每次升级检查
-- ==========================================
-- 登录和升级都只刷新书页入口，不强行弹窗。
local function RefreshFateEntries()
    EnsureFateDB()
    RefreshPendingEntry()
    RefreshHistory()
end

-- 升级后只在聊天框提醒，玩家方便时再打开书页做抉择。
local function NotifyLevelUp()
    if not IsDruid() then return end
    if GetPendingLevel() then
        print("|cffffd700[AP]|r 你有一个新的抉择点，打开 /AP 查看。")
    end
    RefreshFateEntries()
end

-- 和插件里其他模块一样，先确认 C_Timer 存在；老客户端没有就立刻执行。
local function SafeAfter(seconds, callback)
    if C_Timer and C_Timer.After then
        C_Timer.After(seconds, callback)
    else
        callback()
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        -- 刚进游戏不自动弹窗，只把书页里的“待选”状态刷新好
        RefreshFateEntries()
    else
        SafeAfter(0.6, NotifyLevelUp)
    end
end)

-- ==========================================
-- 5. Admin 调试面板
-- ==========================================
-- 用法：
--   /AP admin  → 开启或关闭调试身份（保存在 AP_DB.fate.admin）
--   /AP fate   → 打开调试面板，直接点 1~30 级里的任意抉择
-- 未实装的等级会灰掉，点击只提示“尚未实装”，不会写进存档。
-- 普通玩家看不到这个面板；它只是本地调试入口，不影响其他玩家。

local adminPanel = CreateFrame("Frame", "AP_FateAdminPanel", UIParent, "BackdropTemplate")
adminPanel:SetSize(600, 580)
adminPanel:SetPoint("CENTER")
adminPanel:SetFrameStrata("DIALOG")
adminPanel:SetFrameLevel(300)
adminPanel:EnableMouse(true)
adminPanel:SetBackdrop({
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
adminPanel:SetBackdropColor(0.07, 0.06, 0.05, 0.98)
adminPanel:SetBackdropBorderColor(0.72, 0.55, 0.25, 1)
adminPanel:Hide()

local adminTitle = adminPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
adminTitle:SetPoint("TOP", adminPanel, "TOP", 0, -22)
adminTitle:SetFont(adminTitle:GetFont(), 22, "OUTLINE")
adminTitle:SetTextColor(0.92, 0.78, 0.42)
adminTitle:SetText("命运调试 · Admin")

-- 当前角色识别结果：天裔这类自定义种族如果又认错，看这一行最快
local adminDetect = adminPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
adminDetect:SetPoint("TOP", adminPanel, "TOP", 0, -46)
adminDetect:SetWidth(540)
adminDetect:SetJustifyH("CENTER")
adminDetect:SetFont(adminDetect:GetFont(), 12, "")
adminDetect:SetTextColor(0.62, 0.58, 0.50)
adminDetect:SetText("")

local adminHint = adminPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
adminHint:SetPoint("TOP", adminPanel, "TOP", 0, -70)
adminHint:SetWidth(540)
adminHint:SetJustifyH("CENTER")
adminHint:SetFont(adminHint:GetFont(), 12, "")
adminHint:SetTextColor(0.72, 0.66, 0.55)
adminHint:SetText("点击等级可直接打开对应抉择；灰色表示该等级尚未实装。")

-- 预览流派：选「我的种族」按实际种族；选其他流派可看那一组的三条选项
local DEBUG_FACTIONS = {
    { key = nil,         label = "我的种族" },
    { key = "Cenarius",  label = "塞纳里奥" },
    { key = "Runetotem", label = "符文图腾" },
    { key = "Loa",       label = "洛阿" },
    { key = "Nightclaw", label = "夜爪" },
}
local debugFaction = nil
local factionButtons = {}
local forceRaceBtn

local function RefreshDebugInfo()
    EnsureFateDB()
    local faction, raceName, raceFile = GetPlayerRaceInfo()
    local text = "当前：" .. tostring(raceName) .. "（" .. tostring(raceFile) .. "）→ " ..
        (FACTION_NAMES[faction] or faction)
    if AP_DB.fate.raceOverride then
        text = text .. "（已强制）"
    end
    if debugFaction then
        text = text .. "　预览：" .. (FACTION_NAMES[debugFaction] or debugFaction)
    end
    adminDetect:SetText(text)
    for i, btn in ipairs(factionButtons) do
        if DEBUG_FACTIONS[i].key == debugFaction then
            btn:SetAlpha(1)
        else
            btn:SetAlpha(0.55)
        end
    end
    if forceRaceBtn then
        forceRaceBtn:SetText(debugFaction and "强制为预览流派" or "恢复自动识别")
    end
end

for i, def in ipairs(DEBUG_FACTIONS) do
    local btn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
    btn:SetSize(100, 28)
    btn:SetPoint("TOPLEFT", adminPanel, "TOPLEFT", 38 + (i - 1) * 106, -94)
    btn:SetText(def.label)
    btn:SetScript("OnClick", function()
        debugFaction = def.key
        RefreshDebugInfo()
    end)
    factionButtons[i] = btn
end

for level = 1, 30 do
    local lv = level  -- 给闭包单独存一份，避免循环变量捕获问题
    local btn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
    btn:SetSize(96, 42)
    local col = (lv - 1) % 5
    local row = math.floor((lv - 1) / 5)
    btn:SetPoint("TOPLEFT", adminPanel, "TOPLEFT", 34 + col * 104, -140 - row * 50)
    btn:SetText("Lv." .. lv)

    if LEVEL_DATA[lv] then
        btn:SetAlpha(1)
    else
        btn:SetAlpha(0.35)
    end

    btn:SetScript("OnClick", function()
        if LEVEL_DATA[lv] then
            adminPanel:Hide()
            ShowChoice(lv, debugFaction)
        else
            print("|cffffd700[AP]|r 第 " .. lv .. " 级抉择尚未实装。")
        end
    end)
end

local clearBtn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
clearBtn:SetSize(150, 30)
clearBtn:SetPoint("BOTTOMLEFT", adminPanel, "BOTTOMLEFT", 34, 22)
clearBtn:SetText("清空全部抉择")
clearBtn:SetScript("OnClick", function()
    EnsureFateDB()
    AP_DB.fate.choices = {}
    RefreshPendingEntry()
    RefreshHistory()
    print("|cffffd700[AP]|r 已清空全部抉择记录。")
end)

-- 自动识别不准时，把当前预览流派保存为“我的种族”，正式流程也会用它
forceRaceBtn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
forceRaceBtn:SetSize(160, 30)
forceRaceBtn:SetPoint("BOTTOM", adminPanel, "BOTTOM", 0, 22)
forceRaceBtn:SetText("恢复自动识别")
forceRaceBtn:SetScript("OnClick", function()
    EnsureFateDB()
    if debugFaction then
        AP_DB.fate.raceOverride = debugFaction
        print("|cffffd700[AP]|r 已强制按 " .. (FACTION_NAMES[debugFaction] or debugFaction) .. " 识别。")
    else
        AP_DB.fate.raceOverride = nil
        print("|cffffd700[AP]|r 已恢复自动识别种族。")
    end
    RefreshDebugInfo()
    RefreshFateEntries()
end)

local closeAdminBtn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
closeAdminBtn:SetSize(100, 30)
closeAdminBtn:SetPoint("BOTTOMRIGHT", adminPanel, "BOTTOMRIGHT", -34, 22)
closeAdminBtn:SetText("关闭")
closeAdminBtn:SetScript("OnClick", function() adminPanel:Hide() end)

-- 给 Core.lua 的 /AP admin、/AP fate 命令调用
AP_Fate = {
    ToggleAdmin = function()
        EnsureFateDB()
        AP_DB.fate.admin = not AP_DB.fate.admin
        if AP_DB.fate.admin then
            print("|cffffd700[AP]|r 命运调试身份已开启。输入 /AP fate 打开调试面板。")
        else
            print("|cffffd700[AP]|r 命运调试身份已关闭。")
        end
    end,
    OpenAdminPanel = function()
        EnsureFateDB()
        if not AP_DB.fate.admin then
            print("|cffffd700[AP]|r 需要先输入 /AP admin 开启调试身份。")
            return
        end
        RefreshDebugInfo()
        adminPanel:Show()
    end,
    -- 书页右页的「开启抉择」按钮会调用这个入口
    OpenChoice = function(level, faction)
        ShowChoice(level, faction)
    end,
}
