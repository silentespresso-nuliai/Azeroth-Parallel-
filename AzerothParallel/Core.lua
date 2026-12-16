-- ==========================================
-- Core.lua: 核心框架与公共资源（翻开的冒险日记）
-- ==========================================

-- ------------------------------------------
-- 多语言：根据客户端语言挑选 Locales 里的文本表
-- ------------------------------------------
-- 小白说明：
--   语言文件由 .toc 提前加载好，放进 AP_Locales 书架里（见 Locales/Locales.lua）。
--   这里只做一件事：问客户端“你是什么语言”，然后把 AP_L 指向对应文本表。
--   查表时套了一层“自动回退”：
--     当前语言没有的键 → 找 enUS → 还没有就把键名原样显示。
--   这样补翻译期间也不会出现 nil 导致 SetText 报错。
local function ApplyClientLocale()
    local clientLocale = (type(GetLocale) == "function" and GetLocale()) or "enUS"
    -- 英文客户端用英文；其他客户端（含 zhCN / zhTW）一律用简体中文。
    -- 客户端在 Lua 文件执行完之后才注入 SavedVariables，所以这里读不到
    -- 「玩家自选语言」的存档；详见引继.md 的语言说明。
    local useEnglish = clientLocale:sub(1, 2) == "en"

    AP_UseEnglish = useEnglish
    AP_LocaleCode = useEnglish and "enUS" or "zhCN"

    local fallback = (AP_Locales and (AP_Locales.enUS or AP_Locales.zhCN)) or {}
    local selected = (AP_Locales and AP_Locales[AP_LocaleCode]) or fallback

    AP_L = setmetatable({}, {
        __index = function(_, key)
            local value = selected[key]
            if value == nil then value = fallback[key] end
            if value == nil then return key end
            return value
        end,
    })
end
ApplyClientLocale()

AP_DB = AP_DB or {}

-- ------------------------------------------
-- 角色隔离（小白版）：
--   同一账号下可能有多个角色，命运抉择、职业流派、核心培养都按角色分开存。
--   现在用「GUID」作为 key：删除角色再建同名角色，GUID 不同，不会继承旧数据。
--   AP_DB.fate / AP_DB.flavor / AP_DB.spotlight 只是“当前角色指针”。
-- ------------------------------------------
local function GetCharNameKey()
    local realm = (GetRealmName and GetRealmName()) or "?"
    local name = UnitName("player") or "?"
    return realm .. "-" .. name
end

local function GetCharKey()
    local guid = UnitGUID and UnitGUID("player")
    if guid and guid ~= "" then
        return "GUID-" .. guid
    end
    -- 极少数老客户端没有 UnitGUID，退回「服务器-角色名」
    return GetCharNameKey()
end

-- 把当前角色的数据绑定到 AP_DB.fate / flavor / spotlight。
-- 如果这是从旧版「服务器-角色名」key 升级上来的第一次登录，
-- 会把旧 key 的整份数据搬到 GUID key，再删掉旧 key。
local function BindCharData(allowMigrate)
    AP_DB.charData = AP_DB.charData or {}
    local key = GetCharKey()
    local legacyKey = GetCharNameKey()

    -- 只在登录事件里迁移：文件加载时 UnitName / UnitGUID
    -- 可能分别属于不同的角色，拿它们拼 key 会搬错数据。
    if allowMigrate
        and key ~= legacyKey
        and not AP_DB.charData[key]
        and AP_DB.charData[legacyKey] then
        AP_DB.charData[key] = AP_DB.charData[legacyKey]
        AP_DB.charData[legacyKey] = nil
    end

    local cd = AP_DB.charData[key]
    if not cd then
        cd = {}
        AP_DB.charData[key] = cd
    end
    cd.fate = cd.fate or {}
    cd.flavor = cd.flavor or {}
    cd.spotlight = cd.spotlight or {}

    AP_DB.fate = cd.fate
    AP_DB.flavor = cd.flavor
    AP_DB.spotlight = cd.spotlight
    return key
end

BindCharData()

-- 插件文件加载时 UnitName / UnitGUID 可能还没准备好；
-- 登录事件里再绑定一次，以登录后的角色为准，并刷新各模块。
local rebindFrame = CreateFrame("Frame")
rebindFrame:RegisterEvent("PLAYER_LOGIN")
rebindFrame:SetScript("OnEvent", function()
    BindCharData(true)
    -- 登录后补跑职业流派的角色初始化，再按命运第五年记录修复流派
    if AP_FlavorManager and AP_FlavorManager.EnsureCharacterData then
        AP_FlavorManager.EnsureCharacterData()
    end
    if AP_FlavorManager and AP_FlavorManager.SyncFactionFromFate then
        AP_FlavorManager.SyncFactionFromFate()
    end
    -- 重新绑定到新角色后，让各模块立刻按新数据刷新，
    -- 否则界面上会继续留着上一个角色的满级称谓、声望和核心技能。
    if AP_FlavorUI and AP_FlavorUI.Refresh then AP_FlavorUI.Refresh() end
    if AP_Fate and AP_Fate.RefreshPending then AP_Fate.RefreshPending() end
    if AP_Spotlight and AP_Spotlight.RefreshCoreUI then AP_Spotlight.RefreshCoreUI() end
    if AP_EmoteUI and AP_EmoteUI.UpdateNameplate then AP_EmoteUI.UpdateNameplate() end
    if AP_EmoteUI and AP_EmoteUI.RefreshMiniLocks then AP_EmoteUI.RefreshMiniLocks() end
end)

AP_DB.danmaku = AP_DB.danmaku or {}

local MEDIA = "Interface\\AddOns\\AzerothParallel\\Media\\"

-- ------------------------------------------
-- 公共主题：书页是浅色羊皮纸，文字要用深色“墨水”色，
-- 别的模块（弹幕、社交、高光）想和书页统一，直接读这张表就行
-- ------------------------------------------
AP_Theme = {
    media   = MEDIA,
    ink     = { 0.20, 0.13, 0.06 },  -- 正文墨水（柔和深棕，避免发黑）
    inkSoft = { 0.34, 0.24, 0.13 },  -- 次要文字
    accent  = { 0.55, 0.15, 0.10 },  -- 强调色（暗红，用于标题、选中）
    cream   = { 1.00, 0.95, 0.82 },  -- 深色底上的浅色字
    line    = { 0.24, 0.15, 0.07 },  -- 分割线、描边
}
-- 方便给文字上色：AP_Theme.Paint(fontString, "ink" | "inkSoft" | "accent" | "cream")
function AP_Theme.Paint(fs, key)
    local c = AP_Theme[key or "ink"] or AP_Theme.ink
    fs:SetTextColor(c[1], c[2], c[3])
end

-- ------------------------------------------
-- 主窗口：一本书
-- ------------------------------------------
local BOOK_W, BOOK_H = 1024, 798
local TEX_SIZE = 1024 -- 书图 TGA 的画布大小（书在左上角）

AP_MainFrame = CreateFrame("Frame", "AP_MainFrame", UIParent)
AP_MainFrame:SetSize(BOOK_W, BOOK_H)
AP_MainFrame:SetPoint("CENTER")
AP_MainFrame:SetMovable(true)
AP_MainFrame:EnableMouse(true)
AP_MainFrame:SetClampedToScreen(true)
AP_MainFrame:RegisterForDrag("LeftButton")
AP_MainFrame:SetScript("OnDragStart", AP_MainFrame.StartMoving)
AP_MainFrame:SetScript("OnDragStop", AP_MainFrame.StopMovingOrSizing)
AP_MainFrame:Hide()
tinsert(UISpecialFrames, "AP_MainFrame") -- ESC 关闭

local bookArt = AP_MainFrame:CreateTexture(nil, "BACKGROUND")
bookArt:SetAllPoints()
bookArt:SetTexture(MEDIA .. "book\\Book_neutral.tga")
bookArt:SetTexCoord(0, BOOK_W / TEX_SIZE, 0, BOOK_H / TEX_SIZE)
-- 新书图本身已经是成品色调，不再额外压暗
bookArt:SetVertexColor(1, 1, 1)
AP_MainFrame.bookArt = bookArt

-- ------------------------------------------
-- 主题：书页外观可以切换
-- 每套主题先只管一张书底图；以后要加配色也在这里扩展。
-- ------------------------------------------
AP_Themes = {
    neutral = { name = AP_L["THEME_NEUTRAL"], book = "book\\Book_neutral.tga", portraitY = 0 },
    good    = { name = AP_L["THEME_GOOD"], book = "book\\Book_good.tga", portraitY = 0 },
    evil    = { name = AP_L["THEME_EVIL"], book = "book\\Book_evil.tga", portraitY = 25 },
}
local THEME_ORDER = { "neutral", "good", "evil" }

function AP_ApplyTheme(key)
    local t = AP_Themes[key] or AP_Themes.neutral
    if AP_DB then
        AP_DB.ui = AP_DB.ui or {}
        AP_DB.ui.theme = key
    end
    if AP_MainFrame and AP_MainFrame.bookArt then
        AP_MainFrame.bookArt:SetTexture(MEDIA .. t.book)
        AP_MainFrame.bookArt:SetTexCoord(0, BOOK_W / TEX_SIZE, 0, BOOK_H / TEX_SIZE)
        AP_MainFrame.bookArt:SetVertexColor(1, 1, 1)
    end
    -- 核心培养的“尚未解锁”锁层也要跟着换
    if AP_FateCoreLockBg then
        AP_FateCoreLockBg:SetTexture(MEDIA .. t.book)
        AP_FateCoreLockBg:SetTexCoord(0, BOOK_W / TEX_SIZE, 0, BOOK_H / TEX_SIZE)
    end
    -- 不同主题的圆环位置略有差异，允许主题单独微调头像高度
    if AP_ApplyPortraitOffset then AP_ApplyPortraitOffset(t.portraitY or 0) end
    -- 设定页的「书页主题」按钮文字也跟着当前主题走。
    -- 插件加载时按钮还没创建，所以这里先判断函数是否存在。
    if AP_RefreshThemeButton then AP_RefreshThemeButton() end
    return t
end

AP_ApplyTheme((AP_DB and AP_DB.ui and AP_DB.ui.theme) or "neutral")

-- 旧的书页花纹框线已停用，相关贴图和代码一并移除

-- 兼容旧代码：以前的 BasicFrameTemplate 带有 TitleBg / title / CloseButton，
-- 其他文件如果引用过，这里给出隐藏的替身，避免报 nil
AP_MainFrame.TitleBg = AP_MainFrame:CreateTexture(nil, "BACKGROUND")
AP_MainFrame.TitleBg:Hide()
AP_MainFrame.title = AP_MainFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
AP_MainFrame.title:SetText(AP_L["ADDON_TITLE"])
AP_MainFrame.title:Hide()

-- 右上角关闭按钮已按需求隐藏：默认用 ESC 关闭（上面已登记 UISpecialFrames）
local closeBtn = CreateFrame("Button", nil, AP_MainFrame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", AP_MainFrame, "TOPRIGHT", 6, 6)
closeBtn:SetFrameLevel(AP_MainFrame:GetFrameLevel() + 40)
closeBtn:Hide()
AP_MainFrame.CloseButton = closeBtn

-- ------------------------------------------
-- 页签 = 从书底垂下来的四条彩色书签
-- 回到最初的样式：左侧垂下、每行两个字竖排，选中/悬停时向下拉出一截。
-- ------------------------------------------
AP_Tabs = {}
AP_Panels = {}
-- 视觉顺序 → 实际面板号：核心培养（面板 4）排第三，灵魂武器（面板 3）排最后
local tabPage = { 1, 2, 4, 3 }
local tabNames = {
    AP_L["TAB_SETTINGS"], AP_L["TAB_FLAVOR"], AP_L["TAB_CORE"], AP_L["TAB_WEAPON"],
}
local tabLabels = {
    AP_L["TAB_SETTINGS_LABEL"], AP_L["TAB_FLAVOR_LABEL"],
    AP_L["TAB_CORE_LABEL"], AP_L["TAB_WEAPON_LABEL"],
}
local tabColors = {
    { 0.55, 0.30, 0.62 }, -- 紫：设定
    { 0.78, 0.40, 0.14 }, -- 橙：职业流派
    { 0.45, 0.48, 0.18 }, -- 绿：核心培养
    { 0.24, 0.42, 0.58 }, -- 蓝：灵魂武器
}

local TAB_W, TAB_H = 46, 104
local TAB_TUCK = 120        -- 丝带插进书里的长度（整体比原来上移一个书签高）
local TAB_POP_SELECTED = 24 -- 选中的丝带多垂下多少
local TAB_POP_HOVER = 6
-- 槽位：设定固定在左 1；点中的主书签去左 2；其余按顺序放到右下三个槽位。
local TAB_X_LEFT1 = 118
local TAB_X_LEFT2 = 172
local TAB_X_RIGHT = { 780, 834, 888 }

-- Ribbon.tga 原始缺口在左；旋转 90° 后缺口朝下
local ROT_UL_X, ROT_UL_Y, ROT_LL_X, ROT_LL_Y, ROT_UR_X, ROT_UR_Y, ROT_LR_X, ROT_LR_Y = 1, 0, 0, 0, 1, 1, 0, 1

local function ApplyTabLayout(tab)
    local pop = 0
    if tab.pageIndex == 1 then
        -- 设定固定在默认的下垂位置，切到别的页时也不回缩
        pop = TAB_POP_SELECTED
    elseif tab.isSelected then
        pop = TAB_POP_SELECTED
    elseif tab.isHover then
        pop = TAB_POP_HOVER
    end
    tab:ClearAllPoints()
    tab:SetPoint("TOP", AP_MainFrame, "BOTTOMLEFT", tab.x or TAB_X_LEFT1, TAB_TUCK - pop + (tab.yOffset or 0))
    tab.body:SetAlpha(tab.isSelected and 1 or 0.9)
end

local function SelectTab(index)
    -- 每次进入核心页都重新判定一次锁层，避免清空存档后仍显示旧内容
    if index == 4 and AP_RefreshCoreLock then AP_RefreshCoreLock() end
    -- 进入灵魂武器页时重算待选，18/19 级要看流派称谓等级
    if index == 3 and AP_Fate and AP_Fate.RefreshPending then AP_Fate.RefreshPending() end
    -- 每次进入设定页，右页子书签都回到第一个「命运抉择」
    if index == 1 and AP_SelectSettingsTab then AP_SelectSettingsTab("fate") end
    -- 「书页主题」按钮只存在于设定页左页，而且只给调试身份用。
    -- 每次进入设定页刷新一次，普通玩家始终看不到这个按钮。
    if index == 1 and AP_RefreshThemeButton then AP_RefreshThemeButton() end

    -- 职业流派书签 5 级才解锁；没到等级时点了只提示，不切页
    if index == 2 then
        local level = (UnitLevel and UnitLevel("player")) or 1
        if level < 5 then
            print("|cffffd700[AP]|r " .. AP_L["HINT_FLAVOR_LOCKED"])
            return
        end

        -- 每次进入职业流派页都回到自己的主流派，不保留上次预览。
        -- 页内的流派预览按钮仍然有效，只有重新进入这一页时才重置。
        if AP_DB and AP_DB.flavor
            and AP_DB.flavor.currentClass and AP_DB.flavor.currentFaction then
            AP_DB.flavor.previewClass = AP_DB.flavor.currentClass
            AP_DB.flavor.previewFaction = AP_DB.flavor.currentFaction
            -- 进入职业流派页时，主流派默认显示技能熟练度（称谓典籍）
            if AP_FlavorUI and AP_FlavorUI.EnterPage then
                AP_FlavorUI.EnterPage()
            elseif AP_FlavorUI and AP_FlavorUI.Refresh then
                AP_FlavorUI.Refresh()
            end
        end
    end

    -- 核心培养书签第十五年才解锁；未解锁时照常进入并显示占位，
    -- 但聊天框也给一句提示，和职业流派书签保持一致
    if index == 4 then
        local level = (UnitLevel and UnitLevel("player")) or 1
        local unlocked = level >= 15
            and AP_DB.fate and AP_DB.fate.choices and AP_DB.fate.choices[15]
        if not unlocked then
            print("|cffffd700[AP]|r " .. AP_L["HINT_CORE_LOCKED"])
        end
    end

    -- 记住最后停留的页签，下次 /AP 打开时回到这一页
    AP_DB.ui = AP_DB.ui or {}
    AP_DB.ui.lastTab = index

    -- 花纹框线已按需求停用：Deco 文件仍然保留，不再跟随页签切换

    for i = 1, #AP_Tabs do
        local tab = AP_Tabs[i]
        local pageIndex = tabPage[i] or i
        tab.isSelected = (pageIndex == index)
        -- 设定固定左 1；当前页若不是设定就去左 2；
        -- 其余按各自的固定槽位留在右下，选中某个后不会往前挤。
        if pageIndex == 1 then
            tab.x = TAB_X_LEFT1
            tab.yOffset = 0
        elseif pageIndex == index then
            tab.x = TAB_X_LEFT2
            tab.yOffset = 0
        else
            tab.x = TAB_X_RIGHT[i - 1] or TAB_X_RIGHT[#TAB_X_RIGHT]
            tab.yOffset = -10 -- 右下三个再往下一点
        end
        ApplyTabLayout(tab)

        if pageIndex == index then
            AP_Panels[pageIndex]:Show()
        else
            AP_Panels[pageIndex]:Hide()
        end
    end

    -- 顶部正中徽章里的角色头像只在「设定 → 命运抉择」时显示
    if AP_UpdateFatePortrait then AP_UpdateFatePortrait() end
end

-- 给其他模块（例如称谓典籍里的“前往核心培养”按钮）切页用
AP_SelectTab = SelectTab

for i = 1, 4 do
    local pageIndex = tabPage[i] or i
    local c = tabColors[i]
    local tab = CreateFrame("Button", "AP_Tab" .. i, AP_MainFrame)
    tab:SetSize(TAB_W, TAB_H)
    tab:SetFrameLevel(AP_MainFrame:GetFrameLevel() + 50)
    tab.x = TAB_X_LEFT1
    tab.tabName = tabNames[i]
    tab.pageIndex = pageIndex

    -- 阴影
    local shadow = tab:CreateTexture(nil, "BACKGROUND")
    shadow:SetTexture(MEDIA .. "book\\Ribbon.tga")
    shadow:SetTexCoord(ROT_UL_X, ROT_UL_Y, ROT_LL_X, ROT_LL_Y, ROT_UR_X, ROT_UR_Y, ROT_LR_X, ROT_LR_Y)
    shadow:SetVertexColor(0, 0, 0, 0.4)
    shadow:SetPoint("TOPLEFT", tab, "TOPLEFT", 3, -3)
    shadow:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 3, -3)

    -- 丝带
    local body = tab:CreateTexture(nil, "ARTWORK")
    body:SetTexture(MEDIA .. "book\\Ribbon.tga")
    body:SetTexCoord(ROT_UL_X, ROT_UL_Y, ROT_LL_X, ROT_LL_Y, ROT_UR_X, ROT_UR_Y, ROT_LR_X, ROT_LR_Y)
    body:SetAllPoints()
    body:SetVertexColor(c[1], c[2], c[3])
    tab.body = body

    -- 悬停提亮
    local hl = tab:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(MEDIA .. "book\\Ribbon.tga")
    hl:SetTexCoord(ROT_UL_X, ROT_UL_Y, ROT_LL_X, ROT_LL_Y, ROT_UR_X, ROT_UR_Y, ROT_LR_X, ROT_LR_Y)
    hl:SetAllPoints()
    hl:SetVertexColor(1, 1, 1, 0.3)
    hl:SetBlendMode("ADD")

    -- 文字：每行两个字，竖着排
    local label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("CENTER", 0, 2)
    label:SetJustifyH("CENTER")
    label:SetSpacing(2)
    label:SetText(tabLabels[i])
    local fontPath = label:GetFont()
    -- 中文每行两个字，14 号正好；英文单词更长，缩到 12 号避免超出丝带宽度
    label:SetFont(fontPath, AP_UseEnglish and 12 or 14, "OUTLINE")
    label:SetTextColor(1, 0.96, 0.86)
    tab.label = label

    tab:SetScript("OnEnter", function(self)
        self.isHover = true; ApplyTabLayout(self)
    end)
    tab:SetScript("OnLeave", function(self)
        self.isHover = false; ApplyTabLayout(self)
    end)
    tab:SetScript("OnClick", function() SelectTab(pageIndex) end)
    AP_Tabs[i] = tab
    ApplyTabLayout(tab)

    -- 每一页：覆盖整本书，左右两页是透明的容器（书页的底图由 Book.tga 统一提供）
    local panel = CreateFrame("Frame", "AP_Panel" .. i, AP_MainFrame)
    panel:SetAllPoints(AP_MainFrame)
    AP_Panels[i] = panel

    local left = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    left:SetSize(400, 540)
    left:SetPoint("TOPLEFT", 95, -130)
    panel.LeftPage = left

    local right = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    right:SetSize(400, 540)
    right:SetPoint("TOPRIGHT", -95, -130)
    panel.RightPage = right
end

-- 所有页面整体下移 2.5 行（50px）：设定页和职业流派页在基础位置再往下
AP_Panels[1].LeftPage:SetPoint("TOPLEFT", 95, -150)
AP_Panels[1].RightPage:SetPoint("TOPRIGHT", -95, -150)
AP_Panels[2].LeftPage:SetPoint("TOPLEFT", 95, -150)
AP_Panels[2].RightPage:SetPoint("TOPRIGHT", -95, -150)
-- 核心培养右页整体往右两个字宽（28px）、同样下移
AP_Panels[4].RightPage:SetPoint("TOPRIGHT", -67, -150)

-- ==========================================
-- 设定页左页：插件简介 / 版本 / 作者 / 链接
-- 原来的四个入口按钮已由 Danmaku.lua 统一隐藏（右页顶部的分页按钮已经承担导航）
-- ==========================================
local aboutPage = AP_Panels[1].LeftPage

-- 作者/联系方式区块的签名：用于检测有人改写作者、声明或链接。
-- 如果以后自己改了下面 BRAND 里的内容，用 /AP brand 取新签名，替换 BRAND_SIGNATURE。
local BRAND = {
    author = "怒里哀",
    statement = "原创声明：本插件为「怒里哀」原创作品，仅供角色扮演娱乐使用。未经作者许可请勿用于商业售卖或付费整合包",
    nga = "https://bbs.nga.cn/read.php?tid=47965408",
    xhs = "https://xhslink.cn/o/6OToP5OQrkn",
}
local BRAND_SALT = "AP-nuliai-2026"
local BRAND_SIGNATURE = "3825f805"

local function BrandHash(text)
    local h = 5381
    for i = 1, #text do
        h = (h * 33 + text:byte(i)) % 2147483647
    end
    return string.format("%08x", h)
end

local function GetBrandSignature()
    local text = table.concat({
        BRAND.author, BRAND.statement, BRAND.nga, BRAND.xhs, BRAND_SALT,
    }, "|")
    return BrandHash(text)
end

-- 被篡改时显示在左页顶部的红字（软警告，不破坏插件功能）
local brandWarning = aboutPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
brandWarning:SetPoint("TOP", aboutPage, "TOP", 0, -2)
brandWarning:SetWidth(360)
brandWarning:SetJustifyH("CENTER")
brandWarning:SetFont(brandWarning:GetFont(), 11, "")
brandWarning:SetTextColor(0.78, 0.08, 0.08)
brandWarning:SetText("")
brandWarning:Hide()

local aboutTitle = aboutPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
aboutTitle:SetPoint("TOP", aboutPage, "TOP", 0, -24)
aboutTitle:SetText(AP_L["ABOUT_TITLE"])
aboutTitle:SetFont(aboutTitle:GetFont(), 26, "OUTLINE")
AP_Theme.Paint(aboutTitle, "accent")

local aboutSub = aboutPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
aboutSub:SetPoint("TOP", aboutTitle, "BOTTOM", 0, -4)
aboutSub:SetText(AP_L["ABOUT_SUB"])
aboutSub:SetFont(aboutSub:GetFont(), 13, "")
AP_Theme.Paint(aboutSub, "inkSoft")

local aboutIntro = aboutPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
aboutIntro:SetPoint("TOP", aboutSub, "BOTTOM", 0, -18)
aboutIntro:SetWidth(330)
aboutIntro:SetJustifyH("LEFT")
aboutIntro:SetSpacing(3)
aboutIntro:SetFont(aboutIntro:GetFont(), 14, "")
aboutIntro:SetText(AP_L["ABOUT_INTRO"])
AP_Theme.Paint(aboutIntro, "ink")

-- 表情动作卡总开关：从右页「表情动作」分页移到这里，居左
-- 和上面的介绍文字之间空一行，避免两段话紧贴着开关
local emoteCardToggle = CreateFrame("CheckButton", "AP_AboutEmoteCardToggle", aboutPage, "ChatConfigCheckButtonTemplate")
emoteCardToggle:SetPoint("TOPLEFT", aboutIntro, "BOTTOMLEFT", 0, -26)
local emoteCardToggleText = _G[emoteCardToggle:GetName() .. "Text"]
emoteCardToggleText:SetText(AP_L["TOGGLE_EMOTE_CARD"])
emoteCardToggleText:SetFont(emoteCardToggleText:GetFont(), 13, "")
emoteCardToggleText:SetTextColor(0.08, 0.42, 0.08)
emoteCardToggle:SetChecked(false)
emoteCardToggle:SetScript("OnClick", function(self)
    if AP_EmoteUI then
        if self:GetChecked() then AP_EmoteUI.Show() else AP_EmoteUI.Hide() end
    end
end)

-- 正面形象总开关：原来的「正面形象」分页取消，勾选项搬到左页这里。
-- 用绿色字和「开启人物微型卡片」保持一致，一眼看出都是表情卡相关开关。
local aboutModelToggle = CreateFrame("CheckButton", "AP_ModelToggle", aboutPage, "ChatConfigCheckButtonTemplate")
aboutModelToggle:SetPoint("TOPLEFT", emoteCardToggle, "BOTTOMLEFT", 0, -2)
local aboutModelToggleText = _G[aboutModelToggle:GetName() .. "Text"]
aboutModelToggleText:SetText(AP_L["TOGGLE_MODEL"])
aboutModelToggleText:SetFont(aboutModelToggleText:GetFont(), 13, "")
aboutModelToggleText:SetTextColor(0.08, 0.42, 0.08)
aboutModelToggle:SetChecked(false)
aboutModelToggle:SetScript("OnClick", function(self)
    -- 存档还没注入时先兜底建表，避免点到空值报错
    AP_DB = AP_DB or {}
    AP_DB.emote = AP_DB.emote or {}
    AP_DB.emote.showModel = self:GetChecked() and true or false
    if AP_EmoteUI and AP_EmoteUI.RefreshModel then AP_EmoteUI.RefreshModel() end
end)

-- 聊天弹幕总开关：关掉后弹幕不再接收，右缘的聊天弹幕书签也会淡化、不可点击。
local aboutDanmakuToggle = CreateFrame("CheckButton", "AP_AboutDanmakuToggle", aboutPage, "ChatConfigCheckButtonTemplate")
aboutDanmakuToggle:SetPoint("TOPLEFT", aboutModelToggle, "BOTTOMLEFT", 0, -2)
local aboutDanmakuToggleText = _G[aboutDanmakuToggle:GetName() .. "Text"]
aboutDanmakuToggleText:SetText(AP_L["TOGGLE_DANMAKU"])
aboutDanmakuToggleText:SetFont(aboutDanmakuToggleText:GetFont(), 13, "")
aboutDanmakuToggleText:SetTextColor(0.08, 0.42, 0.08)
aboutDanmakuToggle:SetChecked(false)
aboutDanmakuToggle:SetScript("OnClick", function(self)
    if AP_SetDanmakuEnabled then AP_SetDanmakuEnabled(self:GetChecked()) end
end)

-- 隐藏聊天框：勾上后把暴雪主聊天窗口连同输入框、页签一起藏起来，把屏幕让给弹幕。
-- 括号里的「关键信息提醒」以后再做，目前这个开关只负责隐藏，不做提示。
local aboutHideChatToggle = CreateFrame("CheckButton", "AP_AboutHideChatToggle", aboutPage, "ChatConfigCheckButtonTemplate")
aboutHideChatToggle:SetPoint("TOPLEFT", aboutDanmakuToggle, "BOTTOMLEFT", 0, -2)
local aboutHideChatToggleText = _G[aboutHideChatToggle:GetName() .. "Text"]
aboutHideChatToggleText:SetText(AP_L["TOGGLE_HIDE_CHAT"])
aboutHideChatToggleText:SetFont(aboutHideChatToggleText:GetFont(), 13, "")
aboutHideChatToggleText:SetTextColor(0.08, 0.42, 0.08)
aboutHideChatToggle:SetChecked(false)
aboutHideChatToggle:SetScript("OnClick", function(self)
    if AP_SetHideChatFrame then AP_SetHideChatFrame(self:GetChecked()) end
end)

-- 书页主题切换：中立 / 善良 / 邪恶
-- 这是作者调试用的隐藏按钮；不再单独占一行，挪到「开启聊天弹幕」右侧，
-- 这样分割线可以直接贴在最后一个开关下面，整块信息往上提。
local themeBtn = CreateFrame("Button", "AP_ThemeButton", aboutPage, "UIPanelButtonTemplate")
themeBtn:SetSize(150, 24)
themeBtn:SetPoint("LEFT", aboutDanmakuToggle, "LEFT", 190, 0)
-- 抬高一层：左页后来创建的开关和文字不会盖住这个按钮
themeBtn:SetFrameLevel(aboutPage:GetFrameLevel() + 10)
function AP_RefreshThemeButton()
    -- 主题切换是作者调试用的功能：只有 /AP admin 调试身份开启时才显示，
    -- 普通玩家只能看到当前主题，不能自己切换。
    local isAdmin = AP_DB and AP_DB.fate and AP_DB.fate.admin
    themeBtn:SetShown(isAdmin and true or false)
    local key = (AP_DB and AP_DB.ui and AP_DB.ui.theme) or "neutral"
    local t = AP_Themes[key] or AP_Themes.neutral
    themeBtn:SetText(AP_L["THEME_BUTTON"]:format(t.name))
end
themeBtn:SetScript("OnClick", function()
    local key = (AP_DB and AP_DB.ui and AP_DB.ui.theme) or "neutral"
    local idx = 1
    for i, k in ipairs(THEME_ORDER) do
        if k == key then idx = i end
    end
    AP_ApplyTheme(THEME_ORDER[idx % #THEME_ORDER + 1])
    AP_RefreshThemeButton()
end)
AP_RefreshThemeButton()

-- 分割线：紧贴最后一个开关下面，后面的版本/作者信息自动跟着上移
local aboutLine = aboutPage:CreateTexture(nil, "ARTWORK")
aboutLine:SetSize(330, 1)
aboutLine:SetPoint("TOPLEFT", aboutHideChatToggle, "BOTTOMLEFT", 0, -8)
aboutLine:SetTexture("Interface\\Buttons\\WHITE8x8")
aboutLine:SetVertexColor(AP_Theme.line[1], AP_Theme.line[2], AP_Theme.line[3], 0.6)

-- 版本号优先从 toc 读取，读不到就用当前版本兜底
local addonVersion = "1.0.0-beta.17"
if C_AddOns and C_AddOns.GetAddOnMetadata then
    local ok, v = pcall(C_AddOns.GetAddOnMetadata, "AzerothParallel", "Version")
    if ok and v then addonVersion = v end
elseif GetAddOnMetadata then
    local ok, v = pcall(GetAddOnMetadata, "AzerothParallel", "Version")
    if ok and v then addonVersion = v end
end

local aboutVersion = aboutPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
aboutVersion:SetPoint("TOP", aboutLine, "BOTTOM", 0, -6)
aboutVersion:SetText(AP_L["VERSION"]:format(addonVersion))
aboutVersion:SetFont(aboutVersion:GetFont(), 13, "")
AP_Theme.Paint(aboutVersion, "inkSoft")

local aboutAuthor = aboutPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
aboutAuthor:SetPoint("TOP", aboutVersion, "BOTTOM", 0, -4)
aboutAuthor:SetText(AP_L["AUTHOR"]:format(BRAND.author))
aboutAuthor:SetFont(aboutAuthor:GetFont(), 13, "")
AP_Theme.Paint(aboutAuthor, "inkSoft")

local aboutStatement = aboutPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
aboutStatement:SetPoint("TOP", aboutAuthor, "BOTTOM", 0, -10)
aboutStatement:SetWidth(330)
aboutStatement:SetJustifyH("LEFT")
aboutStatement:SetSpacing(4)
aboutStatement:SetFont(aboutStatement:GetFont(), 12, "")
aboutStatement:SetText(BRAND.statement)
AP_Theme.Paint(aboutStatement, "inkSoft")

-- 点击链接：弹出自己的小窗，里面的网址可选中复制
-- （魔兽不允许插件直接打开浏览器；StaticPopup 的 EditBox 在部分客户端会显示空文本，所以自建）
local copyPopup = CreateFrame("Frame", "AP_CopyPopup", UIParent, "BackdropTemplate")
copyPopup:SetSize(440, 158)
copyPopup:SetPoint("CENTER")
copyPopup:SetFrameStrata("DIALOG")
copyPopup:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
copyPopup:SetBackdropColor(0.88, 0.82, 0.70, 0.98)
copyPopup:SetBackdropBorderColor(0.35, 0.22, 0.10, 1)
copyPopup:EnableMouse(true)
copyPopup:Hide()
tinsert(UISpecialFrames, "AP_CopyPopup")

local copyTitle = copyPopup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
copyTitle:SetPoint("TOP", 0, -14)
copyTitle:SetText(AP_L["COPY_TITLE"])
copyTitle:SetFont(copyTitle:GetFont(), 18, "")
AP_Theme.Paint(copyTitle, "accent")

local copyBox = CreateFrame("EditBox", nil, copyPopup, "BackdropTemplate")
copyBox:SetSize(390, 28)
copyBox:SetPoint("TOP", copyTitle, "BOTTOM", 0, -12)
copyBox:SetAutoFocus(false)
copyBox:SetFontObject("GameFontNormal")
copyBox:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
copyBox:SetTextInsets(6, 6, 0, 0)
copyBox:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 8,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
copyBox:SetBackdropColor(0.97, 0.94, 0.86, 1)
copyBox:SetBackdropBorderColor(0.45, 0.30, 0.14, 1)
copyBox:SetScript("OnEscapePressed", function(self)
    self:ClearFocus()
    copyPopup:Hide()
end)
copyBox:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
    copyPopup:Hide()
end)

local copyHint = copyPopup:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
copyHint:SetPoint("TOP", copyBox, "BOTTOM", 0, -8)
copyHint:SetText(AP_L["COPY_HINT"])
copyHint:SetFont(copyHint:GetFont(), 12, "")
AP_Theme.Paint(copyHint, "inkSoft")

local copyClose = CreateFrame("Button", nil, copyPopup, "UIPanelButtonTemplate")
copyClose:SetSize(90, 24)
copyClose:SetPoint("BOTTOM", 0, 14)
copyClose:SetText(AP_L["CLOSE"])
copyClose:SetScript("OnClick", function() copyPopup:Hide() end)

copyPopup:SetScript("OnHide", function() copyBox:ClearFocus() end)

local function ShowCopyPopup(url)
    copyPopup:Show()
    copyBox:SetText(url or "")
    copyBox:SetFocus()
    copyBox:HighlightText()
end

local LINK_COLOR = { 0.12, 0.32, 0.58 }
local LINK_HOVER = { 0.20, 0.46, 0.78 }

local function CreateCopyLink(label, url, anchor, yOffset)
    local btn = CreateFrame("Button", nil, aboutPage)
    btn:SetSize(330, 22)
    btn:SetPoint("TOP", anchor, "BOTTOM", 0, yOffset)

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("LEFT", btn, "LEFT", 0, 0)
    fs:SetWidth(330)
    fs:SetJustifyH("LEFT")
    fs:SetFont(fs:GetFont(), 12, "")
    fs:SetText(label .. "：" .. url)
    fs:SetTextColor(LINK_COLOR[1], LINK_COLOR[2], LINK_COLOR[3])

    btn:SetScript("OnEnter", function(self)
        fs:SetTextColor(LINK_HOVER[1], LINK_HOVER[2], LINK_HOVER[3])
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(AP_L["TOOLTIP_CLICK_COPY"], 1, 1, 1)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(self)
        fs:SetTextColor(LINK_COLOR[1], LINK_COLOR[2], LINK_COLOR[3])
        GameTooltip:Hide()
    end)
    btn:SetScript("OnClick", function()
        ShowCopyPopup(url)
    end)
    return btn
end

local ngaLink = CreateCopyLink("NGA", BRAND.nga, aboutStatement, -12)
local xhsLink = CreateCopyLink("XHS", BRAND.xhs, ngaLink, -2)

-- 给 Fate.lua 用：抉择记录的滚动区底边要和这条 XHS 链接底边对齐
AP_AboutXhsLink = xhsLink

-- 软防伪：签名不匹配时只警告，不影响插件功能
local function CheckBrand()
    if GetBrandSignature() ~= BRAND_SIGNATURE then
        brandWarning:SetText(AP_L["BRAND_WARNING"])
        brandWarning:Show()
        print("|cffff2020[AP]|r " .. AP_L["BRAND_WARNING_PRINT"])
    end
end
CheckBrand()

-- 首次进入默认打开职业流派页；没到 5 级时先停在设定页
SelectTab(((UnitLevel and UnitLevel("player")) or 1) >= 5 and 2 or 1)

-- 书签解锁状态：流派 5 级解锁，核心技能等第十五年命运抉择
function AP_RefreshFlavorTabLock()
    local level = (UnitLevel and UnitLevel("player")) or 1
    -- 5 级之后还要真的选过第五年流派；清空全部抉择后会重新淡化。
    local hasFactionChoice = AP_DB and AP_DB.fate and (AP_DB.fate.factionChosen
        or (AP_DB.fate.choices and AP_DB.fate.choices[5]))
    local flavorLocked = level < 5 or not hasFactionChoice
    -- 灵魂武器：第十年拿到武器才算解锁
    local weaponUnlocked = AP_DB.fate and AP_DB.fate.weapon
    local coreUnlocked = level >= 15
        and AP_DB.fate and AP_DB.fate.choices and AP_DB.fate.choices[15]
    for i = 1, #AP_Tabs do
        local tab = AP_Tabs[i]
        if tab.pageIndex == 2 then
            tab:SetAlpha(flavorLocked and 0.45 or 1)
        elseif tab.pageIndex == 3 then
            -- 灵魂武器没解锁时，和核心培养一样淡化
            tab:SetAlpha(weaponUnlocked and 1 or 0.45)
        elseif tab.pageIndex == 4 then
            tab:SetAlpha(coreUnlocked and 1 or 0.45)
        end
    end
    -- 核心页不拦入口，未解锁时由 Fate.lua 在页面上铺“尚未解锁”占位
    if AP_RefreshCoreLock then AP_RefreshCoreLock() end
end

AP_RefreshFlavorTabLock()

-- ------------------------------------------
-- /AP diag：给玩家反馈 bug 用的一键诊断。
-- 只读取本地状态，不修改任何设置；输出不带颜色代码，方便整段复制粘贴。
-- 新客户端在战斗中会把一部分单位数据标记成 secret，直接读会报错，
-- 所以下面所有游戏数据都用 pcall 包起来，读不到就显示“无法读取”。
-- ------------------------------------------
local function DiagIsSecret(value)
    if type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret and true or false
end

-- 安全读一个值并转成文本；secret / 报错 / 为空都返回“无法读取”
local function DiagReadText(fn, ...)
    local ok, value = pcall(fn, ...)
    if not ok or DiagIsSecret(value) then return AP_L["DIAG_UNREADABLE"] end
    local okText, text = pcall(tostring, value)
    if okText and not DiagIsSecret(text) then return text end
    return AP_L["DIAG_UNREADABLE"]
end

-- 安全读布尔值；读不到返回 nil，调用方显示“未知”
local function DiagReadBool(fn, ...)
    local ok, value = pcall(fn, ...)
    if not ok or DiagIsSecret(value) then return nil end
    return value and true or false
end

local function DiagOnOff(value)
    if value == nil then return AP_L["DIAG_UNKNOWN"] end
    return value and AP_L["DIAG_ON"] or AP_L["DIAG_OFF"]
end

-- 插件自己的版本号，从 .toc 的 Version 字段取
local function DiagGetVersion()
    local addonName = "AzerothParallel"
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        local ok, value = pcall(C_AddOns.GetAddOnMetadata, addonName, "Version")
        if ok and value then return tostring(value) end
    elseif type(GetAddOnMetadata) == "function" then
        local ok, value = pcall(GetAddOnMetadata, addonName, "Version")
        if ok and value then return tostring(value) end
    end
    return AP_L["DIAG_UNKNOWN"]
end

-- 常见动作条 / 界面插件是否加载；没有就说明大概率是原生动作条
local function DiagIsAddOnLoaded(addonName)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, addonName)
        return ok and loaded and true or false
    end
    if type(IsAddOnLoaded) == "function" then
        local ok, loaded = pcall(IsAddOnLoaded, addonName)
        return ok and loaded and true or false
    end
    return false
end

local function PrintDiagnostics()
    local function Line(text)
        print("[AP diag] " .. tostring(text))
    end

    -- 流派指针按中文名输出，不把内部英文 id 暴露给玩家
    local function FactionLabel(classToken, factionID)
        if factionID == true then return AP_L["DIAG_SELECTED"] end
        if not factionID or factionID == "" then return AP_L["DIAG_NONE"] end
        local classData = AP_FlavorData and classToken and AP_FlavorData[classToken]
        if classData and classData.factions then
            for _, f in ipairs(classData.factions) do
                if f.id == factionID then return f.name end
            end
        end
        return AP_L["DIAG_UNKNOWN"]
    end

    Line(AP_L["DIAG_COPY_START"])
    Line(string.format(AP_L["DIAG_VERSION"], DiagGetVersion()))

    -- 客户端版本 / 内部版本号 / Interface 号
    local okBuild, clientVersion, build, _, toc = pcall(GetBuildInfo)
    if okBuild then
        Line(string.format(AP_L["DIAG_CLIENT"],
            DiagReadText(tostring, clientVersion),
            DiagReadText(tostring, build),
            DiagReadText(tostring, toc)))
    else
        Line(AP_L["DIAG_CLIENT_UNREADABLE"])
    end

    -- 角色名 / 职业 / 等级
    local okClass, className, classToken = pcall(UnitClass, "player")
    if not okClass or DiagIsSecret(className) or DiagIsSecret(classToken) then
        className, classToken = AP_L["DIAG_UNREADABLE"], "?"
    end
    Line(string.format(AP_L["DIAG_CHARACTER"],
        DiagReadText(UnitName, "player"),
        tostring(className), tostring(classToken),
        DiagReadText(UnitLevel, "player")))

    -- 宠物：这次动作栏问题集中在带宠物的职业，单独列一行
    local hasPet = DiagReadBool(UnitExists, "pet")
    if hasPet == nil then
        Line(AP_L["DIAG_PET_UNREADABLE"])
    elseif hasPet then
        Line(string.format(AP_L["DIAG_PET_HAS"], DiagReadText(UnitName, "pet")))
    else
        Line(AP_L["DIAG_PET_NONE"])
    end

    -- 是否在战斗中，以及 CombatEntry 把这次进战判成主动还是被动
    local inCombat = DiagReadBool(UnitAffectingCombat, "player")
    local entryText = AP_L["DIAG_ENTRY_NONE"]
    if type(AP_CombatEntry) == "table" and type(AP_CombatEntry.Get) == "function" then
        local okEntry, entry = pcall(AP_CombatEntry.Get)
        if okEntry and entry == "active" then
            entryText = AP_L["DIAG_ENTRY_ACTIVE"]
        elseif okEntry and entry == "passive" then
            entryText = AP_L["DIAG_ENTRY_PASSIVE"]
        elseif not okEntry then
            entryText = AP_L["DIAG_UNREADABLE"]
        end
    end
    local combatText = inCombat == nil and AP_L["DIAG_UNREADABLE"]
        or (inCombat and AP_L["DIAG_IN_COMBAT"] or AP_L["DIAG_OUT_COMBAT"])
    Line(string.format(AP_L["DIAG_STATE"], combatText, entryText))

    -- 屏幕与 UI 缩放：界面遮挡、位置错位类问题需要
    local uiScale = AP_L["DIAG_UNKNOWN"]
    local okScale, scaleValue = pcall(function() return UIParent:GetScale() end)
    if okScale and type(scaleValue) == "number" then
        uiScale = string.format("%.0f%%", scaleValue * 100)
    end
    Line(string.format(AP_L["DIAG_SCREEN"],
        DiagReadText(GetScreenWidth), DiagReadText(GetScreenHeight), uiScale))

    -- 动作条来源：动作栏消失类问题必须先排除第三方动作条
    local barAddons = {}
    for _, addonName in ipairs({ "Bartender4", "Dominos", "ElvUI", "ElvUI_ActionBars", "NDui" }) do
        if DiagIsAddOnLoaded(addonName) then
            barAddons[#barAddons + 1] = addonName
        end
    end
    Line(string.format(AP_L["DIAG_ACTIONBARS"],
        (#barAddons > 0 and table.concat(barAddons, ", ") or AP_L["DIAG_ACTIONBARS_NONE"])))

    -- 本插件的关键开关，方便判断是否和某个功能同时出现
    local flavorDB = (AP_DB and AP_DB.flavor) or {}
    local emoteDB = (AP_DB and AP_DB.emote) or {}
    local spotDB = (AP_DB and AP_DB.spotlight) or {}
    local networkDB = (AP_DB and AP_DB.network) or {}
    local emoteCardShown = AP_EmoteCard and AP_EmoteCard.IsShown and AP_EmoteCard:IsShown()

    Line(string.format(AP_L["DIAG_ALIAS"], DiagOnOff(flavorDB.tooltipAlias)))
    -- 流派指针：排查“命运选了流派但页面只显示预览 / 人物卡图标变问号”
    local fateDB = (AP_DB and AP_DB.fate) or {}
    local fate5 = fateDB.choices and fateDB.choices[5]
    Line(string.format(AP_L["DIAG_FLOW"],
        tostring(flavorDB.currentClass),
        FactionLabel(flavorDB.currentClass, flavorDB.currentFaction),
        tostring(flavorDB.previewClass),
        FactionLabel(flavorDB.previewClass, flavorDB.previewFaction)))
    Line(string.format(AP_L["DIAG_FATE5"],
        FactionLabel(flavorDB.currentClass, fate5 and fate5.faction),
        FactionLabel(flavorDB.currentClass, fateDB.factionChosen)))
    Line(string.format(AP_L["DIAG_EMOTE_CARD"],
        emoteCardShown and AP_L["DIAG_OPEN"] or AP_L["DIAG_CLOSED"],
        DiagOnOff(emoteDB.showModel)))
    Line(string.format(AP_L["DIAG_SPOT"],
        DiagOnOff(spotDB.enabled),
        DiagOnOff(spotDB.auraEnabled),
        DiagOnOff(spotDB.headAuraEnabled)))
    Line(string.format(AP_L["DIAG_NETWORK"], DiagOnOff(networkDB.enabled)))

    -- 没有打开脚本错误时，玩家复现了也看不到报错，这里直接提醒
    local scriptErrors = AP_L["DIAG_UNKNOWN"]
    if type(GetCVar) == "function" then
        local ok, value = pcall(GetCVar, "scriptErrors")
        if ok and not DiagIsSecret(value) then
            scriptErrors = tostring(value)
        end
    end
    Line(string.format(AP_L["DIAG_SCRIPT_ERRORS"], scriptErrors)
        .. (scriptErrors == "1" and "" or AP_L["DIAG_SCRIPT_HINT"]))

    Line(AP_L["DIAG_COPY_END"])
end

SLASH_AZEROTHPARALLEL1 = "/AP"
-- 中文备用命令：/AP 可能和别的插件撞名，这个别名不会冲突
SLASH_AZEROTHPARALLEL2 = "/平行宇宙"
SlashCmdList["AZEROTHPARALLEL"] = function(msg)
    local cmd, arg = msg:match("^(%S*)%s*(.-)$")

    -- /AP lang：排查语言（客户端语言与当前生效语言）
    if cmd == "lang" then
        print("[AP lang] client=" .. tostring(GetLocale())
            .. " effective=" .. tostring(AP_LocaleCode)
            .. " english=" .. tostring(AP_UseEnglish))
        return
    end

    -- /AP brand：查看作者/联系方式区块的当前签名，方便自己改链接后更新 BRAND_SIGNATURE
    if cmd == "brand" then
        print("|cffffd700[AP]|r " .. AP_L["MSG_BRAND_CURRENT"] .. GetBrandSignature())
        print("|cffffd700[AP]|r " .. AP_L["MSG_BRAND_EXPECTED"] .. BRAND_SIGNATURE)
        return
    end

    if cmd == "addrep" then
        local amount = tonumber(arg)
        if amount and AP_FlavorManager and AP_FlavorManager.AddReputation then
            AP_FlavorManager.AddReputation(amount)
        end
        return
    end
    -- /AP resetchar：只清空当前角色的命运抉择 / 职业流派 / 核心培养数据。
    -- 账号下其他角色的 charData 不受影响。
    if cmd == "resetchar" then
        local function ClearTable(t)
            if type(t) ~= "table" then return end
            for k in pairs(t) do t[k] = nil end
        end
        ClearTable(AP_DB.fate)
        ClearTable(AP_DB.flavor)
        ClearTable(AP_DB.spotlight)
        -- 清空后把当前职业写回流派页，避免界面不知道自己是哪个职业
        local _, classFile = UnitClass("player")
        AP_DB.flavor.currentClass = classFile
        AP_DB.flavor.previewClass = classFile
        if AP_FlavorUI and AP_FlavorUI.Refresh then AP_FlavorUI.Refresh() end
        if AP_RefreshBirthTraitBox then AP_RefreshBirthTraitBox() end
        if AP_Fate and AP_Fate.RefreshPending then AP_Fate.RefreshPending() end
        if AP_Spotlight and AP_Spotlight.RefreshCoreUI then AP_Spotlight.RefreshCoreUI() end
        if AP_EmoteUI and AP_EmoteUI.RefreshMiniLocks then AP_EmoteUI.RefreshMiniLocks() end
        if AP_RefreshFlavorTabLock then AP_RefreshFlavorTabLock() end
        print("|cffffd700[AP]|r " .. AP_L["MSG_RESET_DONE"])
        return
    end
    -- /AP emote：开关“表情动作”图标面板（也可以直接输入 /ape）
    if cmd == "emote" then
        if AP_EmoteUI and AP_EmoteUI.Toggle then
            AP_EmoteUI.Toggle()
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_EMOTE_MODULE"])
        end
        return
    end
    -- /AP net on|off：开关“和其他装了本插件的人互相显示 RP 名”的网络功能。
    -- 不带参数就是切换。默认开启，只在小队/团队/公会里广播。
    -- /AP castbar：排查施法条改写是否找到框架，只打印诊断信息
    if cmd == "castbar" then
        if AP_CastBar and AP_CastBar.Debug then
            AP_CastBar.Debug()
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_CASTBAR_MODULE"])
        end
        return
    end
    -- /AP diag：一键打印排查环境（版本、客户端、动作条插件、关键开关）。
    -- 只读不写；玩家把输出整段复制给开发者即可，不涉及存档修改。
    if cmd == "diag" then
        PrintDiagnostics()
        return
    end
    if cmd == "net" then
        if AP_Network and AP_Network.SetEnabled then
            local value
            if arg == "on" then
                value = true
            elseif arg == "off" then
                value = false
            end
            AP_Network.SetEnabled(value)
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_NETWORK_MODULE"])
        end
        return
    end
    -- /AP spotlog：开关“核心奥义”的调试日志。
    -- 开启后每次成功施法都会在聊天框打印技能 ID 和名字，用来校对高光技能表。
    if cmd == "spotlog" then
        if AP_Spotlight and AP_Spotlight.ToggleDebug then
            AP_Spotlight.ToggleDebug()
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_SPOTLIGHT_MODULE"])
        end
        return
    end
    -- /AP arttest [CLASS]：调试用，强制播放指定职业的“奥义动画 → 高光面板”完整流程。
    -- 例：/AP arttest WARLOCK（当前职业没配图时也能验证位置与衔接）。
    if cmd == "arttest" then
        if AP_Spotlight and AP_Spotlight.DebugArt then
            AP_Spotlight.DebugArt(arg ~= "" and arg or nil)
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_SPOTLIGHT_MODULE"])
        end
        return
    end
    -- /AP spotprof N：给当前核心技能加 N 点熟练度（调试用）。
    -- 例：/AP spotprof 200 直接验证 20 级高光解锁。
    if cmd == "spotprof" then
        if AP_Spotlight and AP_Spotlight.AddCoreProf then
            AP_Spotlight.AddCoreProf(tonumber(arg) or 10)
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_SPOTLIGHT_MODULE"])
        end
        return
    end
    -- /AP frost：开关核心 40 级冰霜环绕；/AP frost preview 强制预览 5 秒
    if cmd == "frost" then
        if AP_Aura then
            if arg == "preview" and AP_Aura.Preview then
                AP_Aura.Preview()
            elseif AP_Aura.Toggle then
                AP_Aura.Toggle()
            end
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_AURA_MODULE"])
        end
        return
    end
    -- /AP admin：切换调试身份（只有自己调试用，不影响其他玩家）
    if cmd == "admin" then
        if AP_Fate and AP_Fate.ToggleAdmin then
            AP_Fate.ToggleAdmin()
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_FATE_MODULE"])
        end
        return
    end
    -- /AP fate：打开命运调试面板，可跳过等级逐个点开抉择
    if cmd == "fate" then
        if AP_Fate and AP_Fate.OpenAdminPanel then
            AP_Fate.OpenAdminPanel()
        else
            print("|cffffd700[AP]|r " .. AP_L["ERR_FATE_MODULE"])
        end
        return
    end
    -- 如果没加参数，或者输入其他内容，就开关面板。
    -- 每次通过 /AP 打开时，强制回到第 1 页「设定」，不保留上次停留的页签。
    if AP_MainFrame:IsShown() then
        AP_MainFrame:Hide()
    else
        SelectTab(1)
        AP_MainFrame:Show()
    end
end

local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")
loginFrame:SetScript("OnEvent", function()
    -- 存档变量这时已经注入，恢复上次停留的页签
    if AP_DB.ui and tonumber(AP_DB.ui.lastTab) then
        local idx = tonumber(AP_DB.ui.lastTab)
        local level = (UnitLevel and UnitLevel("player")) or 1
        -- 上次停在流派页、但还没到 5 级时，回退到设定页
        if idx == 2 and level < 5 then idx = 1 end
        if AP_Tabs[idx] then SelectTab(idx) end
    end
    AP_RefreshFlavorTabLock()

    print("|cff00ff00++++++++++++++++++++++++|r")
    print("|cff00ff00+|r |cffd4af37AP: Azeroth Parallel|r |cff00ff00+|r")
    print("|cff00ff00+|r |cffffcc00" .. AP_L["WELCOME_HINT"] .. "|r  |cff00ff00+|r")
    print("|cff00ff00++++++++++++++++++++++++|r")
end)

-- ==========================================
-- 小地图图标 + 插件设置面板
-- ==========================================
-- 小地图图标：左键打开主界面，右键隐藏；显示状态存 AP_DB.ui.minimapButton。
local MINIMAP_ICON = MEDIA .. "Minimap_01_Tome_64.tga"

-- 中间垫一个不可见 Frame：按钮仍继承小地图的缩放，尺寸不会变小；
-- Minimap 的直接子级是 Frame 而不是 Button，MBB / LibDBIcon 不会当成未注册按钮。
local minimapHost = CreateFrame("Frame", nil, Minimap)
minimapHost:SetSize(1, 1)
minimapHost:SetPoint("CENTER", Minimap, "CENTER")

local minimapBtn = CreateFrame("Button", "AP_MinimapButton", minimapHost)
minimapBtn:SetSize(32, 32)
minimapBtn:SetFrameStrata("MEDIUM")
minimapBtn:SetFrameLevel(Minimap:GetFrameLevel() + 8)

local minimapIcon = minimapBtn:CreateTexture(nil, "BACKGROUND")
minimapIcon:SetTexture(MINIMAP_ICON)
minimapIcon:SetSize(28, 28)
minimapIcon:SetPoint("CENTER")
minimapIcon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

-- 银色细圆框：把小方形图标包成小地图按钮的样子。
-- 用动作条的圆形高亮贴图，圆环居中，不会像 TrackingBorder 那样偏到角落。
local minimapRing = minimapBtn:CreateTexture(nil, "OVERLAY")
minimapRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
minimapRing:SetSize(46, 46)
minimapRing:SetPoint("CENTER", minimapBtn, "CENTER", 0, 0)
minimapRing:SetVertexColor(0.78, 0.80, 0.86, 1)

local minimapHL = minimapBtn:CreateTexture(nil, "HIGHLIGHT")
minimapHL:SetTexture("Interface\\Buttons\\WHITE8x8")
minimapHL:SetAllPoints()
minimapHL:SetVertexColor(1, 1, 1, 0.18)

-- 按住 Shift 可以绕着小地图拖动，角度存 AP_DB.ui.minimapAngle
local function UpdateMinimapButtonPosition()
    AP_DB.ui = AP_DB.ui or {}
    local angle = AP_DB.ui.minimapAngle or 135
    local radius = (Minimap:GetWidth() or 140) / 2 + 8
    local rad = math.rad(angle)
    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", minimapHost, "CENTER",
        math.cos(rad) * radius, math.sin(rad) * radius)
end
UpdateMinimapButtonPosition()

local lastDragEnd = 0
minimapBtn:RegisterForDrag("LeftButton")
minimapBtn:SetMovable(true)
minimapBtn:SetScript("OnDragStart", function(self)
    if not IsShiftKeyDown() then return end
    self:SetScript("OnUpdate", function()
        local mx, my = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        mx, my = mx / scale, my / scale
        local cx, cy = Minimap:GetCenter()
        if not cx or not cy then return end
        local angle = math.deg(math.atan2(my - cy, mx - cx))
        AP_DB.ui = AP_DB.ui or {}
        AP_DB.ui.minimapAngle = angle
        UpdateMinimapButtonPosition()
    end)
end)
minimapBtn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    lastDragEnd = GetTime()
end)

local function SyncMinimapButton()
    AP_DB.ui = AP_DB.ui or {}
    if AP_DB.ui.minimapButton == nil then AP_DB.ui.minimapButton = true end
    if AP_DB.ui.minimapButton then
        minimapBtn:Show()
    else
        minimapBtn:Hide()
    end
    if AP_OptionsMinimapCheck then
        AP_OptionsMinimapCheck:SetChecked(AP_DB.ui.minimapButton and true or false)
    end
end

minimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
minimapBtn:SetScript("OnClick", function(self, button)
    -- 刚结束 Shift 拖动时不要误触打开/关闭
    if GetTime() - lastDragEnd < 0.2 then return end
    if button == "LeftButton" then
        -- 和 /AP 无参数一致：打开时回到设定页，再点一次关闭
        if AP_MainFrame and AP_MainFrame:IsShown() then
            AP_MainFrame:Hide()
        else
            SelectTab(1)
            if AP_MainFrame then AP_MainFrame:Show() end
        end
    elseif button == "RightButton" then
        AP_DB.ui = AP_DB.ui or {}
        AP_DB.ui.minimapButton = false
        self:Hide()
        if AP_OptionsMinimapCheck then
            AP_OptionsMinimapCheck:SetChecked(false)
        end
    end
end)
minimapBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(AP_L["ADDON_NAME"], 1, 0.82, 0.25)
    GameTooltip:AddLine(AP_L["MINIMAP_LEFT"], 1, 1, 1)
    GameTooltip:AddLine(AP_L["MINIMAP_RIGHT"], 0.9, 0.9, 0.9)
    GameTooltip:AddLine(AP_L["MINIMAP_REOPEN"], 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
minimapBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

SyncMinimapButton()

-- 登录后再同步一次：SavedVariables 可能在文件执行完之后才注入
local minimapLogin = CreateFrame("Frame")
minimapLogin:RegisterEvent("PLAYER_LOGIN")
minimapLogin:SetScript("OnEvent", function()
    SyncMinimapButton()
    UpdateMinimapButtonPosition()
end)

-- 插件设置面板：注册到「界面 → 插件」
local optionsPanel = CreateFrame("Frame", "AP_OptionsPanel")
optionsPanel.name = "Azeroth Parallel"
optionsPanel:SetSize(560, 420)

local optionsTitle = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
optionsTitle:SetPoint("TOPLEFT", 16, -16)
optionsTitle:SetText(AP_L["OPTIONS_TITLE"])

local optionsIntro = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
optionsIntro:SetPoint("TOPLEFT", optionsTitle, "BOTTOMLEFT", 0, -10)
optionsIntro:SetWidth(520)
optionsIntro:SetJustifyH("LEFT")
optionsIntro:SetText(AP_L["OPTIONS_INTRO"])

local optionsCommands = {
    { "/AP", AP_L["OPTIONS_CMD_OPEN"] },
    { "/平行宇宙", AP_L["OPTIONS_CMD_CN"] },
    { "/ape", AP_L["OPTIONS_CMD_EMOTE"] },
    { "/AP diag", AP_L["OPTIONS_CMD_DIAG"] },
}
local optionsY = -64
for _, item in ipairs(optionsCommands) do
    local cmd = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    cmd:SetPoint("TOPLEFT", 24, optionsY)
    cmd:SetFont(cmd:GetFont(), 13, "")
    cmd:SetText(item[1])
    local desc = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("LEFT", cmd, "RIGHT", 14, 0)
    desc:SetText(item[2])
    optionsY = optionsY - 24
end

-- 报错反馈说明
local optionsHelp = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
optionsHelp:SetPoint("TOPLEFT", 24, optionsY - 6)
optionsHelp:SetWidth(500)
optionsHelp:SetJustifyH("LEFT")
optionsHelp:SetText(AP_L["OPTIONS_HELP"])

local minimapCheck = CreateFrame("CheckButton", "AP_OptionsMinimapCheck", optionsPanel, "InterfaceOptionsCheckButtonTemplate")
minimapCheck:SetPoint("TOPLEFT", 16, optionsY - 52)
local minimapCheckText = _G[minimapCheck:GetName() .. "Text"]
if minimapCheckText then
    minimapCheckText:SetText(AP_L["OPTIONS_MINIMAP"])
end
AP_OptionsMinimapCheck = minimapCheck
minimapCheck:SetScript("OnClick", function(self)
    AP_DB.ui = AP_DB.ui or {}
    AP_DB.ui.minimapButton = self:GetChecked() and true or false
    if AP_DB.ui.minimapButton then minimapBtn:Show() else minimapBtn:Hide() end
end)
minimapCheck:SetChecked((AP_DB.ui and AP_DB.ui.minimapButton ~= false) and true or false)

optionsPanel:SetScript("OnShow", SyncMinimapButton)

-- 注册到插件设置 Tab：新客户端用 Settings，旧客户端用 InterfaceOptions
if Settings and Settings.RegisterCanvasLayoutCategory then
    local category = Settings.RegisterCanvasLayoutCategory(optionsPanel, "Azeroth Parallel")
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(optionsPanel)
end
