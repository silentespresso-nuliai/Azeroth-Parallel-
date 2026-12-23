-- ==========================================
-- Alerts.lua: 关键信息悬浮窗
-- ==========================================
-- 勾选左页「隐藏聊天框」后，屏幕左侧会显示关键消息提醒；
-- 要显示哪些类别在「聊天设定」下面的框里由玩家自己勾选，状态存进 AP_DB。
-- 显示规则：
--   * 屏幕左侧、垂直居中偏上，单列；
--   * 最新一条在最下面，旧消息逐行往上挤；
--   * 最多 10 行，被挤出顶部的行和停留超过 5 秒的行都会淡出。

local MAX_ROWS = 10          -- 最多同时显示 10 行
local ROW_HEIGHT = 20        -- 每行高度
local HOLD_SECONDS = 5       -- 一行文字停留多久后开始淡出
local FADE_SECONDS = 6       -- 默认淡出时长（玩家可以在设置里调）
local PUSH_FADE_SECONDS = 0.4 -- 被挤出视野时快速淡出
local TEXT_MAX_WIDTH = 360   -- 提醒区基础宽度（只影响预览拖动区域，不再截断文字）
local fadeSeconds = FADE_SECONDS -- 当前淡出时长，由下方滑条同步

-- 每个类别的默认勾选状态。
-- 高频内容（经验、荣誉、技能）默认关闭，避免刷屏；
-- 物品等默认打开。玩家可以随时改，存档会记住。
-- 金币/货币、掷骰开始、掷骰结果、团队警告、队长消息、系统消息、插件提示、升级不提供开关，永远显示。
local CATEGORY_DEFS = {
    { key = "loot",        label = "ALERT_LOOT",        default = true },
    { key = "xp",          label = "ALERT_XP",          default = false },
    { key = "honor",       label = "ALERT_HONOR",       default = false },
    { key = "skill",       label = "ALERT_SKILL",       default = false },
    { key = "profession",  label = "ALERT_PROFESSION",  default = false },
    { key = "achievement", label = "ALERT_ACHIEVEMENT", default = true },
    { key = "reputation",  label = "ALERT_REPUTATION",  default = true },
    { key = "appearance",  label = "ALERT_APPEARANCE",  default = true },
}

local COLORS = {
    loot        = { 1.00, 0.82, 0.00 }, -- 物品：金色
    money       = { 1.00, 0.85, 0.25 }, -- 金钱/货币：浅金
    rollStart   = { 1.00, 0.50, 0.00 }, -- 掷骰开始：橙色
    rollResult  = { 1.00, 0.65, 0.10 }, -- 掷骰结果：亮橙
    raidWarning = { 1.00, 0.25, 0.20 }, -- 团队警告：红色
    leader      = { 1.00, 0.55, 0.10 }, -- 队长消息：橙黄
    xp          = { 0.80, 0.45, 1.00 }, -- 经验：紫色
    honor       = { 1.00, 0.35, 0.35 }, -- 荣誉：红色
    skill       = { 0.45, 1.00, 0.45 }, -- 技能提升：绿色
    profession  = { 0.40, 1.00, 0.65 }, -- 商业技能：青绿
    level       = { 1.00, 0.88, 0.20 }, -- 升级：金色
    achievement = { 0.35, 0.80, 1.00 }, -- 成就：蓝色
    reputation  = { 0.45, 0.70, 1.00 }, -- 声望：浅蓝
    appearance  = { 0.80, 0.55, 1.00 }, -- 外观收藏：紫罗兰
    system      = { 0.88, 0.88, 0.82 }, -- 其他系统消息：米白
    addon       = { 0.55, 1.00, 0.55 }, -- 插件自身提示：浅绿
}

-- 新客户端会把聊天内容标记成 secret string，这类内容不能读、不能拼。
-- 这里沿用 Danmaku.lua 的处理：读不到就安静跳过。
local hasSecretAPI = type(issecretvalue) == "function"
local function IsSecret(value)
    if not hasSecretAPI then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret
end

-- 存档可能在文件加载完之后才注入，所以每次用之前都重新取一次，
-- 不要把 AP_DB.danmaku.alerts 存成长期的 local 引用。
local function EnsureAlertDB()
    AP_DB = AP_DB or {}
    AP_DB.danmaku = AP_DB.danmaku or {}
    local db = AP_DB.danmaku
    db.alerts = db.alerts or {}
    -- 只补缺失的键，已经保存过的勾选不会被覆盖
    for _, def in ipairs(CATEGORY_DEFS) do
        if db.alerts[def.key] == nil then
            db.alerts[def.key] = def.default
        end
    end
    -- 消失速度（淡出时长）：滑条区间整体慢 5 秒，旧值（含默认 1 秒）统一 +5，
    -- 新区间 5.5~9 秒，默认 6 秒；只迁移一次。
    if not db.alertFadeShift5 then
        local base = tonumber(db.alertFade) or 1
        db.alertFade = base + 5
        if db.alertFade < 5.5 then
            db.alertFade = 5.5
        elseif db.alertFade > 9 then
            db.alertFade = 9
        end
        db.alertFadeShift5 = true
    end
    if type(db.alertFade) ~= "number" then db.alertFade = FADE_SECONDS end
    fadeSeconds = db.alertFade
    -- 关键信息字号独立于聊天弹幕字号；首次升级时沿用弹幕当前字号作为初始值
    if type(db.alertFontSize) ~= "number" then
        local dmSize = tonumber(db.fontSize) or 25
        if dmSize < 10 then dmSize = 10 elseif dmSize > 40 then dmSize = 40 end
        db.alertFontSize = dmSize
    end
    return db
end

local function IsCategoryOn(key)
    return EnsureAlertDB().alerts[key] and true or false
end

-- 关键提醒跟随「隐藏聊天框」开关：聊天框露着的时候不需要悬浮窗。
-- 预览模式下无视开关，确保玩家能看到效果。
local previewActive = false

local function CanShow()
    if previewActive then return true end
    EnsureAlertDB()
    return AP_DB.danmaku.hideChatFrame and true or false
end

-- 去掉物品链接、颜色代码和图标标记，只留能直接显示的纯文本。
-- 不再做宽度截断：玩家把字号调大时，消息整行显示，不会出现省略号或半个汉字。
local function SanitizeText(text)
    if not text or IsSecret(text) then return "" end
    text = text:gsub("|H.-|h(.-)|h", "%1") -- 链接保留显示名
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "") -- 去掉颜色代码
    text = text:gsub("|r", "")
    text = text:gsub("|T.-|t", "") -- 去掉内联图标标记
    return text
end

-- 聊天原文里只有正文，团队警告/队长消息需要自己补上说话人。
local function FormatAuthor(author, text)
    if author and not IsSecret(author) and author ~= "" then
        return author .. "：" .. text
    end
    return text
end

-- 金币变化用 PLAYER_MONEY 事件自己算差额：
-- 有些客户端卖东西/消费金币不会发 CHAT_MSG_MONEY，只看聊天事件会漏掉。
local lastMoney

local function FormatMoney(copper)
    if type(GetMoneyString) == "function" then
        local ok, text = pcall(GetMoneyString, copper, true)
        if ok and text and text ~= "" then return text end
    end
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    return string.format("%d金%d银%d铜", gold, silver, copper % 100)
end

-- 判断一条技能提升消息属于玩家的哪个商业技能。
-- GetProfessions 返回已学专业的索引，GetProfessionInfo 再取出本地化名称；
-- 消息正文里通常带技能名（如“炼金术”），匹配得上就归到商业技能。
local function IsProfessionText(text)
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then
        return false
    end
    local ok, p1, p2, p3, p4, p5, p6 = pcall(GetProfessions)
    if not ok then return false end
    local indexes = { p1, p2, p3, p4, p5, p6 }
    for _, index in ipairs(indexes) do
        if index then
            local ok2, name = pcall(GetProfessionInfo, index)
            if ok2 and type(name) == "string" and name ~= "" and text:find(name, 1, true) then
                return true
            end
        end
    end
    return false
end

-- 公会成员上线/下线也是系统消息，但不属于关键信息，直接跳过。
local function IsMemberStatusText(text)
    if text:find("上线", 1, true) or text:find("下线", 1, true) then return true end
    local lower = text:lower()
    return lower:find("has come online", 1, true) ~= nil
        or lower:find("has gone offline", 1, true) ~= nil
        or lower:find("is now online", 1, true) ~= nil
        or lower:find("is now offline", 1, true) ~= nil
end

-- 接受任务的系统消息也跳过，不占用左侧提醒
local function IsQuestAcceptedText(text)
    if text:find("接受任务", 1, true) or text:find("任务已接受", 1, true) then return true end
    local lower = text:lower()
    return lower:find("quest accepted", 1, true) ~= nil
        or lower:find("accepted quest", 1, true) ~= nil
end

-- 掷骰结果和外观收藏没有独立事件，只能从系统消息里认关键字。
-- 中文客户端认「掷」「外观」「收藏」，英文客户端认 roll / appearance / transmog。
local function IsRollResultText(text)
    local lower = text:lower()
    return text:find("掷", 1, true) ~= nil or lower:find("roll", 1, true) ~= nil
end

local function IsAppearanceText(text)
    local lower = text:lower()
    return text:find("外观", 1, true) ~= nil
        or text:find("收藏", 1, true) ~= nil
        or lower:find("appearance", 1, true) ~= nil
        or lower:find("transmog", 1, true) ~= nil
end

-- ==========================================
-- 悬浮窗本体
-- ==========================================
local alertFrame = CreateFrame("Frame", "AP_AlertFrame", UIParent)
alertFrame:SetSize(TEXT_MAX_WIDTH + 10, MAX_ROWS * ROW_HEIGHT + 8)
-- 屏幕左侧贴边、尽量靠上；用底边定位，字体变大时整列向上长，
-- 不会把最下面一行往下推。不接收鼠标，不会挡住点击。
alertFrame:SetPoint("BOTTOMLEFT", UIParent, "LEFT", 8, 210)
-- 放在最高层：比地图、角色/装备页面等暴雪窗口更靠上
alertFrame:SetFrameStrata("TOOLTIP")
alertFrame:SetFrameLevel(1000)
-- 预览时可 Shift 拖动，必须先允许移动
alertFrame:SetMovable(true)

local alertEntries = {} -- 每一项 = { fs=文字, text=原文, slot=第几行(0 最下), expiresAt=开始淡出的时间 }

local function PositionEntry(entry, rowHeight)
    entry.fs:SetPoint("BOTTOMLEFT", alertFrame, "BOTTOMLEFT", 0, 4 + entry.slot * rowHeight)
end

-- 悬浮窗字号由「关键信息提醒」自己的字体大小滑条（10~40）管理，
-- 行高跟着字号走，避免大字号时上下行叠在一起。
local function GetAlertFontSize()
    local db = EnsureAlertDB()
    local size = db.alertFontSize
    if type(size) ~= "number" then size = 25 end
    if size < 10 then size = 10 elseif size > 40 then size = 40 end
    return size
end

local function PushAlert(text, color)
    if not CanShow() then return end
    if not text or IsSecret(text) or text == "" then return end

    local now = GetTime()
    local fontSize = GetAlertFontSize()
    local rowHeight = fontSize + 6
    alertFrame:SetHeight(MAX_ROWS * rowHeight + 8)

    -- 旧行整体上移一格；被挤出第 10 行的开始快速淡出
    for _, entry in ipairs(alertEntries) do
        entry.slot = entry.slot + 1
        PositionEntry(entry, rowHeight)
        if entry.slot >= MAX_ROWS and not entry.fadeStart then
            entry.fadeStart = now
            entry.fadeDur = PUSH_FADE_SECONDS
        end
    end

    local fs = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetFont(fs:GetFont(), fontSize, "OUTLINE")
    fs:SetJustifyH("LEFT")
    fs:SetTextColor(color[1], color[2], color[3], 1)
    fs:SetAlpha(1)

    -- 只清洗链接/颜色代码，不再截断；整条消息保持完整
    fs:SetText(SanitizeText(text))

    local entry = {
        fs = fs,
        text = text,
        slot = 0,
        expiresAt = now + HOLD_SECONDS,
    }
    PositionEntry(entry, rowHeight)
    tinsert(alertEntries, entry)
end

local function ClearAllEntries()
    for i = #alertEntries, 1, -1 do
        local entry = alertEntries[i]
        entry.fs:Hide()
        entry.fs:SetParent(nil)
        table.remove(alertEntries, i)
    end
end

-- ==========================================
-- 预览模式
-- ==========================================
-- 点「预览」后收起 AP、关闭聊天框开关的限制，循环播报测试消息；
-- 期间可以 Shift + 拖动整块区域调整位置，按 ESC 结束并回到 AP。
local PREVIEW_COLORS = {
    COLORS.loot, COLORS.money, COLORS.rollStart, COLORS.rollResult,
    COLORS.raidWarning, COLORS.leader, COLORS.xp, COLORS.honor,
    COLORS.skill, COLORS.profession, COLORS.level, COLORS.achievement,
    COLORS.reputation, COLORS.appearance, COLORS.system, COLORS.addon,
}
local previewNextAt = 0
local previewIndex = 0
local previewEscFrame

local function SaveAlertPosition()
    local left, bottom = alertFrame:GetLeft(), alertFrame:GetBottom()
    if not left or not bottom then return end
    local uiLeft = UIParent:GetLeft() or 0
    local uiBottom = UIParent:GetBottom() or 0
    EnsureAlertDB().alertPos = { x = left - uiLeft, y = bottom - uiBottom }
end

-- 拖动结束后：重新锚回左下角（保证字号变大时整列向上长），并保存位置。
local function FinishAlertDrag()
    alertFrame:StopMovingOrSizing()
    local left, bottom = alertFrame:GetLeft(), alertFrame:GetBottom()
    if left and bottom then
        local uiLeft = UIParent:GetLeft() or 0
        local uiBottom = UIParent:GetBottom() or 0
        alertFrame:ClearAllPoints()
        alertFrame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left - uiLeft, bottom - uiBottom)
    end
    SaveAlertPosition()
end

-- 预览时显示的 Shift 拖动提示，样式和正面形象顶部那条提示一致。
-- 放在提醒堆下方，可以点住它本身拖动。
local alertDragHint = CreateFrame("Frame", nil, alertFrame)
alertDragHint:SetSize(220, 18)
alertDragHint:SetPoint("TOPLEFT", alertFrame, "BOTTOMLEFT", 0, -22)
alertDragHint:EnableMouse(true)
alertDragHint:RegisterForDrag("LeftButton")

local hintBg = alertDragHint:CreateTexture(nil, "BACKGROUND")
hintBg:SetAllPoints()
hintBg:SetTexture("Interface\\Buttons\\WHITE8x8")
hintBg:SetVertexColor(0, 0, 0, 0.55)

local hintText = alertDragHint:CreateFontString(nil, "OVERLAY", "GameFontNormal")
hintText:SetPoint("CENTER")
hintText:SetFont(hintText:GetFont(), 11, "")
hintText:SetTextColor(0.8, 0.8, 0.8)
hintText:SetShadowColor(0, 0, 0, 0.9)
hintText:SetShadowOffset(1, -1)
hintText:SetText(AP_L["EMOTE_DRAG_HINT"])

alertDragHint:SetScript("OnDragStart", function()
    if IsShiftKeyDown() then alertFrame:StartMoving() end
end)
alertDragHint:SetScript("OnDragStop", FinishAlertDrag)
alertDragHint:Hide()

local function PushPreviewLine()
    previewIndex = previewIndex + 1
    local color = PREVIEW_COLORS[((previewIndex - 1) % #PREVIEW_COLORS) + 1]
    local text = AP_L["ALERT_PREVIEW_SAMPLE"] .. " " .. previewIndex
    -- 每 5 条塞一条长消息，方便看大字号下的截断效果
    if previewIndex % 5 == 0 then
        text = text .. "  " .. AP_L["ALERT_PREVIEW_LONG"]
    end
    PushAlert(text, color)
end

local function EndAlertPreview()
    if not previewActive then return end
    previewActive = false
    ClearAllEntries()
    alertFrame:EnableMouse(false)
    alertFrame:SetScript("OnDragStart", nil)
    alertFrame:SetScript("OnDragStop", nil)
    alertDragHint:Hide()
    if previewEscFrame and previewEscFrame:IsShown() then
        previewEscFrame:Hide()
    end
    -- 延迟一帧再显示 AP：ESC 会遍历 UISpecialFrames，
    -- 立刻显示的话可能被同一次遍历顺手关掉。
    if AP_MainFrame then
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
                if AP_MainFrame then AP_MainFrame:Show() end
            end)
        else
            AP_MainFrame:Show()
        end
    end
end

local function StartAlertPreview()
    if previewActive then return end
    previewActive = true
    previewIndex = 0
    ClearAllEntries()

    if AP_MainFrame then AP_MainFrame:Hide() end

    -- 预览时允许 Shift + 拖动整块提醒区域
    alertFrame:EnableMouse(true)
    alertFrame:RegisterForDrag("LeftButton")
    alertFrame:SetScript("OnDragStart", function(self)
        if IsShiftKeyDown() then self:StartMoving() end
    end)
    alertFrame:SetScript("OnDragStop", FinishAlertDrag)
    alertDragHint:Show()

    -- 用 UISpecialFrames 接管 ESC：按一次 ESC 结束预览并回到 AP 主界面
    if not previewEscFrame then
        previewEscFrame = CreateFrame("Frame", "AP_AlertPreviewEscape", UIParent)
        previewEscFrame:SetSize(1, 1)
        previewEscFrame:SetPoint("TOPLEFT")
        previewEscFrame:Hide()
        tinsert(UISpecialFrames, "AP_AlertPreviewEscape")
        previewEscFrame:SetScript("OnHide", function()
            if previewActive then EndAlertPreview() end
        end)
    end
    previewEscFrame:Show()

    -- 先铺满 10 行，马上能看到字号、颜色和整体高度
    for _ = 1, MAX_ROWS do PushPreviewLine() end
    -- 之后每 1.5 秒加一条，方便观察滚动和淡出速度
    previewNextAt = GetTime() + 1.5
end

-- 每帧检查：到时间就开始淡出，淡完就回收 FontString。
alertFrame:SetScript("OnUpdate", function()
    local now = GetTime()

    -- 预览模式：持续补充测试消息
    if previewActive and now >= previewNextAt then
        previewNextAt = now + 1.5
        PushPreviewLine()
    end

    for i = #alertEntries, 1, -1 do
        local entry = alertEntries[i]
        if entry.fadeStart then
            local progress = (now - entry.fadeStart) / entry.fadeDur
            if progress >= 1 then
                entry.fs:Hide()
                entry.fs:SetParent(nil)
                table.remove(alertEntries, i)
            else
                entry.fs:SetAlpha(1 - progress)
            end
        elseif now >= entry.expiresAt then
            entry.fadeStart = now
            entry.fadeDur = fadeSeconds
        end
    end
end)

AP_Alerts = AP_Alerts or {}
-- 给 Danmaku.lua 用：取消「隐藏聊天框」时立刻清空悬浮窗
function AP_Alerts.HideAll()
    ClearAllEntries()
end

-- 给 Danmaku.lua 用：拖动「字体大小」滑条时，已经显示的行也立刻跟着变
function AP_Alerts.RefreshFont()
    local fontSize = GetAlertFontSize()
    local rowHeight = fontSize + 6
    alertFrame:SetHeight(MAX_ROWS * rowHeight + 8)
    for _, entry in ipairs(alertEntries) do
        entry.fs:SetFont(entry.fs:GetFont(), fontSize, "OUTLINE")
        entry.fs:SetText(SanitizeText(entry.text))
        PositionEntry(entry, rowHeight)
    end
end

-- ==========================================
-- 事件监听
-- ==========================================
local alertEvents = CreateFrame("Frame")

-- 这些事件都是一条消息对应一个类别，直接查表即可。
local SIMPLE_EVENTS = {
    ["CHAT_MSG_LOOT"]                  = { cat = "loot",        color = COLORS.loot },
    ["CHAT_MSG_CURRENCY"]              = { cat = "money",       color = COLORS.money, always = true },
    ["CHAT_MSG_RAID_WARNING"]          = { cat = "raidWarning", color = COLORS.raidWarning, author = true, always = true },
    ["CHAT_MSG_RAID_LEADER"]           = { cat = "leader",      color = COLORS.leader,      author = true, always = true },
    ["CHAT_MSG_PARTY_LEADER"]          = { cat = "leader",      color = COLORS.leader,      author = true, always = true },
    ["CHAT_MSG_COMBAT_XP_GAIN"]        = { cat = "xp",          color = COLORS.xp },
    ["CHAT_MSG_COMBAT_HONOR_GAIN"]     = { cat = "honor",       color = COLORS.honor },
    ["CHAT_MSG_COMBAT_FACTION_CHANGE"] = { cat = "reputation",  color = COLORS.reputation },
    ["CHAT_MSG_ACHIEVEMENT"]           = { cat = "achievement", color = COLORS.achievement },
    ["CHAT_MSG_GUILD_ACHIEVEMENT"]     = { cat = "achievement", color = COLORS.achievement },
}

alertEvents:SetScript("OnEvent", function(self, event, arg1, arg2)
    -- 金币差额要先记录，哪怕当前不显示；否则开启提醒后的第一次变化
    -- 会用登录时的旧金额算出一个巨大的假差额。
    if event == "PLAYER_MONEY" then
        local ok, money = pcall(GetMoney)
        if not ok or type(money) ~= "number" or IsSecret(money) then return end
        local previous = lastMoney
        lastMoney = money
        if not previous then return end
        local delta = money - previous
        if delta == 0 or not CanShow() then return end
        local text
        if delta > 0 then
            text = AP_L["ALERT_MONEY_GAIN"]:format(FormatMoney(delta))
        else
            text = AP_L["ALERT_MONEY_SPEND"]:format(FormatMoney(-delta))
        end
        PushAlert(text, COLORS.money)
        return
    end

    -- 聊天框没隐藏时不显示任何提醒
    if not CanShow() then return end

    if event == "PLAYER_LEVEL_UP" then
        -- 升级没有开关，始终显示
        if IsSecret(arg1) then return end
        local level = tonumber(arg1) or 0
        PushAlert(AP_L["ALERT_LEVEL_UP"]:format(level), COLORS.level)
        return
    end

    if event == "START_LOOT_ROLL" then
        -- 掷骰开始没有开关，始终显示
        local rollId = arg1
        local rollTime = 0
        if not IsSecret(arg2) then rollTime = tonumber(arg2) or 0 end
        local link
        -- 优先拿物品链接；拿不到就退回物品名；再不行显示问号
        if type(GetLootRollItemLink) == "function" then
            local ok, itemLink = pcall(GetLootRollItemLink, rollId)
            if ok then link = itemLink end
        end
        if not link and type(GetLootRollItemInfo) == "function" then
            local ok, itemName = pcall(GetLootRollItemInfo, rollId)
            if ok then link = itemName end
        end
        link = link or "?"
        if IsSecret(link) then link = "?" end
        PushAlert(AP_L["ALERT_ROLL_STARTED"]:format(link, rollTime), COLORS.rollStart)
        return
    end

    if event == "CHAT_MSG_SYSTEM" then
        if not arg1 or IsSecret(arg1) or arg1 == "" then return end
        -- 公会成员上下线、接受任务不显示
        if IsMemberStatusText(arg1) or IsQuestAcceptedText(arg1) then return end
        if IsRollResultText(arg1) then
            -- 掷骰结果没有开关，始终显示
            PushAlert(arg1, COLORS.rollResult)
        elseif IsAppearanceText(arg1) then
            if IsCategoryOn("appearance") then PushAlert(arg1, COLORS.appearance) end
        else
            -- 系统消息没有开关，始终显示；掷骰结果和外观收藏仍受各自勾选控制
            PushAlert(arg1, COLORS.system)
        end
        return
    end

    if event == "CHAT_MSG_SKILL" then
        if not arg1 or IsSecret(arg1) or arg1 == "" then return end
        if IsProfessionText(arg1) then
            if IsCategoryOn("profession") then PushAlert(arg1, COLORS.profession) end
        elseif IsCategoryOn("skill") then
            PushAlert(arg1, COLORS.skill)
        end
        return
    end

    local def = SIMPLE_EVENTS[event]
    if def and (def.always or IsCategoryOn(def.cat)) then
        if not arg1 or IsSecret(arg1) or arg1 == "" then return end
        local line = def.author and FormatAuthor(arg2, arg1) or arg1
        PushAlert(line, def.color)
    end
end)

-- 有些事件在部分客户端不存在，注册失败就跳过，不能因此报错。
local EVENT_LIST = {
    "CHAT_MSG_LOOT", "CHAT_MSG_CURRENCY",
    "CHAT_MSG_RAID_WARNING", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_COMBAT_XP_GAIN", "CHAT_MSG_COMBAT_HONOR_GAIN", "CHAT_MSG_COMBAT_FACTION_CHANGE",
    "CHAT_MSG_ACHIEVEMENT", "CHAT_MSG_GUILD_ACHIEVEMENT",
    "CHAT_MSG_SKILL", "CHAT_MSG_SYSTEM",
    "START_LOOT_ROLL", "PLAYER_LEVEL_UP", "PLAYER_MONEY",
}
for _, eventName in ipairs(EVENT_LIST) do
    pcall(alertEvents.RegisterEvent, alertEvents, eventName)
end

-- ==========================================
-- 「聊天设定」下框：类别勾选
-- ==========================================
local lowerBox = AP_DanmakuLowerBox
local alertCheckBoxes = {}
local alertFadeSlider
local alertSizeSlider

if lowerBox then
    local title = lowerBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", lowerBox, "TOPLEFT", 10, -4)
    title:SetText(AP_L["ALERT_TITLE"])
    -- 和上面框的「聊天弹幕」同字号（20），两块标题看起来是一套的
    title:SetFont(title:GetFont(), 20, "")
    title:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])

    local subtitle = lowerBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    -- 固定在标题下方，不再跟着滑条文字走，避免和 20 号大标题重叠
    subtitle:SetPoint("TOPLEFT", lowerBox, "TOPLEFT", 10, -40)
    subtitle:SetWidth(200)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetText(AP_L["ALERT_SUBTITLE"])
    subtitle:SetFont(subtitle:GetFont(), 12, "")
    subtitle:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])

    -- 自绘勾选框：Button 只负责 32×32 的方框点击，文字是独立的 FontString。
    -- 不用 ChatConfigCheckButtonTemplate，彻底避开模板里文字/点击区域互相串的问题。
    local function CreateAlertCheckBox(name, parent, x, y, label)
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

    -- 三列三行，行距 32：和复选框自身高度一致，上下行不会互相压住点击区域。
    -- 注意 catKey 要在每轮单独取一次，不能把 def 直接带进 OnClick——
    -- Lua 5.1 的循环变量是共用的，否则点哪个都会写到最后一个类别上。
    local COL_X = { 10, 128, 246 }
    for i, def in ipairs(CATEGORY_DEFS) do
        local catKey = def.key
        local col = (i - 1) % 3
        local row = math.floor((i - 1) / 3)
        local cb = CreateAlertCheckBox("AP_AlertCB" .. i, lowerBox,
            COL_X[col + 1], -97 - (row * 32), AP_L[def.label])
        cb:SetChecked(EnsureAlertDB().alerts[catKey] and true or false)
        cb:SetScript("OnClick", function(self)
            self:SetChecked(not self.checked)
            EnsureAlertDB().alerts[catKey] = self.checked
        end)
        alertCheckBoxes[catKey] = cb
    end

    -- 消失速度滑条：尺寸和上框「飞行时间 / 字体大小」两个滑条一致（宽 110、12 号字），
    -- 左快右慢，两端标出秒数，控制一行文字淡出要多久（5.5~9 秒）。
    alertFadeSlider = CreateFrame("Slider", "AP_AlertFadeSlider", lowerBox, "OptionsSliderTemplate")
    alertFadeSlider:SetPoint("TOPLEFT", lowerBox, "TOPLEFT", 232, -57)
    alertFadeSlider:SetWidth(110)
    alertFadeSlider:SetMinMaxValues(5.5, 9)
    alertFadeSlider:SetValueStep(0.5)
    alertFadeSlider:SetObeyStepOnDrag(true)
    _G[alertFadeSlider:GetName() .. "Low"]:SetText(AP_L["ALERT_FADE_FAST"])
    _G[alertFadeSlider:GetName() .. "High"]:SetText(AP_L["ALERT_FADE_SLOW"])
    _G[alertFadeSlider:GetName() .. "Text"]:SetText(AP_L["ALERT_FADE_LABEL"])
    for _, suffix in ipairs({ "Low", "High", "Text" }) do
        local fs = _G[alertFadeSlider:GetName() .. suffix]
        if fs then
            fs:SetFont(fs:GetFont(), 12, "")
            fs:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
        end
    end
    alertFadeSlider:SetValue(EnsureAlertDB().alertFade or FADE_SECONDS)
    alertFadeSlider:SetScript("OnValueChanged", function(self, value)
        if type(value) == "number" then
            local db = EnsureAlertDB()
            db.alertFade = value
            fadeSeconds = value
        end
    end)

    -- 关键信息字体大小滑条：独立于聊天弹幕的字号，范围 10~40 和弹幕一致，
    -- 拖动时已经显示的行也立刻跟着变。
    alertSizeSlider = CreateFrame("Slider", "AP_AlertSizeSlider", lowerBox, "OptionsSliderTemplate")
    alertSizeSlider:SetPoint("TOPLEFT", lowerBox, "TOPLEFT", 232, -113)
    alertSizeSlider:SetWidth(110)
    alertSizeSlider:SetMinMaxValues(10, 40)
    alertSizeSlider:SetValueStep(2)
    alertSizeSlider:SetObeyStepOnDrag(true)
    _G[alertSizeSlider:GetName() .. "Low"]:SetText(AP_L["ALERT_SIZE_SMALL"])
    _G[alertSizeSlider:GetName() .. "High"]:SetText(AP_L["ALERT_SIZE_LARGE"])
    _G[alertSizeSlider:GetName() .. "Text"]:SetText(AP_L["ALERT_SIZE_LABEL"])
    for _, suffix in ipairs({ "Low", "High", "Text" }) do
        local fs = _G[alertSizeSlider:GetName() .. suffix]
        if fs then
            fs:SetFont(fs:GetFont(), 12, "")
            fs:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
        end
    end
    alertSizeSlider:SetValue(EnsureAlertDB().alertFontSize)
    alertSizeSlider:SetScript("OnValueChanged", function(self, value)
        if type(value) == "number" then
            EnsureAlertDB().alertFontSize = value
            AP_Alerts.RefreshFont()
        end
    end)

    -- 小字「仅隐藏聊天框时生效」固定在标题下方（创建时已设好），
    -- 不再跟随滑条文字，避免和 20 号大标题重叠。

    -- 最下面的预览按钮：收起 AP、循环播放测试消息；按 ESC 结束并回到 AP
    local previewBtn = CreateFrame("Button", nil, lowerBox, "UIPanelButtonTemplate")
    previewBtn:SetSize(120, 24)
    previewBtn:SetPoint("BOTTOM", lowerBox, "BOTTOM", 0, 8)
    previewBtn:SetText(AP_L["ALERT_PREVIEW"])
    previewBtn:SetScript("OnClick", StartAlertPreview)
end

-- 存档注入后按真实数据重刷勾选状态
local alertLoginFrame = CreateFrame("Frame")
alertLoginFrame:RegisterEvent("PLAYER_LOGIN")
alertLoginFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    -- 记录登录时的金币数，之后 PLAYER_MONEY 才能算出差额
    local moneyOk, money = pcall(GetMoney)
    if moneyOk and type(money) == "number" then lastMoney = money end

    local db = EnsureAlertDB()
    for key, cb in pairs(alertCheckBoxes) do
        cb:SetChecked(db.alerts[key] and true or false)
    end
    if alertFadeSlider then
        alertFadeSlider:SetValue(db.alertFade or FADE_SECONDS)
    end
    if alertSizeSlider then
        alertSizeSlider:SetValue(db.alertFontSize)
    end
    -- 恢复玩家在预览里拖好的提醒位置
    local pos = db.alertPos
    if pos and type(pos.x) == "number" and type(pos.y) == "number" then
        alertFrame:ClearAllPoints()
        alertFrame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos.x, pos.y)
    end
end)

-- ==========================================
-- 插件自身提示：接到「插件提示」类别
-- ==========================================
-- Emotes.lua 的 AP_EmoteUI.Notify 是插件对玩家说话的统一起点（声望、熟练度等）。
-- 声望和熟练度已经改为直接调用 AP_Alerts.Addon，不再显示在人物卡上方。
function AP_Alerts.Addon(text, r, g, b)
    if not text or text == "" then return end
    -- 插件提示没有开关，始终显示
    PushAlert(text, { r or 0.55, g or 1.00, b or 0.55 })
end
