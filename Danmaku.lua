-- ==========================================
-- Danmaku.lua: 独立人生 - 弹幕子模块 (超大字体版)
-- ==========================================

-- 聊天弹幕总开关（设定页左页的「开启聊天弹幕」）。
-- 默认开启；关掉后不再接收新弹幕，设定页右缘的聊天弹幕书签会淡化且不可点击。
-- 注意：SavedVariables 可能在 Lua 文件执行完之后才注入，注入时整个 AP_DB 会被换成新表；
-- 所以这里不能长期保存 AP_DB.danmaku 的引用，每次读写都要重新取一次，
-- 否则频道勾选、滑条数值会写进已经被替换掉的旧表，重进游戏就“reset”了。
local function EnsureDanmakuSetting()
    AP_DB = AP_DB or {}
    AP_DB.danmaku = AP_DB.danmaku or {}
    local db = AP_DB.danmaku
    if db.enabled == nil then db.enabled = true end
    -- 旧版默认 12 秒，第一次遇到时改成 17 秒；之后玩家自己拖到 12 秒也不再改回。
    if not db.timeFixed then
        if type(db.time) ~= "number" or db.time == 12 then db.time = 17 end
        db.timeFixed = true
    end
    -- 滑条区间整体慢 5 秒：旧的飞行时间（包括默认 17 秒）统一 +5，
    -- 新区间 10~35 秒，默认 22 秒；只迁移一次。
    if not db.timeShift5 then
        local baseTime = tonumber(db.time) or 17
        db.time = baseTime + 5
        if db.time < 10 then db.time = 10 elseif db.time > 35 then db.time = 35 end
        db.timeShift5 = true
    end
    if type(db.fontSize) ~= "number" then db.fontSize = 25 end
    db.channels = db.channels or {
        ["SAY"] = true,
        ["YELL"] = false,
        ["PARTY"] = true,
        ["RAID"] = true,
        ["CHANNEL"] = false,
        ["WHISPER"] = true,
        ["GUILD"] = true,
    }
    return db
end
EnsureDanmakuSetting()

-- 弹幕核心逻辑 (保持不变)
local MAX_DANMAKU = 20
local danmakuContainer = CreateFrame("Frame", "AP_DanmakuContainer", UIParent)
danmakuContainer:SetAllPoints(UIParent)
-- 弹幕放在 MEDIUM：既不会被动作条、团队框架等普通 UI 盖住，
-- 又不会像 HIGH/TOOLTIP 那样压住鼠标提示和弹窗。
-- 容器默认不接收鼠标，不会挡住任何点击。
danmakuContainer:SetFrameStrata("MEDIUM")
local activeDanmakuCount = 0

local function CreateDanmaku(text, author, chatType, languageName)
    if activeDanmakuCount >= MAX_DANMAKU then return end
    local db = EnsureDanmakuSetting()
    local danmaku = danmakuContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    danmaku:SetFont(danmaku:GetFont(), db.fontSize, "OUTLINE")

    local colorPrefix = "|cffffffff"
    if chatType == "WHISPER" then
        colorPrefix = "|cffff80ff" -- 密语粉色
    elseif chatType == "GUILD" then
        colorPrefix = "|cff40ff40" -- ★ 强制指定公会聊天为经典亮绿色
    elseif chatType == "RAID" then
        colorPrefix = "|cffff7f00" -- ★ 强制指定团队聊天为经典橙色
    elseif ChatTypeInfo and ChatTypeInfo[chatType] then
        -- 如果系统有 colorStr 就用，没有的话用 RGB 数值拼凑，保证不丢颜色
        if ChatTypeInfo[chatType].colorStr and ChatTypeInfo[chatType].colorStr ~= "" then
            colorPrefix = ChatTypeInfo[chatType].colorStr
        elseif ChatTypeInfo[chatType].r then
            local r, g, b = ChatTypeInfo[chatType].r, ChatTypeInfo[chatType].g, ChatTypeInfo[chatType].b
            colorPrefix = string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
        end
    end

    local langPrefix = ""
    if languageName and languageName ~= "" then langPrefix = "[" .. languageName .. "] " end
    local displayAuthor = author or AP_L["DANMAKU_UNKNOWN_AUTHOR"]

    danmaku:SetText(colorPrefix .. langPrefix .. displayAuthor .. ": " .. text .. "|r")
    danmaku:SetJustifyH("LEFT")

    local textWidth = danmaku:GetStringWidth()
    local screenWidth = UIParent:GetWidth()
    local trackIndex = (activeDanmakuCount % 10) + 1
    local yPos = -50 - ((trackIndex - 1) * (db.fontSize + 10))

    danmaku:SetPoint("TOPLEFT", danmakuContainer, "TOPLEFT", screenWidth, yPos)
    activeDanmakuCount = activeDanmakuCount + 1

    local baseDuration = db.time or 22
    local totalDistance = screenWidth + textWidth
    local speedMultiplier = 1
    local thresholdWidth = screenWidth * 0.4
    if textWidth > thresholdWidth then
        speedMultiplier = 1 + ((textWidth - thresholdWidth) / screenWidth) * 1.5
        if speedMultiplier > 2.5 then speedMultiplier = 2.5 end
    end

    local animGroup = danmaku:CreateAnimationGroup()
    local translation = animGroup:CreateAnimation("Translation")
    translation:SetDuration(baseDuration / speedMultiplier)
    translation:SetOffset(-totalDistance, 0)
    translation:SetSmoothing("OUT")

    animGroup:SetScript("OnFinished", function()
        danmaku:Hide()
        danmaku:SetParent(nil)
        activeDanmakuCount = activeDanmakuCount - 1
    end)
    animGroup:Play()
end

local eventFrame = CreateFrame("Frame")
local events = {
    ["CHAT_MSG_SAY"] = "SAY",
    ["CHAT_MSG_YELL"] = "YELL",
    ["CHAT_MSG_PARTY"] = "PARTY",
    ["CHAT_MSG_RAID"] = "RAID",
    -- 团队领袖和团队警告是独立事件，只登记 CHAT_MSG_RAID 会漏掉这两类消息；
    -- 统一归到 RAID，用同一个「团队」勾选和橙色显示。
    ["CHAT_MSG_RAID_LEADER"] = "RAID",
    ["CHAT_MSG_RAID_WARNING"] = "RAID",
    ["CHAT_MSG_CHANNEL"] = "CHANNEL",
    ["CHAT_MSG_WHISPER"] = "WHISPER",
    ["CHAT_MSG_GUILD"] = "GUILD"
}
for eventName in pairs(events) do eventFrame:RegisterEvent(eventName) end
-- 新客户端会把聊天内容标记成 secret string，插件不能读取、比较或拼接。
-- 这类消息只能安静跳过，否则每次队伍聊天、团队聊天都会刷屏报错。
local hasSecretAPI = type(issecretvalue) == "function"
local function IsSecret(value)
    if not hasSecretAPI then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret
end

eventFrame:SetScript("OnEvent", function(self, event, text, author, languageName)
    -- 每次事件都重新取存档表；总开关关掉后，新消息直接丢弃，不再生成弹幕
    local db = EnsureDanmakuSetting()
    if not db.enabled then return end
    if IsSecret(text) or IsSecret(author) or IsSecret(languageName) then return end
    if not text or text == "" then return end
    if db.channels[events[event]] then CreateDanmaku(text, author, events[event], languageName) end
end)

-- ==========================================
-- 隐藏聊天框（设定页左页的「隐藏聊天框」开关）
-- ==========================================
-- 勾上后把暴雪主聊天窗口连同输入框、页签一起藏起来，把屏幕让给弹幕。
-- 括号里的「关键信息提醒」还没做，目前这里只负责隐藏；以后要在密语/队长消息时
-- 单独弹提示，可以在 ApplyHideChatFrame 旁边加事件监听，不需要改这里。
local function EnsureHideChatSetting()
    local db = EnsureDanmakuSetting()
    if db.hideChatFrame == nil then db.hideChatFrame = false end
    return db
end

-- 不同客户端/其他聊天插件对聊天框的命名不完全一样，缺哪个就跳过哪个。
-- 用 pcall 包住，避免某个客户端把 Hide/Show 设成受保护操作时报错。
local function SetFrameShownSafe(frame, shown)
    if not frame then return end
    pcall(function()
        if shown then frame:Show() else frame:Hide() end
    end)
end

local function ApplyHideChatFrame(hidden)
    -- 只隐藏聊天窗口和页签，保留 ChatFrame1EditBox（输入框）：
    -- 这样聊天记录看不见，但按回车仍然可以正常打字发言。
    SetFrameShownSafe(_G.ChatFrame1, not hidden)
    SetFrameShownSafe(_G.ChatFrame1Tab, not hidden)
end

-- 对外入口：左页 checkbox 只调用这一个函数，存档和界面状态都在这里统一处理。
function AP_SetHideChatFrame(enabled)
    local db = EnsureHideChatSetting()
    db.hideChatFrame = enabled and true or false
    local cb = _G.AP_AboutHideChatToggle
    if cb then cb:SetChecked(db.hideChatFrame) end
    ApplyHideChatFrame(db.hideChatFrame)
    -- 取消隐藏聊天框时，顺便把左侧的关键信息悬浮窗清空
    if not db.hideChatFrame and AP_Alerts and AP_Alerts.HideAll then
        AP_Alerts.HideAll()
    end
end

-- 客户端改聊天设置、其他插件重建聊天窗口时会重新把窗口显示出来，
-- 收到这个事件后按存档再藏一次，保证勾选状态始终有效。
local hideChatEventFrame = CreateFrame("Frame")
hideChatEventFrame:RegisterEvent("UPDATE_CHAT_WINDOWS")
hideChatEventFrame:SetScript("OnEvent", function()
    ApplyHideChatFrame(EnsureHideChatSetting().hideChatFrame)
end)

-- 有些客户端会在收到密语、切地图、按回车等时候自己把聊天框 Show 出来。
-- 这里从两头堵：
--   1. hooksecurefunc 监听 Show，一露头就重新藏；
--   2. 每 0.5 秒兜底检查一次，防止内部 C 代码绕过 Show 钩子。
local hideHookedFrames = {}
local function HookHideChatFrame(frame)
    if not frame or hideHookedFrames[frame] then return end
    hideHookedFrames[frame] = true
    pcall(hooksecurefunc, frame, "Show", function(f)
        if EnsureHideChatSetting().hideChatFrame then
            pcall(function() f:Hide() end)
        end
    end)
end

local function InstallHideChatHooks()
    HookHideChatFrame(_G.ChatFrame1)
    HookHideChatFrame(_G.ChatFrame1Tab)
end
InstallHideChatHooks()

hideChatEventFrame:SetScript("OnUpdate", function(self, elapsed)
    self.hideCheckElapsed = (self.hideCheckElapsed or 0) + elapsed
    if self.hideCheckElapsed < 0.5 then return end
    self.hideCheckElapsed = 0
    if not EnsureHideChatSetting().hideChatFrame then return end
    local cf = _G.ChatFrame1
    if cf and cf:IsShown() then SetFrameShownSafe(cf, false) end
    local tab = _G.ChatFrame1Tab
    if tab and tab:IsShown() then SetFrameShownSafe(tab, false) end
end)

-- ==========================================
-- UI：设定页入口 + 右页子书签
-- ==========================================
-- 所有设定入口统一成：点书签只切换右页分页，左侧保持不变。
local settingPanel = AP_Panels[1]
local rightRoot = settingPanel.RightPage

-- 设定页右缘的四个子书签：模仿职业流派的燕尾丝带，但尺寸更小、颜色压暗。
-- 四个书签文字统一 14 号无描边：激活的白色，未激活的深褐色。
local RIBBON_TEXTURE = "Interface\\AddOns\\AzerothParallel\\Media\\book\\Ribbon.tga"
local SUB_W, SUB_H, SUB_STEP = 116, 36, 64
-- 子书签移到书图右侧自带的四条彩色书签位置
local SUB_X, SUB_Y0 = 930, 194
local SUB_POP_SELECTED, SUB_POP_HOVER = 10, 5

local RIGHT_CONTENT_TOP = -10 -- 顶部不再有横向分页按钮，内容贴着书页顶往下排
local rightPages = {}
local rightTabButtons = {}
local activeRightTab

-- 和职业流派右缘书签一致的压暗公式，让子分类看起来是“退后一层”的
local function ShadeColor(c, k)
    return c[1] * k + 0.03, c[2] * k + 0.02, c[3] * k + 0.02
end

local function ApplyTabLayout(btn)
    local pop = 0
    if btn.disabled then
        pop = 0
    elseif btn.isSelected then
        pop = SUB_POP_SELECTED
    elseif btn.isHover then
        pop = SUB_POP_HOVER
    end
    btn:ClearAllPoints()
    btn:SetPoint("TOPLEFT", AP_MainFrame, "TOPLEFT", SUB_X - pop, btn.baseY)

    local c = btn.color
    if btn.disabled then
        -- 聊天弹幕总开关关闭：压到很暗，并禁止点击
        btn.body:SetVertexColor(ShadeColor(c, 0.35))
        btn.body:SetAlpha(0.55)
        btn.label:SetTextColor(0.55, 0.52, 0.46)
    elseif btn.isSelected then
        -- 激活：丝带用本色，文字纯白
        btn.body:SetVertexColor(c[1], c[2], c[3])
        btn.body:SetAlpha(1)
        btn.label:SetTextColor(1, 1, 1)
    else
        -- 未激活：丝带压暗，文字用深褐色（原来聊天弹幕的字色）
        local r, g, b = ShadeColor(c, 0.68)
        btn.body:SetVertexColor(r, g, b)
        btn.body:SetAlpha(btn.isHover and 1 or 0.9)
        btn.label:SetTextColor(0.16, 0.09, 0.03)
    end
end

local function RefreshTabButtons()
    local dmEnabled = EnsureDanmakuSetting().enabled
    for key, btn in pairs(rightTabButtons) do
        btn.isSelected = (key == activeRightTab)
        btn.disabled = (key == "danmaku" and not dmEnabled)
        ApplyTabLayout(btn)
    end
end

local function SelectRightTab(key)
    activeRightTab = key
    for k, page in pairs(rightPages) do
        if k == key then page:Show() else page:Hide() end
    end
    RefreshTabButtons()
    -- 命运抉择头像只在命运抉择子页显示，切到别的子页就露出原来的红色徽章
    if AP_UpdateFatePortrait then AP_UpdateFatePortrait() end
end

-- 给 Fate.lua 用：判断当前设定页停在哪个子书签
function AP_GetSettingsTab()
    return activeRightTab
end

-- 每个分页都是一块透明容器：从右页顶部铺到底
local function AddRightTab(key)
    local page = CreateFrame("Frame", nil, rightRoot)
    page:SetPoint("TOPLEFT", rightRoot, "TOPLEFT", 0, RIGHT_CONTENT_TOP)
    page:SetPoint("BOTTOMRIGHT", rightRoot, "BOTTOMRIGHT", 0, 0)
    page:Hide()
    rightPages[key] = page
    return page
end

local fateRightPage = AddRightTab("fate")
local danmakuRightPage = AddRightTab("danmaku")
local emoteRightPage = AddRightTab("emote")
local peersRightPage = AddRightTab("peers")

-- 造一枚右缘燕尾书签。所有位置都相对 rightRoot 右上角计算，选中时向右拉出。
local function NewSubRibbon(key, label, color, baseY)
    local btn = CreateFrame("Button", nil, settingPanel)
    btn:SetSize(SUB_W, SUB_H)
    btn.color = color
    btn.baseY = baseY
    btn:SetFrameLevel(rightRoot:GetFrameLevel() + 6)

    -- 投在书页上的阴影（左侧，和右侧职业书签一样）
    local shadow = btn:CreateTexture(nil, "BACKGROUND")
    shadow:SetTexture(RIBBON_TEXTURE)
    shadow:SetVertexColor(0, 0, 0, 0.4)
    shadow:SetPoint("TOPLEFT", btn, "TOPLEFT", -3, -3)
    shadow:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, -3)
    shadow:SetTexCoord(1, 0, 0, 1)

    -- 丝带本体：水平翻转，燕尾朝右，从右页右缘伸出
    local body = btn:CreateTexture(nil, "ARTWORK")
    body:SetTexture(RIBBON_TEXTURE)
    body:SetAllPoints()
    body:SetTexCoord(1, 0, 0, 1)
    btn.body = body

    -- 悬停时微微提亮
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(RIBBON_TEXTURE)
    hl:SetAllPoints()
    hl:SetTexCoord(1, 0, 0, 1)
    hl:SetVertexColor(1, 1, 1, 0.25)
    hl:SetBlendMode("ADD")

    local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("CENTER", -2, 0)
    text:SetText(label)
    -- 统一成命运抉择的字号，并且不加描边（描边会显得字很粗）
    text:SetFont(text:GetFont(), 14, "")
    btn.label = text

    btn:SetScript("OnClick", function()
        SelectRightTab(key)
    end)
    rightTabButtons[key] = btn

    btn:SetScript("OnEnter", function(self)
        self.isHover = true
        ApplyTabLayout(self)
    end)
    btn:SetScript("OnLeave", function(self)
        self.isHover = false
        ApplyTabLayout(self)
    end)

    btn:ClearAllPoints()
    btn:SetPoint("TOPLEFT", AP_MainFrame, "TOPLEFT", SUB_X, btn.baseY)
    ApplyTabLayout(btn)
    return btn
end

-- 四个子书签，从上到下：命运抉择、聊天设定、表情动作、奇遇社交
local subTabDefs = {
    { key = "fate",    label = AP_L["SETTINGS_TAB_FATE"], color = { 0.48, 0.28, 0.66 } }, -- 紫
    { key = "danmaku", label = AP_L["SETTINGS_TAB_DANMAKU"], color = { 0.92, 0.50, 0.18 } }, -- 橙
    { key = "emote",   label = AP_L["SETTINGS_TAB_EMOTE"], color = { 0.88, 0.72, 0.30 } }, -- 金
    { key = "peers",   label = AP_L["SETTINGS_TAB_PEERS"], color = { 0.34, 0.52, 0.78 } }, -- 蓝
}
for i, def in ipairs(subTabDefs) do
    NewSubRibbon(def.key, def.label, def.color, -(SUB_Y0 + (i - 1) * SUB_STEP))
end

-- 给 Emotes.lua / Peers.lua / Fate.lua 用：把内容挂到对应分页里。
AP_EmoteSettingsPage = emoteRightPage
AP_PeersSettingsPage = peersRightPage
AP_FateSettingsPage = fateRightPage
AP_SelectSettingsTab = SelectRightTab

-- 聊天弹幕总开关：设定页左页的 checkbox 和右缘书签共用这个入口。
-- 关闭时立刻退回命运抉择，并让书签淡化、不可点击。
function AP_SetDanmakuEnabled(enabled)
    local db = EnsureDanmakuSetting()
    db.enabled = enabled and true or false
    local cb = _G.AP_AboutDanmakuToggle
    if cb then cb:SetChecked(db.enabled) end
    if not db.enabled and activeRightTab == "danmaku" then
        SelectRightTab("fate")
    else
        RefreshTabButtons()
    end
end

-- 左页入口已取消：导航只保留右页右缘的子书签，
-- 所有登记进来的左页按钮统一隐藏（保留这个接口，避免其他模块报错）。
AP_SettingsEntryFrames = AP_SettingsEntryFrames or {}
function AP_RegisterSettingsEntry(frame)
    if frame then frame:Hide() end
end
AP_CloseDanmakuSettings = function() end

-- 设定页左页：四个入口统一只切换右页分页
local entryBtn = CreateFrame("Button", nil, settingPanel.LeftPage, "UIPanelButtonTemplate")
entryBtn:SetSize(200, 36)
entryBtn:SetPoint("CENTER", settingPanel.LeftPage, "CENTER", 0, 40)
entryBtn:SetText(AP_L["DANMAKU_TITLE"])
entryBtn:SetScript("OnClick", function() SelectRightTab("danmaku") end)
AP_RegisterSettingsEntry(entryBtn)

-- ---------- 聊天设定分页内容 ----------
-- 整个分页分成上下两个框：
--   上框 = 聊天弹幕设定（频道过滤 + 参数），把原来的控件压缩排进这一框；
--   下框 = 预留给以后的功能，目前留空，不放任何说明文字。
local BOX_X, BOX_W = 10, 352

-- 造一个墨线细框容器：淡羊皮纸底 + 四条 1px 边线，颜色全部走 AP_Theme，
-- 这样切换书页主题（中立/善良/邪恶）时不用再改这里。
local function CreateInkBox(parent, x, y, width, height)
    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    box:SetSize(width, height)

    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8x8")
    bg:SetAllPoints()
    bg:SetVertexColor(AP_Theme.cream[1], AP_Theme.cream[2], AP_Theme.cream[3], 0.25)

    local c = AP_Theme.line
    -- 横线：左右两个点 + 高度 1；竖线：上下两个点 + 宽度 1
    local function Edge(p1, p2, isVertical)
        local t = box:CreateTexture(nil, "BORDER")
        t:SetTexture("Interface\\Buttons\\WHITE8x8")
        t:SetPoint(p1)
        t:SetPoint(p2)
        if isVertical then t:SetWidth(1) else t:SetHeight(1) end
        t:SetVertexColor(c[1], c[2], c[3], 0.55)
    end
    Edge("TOPLEFT", "TOPRIGHT", false)
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", false)
    Edge("TOPLEFT", "BOTTOMLEFT", true)
    Edge("TOPRIGHT", "BOTTOMRIGHT", true)
    return box
end

-- 上框放聊天弹幕设定：左栏「频道过滤」、右栏「参数」并排，所以高度可以压短；
-- 省出来的空间留给下框，下框以后放新功能。
local danmakuUpperBox = CreateInkBox(danmakuRightPage, BOX_X, -2, BOX_W, 216)
-- 下框底部比之前上提约 3 行（312 → 256）；
-- Alerts.lua 会在这里挂「关键信息提醒」的类别勾选，所以暴露给后续模块。
local danmakuLowerBox = CreateInkBox(danmakuRightPage, BOX_X, -226, BOX_W, 256)
AP_DanmakuLowerBox = danmakuLowerBox

local dmTitle = danmakuUpperBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
dmTitle:SetPoint("TOPLEFT", danmakuUpperBox, "TOPLEFT", 10, -6)
dmTitle:SetText(AP_L["DANMAKU_TITLE"])
dmTitle:SetFont(dmTitle:GetFont(), 20, "")
dmTitle:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])

local channelsTitle = danmakuUpperBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
channelsTitle:SetPoint("TOPLEFT", danmakuUpperBox, "TOPLEFT", 10, -34)
channelsTitle:SetText(AP_L["DANMAKU_CHANNELS_TITLE"])
channelsTitle:SetFont(channelsTitle:GetFont(), 14, "")
channelsTitle:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])

local channelsList = {
    { key = "SAY", name = AP_L["DANMAKU_CHANNEL_SAY"] }, { key = "YELL", name = AP_L["DANMAKU_CHANNEL_YELL"] },
    { key = "PARTY", name = AP_L["DANMAKU_CHANNEL_PARTY"] }, { key = "RAID", name = AP_L["DANMAKU_CHANNEL_RAID"] },
    -- 「公会」和「频道」上下位置互换
    { key = "GUILD", name = AP_L["DANMAKU_CHANNEL_GUILD"] }, { key = "WHISPER", name = AP_L["DANMAKU_CHANNEL_WHISPER"] },
    { key = "CHANNEL", name = AP_L["DANMAKU_CHANNEL_CHANNEL"] },
}

-- 频道过滤放在左栏：两列四行，字号 13，刚好让出右栏放参数。
-- 整组比标题低约 1.5 行，让第一行「说 / 喊」和右栏「飞行时间」在同一水平线上。
local CHANNEL_COL_X = { 10, 108 }
-- 自绘勾选框：Button 只负责 32×32 的方框点击，文字是独立的 FontString。
-- 不用 ChatConfigCheckButtonTemplate，彻底避开模板里文字/点击区域互相串的问题。
local function CreateDanmakuCheckBox(name, parent, x, y, label)
    local cb = CreateFrame("Button", name, parent)
    cb:SetSize(32, 32)
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    cb:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
    cb:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")

    local check = cb:CreateTexture(nil, "OVERLAY")
    check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    check:SetAllPoints()
    check:Hide()
    cb.checkTexture = check

    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    text:SetText(label)
    text:SetFont(text:GetFont(), 13, "")
    text:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])

    function cb:SetChecked(value)
        self.checked = value and true or false
        check:SetShown(self.checked)
    end
    function cb:GetChecked()
        return self.checked and true or false
    end
    return cb
end

for i, chan in ipairs(channelsList) do
    -- Lua 5.1 的循环变量是共用的：必须在这里单独保存频道 key，
    -- 否则所有 OnClick 都会写到最后一个频道上。
    local chanKey = chan.key
    local col = (i - 1) % 2
    local row = math.floor((i - 1) / 2)
    local cb = CreateDanmakuCheckBox("AP_CB" .. i, danmakuUpperBox,
        CHANNEL_COL_X[col + 1], -77 - (row * 32), chan.name)
    cb:SetChecked(EnsureDanmakuSetting().channels[chanKey])
    cb:SetScript("OnClick", function(self)
        self:SetChecked(not self.checked)
        EnsureDanmakuSetting().channels[chanKey] = self.checked
    end)
end

local paramTitle = danmakuUpperBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
paramTitle:SetPoint("TOPLEFT", danmakuUpperBox, "TOPLEFT", 232, -34)
paramTitle:SetText(AP_L["DANMAKU_PARAMS_TITLE"])
paramTitle:SetFont(paramTitle:GetFont(), 14, "")
paramTitle:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])

-- 右栏放参数：两个滑条上下排，提示压在两个滑条下面。
-- 第一个滑条下移 5px，让「飞行时间」这几个字和左栏第一行选项垂直对齐。
local sliderSpeed = CreateFrame("Slider", "AP_SpeedSlider", danmakuUpperBox, "OptionsSliderTemplate")
sliderSpeed:SetPoint("TOPLEFT", danmakuUpperBox, "TOPLEFT", 232, -79)
sliderSpeed:SetWidth(110)
sliderSpeed:SetMinMaxValues(10, 35)
sliderSpeed:SetValueStep(1)
sliderSpeed:SetObeyStepOnDrag(true)
_G[sliderSpeed:GetName() .. "Low"]:SetText(AP_L["DANMAKU_SPEED_FAST"])
_G[sliderSpeed:GetName() .. "High"]:SetText(AP_L["DANMAKU_SPEED_SLOW"])
_G[sliderSpeed:GetName() .. "Text"]:SetText(AP_L["DANMAKU_SPEED_LABEL"])
_G[sliderSpeed:GetName() .. "Text"]:SetFont(_G[sliderSpeed:GetName() .. "Text"]:GetFont(), 12, "")
for _, suffix in ipairs({ "Low", "High", "Text" }) do
    local fs = _G[sliderSpeed:GetName() .. suffix]
    if fs then
        fs:SetFont(fs:GetFont(), 12, "")
        fs:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    end
end
sliderSpeed:SetValue(EnsureDanmakuSetting().time)
sliderSpeed:SetScript("OnValueChanged", function(self, value)
    if type(value) == "number" then EnsureDanmakuSetting().time = value end
end)

local sliderSize = CreateFrame("Slider", "AP_SizeSlider", danmakuUpperBox, "OptionsSliderTemplate")
sliderSize:SetPoint("TOPLEFT", danmakuUpperBox, "TOPLEFT", 232, -135)
sliderSize:SetWidth(110)
sliderSize:SetMinMaxValues(10, 40)
sliderSize:SetValueStep(2)
sliderSize:SetObeyStepOnDrag(true)
_G[sliderSize:GetName() .. "Low"]:SetText(AP_L["DANMAKU_SIZE_SMALL"])
_G[sliderSize:GetName() .. "High"]:SetText(AP_L["DANMAKU_SIZE_LARGE"])
_G[sliderSize:GetName() .. "Text"]:SetText(AP_L["DANMAKU_SIZE_LABEL"])
_G[sliderSize:GetName() .. "Text"]:SetFont(_G[sliderSize:GetName() .. "Text"]:GetFont(), 12, "")
for _, suffix in ipairs({ "Low", "High", "Text" }) do
    local fs = _G[sliderSize:GetName() .. suffix]
    if fs then
        fs:SetFont(fs:GetFont(), 12, "")
        fs:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    end
end
sliderSize:SetValue(EnsureDanmakuSetting().fontSize)
sliderSize:SetScript("OnValueChanged", function(self, value)
    if type(value) == "number" then
        EnsureDanmakuSetting().fontSize = value
        -- 关键信息悬浮窗的字号也跟随这个滑条，已经显示的行一起变
        if AP_Alerts and AP_Alerts.RefreshFont then AP_Alerts.RefreshFont() end
    end
end)

local tip = danmakuUpperBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
tip:SetPoint("TOPLEFT", danmakuUpperBox, "TOPLEFT", 232, -181)
tip:SetWidth(110)
tip:SetJustifyH("LEFT")
tip:SetFont(tip:GetFont(), 12, "")
tip:SetFont(tip:GetFont(), 13, "")
tip:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
tip:SetText("|cff6b5a45" .. AP_L["DANMAKU_TIP"] .. "|r")

-- 默认永远是第一个子书签「命运抉择」。
-- 登录后再把「开启聊天弹幕」的总开关状态和书签禁用状态同步一次，
-- 因为存档要等文件加载完才注入。
local dmLoginFrame = CreateFrame("Frame")
dmLoginFrame:RegisterEvent("PLAYER_LOGIN")
dmLoginFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    -- 登录时再补一次钩子，防止聊天框在文件加载后才创建
    InstallHideChatHooks()
    local db = EnsureDanmakuSetting()
    local cb = _G.AP_AboutDanmakuToggle
    if cb then cb:SetChecked(db.enabled) end
    -- 隐藏聊天框的勾选状态和实际显隐也等存档注入后再同步一次
    local hideDb = EnsureHideChatSetting()
    local hideCb = _G.AP_AboutHideChatToggle
    if hideCb then hideCb:SetChecked(hideDb.hideChatFrame) end
    ApplyHideChatFrame(hideDb.hideChatFrame)
    -- 存档注入后，频道勾选和两个滑条要按真实存档重刷一遍，
    -- 否则界面上显示的是文件加载时那份临时表的默认值。
    for i, chan in ipairs(channelsList) do
        local channelCb = _G["AP_CB" .. i]
        if channelCb then channelCb:SetChecked(db.channels[chan.key] and true or false) end
    end
    if sliderSpeed then sliderSpeed:SetValue(db.time) end
    if sliderSize then sliderSize:SetValue(db.fontSize) end
    RefreshTabButtons()
end)

SelectRightTab("fate")
