-- ==========================================
-- Spotlight.lua: 职业高光（技能触发特写）
-- ==========================================
-- 做什么：当你按下本职业的核心爆发技能，屏幕右上角（或左上角）会切入一块特写：
--   职业色速度线 + 你的头像 + “【你的名字】开启了 化身！”的大字。
-- 注意：
--   1. 只用 UIParent 下自己建的 Frame / Texture / FontString，不碰动作条、姓名版、单位框架。
--   2. 不替换任何全局 API；查询技能信息时全部用 pcall 包住，读不到就安静跳过。
--   3. 想让队友也看到，双方都必须装本插件，并且在同一个小队/团队/公会里。
--   4. 音效只使用游戏内置的 SOUNDKIT，找不到时不响，也不会报错。

local PREFIX = "AzerothPar"
local PROTOCOL = "H1" -- 消息协议号，和 Network.lua 的 "1|..." 区分开

-- 存档变量是插件加载后才注入的，所以用之前必须再确认一次（引继.md 里提过的坑）
local function EnsureDB()
    AP_DB = AP_DB or {}
    AP_DB.spotlight = AP_DB.spotlight or {}
    local db = AP_DB.spotlight
    if db.enabled == nil then db.enabled = true end
    if db.sound == nil then db.sound = true end
    -- 音效选择：0 = 随机，1~3 = 固定 Media/sounds 里的第几个
    if type(db.soundIndex) ~= "number" or db.soundIndex < -1 or db.soundIndex > 3 then
        db.soundIndex = 0
    end
    -- 广播开关不再在界面里提供；只在没有存档值时默认开启，不覆盖旧存档
    if db.broadcast == nil then db.broadcast = true end
    -- 释放间隔（分钟）：1~10，默认 1 分钟
    if type(db.cooldownMinutes) ~= "number" or db.cooldownMinutes < 0 or db.cooldownMinutes > 10 then
        db.cooldownMinutes = 1
    end
    if db.position ~= "TOPLEFT" and db.position ~= "TOPRIGHT" then
        db.position = "TOPRIGHT"
    end
    -- 自定义大招：只存一个字符串，可以是技能名，也可以是技能 ID（纯数字）。
    -- 新规则下和 coreSpell 保持同步，留空表示还没选核心技能。
    if type(db.customSpell) ~= "string" then db.customSpell = "" end
    -- 核心技能培养：选定的官方技能名 + 15 级后自定义的名字
    if type(db.coreSpell) ~= "string" then db.coreSpell = "" end
    if type(db.coreAlias) ~= "string" then db.coreAlias = "" end
    if type(db.coreDesc) ~= "string" then db.coreDesc = "" end
    -- 核心技能独立熟练度（不再与称谓典籍共用 skillProf）
    if type(db.coreProf) ~= "number" then db.coreProf = 0 end
    if db.coreChosenOnce == nil then db.coreChosenOnce = false end
    if type(db.coreSpec) ~= "string" then db.coreSpec = "" end
    if type(db.coreSpellIDs) ~= "table" then db.coreSpellIDs = nil end
    -- 5 级喊话功能已整体删除，清掉旧存档里的残留字段
    db.coreChatEnabled = nil
    db.chatText = nil
    db.chatMode = nil
    -- 是否只在组队/团队中触发（默认关闭，单人做任务也能看高光）
    if db.groupOnly == nil then db.groupOnly = false end
    -- 60 级奥义动画开关（默认开启）
    if db.artEnabled == nil then db.artEnabled = true end
    -- 已废弃的 Shift 拖动自定义位置，清掉旧存档残留
    db.artPos = nil
end
EnsureDB()

-- ==========================================
-- 旧存档一次性重置（核心技能新规则）
-- ==========================================
-- 做法：每个角色第一次用新版本登录时执行一次，之后靠 coreRulesVersion 跳过。
-- 会清空：核心技能选择、核心熟练度/球池继承、称谓典籍 skillProf、旧核心解锁记录。
-- 注意：只在 PLAYER_LOGIN 重新绑定角色存档之后调用（Core.lua 的 rebindFrame），
--       避免在文件加载时绑到别的角色身上误删数据。
local CORE_RULES_VERSION = 2
local function MigrateCoreRules()
    AP_DB = AP_DB or {}
    AP_DB.spotlight = AP_DB.spotlight or {}
    local db = AP_DB.spotlight
    if db.coreRulesVersion == CORE_RULES_VERSION then return end
    db.coreRulesVersion = CORE_RULES_VERSION

    -- 1) 清空核心技能选择与培养数据
    db.coreSpell = ""
    db.customSpell = ""
    db.coreSpellID = nil
    db.coreSpellIDs = nil
    db.coreAlias = ""
    db.coreDesc = ""
    db.coreSpec = ""
    db.coreProf = 0
    db.coreChosenOnce = false

    -- 2) 称谓典籍熟练度也一起重来（用户要求：老存档全部按新规则重置）
    AP_DB.flavor = AP_DB.flavor or {}
    AP_DB.flavor.skillProf = {}

    -- 3) 清空旧的第 15 年核心解锁记录、第 30 年记录，以及待补发的核心熟练度
    AP_DB.fate = AP_DB.fate or {}
    AP_DB.fate.coreCardDone = nil
    AP_DB.fate.coreCardTime = nil
    AP_DB.fate.pendingCoreProf = nil
    AP_DB.fate.choices = AP_DB.fate.choices or {}
    AP_DB.fate.choices[15] = nil
    AP_DB.fate.choices[30] = nil
end

-- ==========================================
-- 1. 数据层：核心技能候选池
-- ==========================================
-- 规则（2026 新规则）：
--   * 角色 30 级并完成第三十年核心解锁卡后，才能从此处挑选核心技能。
--   * 每个职业 3 个专精 × 3 个技能 = 9 个候选，玩家九选一（不按当前专精限制）。
--   * 未学会的技能会显示但置灰，学会了才能选。
-- 字段说明：
--   official = 客户端中文官方名（Forever 服译名，按名字兜底匹配用）
--   en       = 英文名（记录用）
--   ids      = 该技能可能出现的 SpellID（含学习 ID / 施放 ID / 多形态 ID）
-- ==========================================
-- 立绘图片配置（可选）
-- ==========================================
-- 键 = 技能 ID，值 = 插件目录内的图片路径。
-- ★ 魔兽只认 .tga（32 位未压缩）或 .blp，PNG 不会被客户端加载，会显示空白。
-- 把图片放进 AzerothParallel\Media\ 下，然后取消下面示例的注释即可。
-- 建议尺寸 256×256 或 512×512，正方形，背景透明。
local PORTRAIT_IMAGES = {
    -- [102560] = "Interface\\AddOns\\AzerothParallel\\Media\\Face1.tga",
    -- [194223] = "Interface\\AddOns\\AzerothParallel\\Media\\Face2.tga",
    -- [50334]  = "Interface\\AddOns\\AzerothParallel\\Media\\Face3.tga",
}

local CORE_CHOICES = {
    WARRIOR = {
        { name = "武器", list = {
            { official = "致死打击", en = "Mortal Strike",  ids = { 12294 } },
            { official = "横扫攻击", en = "Sweeping Strikes", ids = { 12292 } },
            { official = "斩杀",     en = "Execute",        ids = { 5308 } },
        } },
        { name = "狂怒", list = {
            { official = "嗜血",     en = "Bloodthirst",    ids = { 23881 } },
            { official = "旋风斩",   en = "Whirlwind",      ids = { 1680 } },
            { official = "死亡之愿", en = "Death Wish",     ids = { 12328 } },
        } },
        { name = "防护", list = {
            { official = "盾牌猛击", en = "Shield Slam",     ids = { 23922 } },
            { official = "震荡猛击", en = "Concussion Blow", ids = { 12809 } },
            { official = "雷霆一击", en = "Thunder Clap",    ids = { 6343 } },
        } },
    },
    PALADIN = {
        { name = "神圣", list = {
            { official = "圣光守望", en = "Light's Vigil",   ids = { 1310911 } },
            { official = "神圣震击", en = "Holy Shock",      ids = { 20473 } },
            { official = "奉献",     en = "Consecration",    ids = { 26573 } },
        } },
        { name = "防护", list = {
            { official = "神圣之盾", en = "Holy Shield",       ids = { 20925 } },
            { official = "制裁之锤", en = "Hammer of Justice", ids = { 853 } },
            { official = "神圣愤怒", en = "Holy Wrath",        ids = { 2812 } },
        } },
        { name = "惩戒", list = {
            { official = "神圣打击", en = "Holy Strike",     ids = { 680 } },
            { official = "忏悔",     en = "Repentance",      ids = { 20066 } },
            { official = "愤怒之锤", en = "Hammer of Wrath", ids = { 24275 } },
        } },
    },
    HUNTER = {
        { name = "野兽控制", list = {
            { official = "狂野怒火", en = "Bestial Wrath",  ids = { 19574 } },
            { official = "胁迫",     en = "Intimidation",   ids = { 19577 } },
            { official = "召唤雄鹰", en = "Summon Hawk",    ids = { 1293526 } },
        } },
        { name = "射击", list = {
            { official = "狙击",     en = "Sniper Shot",  ids = { 1310687 } },
            { official = "瞄准射击", en = "Aimed Shot",   ids = { 19434 } },
            { official = "驱散射击", en = "Scatter Shot", ids = { 19503 } },
        } },
        { name = "生存", list = {
            { official = "陆行鸟踢击", en = "Strider Kick",  ids = { 1317257 } },
            { official = "反击",       en = "Counterattack", ids = { 19306 } },
            { official = "猫鼬撕咬",   en = "Mongoose Bite", ids = { 1495 } },
        } },
    },
    ROGUE = {
        { name = "刺杀", list = {
            { official = "毁伤", en = "Mutilate",    ids = { 1329 } },
            { official = "冷血", en = "Cold Blood",  ids = { 14177 } },
            { official = "毒伤", en = "Envenom",     ids = { 399968 } },
        } },
        { name = "战斗", list = {
            { official = "冲动",     en = "Adrenaline Rush", ids = { 13750 } },
            { official = "剑刃乱舞", en = "Blade Flurry",    ids = { 13877 } },
            { official = "肾击",     en = "Kidney Shot",     ids = { 408 } },
        } },
        { name = "敏锐", list = {
            { official = "死亡印记", en = "Death Mark",  ids = { 1325756 } },
            { official = "出血",     en = "Hemorrhage",  ids = { 16511 } },
            { official = "伺机待发", en = "Preparation", ids = { 14185 } },
        } },
    },
    PRIEST = {
        { name = "戒律", list = {
            { official = "能量灌注",   en = "Power Infusion",     ids = { 10060 } },
            { official = "苦修",       en = "Penance",            ids = { 402174 } },
            { official = "真言术：盾", en = "Power Word: Shield", ids = { 17 } },
        } },
        { name = "神圣", list = {
            { official = "愈合祷言", en = "Prayer of Mending", ids = { 401859 } },
            { official = "神圣新星", en = "Holy Nova",         ids = { 15237 } },
            { official = "神圣之火", en = "Holy Fire",         ids = { 14914 } },
        } },
        { name = "暗影", list = {
            { official = "心灵震爆",   en = "Mind Blast",         ids = { 8092 } },
            { official = "暗言术：灭", en = "Shadow Word: Death", ids = { 402833 } },
            { official = "噬灵疫病",   en = "Devouring Plague",   ids = { 2944 } },
        } },
    },
    SHAMAN = {
        { name = "元素", list = {
            { official = "闪电链",   en = "Chain Lightning",   ids = { 421 } },
            { official = "地震术",   en = "Earth Shock",       ids = { 8042 } },
            { official = "元素掌握", en = "Elemental Mastery", ids = { 16166 } },
        } },
        { name = "增强", list = {
            { official = "先知之怒", en = "Rage of the Farseer", ids = { 425336 } },
            { official = "风暴打击", en = "Stormstrike",         ids = { 17364 } },
            { official = "火焰新星", en = "Fire Nova",           ids = { 1535 } },
        } },
        { name = "恢复", list = {
            { official = "激流",         en = "Riptide",          ids = { 408521 } },
            { official = "自然迅捷",     en = "Nature's Swiftness", ids = { 16188 } },
            { official = "法力之潮图腾", en = "Mana Tide Totem",  ids = { 16190 } },
        } },
    },
    MAGE = {
        { name = "奥术", list = {
            { official = "奥术强化", en = "Arcane Power",    ids = { 12042 } },
            { official = "奥术冲击", en = "Arcane Blast",    ids = { 400573 } },
            { official = "气定神闲", en = "Presence of Mind", ids = { 12043 } },
        } },
        { name = "火焰", list = {
            { official = "燃烧",     en = "Combustion",    ids = { 11129 } },
            { official = "冲击波",   en = "Blast Wave",    ids = { 11113 } },
            { official = "霜火之箭", en = "Frostfire Bolt", ids = { 1237312 } },
        } },
        { name = "冰霜", list = {
            { official = "寒冰护体", en = "Ice Barrier", ids = { 11426 } },
            { official = "冰枪术",   en = "Ice Lance",   ids = { 400640 } },
            { official = "寒冰屏障", en = "Ice Block",   ids = { 11958 } },
        } },
    },
    WARLOCK = {
        { name = "痛苦", list = {
            { official = "折磨",     en = "Wrack",       ids = { 1316697 } },
            { official = "生命虹吸", en = "Siphon Life", ids = { 18265 } },
            { official = "死亡缠绕", en = "Death Coil",  ids = { 6789 } },
        } },
        { name = "恶魔学识", list = {
            { official = "恶魔支配", en = "Fel Domination",   ids = { 18708 } },
            { official = "地狱烈焰", en = "Hellfire",         ids = { 1949 } },
            { official = "放逐术",   en = "Banish",           ids = { 710 } },
        } },
        { name = "毁灭", list = {
            { official = "烧尽",     en = "Incinerate",  ids = { 412758 } },
            { official = "燃烧",     en = "Conflagrate", ids = { 17962 } },
            { official = "暗影灼烧", en = "Shadowburn",  ids = { 17877 } },
        } },
    },
    DRUID = {
        { name = "平衡", list = {
            { official = "星火术", en = "Starfire",     ids = { 2912 } },
            { official = "虫群",   en = "Insect Swarm", ids = { 5570 } },
            { official = "飓风",   en = "Hurricane",    ids = { 16914 } },
        } },
        { name = "野性战斗", list = {
            { official = "原始撕咬", en = "Primal Bite",   ids = { 1238073 } },
            { official = "变形之力", en = "Shifting Power", ids = { 1322605 } },
            { official = "裂伤",     en = "Mangle",        ids = { 409828 } },
        } },
        { name = "恢复", list = {
            { official = "野性成长", en = "Wild Growth", ids = { 1238215 } },
            { official = "迅捷治愈", en = "Swiftmend",   ids = { 18562 } },
            { official = "宁静",     en = "Tranquility", ids = { 740 } },
        } },
    },
}

-- 编译成按职业查询的表：CORE_ENTRY_BY_CLASS[职业][官方名] → 条目
local CORE_ENTRY_BY_CLASS = {}
for classToken, specs in pairs(CORE_CHOICES) do
    local map = {}
    for _, spec in ipairs(specs) do
        for _, entry in ipairs(spec.list) do
            entry.spec = spec.name
            entry.id = entry.ids and entry.ids[1]
            map[entry.official] = entry
        end
    end
    CORE_ENTRY_BY_CLASS[classToken] = map
end

local function FindCoreEntry(official, classToken)
    if type(official) ~= "string" or official == "" then return nil end
    local map = classToken and CORE_ENTRY_BY_CLASS[classToken]
    return map and map[official] or nil
end

-- 广播接收端只认这些职业 token，防止有人伪造奇怪的值
local CLASS_TOKENS = {
    WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true,
    SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true, MONK = true,
    DEATHKNIGHT = true, DEMONHUNTER = true, EVOKER = true,
}

-- ==========================================
-- 2. 公共小工具（和 Network.lua 保持同一套安全习惯）
-- ==========================================
local hasSecretAPI = type(issecretvalue) == "function"

local function IsSecret(value)
    if not hasSecretAPI then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret
end

-- 按 UTF-8 字符数截断；直接按字节切会把汉字从中间切断
local function TruncateUTF8(text, maxChars)
    if not maxChars or maxChars <= 0 then return "" end
    local count, i = 0, 1
    local len = #text
    while i <= len do
        if count >= maxChars then return text:sub(1, i - 1) end
        local byte = text:byte(i)
        local step = 1
        if byte >= 240 then
            step = 4
        elseif byte >= 224 then
            step = 3
        elseif byte >= 192 then
            step = 2
        end
        i = i + step
        count = count + 1
    end
    return text
end

-- 清理广播字段：去掉换行、管道符、颜色代码，并限制长度
local function Sanitize(text, maxLength)
    if text == nil or IsSecret(text) then return "" end
    local ok, result = pcall(function()
        local s = tostring(text)
        s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[|\n\r]", "")
        if maxLength then s = TruncateUTF8(s, maxLength) end
        return s
    end)
    return (ok and result) or ""
end

local function Now()
    if type(GetTime) == "function" then return GetTime() end
    return 0
end

-- 去掉输入框两端的空格，避免用户多按一下空格就匹配不到技能
local function Trim(text)
    if type(text) ~= "string" then return "" end
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- 读出自定义大招。空字符串表示没设置，返回 nil 让事件走默认职业表。
-- 核心技能：优先用培养系统里选定的技能，老存档没有就退回 customSpell
local function GetCoreSpellName()
    EnsureDB()
    local value = Trim(Sanitize(AP_DB.spotlight.coreSpell, 60))
    if value == "" then
        value = Trim(Sanitize(AP_DB.spotlight.customSpell, 60))
    end
    if value == "" then return nil end
    return value
end

-- 培养等级：每 6 点核心熟练度升 1 级，1 级起步。
-- 50 级前保持原来的节奏；满熟练度 300 点时额外解锁 60 级「核心高光特写」。
local MAX_CORE_LEVEL = 60
-- 核心球池蓄力曲线的常数 K：fill = 0.5 × S / (S + K)。
-- S = 当前流派所有非天赋词条的熟练度之和。
-- K 越大蓄得越慢；30 级时大多数人约 1/4 球池，50 级左右接近但不到一半。
-- 如果实测整体偏快或偏慢，直接改这个数即可。
local CORE_POOL_K = 1000

-- 调试身份（/AP nuliai）开关：存在 AP_DB.fate.nuliai 里，按角色隔离
local function IsAdminMode()
    return AP_DB and AP_DB.fate and AP_DB.fate.nuliai and true or false
end

-- 核心熟练度单独记在 AP_DB.spotlight.coreProf，不再与称谓典籍共用 skillProf。
-- 这样换核心清零时不会影响称谓典籍里的技能熟练度。
local function GetCoreLevel()
    local official = GetCoreSpellName()
    if not official then return 0 end
    -- admin 调试身份下所有流派一律视为满级，直接解锁全部高光、特效与特写
    if IsAdminMode() then return MAX_CORE_LEVEL end
    local points = tonumber(AP_DB.spotlight.coreProf) or 0
    if points >= 300 then return MAX_CORE_LEVEL end
    return math.min(50, math.floor(points / 6) + 1)
end

local function GetCorePoints()
    local official = GetCoreSpellName()
    if not official then return 0 end
    return math.max(0, tonumber(AP_DB.spotlight.coreProf) or 0)
end

-- 核心球池（30 级前/未选核心时显示）：
-- 当前流派术语表里所有非天赋词条的熟练度之和 S，按 fill = 0.5 × S / (S + K) 蓄力。
-- 返回的比值范围 0 ~ 0.5（最多球池的一半）。
local function GetCorePoolTotal()
    -- 这里在 CurrentClass() 定义之前，直接自己取一次职业 token，避免拿到未定义的全局
    local classToken
    local okC, _, token = pcall(UnitClass, "player")
    if okC and token then
        classToken = token
    else
        classToken = AP_DB and AP_DB.flavor and AP_DB.flavor.currentClass
    end
    local factionID = AP_DB and AP_DB.flavor and AP_DB.flavor.currentFaction
    local prof = AP_DB and AP_DB.flavor and AP_DB.flavor.skillProf
    if not prof or not classToken or not factionID then return 0 end
    if not (AP_FlavorManager and type(AP_FlavorManager.GetTermList) == "function") then return 0 end
    local ok, terms = pcall(AP_FlavorManager.GetTermList, classToken, factionID)
    if not ok or type(terms) ~= "table" then return 0 end
    local total = 0
    for _, term in ipairs(terms) do
        if term.category ~= "天赋" and term.official then
            total = total + (tonumber(prof[term.official]) or 0)
        end
    end
    return total
end

local function GetCorePoolRatio()
    local total = GetCorePoolTotal()
    if total <= 0 then return 0 end
    return 0.5 * total / (total + CORE_POOL_K)
end

-- 事件里仍沿用旧名字，内部统一走核心技能
local function GetCustomSpell()
    return GetCoreSpellName()
end

-- ==========================================
-- 核心特效来源（兼修流派选择）
-- ==========================================
-- 候选：主流派排第一，后面按职业数据顺序排列所有已兼修流派
local function GetEffectFactionOptions()
    local flavor = AP_DB.flavor or {}
    local classData = AP_FlavorData and AP_FlavorData[flavor.currentClass]
    local current = flavor.currentFaction
    local learned = flavor.learnedFactions or {}
    local options = {}

    if not classData or not classData.factions then
        if current then options[1] = { id = current, name = current } end
        return options
    end
    for _, f in ipairs(classData.factions) do
        if f.id == current then
            options[1] = f
            break
        end
    end
    for _, f in ipairs(classData.factions) do
        if f.id ~= current and learned[f.id] then
            options[#options + 1] = f
        end
    end
    return options
end

-- 当前选择的特效流派；返回 nil 表示玩家把特效来源选成了「已关闭」
local function GetSelectedEffectFaction()
    local flavor = AP_DB.flavor or {}
    local selected = AP_DB.spotlight and AP_DB.spotlight.coreEffectFaction
    if selected == "OFF" then return nil end
    local current = flavor.currentFaction
    if not selected or selected == "" then return current end
    for _, f in ipairs(GetEffectFactionOptions()) do
        if f.id == selected then return selected end
    end
    return current
end

-- 显示名：流派名·特效名（特效没有名字时只用流派名）
local function EffectFactionLabel(faction)
    if not faction then return AP_L["SPOT_CORE_DISABLED"] end
    local classToken = AP_DB.flavor and AP_DB.flavor.currentClass
    local theme = AP_Aura and AP_Aura.GetTheme and AP_Aura.GetTheme(classToken, faction.id)
    if theme and theme.name and theme.name ~= "" then
        return faction.name .. "·" .. theme.name
    end
    return faction.name
end

-- 是否在队伍/团队中：用于“只在组队时触发”的开关
local function IsInGroupNow()
    local ok, value
    if type(IsInRaid) == "function" then
        ok, value = pcall(IsInRaid)
        if ok and value then return true end
    end
    if type(IsInGroup) == "function" then
        ok, value = pcall(IsInGroup)
        if ok and value then return true end
    end
    if type(GetNumRaidMembers) == "function" then
        ok, value = pcall(GetNumRaidMembers)
        if ok and type(value) == "number" and value > 0 then return true end
    end
    if type(GetNumPartyMembers) == "function" then
        ok, value = pcall(GetNumPartyMembers)
        if ok and type(value) == "number" and value > 0 then return true end
    end
    return false
end

local function CurrentClass()
    local ok, _, token = pcall(UnitClass, "player")
    if ok and token then return token end
    return AP_DB.flavor and AP_DB.flavor.currentClass
end

local function GetDisplayName()
    local name = AP_DB.flavor and AP_DB.flavor.customName
    if type(name) == "string" and name ~= "" and not IsSecret(name) then return name end
    local ok, unitName = pcall(UnitName, "player")
    if ok and type(unitName) == "string" then return unitName end
    return AP_L["SPOT_OVERLAY_UNKNOWN_NAME"]
end

-- 把官方技能名换成“称谓典籍”里当前流派的专属称呼。
-- 比如高阶会德鲁伊的“星辰坠落”会显示成典籍里写的“星穹倾泻”。
-- 查不到就原样返回 fallback，绝不影响高光正常显示。
local aliasCache = {}
local function ResolveFactionAlias(officialName, fallback)
    if not AP_FlavorManager or type(AP_FlavorManager.GetTermList) ~= "function" then
        return fallback
    end
    local classToken = CurrentClass()
    local factionID = AP_DB.flavor and AP_DB.flavor.currentFaction
    if not classToken or not factionID then return fallback end

    -- 缓存按“职业:流派”分开：切流派后 key 变化，下次会自动重建
    local key = tostring(classToken) .. ":" .. tostring(factionID)
    local map = aliasCache[key]
    if not map then
        map = {}
        local ok, list = pcall(AP_FlavorManager.GetTermList, classToken, factionID)
        if ok and type(list) == "table" then
            for _, term in ipairs(list) do
                if term.official and term.alias then
                    map[term.official] = term.alias
                end
            end
        end
        aliasCache[key] = map
    end

    local alias
    if type(officialName) == "string" and officialName ~= "" then
        alias = map[officialName]
    end
    if not alias and type(fallback) == "string" and fallback ~= "" then
        alias = map[fallback]
    end
    return alias or fallback
end

local function ClassColor(classToken)
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
    return color or { r = 0.83, g = 0.69, b = 0.22 }
end

-- 流派主题色：Data.lua 里给流派配了 themeColor 就用它，没配就回退职业色。
-- 只在本机触发时使用；远程队友只带职业信息，不知道对方流派。
local function GetThemeColor(classToken)
    local factionID = AP_DB.flavor and AP_DB.flavor.currentFaction
    local data = AP_FlavorData and AP_FlavorData[classToken]
    if not factionID or not data or not data.factions then return nil end
    for _, faction in ipairs(data.factions) do
        if faction.id == factionID then return faction.themeColor end
    end
    return nil
end

-- 核心技能显示名：改过名就优先用新名字，试放和实战共用同一套规则
local function GetCoreDisplayLabel(officialName, fallback)
    EnsureDB()
    local core = GetCoreSpellName()
    local alias = AP_DB.spotlight.coreAlias
    if core and type(alias) == "string" and alias ~= "" then
        return alias
    end
    -- 英文环境不翻译流派别名，直接用客户端官方技能名；取不到就退回传入名字
    if AP_UseEnglish then
        local spellID = AP_DB.spotlight.coreSpellID
        if spellID and type(GetSpellInfo) == "function" then
            local ok, localized = pcall(GetSpellInfo, spellID)
            if ok and type(localized) == "string" and localized ~= "" and not IsSecret(localized) then
                return localized
            end
        end
        return officialName or fallback
    end
    return ResolveFactionAlias(officialName, fallback)
end

-- 核心技能改名后，清掉 tooltip/施法条的别名缓存，让新名字立刻生效
local function ClearAliasCache()
    if AP_TooltipAlias and AP_TooltipAlias.SetEnabled and AP_TooltipAlias.IsEnabled then
        AP_TooltipAlias.SetEnabled(AP_TooltipAlias.IsEnabled())
    end
end

-- 选定 / 更换核心技能的唯一写入入口：保证换核心一步完成，
-- 不会出现“旧核心已经删掉、新核心还没选”的空状态。
-- isChange = true 表示玩家已有核心，正在换核心：核心熟练度清零，从 1 级重头练。
local function SelectCoreEntry(entry, isChange)
    if not entry then return false end
    EnsureDB()
    local db = AP_DB.spotlight
    if isChange then
        db.coreProf = 0
    else
        -- 第一次选择：把当前球池蓄力转化（继承）为核心熟练度。
        -- 球池比例 0~0.5 对应核心等级 0~30 级；30 级约 174 点熟练度。
        local carryLevel = math.floor(GetCorePoolRatio() * MAX_CORE_LEVEL)
        local points = 0
        if carryLevel >= 2 then
            points = (carryLevel - 1) * 6
        end
        -- 第 20 年武器奇遇在 30 级前给的核心 +1 会先暂存在 pendingCoreProf，第一次选核心时补发
        local pending = tonumber(AP_DB.fate and AP_DB.fate.pendingCoreProf) or 0
        if pending > 0 then
            points = points + pending
            if AP_DB.fate then AP_DB.fate.pendingCoreProf = nil end
        end
        db.coreProf = points
        db.coreChosenOnce = true
    end
    db.coreSpell = entry.official
    db.customSpell = entry.official
    db.coreSpellID = entry.id
    db.coreSpellIDs = entry.ids
    db.coreSpec = entry.spec or ""
    db.coreAlias = ""
    db.coreDesc = ""
    ClearAliasCache()
    return true
end

local function HexCode(color)
    local function part(v)
        return math.floor(math.max(0, math.min(1, v or 0)) * 255 + 0.5)
    end
    return string.format("|cff%02x%02x%02x", part(color.r), part(color.g), part(color.b))
end

-- 安全取技能名：优先新 API，老客户端回退 GetSpellInfo（只调用，不替换）
local function FetchSpellName(spellID)
    if type(spellID) ~= "number" then return nil end
    local name
    if C_Spell and type(C_Spell.GetSpellInfo) == "function" then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and type(info) == "table" then name = info.name end
    end
    if name == nil and type(GetSpellInfo) == "function" then
        local ok, result = pcall(GetSpellInfo, spellID)
        if ok then name = result end
    end
    if type(name) ~= "string" or IsSecret(name) then return nil end
    return name
end

-- ==========================================
-- 3. 音效（只用内置 SOUNDKIT，取不到就静默）
-- ==========================================
local function SoundKitID(key)
    if type(SOUNDKIT) ~= "table" then return nil end
    local ok, id = pcall(function() return SOUNDKIT[key] end)
    if ok and type(id) == "number" then return id end
    return nil
end

-- 自定义高光音效：Media/sounds 里的文件随机挑一个播放。
-- 如果客户端拒绝插件目录里的音频，调用本身不会报错，但会没有声音。
-- 按这些文件名放自己的 ogg 到 Media/sounds/；想换名字就改这三行。
local CUSTOM_SOUNDS = {
    "Interface\\AddOns\\AzerothParallel\\Media\\sounds\\sound1.ogg",
    "Interface\\AddOns\\AzerothParallel\\Media\\sounds\\sound2.ogg",
    "Interface\\AddOns\\AzerothParallel\\Media\\sounds\\sound3.ogg",
}

-- 记录当前正在播放的高光音效，下一次触发时先停掉旧的，避免连续试放时叠成一团
local lastSpotSoundHandle

local function PlaySpotSound(kind, force)
    EnsureDB()
    if not AP_DB.spotlight.sound then return end
    if (AP_DB.spotlight.soundIndex or 0) == -1 then return end
    -- 40 级才解锁本地音效；试放（force=true）不受等级限制，低等级也能听到
    local coreSpell = GetCoreSpellName()
    if not force and coreSpell and GetCoreLevel() < 40 then return end

    -- 优先随机播放自定义音效；老客户端没有 PlaySoundFile 时才退回内置音
    if type(PlaySoundFile) == "function" and #CUSTOM_SOUNDS > 0 then
        local index = AP_DB.spotlight.soundIndex or 0
        local path
        if index >= 1 and index <= #CUSTOM_SOUNDS then
            path = CUSTOM_SOUNDS[index] -- 玩家自己选的固定音效
        else
            path = CUSTOM_SOUNDS[math.random(#CUSTOM_SOUNDS)] -- 随机
        end
        -- 先停掉上一个高光音效，保证同一时间只有一个在响
        if lastSpotSoundHandle and type(StopSound) == "function" then
            pcall(StopSound, lastSpotSoundHandle)
            lastSpotSoundHandle = nil
        end
        -- 新版带声道参数，老版没有；失败也保持自定义音，避免和内置音叠在一起
        local ok, _, handle = pcall(PlaySoundFile, path, "Master")
        if not ok then
            ok, _, handle = pcall(PlaySoundFile, path)
        end
        if ok and type(handle) == "number" then
            lastSpotSoundHandle = handle
        end
        return
    end

    local id
    if kind == "EPIC" then id = SoundKitID("UI_EPICLOOT_TOAST") end
    id = id or SoundKitID("LEVEL_UP") or 888 -- 888 是升级音最常见的 ID，作为最后兜底
    if type(PlaySound) ~= "function" then return end

    if lastSpotSoundHandle and type(StopSound) == "function" then
        pcall(StopSound, lastSpotSoundHandle)
        lastSpotSoundHandle = nil
    end
    -- 新版 PlaySound 第二个参数是声道，老版没有；失败就退回单参数
    local ok, _, handle = pcall(PlaySound, id, "Master")
    if not ok then
        ok, _, handle = pcall(PlaySound, id)
    end
    if ok and type(handle) == "number" then
        lastSpotSoundHandle = handle
    end
end

-- ==========================================
-- 4. 特效层：一个可复用的 Frame + 贴图 + 动画
-- ==========================================
local spot = CreateFrame("Frame", "AP_SpotlightFrame", UIParent, "BackdropTemplate")
spot:SetSize(440, 150)
spot:SetFrameStrata("HIGH")
spot:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 },
})
spot:SetBackdropColor(0, 0, 0, 0.72)
spot:SetBackdropBorderColor(0.83, 0.69, 0.22, 0.9)
spot:Hide()

-- 位置：默认右上角。y 取 -230 是为了避开右上角的小地图。
local function ApplyPosition()
    EnsureDB()
    spot:ClearAllPoints()
    if AP_DB.spotlight.position == "TOPLEFT" then
        spot:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -250)
    else
        spot:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -30, -250)
    end
end
ApplyPosition()

-- ==========================================
-- 4.1 60 级 · 核心高光特写（职业序列帧图集）
-- ==========================================
-- 显示在自己的高光窗口固定位置（右上/左上，跟随「位置」按钮切换），
-- 不再放在屏幕正上方。先播完奥义动画，再接着出 20 级高光面板。
-- 只在核心等级达到 60 级（或 /AP nuliai 调试身份、试放）时出现。
-- 图片按职业 token 配置，统一放在 Media\spotlight\Spotlight-<职业名>.blp。
-- 统一规格：画布 1024²，BLP2（DXT5 + mipmap），约 1.3MB 一张；
-- 例外：术士保留 2048×1024 画布（约 2.7MB），因为横屏画面缩到 1024² 后看起来偏糊。
-- 图集是 Sprite Sheet（不同职业的列数、行数、有效帧数、显示尺寸都可能不同），
-- 所以不整张显示，而是用 SetTexCoord 逐帧裁剪，按 25 FPS 播放。
-- 九个职业的 5×4 图集已齐全（统一 1024² 画布 + BLP2 DXT5，术士保留 2048×1024 高清）；
-- 以后新增职业仍按这套规格制作后往 A.sheets 里加一项即可。
-- （远程队友看不到这张图，只有自己触发/试放时显示。）
-- 所有常量、状态和函数统一收进 SpotArt 一张表里。
-- ★ 原因：Spotlight.lua 顶层已经接近 Lua 5.1 的“单个函数最多 200 个 local”上限，
--   再铺开十几个顶层 local 会让整个插件加载失败（main function has more than 200 local variables）。
local SpotArt = {}
do
    local A = SpotArt
    A.fps = 25             -- 播放帧率
    -- 每帧裁剪时向内缩半个像素，避免线性采样把相邻帧的边渗进来（按 1024 宽画布算）
    A.texInset = 0.5 / 1024
    -- 当前正在播放的职业图集参数（Show 时按职业切换）
    A.cols, A.rows, A.frames = 5, 4, 19
    A.duration = A.frames / A.fps
    A.cropTop = 0
    A.cropBottom = 0
    A.cropLeft = 0
    A.cropRight = 0
    A.trimBottom = 1
    -- 职业 -> 图集配置；每个职业的网格/尺寸/水印裁剪都可以单独微调：
    --   cols/rows  图集几列几行
    --   frames     有效帧数（不写默认 = cols×rows）
    --   width/height 显示尺寸，按帧实际比例填就不容易变形
    --   cropTop    每帧顶部要跳过的透明边/水印（按整张画布高度比例算）
    --   cropBottom 每帧底部要裁掉的部分（水印行或透明边）
    --   cropLeft/cropRight 每帧左/右要裁掉的边（按整张画布宽度比例算）
    --   trimBottom 再从底部去掉的比例（1 = 不额外裁，0.92 = 裁 8%）
    --   duration   可选：把全部帧铺满多少秒；不写则按 25 FPS
    A.sheets = {
        WARLOCK = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Warlock.blp",
            -- 5×4、19 帧，画布 2048×1024（BLP2 DXT5，约 2.7MB，保留高清避免发糊）；裁剪比例沿用原始 TGA 数值：
            -- 上/下各留透明边，顶部多裁去左上角 AI 小标；左右共裁 92/2048（左 74、右 18）
            -- 让显示宽度和其他职业一致（320）
            cols = 5, rows = 4, frames = 19,
            width = 320, height = 165,
            cropTop = 54 / 1024,
            cropBottom = 38 / 1024,
            cropLeft = 74 / 2048,
            cropRight = 18 / 2048,
            trimBottom = 1,
            duration = 1.8,
        },
        DRUID = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Druid.blp",
            cols = 5, rows = 4, frames = 19,   -- 右下角第 20 格是空的透明格
            -- 这张图集本身被纵向拉长了约 2 倍（水印文字纵向明显偏高），
            -- 显示时按 16:9 左右的比例压回来，人物才不会显得瘦长
            width = 320, height = 167,
            cropTop = 32 / 2048,      -- 裁掉左上角 AI 小标
            cropBottom = 52 / 2048,   -- 裁掉底部 Dreamina 水印
            trimBottom = 1,
            duration = 1.8,
        },
        MAGE = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Mage.blp",
            cols = 5, rows = 4, frames = 20,
            -- 和德鲁伊同一套 5×4 图集规格（这张左上角没有 AI 小标）
            width = 320, height = 180,
            cropBottom = 52 / 2048,
            trimBottom = 1,
            duration = 1.8,
        },
        ROGUE = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Rogue.blp",
            cols = 5, rows = 4, frames = 20,
            width = 320, height = 166,
            cropTop = 36 / 2048,      -- 左上角 AI 小标
            cropBottom = 52 / 2048,   -- 底部 Dreamina 水印
            trimBottom = 1,
            duration = 1.8,
        },
        SHAMAN = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Shaman.blp",
            cols = 5, rows = 4, frames = 20,
            width = 320, height = 157,
            cropTop = 64 / 2048,      -- 左上角有两枚叠着的 AI 小标，一起裁掉
            cropBottom = 52 / 2048,
            cropLeft = 6 / 2048,      -- 裁掉每帧最左侧约 5px 的白边
            trimBottom = 1,
            duration = 1.8,
        },
        WARRIOR = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Warrior.blp",
            cols = 5, rows = 4, frames = 19,   -- 右下角第 20 格是空的透明格
            width = 320, height = 166,
            cropTop = 34 / 2048,      -- 左上角 AI 小标
            cropBottom = 52 / 2048,
            trimBottom = 1,
            duration = 1.8,
        },
        HUNTER = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Hunter.blp",
            cols = 5, rows = 4, frames = 20,
            width = 320, height = 166,
            cropTop = 34 / 2048,      -- 左上角 AI 小标
            cropBottom = 52 / 2048,   -- 底部 Dreamina 水印
            trimBottom = 1,
            duration = 1.8,
        },
        PALADIN = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Paladin.blp",
            cols = 5, rows = 4, frames = 20,
            width = 320, height = 180,
            cropBottom = 52 / 2048,   -- 这张左上角没有 AI 小标，只裁底部水印
            trimBottom = 1,
            duration = 1.8,
        },
        PRIEST = {
            path = "Interface\\AddOns\\AzerothParallel\\Media\\spotlight\\Spotlight-Priest.blp",
            cols = 5, rows = 4, frames = 20,
            width = 320, height = 180,
            cropBottom = 52 / 2048,   -- 这张左上角没有 AI 小标，只裁底部水印
            trimBottom = 1,
            duration = 1.8,
        },
    }
    -- 逐帧播放状态：每次触发重置为第 1 帧，播到最后一帧定格
    A.index = 0
    A.elapsed = 0
    A.playing = false
    -- 播放令牌：每次 Show 自增，用来防止旧预览的定时淡出误关新一轮特写
    A.token = 0

    local f = CreateFrame("Frame", "AP_SpotlightArtFrame", UIParent)
    A.frame = f
    f:SetSize(440, 195)
    f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -30, -250)
    f:SetFrameStrata("HIGH")
    f:EnableMouse(false)
    f:Hide()
    A.tex = f:CreateTexture(nil, "ARTWORK")
    A.tex:SetAllPoints()

    -- 裁剪函数：把帧序号（0 起）换算成 SetTexCoord 的左上右下坐标
    -- 图集按“从左到右、从上到下”排列：0~4 是第一行，5~9 是第二行，以此类推。
    A.ApplyFrame = function(index)
        index = math.max(0, math.min(A.frames - 1, index))
        local col = index % A.cols
        local row = math.floor(index / A.cols)
        local cellW = 1 / A.cols
        local cellH = 1 / A.rows
        local left = col * cellW + A.cropLeft + A.texInset
        local right = (col + 1) * cellW - A.cropRight - A.texInset
        local top = row * cellH + A.cropTop + A.texInset
        -- 底部多减去 cropBottom，把每一帧的水印行裁出显示区域
        local bottom = (row + 1) * cellH - A.cropBottom - A.texInset
        -- 再按该职业配置从底部往上裁掉一截（术士 0.92 裁 8%，德鲁伊 1 不额外裁）
        bottom = top + (bottom - top) * A.trimBottom
        A.tex:SetTexCoord(left, right, top, bottom)
    end

    f:SetScript("OnUpdate", function(self, elapsed)
        if not A.playing then return end
        A.elapsed = A.elapsed + elapsed
        local index = math.floor(A.elapsed * A.fps)
        if index >= A.frames - 1 then
            index = A.frames - 1
            A.playing = false      -- 最后一帧停留，不再往后走
        end
        if index ~= A.index then
            A.index = index
            A.ApplyFrame(index)
        end
    end)

    -- 淡入动画：和高光面板同步出现
    A.appearGroup = f:CreateAnimationGroup()
    local fade = A.appearGroup:CreateAnimation("Alpha")
    fade:SetFromAlpha(0)
    fade:SetToAlpha(1)
    fade:SetDuration(0.18)
    A.appearGroup:SetScript("OnFinished", function()
        if f:IsShown() then f:SetAlpha(1) end
    end)

    -- 淡出动画：3 秒后和高光面板一起收起
    A.fadeGroup = f:CreateAnimationGroup()
    fade = A.fadeGroup:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0)
    fade:SetDuration(0.35)
    A.fadeGroup:SetScript("OnFinished", function()
        f:Hide()
    end)

    -- 显示奥义动画；没有配图的职业直接隐藏，不影响原来的高光面板
    -- 只按职业精确匹配：每个职业只显示自己的图集，不会串图
    -- anchor 可选：{ 锚点, x, y } 与远程队友槽位同一套坐标；不传就用自己的高光位置（左上/右上）
    A.Show = function(classToken, anchor)
        local sheet = classToken and A.sheets[classToken]
        if not sheet then
            A.playing = false
            A.appearGroup:Stop()
            A.fadeGroup:Stop()
            f:Hide()
            return nil
        end
        -- 切换为该职业的图集参数（列数、行数、帧数、尺寸、水印裁剪）
        A.cols = sheet.cols
        A.rows = sheet.rows
        A.frames = sheet.frames or (sheet.cols * sheet.rows)
        -- 默认 25 FPS；若该职业配置了 duration，就按总时长反推帧率，保证不同帧数的动画播放时长一致
        A.fps = sheet.fps or (sheet.duration and (A.frames / sheet.duration)) or 25
        A.duration = A.frames / A.fps
        A.cropTop = sheet.cropTop or 0
        A.cropBottom = sheet.cropBottom
        A.cropLeft = sheet.cropLeft or 0
        A.cropRight = sheet.cropRight or 0
        A.trimBottom = sheet.trimBottom or 1
        f:SetSize(sheet.width, sheet.height)
        -- 上一轮的淡出可能还在跑，先停掉再重置透明度，否则新图会被拉成透明
        A.fadeGroup:Stop()
        A.appearGroup:Stop()
        A.tex:SetTexture(sheet.path)
        -- 自己的奥义动画跟高光面板用同一个固定位置（右上/左上，跟随「位置」按钮切换）；
        -- 队友的奥义动画传 anchor 时，直接放在对应队友槽位的位置上
        EnsureDB()
        f:ClearAllPoints()
        if anchor then
            f:SetPoint(anchor[1], UIParent, anchor[1], anchor[2], anchor[3])
        elseif AP_DB.spotlight.position == "TOPLEFT" then
            f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -250)
        else
            f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -30, -250)
        end
        -- 每次触发都从第 1 帧重新开始播放
        A.elapsed = 0
        A.index = 0
        A.playing = true
        A.token = A.token + 1
        A.ApplyFrame(0)
        f:SetAlpha(0)
        f:Show()
        A.appearGroup:Play()
        return A.token
    end

    A.FadeOut = function()
        if not f:IsShown() then return end
        A.playing = false          -- 淡出期间不再推进帧
        A.appearGroup:Stop()
        f:SetAlpha(1)
        A.fadeGroup:Stop()
        A.fadeGroup:Play()
    end
end

-- 左侧职业色竖条：让整块特写有“切进来”的视觉重量
local accent = spot:CreateTexture(nil, "ARTWORK")
accent:SetWidth(6)
accent:SetPoint("TOPLEFT", spot, "TOPLEFT", 0, 0)
accent:SetPoint("BOTTOMLEFT", spot, "BOTTOMLEFT", 0, 0)
accent:SetColorTexture(0.83, 0.69, 0.22, 1)

-- 头像背后的光晕（暴雪动作按钮的选中边框，ADD 混合后很像光）
local glow = spot:CreateTexture(nil, "BACKGROUND")
glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
glow:SetBlendMode("ADD")
glow:SetSize(170, 170)
glow:SetPoint("LEFT", spot, "LEFT", 34, 0)
glow:SetVertexColor(0.83, 0.69, 0.22, 0.8)

-- 头像本体：用 SetPortraitTexture 临时“拍”一张当前角色头像，不依赖外部图片
local portrait = spot:CreateTexture(nil, "ARTWORK")
portrait:SetSize(96, 96)
portrait:SetPoint("LEFT", spot, "LEFT", 22, 0)
pcall(portrait.SetMaskTexture, portrait, "Interface\\CharacterFrame\\TempPortraitAlphaMask")

-- 自定义立绘：叠在头像上面。图片文件不存在时只会透出下面的头像，不会变成空白。
-- 必须是 .tga / .blp；PNG 不会被加载。尺寸与头像一致，保持 110×110。
local portraitImage = spot:CreateTexture(nil, "ARTWORK")
portraitImage:SetSize(96, 96)
portraitImage:SetPoint("LEFT", spot, "LEFT", 22, 0)
portraitImage:Hide()

-- 四角星闪光：旋转 + 淡出，放在头像右上角
local spark = spot:CreateTexture(nil, "OVERLAY")
spark:SetTexture("Interface\\Cooldown\\star4")
spark:SetBlendMode("ADD")
spark:SetSize(60, 60)
spark:SetPoint("TOPRIGHT", portrait, "TOPRIGHT", 12, 14)
spark:SetVertexColor(1, 0.95, 0.7, 1)

-- 大字：第一行名字，第二行技能短名（技能名用职业色）
local mainText = spot:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
mainText:SetPoint("TOPLEFT", spot, "TOPLEFT", 140, -30)
mainText:SetWidth(280)
mainText:SetJustifyH("CENTER")
mainText:SetFont(mainText:GetFont(), 21, "OUTLINE")
mainText:SetSpacing(8)
mainText:SetText("")

-- 底部小字：装饰用，告诉屏幕前的你“这是高光时刻”
local subText = spot:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
subText:SetPoint("BOTTOM", spot, "BOTTOM", 80, 16)
subText:SetFont(subText:GetFont(), 12, "OUTLINE")
subText:SetText("|cff888888" .. AP_L["SPOT_OVERLAY_HEADER"] .. "|r")

-- 速度线：纯色细条，每条约自己宽度向左滑动并淡出。
-- 不用旋转贴图（WoW 的纯色纹理旋转后看不出形状），改用“多条错位细线”制造速度感。
local streakLines, streakGroups = {}, {}
for i = 1, 9 do
    local line = spot:CreateTexture(nil, "BORDER")
    -- 稍微加粗、加长一点，划过时更明显
    line:SetHeight((i % 3 == 0) and 4 or 3)
    local width = 80 + (i * 35) % 160
    line:SetWidth(width)
    line:SetPoint("TOPLEFT", spot, "TOPLEFT", 20 + (i * 40) % 160, -12 - (i - 1) * 14)
    line:SetBlendMode("ADD")
    line:SetColorTexture(1, 0.95, 0.8, 1)
    line:SetAlpha(0)

    local group = line:CreateAnimationGroup()
    local move = group:CreateAnimation("Translation")
    -- 划过时间拉长到 0.9 秒，让速度线多滞留一会儿
    move:SetDuration(0.9)
    move:SetOffset(-(width + 100), 0)
    local fade = group:CreateAnimation("Alpha")
    fade:SetDuration(0.9)
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0)
    -- 不同版本对“延迟”的支持不一样：AnimationGroup 上不一定有 SetStartDelay，
    -- 所以退一步挂到两条动画自身上；连动画都不支持就同时播放，最多损失一点错落感。
    local delay = (i - 1) * 0.05
    if move.SetStartDelay then pcall(move.SetStartDelay, move, delay) end
    if fade.SetStartDelay then pcall(fade.SetStartDelay, fade, delay) end

    streakLines[i] = line
    streakGroups[i] = group
end

-- 星光旋转动画：部分老客户端可能没有 Rotation 类型，创建失败就跳过
local sparkGroup
do
    local ok, group = pcall(function()
        local g = spark:CreateAnimationGroup()
        local spin = g:CreateAnimation("Rotation")
        spin:SetDegrees(160)
        spin:SetDuration(1.1)
        local fade = g:CreateAnimation("Alpha")
        fade:SetDuration(1.1)
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0)
        return g
    end)
    if ok then sparkGroup = group end
end

-- 整块特写的淡入 / 淡出
local appearGroup = spot:CreateAnimationGroup()
local appearFade = appearGroup:CreateAnimation("Alpha")
appearFade:SetFromAlpha(0)
appearFade:SetToAlpha(1)
appearFade:SetDuration(0.18)
-- 弹跳：基础缩放是 0.86，这里给一个明显大于 1 的终点，
-- 无论客户端把 SetScale 理解成绝对倍数还是相对倍数，都能看到放大效果。
-- 动画结束后由 OnFinished 统一归位到 1。
local appearPop = appearGroup:CreateAnimation("Scale")
appearPop:SetDuration(0.22)
appearPop:SetScale(1.16, 1.16)
-- 关键修正：部分客户端在动画结束后会把属性还原成动画开始前的值，
-- 表现就是“淡入一结束整块特写就消失了”。结束时强制拉回完整状态。
appearGroup:SetScript("OnFinished", function()
    if spot:IsShown() then
        spot:SetAlpha(1)
        spot:SetScale(1)
    end
end)

local disappearGroup = spot:CreateAnimationGroup()
local disappearFade = disappearGroup:CreateAnimation("Alpha")
disappearFade:SetFromAlpha(1)
disappearFade:SetToAlpha(0)
disappearFade:SetDuration(0.35)

-- 每次显示都换一个 token，防止旧的定时器把新一轮动画提前关掉
local activeToken = 0

-- 延迟执行。优先用官方 C_Timer；客户端没有 C_Timer 时，绝不能直接 callback()，
-- 否则会变成“高光一出现就立刻淡出”，视觉上只闪 0.5 秒。
-- 这里用自己的 OnUpdate 计时器兜底。
local pendingDelays = {}
local delayElapsed = 0
local delayTicker = CreateFrame("Frame")
delayTicker:Hide()
delayTicker:SetScript("OnUpdate", function(self, elapsed)
    delayElapsed = delayElapsed + elapsed
    for i = #pendingDelays, 1, -1 do
        local item = pendingDelays[i]
        if delayElapsed >= item.at then
            table.remove(pendingDelays, i)
            pcall(item.fn)
        end
    end
    if #pendingDelays == 0 then
        delayElapsed = 0
        self:Hide()
    end
end)

local function After(seconds, callback)
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(seconds, callback)
        return
    end
    table.insert(pendingDelays, { at = delayElapsed + seconds, fn = callback })
    delayTicker:Show()
end

-- 屏幕边缘闪光：只在触发瞬间闪一下职业色。
-- 不去移动 UIParent（震屏会影响所有暴雪界面和布局），只叠一层不接收鼠标的贴图。
local flash = CreateFrame("Frame", "AP_SpotlightFlash", UIParent)
flash:SetAllPoints(UIParent)
flash:SetFrameStrata("HIGH")
flash:EnableMouse(false)
flash:Hide()

-- 边缘光晕厚度：想调视觉效果只改这一个数
local FLASH_THICKNESS = 60

local function MakeFlashEdge()
    local tex = flash:CreateTexture(nil, "OVERLAY")
    tex:SetColorTexture(1, 1, 1, 1)
    tex:SetBlendMode("ADD")
    tex:SetAlpha(0)
    return tex
end

-- 上、下两条横边
local topEdge = MakeFlashEdge()
topEdge:SetPoint("TOPLEFT", flash, "TOPLEFT", 0, 0)
topEdge:SetPoint("TOPRIGHT", flash, "TOPRIGHT", 0, 0)
topEdge:SetHeight(FLASH_THICKNESS)
local bottomEdge = MakeFlashEdge()
bottomEdge:SetPoint("BOTTOMLEFT", flash, "BOTTOMLEFT", 0, 0)
bottomEdge:SetPoint("BOTTOMRIGHT", flash, "BOTTOMRIGHT", 0, 0)
bottomEdge:SetHeight(FLASH_THICKNESS)
-- 左、右两条竖边
local leftEdge = MakeFlashEdge()
leftEdge:SetPoint("TOPLEFT", flash, "TOPLEFT", 0, 0)
leftEdge:SetPoint("BOTTOMLEFT", flash, "BOTTOMLEFT", 0, 0)
leftEdge:SetWidth(FLASH_THICKNESS)
local rightEdge = MakeFlashEdge()
rightEdge:SetPoint("TOPRIGHT", flash, "TOPRIGHT", 0, 0)
rightEdge:SetPoint("BOTTOMRIGHT", flash, "BOTTOMRIGHT", 0, 0)
rightEdge:SetWidth(FLASH_THICKNESS)
local flashEdges = { topEdge, bottomEdge, leftEdge, rightEdge }

local flashGroups = {}
for i, tex in ipairs(flashEdges) do
    local group = tex:CreateAnimationGroup()
    local fade = group:CreateAnimation("Alpha")
    fade:SetDuration(0.5)
    fade:SetFromAlpha(0.45)
    fade:SetToAlpha(0)
    flashGroups[i] = group
end

local flashToken = 0
local function FlashEdges(color)
    for _, tex in ipairs(flashEdges) do
        tex:SetColorTexture(color.r, color.g, color.b, 1)
    end
    flash:Show()
    for _, group in ipairs(flashGroups) do
        group:Stop()
        group:Play()
    end
    flashToken = flashToken + 1
    local myToken = flashToken
    After(0.55, function()
        if flashToken == myToken then flash:Hide() end
    end)
end

-- 找队友的 unit token：/target 查名字太打扰玩家，这里直接遍历小队/团队
local function FindUnitByName(name)
    if type(name) ~= "string" or name == "" then return nil end
    local function matches(unit)
        if not UnitExists or not UnitExists(unit) then return false end
        local ok, unitName = pcall(UnitName, unit)
        if not ok or type(unitName) ~= "string" or IsSecret(unitName) then return false end
        return unitName == name
    end
    if matches("player") then return "player" end
    for i = 1, 4 do
        if matches("party" .. i) then return "party" .. i end
    end
    for i = 1, 40 do
        if matches("raid" .. i) then return "raid" .. i end
    end
    return nil
end

-- 画头像：自己/队友用真实头像；找不到 unit 时退化成职业图标
local function SetSpotPortrait(classToken, unitToken)
    if unitToken and type(SetPortraitTexture) == "function" then
        local ok = pcall(SetPortraitTexture, portrait, unitToken)
        if ok then return end
    end
    local icon = "Interface\\Icons\\ClassIcon_" .. tostring(classToken)
    local ok = pcall(portrait.SetTexture, portrait, icon)
    if not ok then pcall(portrait.SetTexture, portrait, "Interface\\Icons\\INV_Misc_QuestionMark") end
end

-- ==========================================
-- 5. 核心：显示一次高光
-- ==========================================
-- name       显示的名字（自己用 RP 名，队友用收到的名字）
-- label      技能短名
-- classToken 职业 token，用来取职业色和职业图标
-- unitToken  头像来源，nil 时用职业图标
-- soundKind  "EPIC" 或 nil
local function ShowHighlight(name, label, classToken, unitToken, soundKind, imagePath, force)
    EnsureDB()
    -- force = 试放按钮：即使总开关关着也允许预览
    if not force and not AP_DB.spotlight.enabled then return end
    -- 组队限制放在事件入口处理；试放按钮始终可用，方便单人调试

    -- 名字和技能短名都会直接拼进 FontString，先清一遍，防止存档里的奇怪字符破坏排版
    name = Sanitize(name, 40)
    label = Sanitize(label, 20)
    if name == "" then name = AP_L["SPOT_OVERLAY_UNKNOWN_NAME"] end
    if label == "" then label = AP_L["SPOT_CORE_FALLBACK_LABEL"] end

    local color = ClassColor(classToken)
    -- 自己触发/试放时用当前流派的主题色；远程队友保持职业色
    if unitToken == "player" then
        local theme = GetThemeColor(classToken)
        if theme then color = theme end
    end
    local hex = HexCode(color)

    -- 边框、竖条、光晕、星光、速度线全部染成职业色
    spot:SetBackdropBorderColor(color.r, color.g, color.b, 0.9)
    accent:SetColorTexture(color.r, color.g, color.b, 1)
    glow:SetVertexColor(color.r, color.g, color.b, 0.8)
    spark:SetVertexColor(
        math.min(1, color.r + 0.25),
        math.min(1, color.g + 0.25),
        math.min(1, color.b + 0.25),
        1
    )
    for _, line in ipairs(streakLines) do
        line:SetColorTexture(color.r, color.g, color.b, 1)
    end

    -- 头像永远先铺好作为兜底；配置了立绘图片就叠上去。
    -- 图片路径写错/文件不存在时，露出的仍然是头像，不会变成一块空白。
    SetSpotPortrait(classToken, unitToken)
    if type(imagePath) == "string" and imagePath ~= "" then
        portraitImage:SetTexture(imagePath)
        portraitImage:Show()
    else
        portraitImage:Hide()
    end
    mainText:SetText(string.format(AP_L["SPOT_OVERLAY_MAIN"], name, hex .. label .. "|r"))

    -- 60 级「奥义动画」：实战达到满级才显示；试放（force=true）不受等级限制，
    -- 方便低等级玩家提前看到效果。只显示本职业自己的图，没有配图就不显示。
    local artToken
    if (force or GetCoreLevel() >= MAX_CORE_LEVEL) and AP_DB.spotlight.artEnabled ~= false then
        artToken = SpotArt.Show(classToken)
    else
        SpotArt.Show(nil)
    end

    activeToken = activeToken + 1
    local myToken = activeToken

    -- 显示高光面板（淡入 + 弹跳 + 速度线 + 停留 3 秒后淡出）。
    -- 抽成函数是为了有奥义动画时，等动画播完再调用它，实现“先动画、后高光”。
    local function RevealSpotPanel()
        -- 先显示再淡入，避免上一轮的淡出把新内容吃成透明
        -- 这里必须把上一轮的淡出动画也停掉，否则它会继续把 alpha 拉向 0
        disappearGroup:Stop()
        spot:SetAlpha(0)
        spot:SetScale(0.86) -- 弹跳动画的起点
        spot:Show()

        appearGroup:Stop()
        appearGroup:Play()

        for _, group in ipairs(streakGroups) do
            group:Stop()
            group:Play()
        end
        if sparkGroup then
            sparkGroup:Stop()
            sparkGroup:Play()
        end

        -- 停留 3 秒后淡出；token 对不上说明期间弹了新的高光，就放弃这次收尾
        After(3, function()
            if activeToken ~= myToken then return end
            -- 淡出前先确保完全可见，避免透明度被上一段动画还原成 0 后，
            -- 淡出动画的 FromAlpha=1 又把它拉起来，造成“第二次闪烁”。
            spot:SetAlpha(1)
            disappearGroup:Stop()
            disappearGroup:Play()
        end)
        disappearGroup:SetScript("OnFinished", function()
            if activeToken == myToken then spot:Hide() end
        end)
    end

    FlashEdges(color)

    if artToken then
        -- 有奥义动画时：先藏住高光面板，等动画播完再在同一个位置接上；
        -- 40 级本地音效跟着奥义动画一起响，而不是等到高光面板出现才响
        spot:Hide()
        PlaySpotSound(soundKind, force)
        After(SpotArt.duration, function()
            if activeToken ~= myToken then return end
            SpotArt.FadeOut()
            RevealSpotPanel()
        end)
    else
        -- 没有动画可播时（未解锁 / 未配图 / 开关关闭），音效仍跟着高光面板一起响
        PlaySpotSound(soundKind, force)
        RevealSpotPanel()
    end
end

-- ==========================================
-- 6. 广播：让同队/同团/同会的插件用户也看到
-- ==========================================
-- 消息格式：H1|职业|RP名|技能短名
-- 字段都很短，SendAddonMessage 默认 255 字节上限完全够用。
local lastSendAt = 0

local function CanSend()
    local inRaid = (IsInRaid and IsInRaid()) or (GetNumRaidMembers and GetNumRaidMembers() > 0)
    local inParty = (IsInGroup and IsInGroup()) or (GetNumPartyMembers and GetNumPartyMembers() > 0)
    local inGuild = (IsInGuild and IsInGuild()) or (GetGuildInfo and GetGuildInfo("player") ~= nil)
    return inRaid, inParty, inGuild
end

local function BroadcastHighlight(classToken, label)
    EnsureDB()
    if not AP_DB.spotlight.broadcast then return end
    if type(SendAddonMessage) ~= "function" then return end

    -- 1 秒内只发一条，避免连续按技能把队伍频道刷爆
    local now = Now()
    if now - lastSendAt < 1 then return end

    local className = Sanitize(classToken, 20)
    local displayName = Sanitize(GetDisplayName(), 40)
    local safeLabel = Sanitize(label, 20)
    if className == "" or displayName == "" or safeLabel == "" then return end

    local inRaid, inParty, inGuild = CanSend()
    if not (inRaid or inParty or inGuild) then return end

    lastSendAt = now
    local message = PROTOCOL .. "|" .. className .. "|" .. displayName .. "|" .. safeLabel
    if inRaid then pcall(SendAddonMessage, PREFIX, message, "RAID") end
    if inParty and not inRaid then pcall(SendAddonMessage, PREFIX, message, "PARTY") end
    if inGuild then pcall(SendAddonMessage, PREFIX, message, "GUILD") end
end

-- ==========================================
-- 6.1 远程队友的 5 个独立槽位（1~5 区域）
-- ==========================================
-- 多个队友同时开爆发时，每人占用一个槽位，绝不互相覆盖。
-- 位置固定在屏幕右侧竖排：主特写下方，1 号最上，5 号最下。
-- 五个固定区域：右上、右中、左上、左中、中上
-- 想改大小只改宽高；想挪区域改 SLOT_POINTS。
local REMOTE_SLOTS = 5
local REMOTE_SLOT_WIDTH = 440
local REMOTE_SLOT_HEIGHT = 150
local SLOT_POINTS = {
    { "TOPRIGHT", -20, -250 }, -- 1 右上，和左上同高
    { "RIGHT",    -20, 0 },    -- 2 右中
    { "TOPLEFT",   20, -250 }, -- 3 左上，和右上同高
    { "LEFT",      20, 0 },    -- 4 左中
    { "TOP",        0, -250 }, -- 5 中央顶部
}

local remoteSlots = {}
for i = 1, REMOTE_SLOTS do
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    f:SetSize(REMOTE_SLOT_WIDTH, REMOTE_SLOT_HEIGHT)
    local p = SLOT_POINTS[i] or SLOT_POINTS[REMOTE_SLOTS]
    f:SetPoint(p[1], UIParent, p[1], p[2], p[3])
    f:SetFrameStrata("HIGH")
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    f:SetBackdropColor(0, 0, 0, 0.78)
    f:SetBackdropBorderColor(0.83, 0.69, 0.22, 0.9)
    f:Hide()

    -- 左侧职业色竖条（和主特写同一个视觉语言）
    local accent = f:CreateTexture(nil, "ARTWORK")
    accent:SetWidth(5)
    accent:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    accent:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
    accent:SetColorTexture(1, 1, 1, 1)

    local portrait = f:CreateTexture(nil, "ARTWORK")
    portrait:SetSize(96, 96)
    portrait:SetPoint("LEFT", f, "LEFT", 22, 0)
    pcall(portrait.SetMaskTexture, portrait, "Interface\\CharacterFrame\\TempPortraitAlphaMask")

    local text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("TOPLEFT", f, "TOPLEFT", 140, -24)
    text:SetWidth(REMOTE_SLOT_WIDTH - 160)
    text:SetJustifyH("LEFT")
    text:SetSpacing(6)
    text:SetFont(text:GetFont(), 18, "OUTLINE")

    remoteSlots[i] = {
        frame = f,
        accent = accent,
        portrait = portrait,
        text = text,
        expireAt = 0,
        token = 0,
    }
end

-- 队友槽位顺序：第二次一定和自己相反方向，然后右中、左中，最后中央顶部
local function GetRemoteSlotOrder()
    EnsureDB()
    local pos = AP_DB.spotlight.position
    if pos == "TOPLEFT" then
        -- 自己在左上：右上、右中、左中、中央顶部
        return { 1, 2, 4, 5 }
    elseif pos == "TOPRIGHT" then
        -- 自己在右上：左上、右中、左中、中央顶部
        return { 3, 2, 4, 5 }
    end
    return { 1, 2, 3, 4, 5 }
end

-- 显示一条远程高光：先找空槽，5 个全满就复用最早到期的那个
local function ShowRemoteHighlight(name, label, classToken, unitToken, forcedIndex)
    EnsureDB()
    if not AP_DB.spotlight.enabled then return end
    -- 组队限制由 OnAddonMessage 入口处理；调试接口 /run 仍可直接调用

    name = Sanitize(name, 40)
    label = Sanitize(label, 20)
    if name == "" or label == "" then return end

    local color = ClassColor(classToken)
    local now = Now()

    local slot
    if forcedIndex and remoteSlots[forcedIndex] then
        slot = remoteSlots[forcedIndex]
    else
        local order = GetRemoteSlotOrder()
        for _, idx in ipairs(order) do
            if not remoteSlots[idx].frame:IsShown() then
                slot = remoteSlots[idx]
                break
            end
        end
        if not slot then
            slot = remoteSlots[order[1]]
            for _, idx in ipairs(order) do
                if remoteSlots[idx].expireAt < slot.expireAt then
                    slot = remoteSlots[idx]
                end
            end
        end
    end

    -- 每次占用都换 token：旧槽位如果被复用，旧的隐藏回调不会被误触发
    slot.token = slot.token + 1
    local myToken = slot.token
    slot.expireAt = now + 3.4

    slot.frame:SetBackdropBorderColor(color.r, color.g, color.b, 0.9)
    slot.accent:SetColorTexture(color.r, color.g, color.b, 1)

    -- 先试着画队友的真实头像；找不到单位就退回职业图标
    local usedPortrait = unitToken and type(SetPortraitTexture) == "function"
        and pcall(SetPortraitTexture, slot.portrait, unitToken)
    if not usedPortrait then
        local icon = "Interface\\Icons\\ClassIcon_" .. tostring(classToken)
        if not pcall(slot.portrait.SetTexture, slot.portrait, icon) then
            slot.portrait:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        end
    end

    slot.text:SetText(string.format(AP_L["SPOT_OVERLAY_SLOT"], name, HexCode(color) .. label .. "|r"))
    slot.frame:SetAlpha(1)
    slot.frame:Show()

    -- 3 秒后淡出。淡出动画按槽位复用，避免每次触发都新建 AnimationGroup。
    After(3, function()
        if slot.token ~= myToken then return end
        local group = slot.frame.apFadeOut
        if not group then
            group = slot.frame:CreateAnimationGroup()
            local fade = group:CreateAnimation("Alpha")
            fade:SetDuration(0.3)
            fade:SetFromAlpha(1)
            fade:SetToAlpha(0)
            slot.frame.apFadeOut = group
        end
        -- 每次播放前更新 OnFinished：槽位可能已经被新玩家复用，
        -- 用当前这次显示的 token 判断，避免旧回调把新内容隐藏掉。
        group:SetScript("OnFinished", function()
            if slot.token == myToken then slot.frame:Hide() end
        end)
        group:Stop()
        group:Play()
    end)
end

-- 接收端防刷屏：同一个发送者 3 秒内只显示一次。
-- 不同玩家不再互相挤占，各自拿一个槽位。
local lastRemoteAt = {}

local function OnAddonMessage(prefix, message, sender)
    EnsureDB()
    -- 勾选“只在组队/团队中触发”后，单人状态直接跳过
    if AP_DB.spotlight.groupOnly and not IsInGroupNow() then return end
    if type(prefix) ~= "string" or IsSecret(prefix) or prefix ~= PREFIX then return end
    if type(message) ~= "string" or IsSecret(message) then return end

    if not AP_DB.spotlight.enabled then return end
    local classToken, displayName, label = message:match("^H1|([^|]*)|([^|]*)|(.*)$")
    if not classToken or not CLASS_TOKENS[classToken] then return end

    displayName = Sanitize(displayName, 40)
    label = Sanitize(label, 20)
    if displayName == "" or label == "" then return end
    if type(sender) ~= "string" or IsSecret(sender) then return end

    -- 跨服名字可能带“-服务器”，这里只取角色名
    local senderName = sender:match("^([^%-]+)") or sender
    local okMyName, myName = pcall(UnitName, "player")
    if okMyName and type(myName) == "string" and myName == senderName then return end

    local now = Now()
    if lastRemoteAt[senderName] and now - lastRemoteAt[senderName] < 3 then return end
    lastRemoteAt[senderName] = now

    -- 远程队友的高光只显示画面，不播声音：
    -- 声音文件在每个人自己的客户端里，别让别人的高光用你的音效乱响。
    ShowRemoteHighlight(displayName, label, classToken, FindUnitByName(senderName))
end

-- ==========================================
-- 7. 事件：监听自己成功施放技能
-- ==========================================
-- UNIT_SPELLCAST_SUCCEEDED 的参数顺序各版本不同：
--   现代：unit, castGUID, spellID
--   老版：unit, spellName, spellRank, spellID
-- 所以下面不认死参数位置，而是挑“看起来像数字”的那个当 spellID。
local lastCastAt = {}
local lastShowAt = 0

-- 本场战斗是否已经出过高光：进入战斗后只允许一次。
-- 不能只在「脱战」时立刻清零：战斗里偶尔会出现一瞬间的假脱战（机制、假死、复活判定等），
-- 之前一脱战就清零，重新进战后第二次施放又会弹一遍，看起来就是“同一场战斗出现两次”。
local shownThisCombat = false
local lastHighlightAt = 0   -- 最近一次真的弹出高光的时间
local lastRegenAt = 0       -- 最近一次脱战的时间
-- 秒：脱战或开怪前后这段时间内，视为「同一场战斗的延续」，不重新给机会
local SAME_COMBAT_GRACE = 15

-- 本地触发间隔由玩家在右页「释放间隔」调整（1~10 分钟）
local lastTriggerAt = 0

-- 调试日志：默认关闭。
-- 用来确认“到底有没有收到施法事件、事件里的技能 ID 和名字是什么”。
local debugEnabled = false
local function DebugPrint(text)
    if not debugEnabled then return end
    print("|cffffd700[" .. AP_L["DEBUG_SPOT_TAG"] .. "]|r " .. tostring(text))
end

local eventFrame = CreateFrame("Frame")
local function SafeRegister(frame, event)
    if type(frame.RegisterEvent) == "function" then
        pcall(frame.RegisterEvent, frame, event)
    end
end
SafeRegister(eventFrame, "UNIT_SPELLCAST_SUCCEEDED")
SafeRegister(eventFrame, "CHAT_MSG_ADDON")
-- 进战/脱战事件：脱战只记录时间，进战时再判断要不要重置「本场已触发」
SafeRegister(eventFrame, "PLAYER_REGEN_DISABLED")
SafeRegister(eventFrame, "PLAYER_REGEN_ENABLED")

eventFrame:SetScript("OnEvent", function(self, event, arg1, arg2, arg3, arg4)
    if event == "PLAYER_REGEN_ENABLED" then
        -- 脱战只记时间，不马上清零；真正清零放到下一次进战时判断，
        -- 这样战斗中的假脱战不会骗到一次新的高光。
        lastRegenAt = Now()
        return
    end

    if event == "PLAYER_REGEN_DISABLED" then
        local now = Now()
        -- 两种情况仍算同一场战斗，保留「本场已触发」标记：
        --   1. 刚脱战不到 15 秒又进战（假脱战、被重新拉进战斗）；
        --   2. 刚弹出高光不到 15 秒就开怪（开怪前预铺核心技能）。
        local sameCombat = (lastRegenAt > 0 and now - lastRegenAt < SAME_COMBAT_GRACE)
            or (lastHighlightAt > 0 and now - lastHighlightAt < SAME_COMBAT_GRACE)
        if not sameCombat then
            shownThisCombat = false
        end
        return
    end

    if event == "CHAT_MSG_ADDON" then
        -- CHAT_MSG_ADDON: prefix, message, channel, sender
        OnAddonMessage(arg1, arg2, arg4)
        return
    end

    if debugEnabled then
        DebugPrint(string.format(AP_L["DEBUG_SPOT_ARGS"],
            type(arg1), type(arg2), type(arg3), type(arg4), tostring(IsSecret(arg3))))
    end

    -- 只关心自己；队友的技能由广播那边处理。
    -- 先确认 arg1 是普通字符串，secret 值不能直接比较。
    if type(arg1) ~= "string" or IsSecret(arg1) or arg1 ~= "player" then return end

    local spellID, eventName
    if type(arg2) == "number" then
        spellID = arg2
    elseif type(arg3) == "number" then
        spellID = arg3
    elseif type(arg4) == "number" then
        spellID = arg4
    end

    -- 关键坑：现代客户端的第二个参数是施法 GUID（形如 "Cast-3-..."），
    -- 只有老版本才是技能名。必须把 GUID 排除掉，否则后面拿它当技能名去查表，
    -- 真正的名字兜底就永远不会执行，私服改了技能 ID 时会完全不触发。
    if type(arg2) == "string" and not IsSecret(arg2) and arg2:sub(1, 5) ~= "Cast-" then
        eventName = arg2
    end

    -- secret 值不能读、不能比较，直接放弃这次触发
    if spellID and IsSecret(spellID) then return end
    if eventName and IsSecret(eventName) then eventName = nil end
    if not spellID and not eventName then return end

    -- 起手高光让位给正面形象：Emotes.lua 登记了这次施法，消费后跳过本次高光
    if AP_SuppressSpotlightAt and (GetTime() - AP_SuppressSpotlightAt > 20) then
        AP_SuppressSpotlightSpell = nil
        AP_SuppressSpotlightAt = nil
    end
    local suppressedHighLight = false
    if spellID and AP_SuppressSpotlightSpell == spellID then
        AP_SuppressSpotlightSpell = nil
        AP_SuppressSpotlightAt = nil
        suppressedHighLight = true
    end

    if debugEnabled then
        DebugPrint(string.format(AP_L["DEBUG_SPOT_RECEIVED"],
            tostring(spellID), tostring(eventName), tostring(FetchSpellName(spellID))))
    end

    EnsureDB()
    -- 高光总开关只拦高光视觉和广播；40/50 特效不受它影响
    local highLightEnabled = AP_DB.spotlight.enabled
    -- 勾选“只在组队/团队中触发”后，单人状态直接跳过
    if AP_DB.spotlight.groupOnly and not IsInGroupNow() then
        DebugPrint(AP_L["DEBUG_SPOT_SOLO"])
        return
    end

    local classToken = CurrentClass()
    if not classToken then return end

    local now = Now()
    local custom = GetCustomSpell()
    local coreLevel = custom and GetCoreLevel() or 0
    local info

    if debugEnabled then
        DebugPrint(string.format(AP_L["DEBUG_SPOT_CORE"],
            tostring(custom), tostring(coreLevel)))
    end

    if debugEnabled then
        DebugPrint(string.format(AP_L["DEBUG_SPOT_MODE"],
            custom and string.format(AP_L["DEBUG_SPOT_MODE_CUSTOM"], custom)
                or AP_L["DEBUG_SPOT_MODE_DEFAULT"],
            tostring(classToken)))
    end

    -- ===== 新规则：必须先选定核心技能；没选就不触发任何高光 =====
    -- （30 级前球池蓄力阶段不会弹出高光，旧的默认职业表已停用）
    if not custom then
        if debugEnabled then
            DebugPrint(string.format(AP_L["DEBUG_SPOT_DEFAULT_MISS"],
                tostring(classToken), tostring(spellID)))
        end
        return
    end

    -- 只认玩家选定的那一个核心技能：优先按候选表里的 ID 命中，
    -- 中文客户端再用技能名兜底（覆盖多等级技能名相同但 ID 不同的情况）。
    local entry = FindCoreEntry(custom, classToken)
    local officialName = eventName or FetchSpellName(spellID)
    local matched = false
    if spellID and entry and entry.ids then
        for _, id in ipairs(entry.ids) do
            if id == spellID then matched = true; break end
        end
    end
    if not matched and spellID and type(AP_DB.spotlight.coreSpellIDs) == "table" then
        for _, id in ipairs(AP_DB.spotlight.coreSpellIDs) do
            if id == spellID then matched = true; break end
        end
    end
    local customID = tonumber(custom)
    if not matched and customID and spellID and spellID == customID then matched = true end
    if not matched and officialName then
        matched = (officialName == custom) or (officialName:find(custom, 1, true) ~= nil)
            or (entry and entry.en and officialName == entry.en)
    end
    if not matched then
        if debugEnabled then
            DebugPrint(string.format(AP_L["DEBUG_SPOT_CUSTOM_MISS"],
                custom, tostring(officialName)))
        end
        return
    end

    local displaySpellID = (entry and entry.id) or spellID or customID
    local label = FetchSpellName(spellID or displaySpellID) or custom
    info = { label = label, official = custom, id = spellID or displaySpellID, sound = "EPIC" }

    local inCombat = InCombatLockdown()

    -- 脱战时间够久之后的普通施放：把上一场战斗的标记放掉，允许重新触发。
    -- 15 秒内刚出过高光的，仍算同一场（比如开怪前预铺技能）。
    if not inCombat and shownThisCombat and now - lastHighlightAt >= SAME_COMBAT_GRACE then
        shownThisCombat = false
    end

    -- 每场战斗只触发一次：本场已经出过高光，剩下时间再放核心技能也不弹
    if inCombat and shownThisCombat then
        if debugEnabled then DebugPrint(AP_L["DEBUG_SPOT_ALREADY"]) end
        return
    end

    -- 释放间隔：只用来约束脱战时的连续试放；
    -- 战斗中“一场只弹一次”已经由上面的 shownThisCombat 兜住，不再叠加分钟冷却。
    if not inCombat then
        local cooldownMinutes = math.floor(tonumber(AP_DB.spotlight.cooldownMinutes) or 1)
        if cooldownMinutes < 0 then cooldownMinutes = 0 end
        if cooldownMinutes > 10 then cooldownMinutes = 10 end
        if cooldownMinutes > 0 then
            local cooldownSec = cooldownMinutes * 60
            if lastTriggerAt > 0 and now - lastTriggerAt < cooldownSec then
                if debugEnabled then
                    DebugPrint(string.format(AP_L["DEBUG_SPOT_COOLDOWN"],
                        math.ceil(cooldownSec - (now - lastTriggerAt))))
                end
                return
            end
        end
    end

    -- 同一技能 3 秒内只弹一次；全局 0.5 秒内只弹一次（防止连按多个技能时叠在一起）
    local key = spellID or info.id or info.label
    if lastCastAt[key] and now - lastCastAt[key] < 3 then return end
    if now - lastShowAt < 0.5 then return end
    lastCastAt[key] = now
    lastShowAt = now
    lastTriggerAt = now

    -- ===== 核心技能培养的等级门槛 =====
    -- 40/50 特效有各自的开关，独立于 20 级高光开关
    if custom and AP_Aura and AP_Aura.Trigger then
        -- 特效来源可以是主流派，也可以是玩家在核心页选中的兼修流派
        local effectFaction = GetSelectedEffectFaction()
        if effectFaction then
            AP_Aura.Trigger(classToken, effectFaction)
        end
    end

    -- 起手让位给正面形象时，只跳过本次高光视觉和广播；特效已经执行过了
    if suppressedHighLight then
        if debugEnabled then DebugPrint(AP_L["DEBUG_SPOT_YIELD"]) end
        return
    end

    -- 20 级才出现高光视觉与广播
    if custom and coreLevel < 20 then
        if debugEnabled then
            DebugPrint(string.format(AP_L["DEBUG_SPOT_LOW"], coreLevel))
        end
        return
    end
    if not highLightEnabled then
        if debugEnabled then DebugPrint(AP_L["DEBUG_SPOT_DISABLED"]) end
        return
    end

    -- 改过名就用新名字；否则跟称谓典籍的流派称呼走
    local displayLabel = GetCoreDisplayLabel(info.official, info.label)
    -- 本机按技能 ID 找立绘；远程队友不会加载你的图片文件，所以不加进广播
    local imagePath = info.id and PORTRAIT_IMAGES[info.id]
    ShowHighlight(GetDisplayName(), displayLabel, classToken, "player", info.sound, imagePath)
    BroadcastHighlight(classToken, displayLabel)
    -- 不管是在战斗中还是脱战试放，都记成「本场已经出过」：
    -- 否则开怪前预铺技能、开战后第一次施放会再弹一次，就是玩家看到的“一场两次”。
    shownThisCombat = true
    lastHighlightAt = now
end)

-- ==========================================
-- 8. 设置页（第 4 个 Tab：核心奥义）
-- ==========================================
-- 先占个名字，面板创建成功后再换成真正的刷新函数（供 /AP 调试和以后扩展调用）
local RefreshSkillList = function() end
local RefreshCoreUI -- 核心技能培养视图的刷新函数，UI 块里赋值
local previewBtn, posBtn

-- 整个核心页 UI 构建包进立即执行函数：
-- Lua 5.1 顶层主函数最多 200 个 local，UI 里大量临时 local 留在顶层会触发
-- "main function has more than 200 local variables"。
;(function()
local panel = AP_Panels and AP_Panels[4]
if panel and panel.LeftPage and panel.RightPage then
    local left, right = panel.LeftPage, panel.RightPage

    -- ==========================================
    -- 左页重做：核心技能培养
    -- ==========================================
    -- 未选：从当前职业/流派的“技能”词条里挑一个；
    -- 已选：显示核心技能卡片、等级、按等级解锁的功能。
    local chooseFrame = CreateFrame("Frame", nil, left)
    chooseFrame:SetAllPoints(left)

    local coreFrame = CreateFrame("Frame", nil, left)
    coreFrame:SetAllPoints(left)
    coreFrame:Hide()

    local chooseIntro = chooseFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    chooseIntro:SetPoint("TOPLEFT", chooseFrame, "TOPLEFT", 30, -86)
    chooseIntro:SetWidth(340)
    chooseIntro:SetJustifyH("LEFT")
    chooseIntro:SetSpacing(4)
    chooseIntro:SetFont(chooseIntro:GetFont(), 15, "")
    chooseIntro:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    chooseIntro:SetText(AP_L["SPOT_CORE_CHOOSE_INTRO"])

    -- 是否处于「换核心」选择状态：此时旧核心还完整保留，直到选中新核心才一次性切换
    local choosingChange = false
    -- 这两个函数在下面才真正赋值；这里先声明，方便按钮回调引用
    local FillChooseList, OpenChangeCore

    local chooseScroll = CreateFrame("ScrollFrame", nil, chooseFrame, "UIPanelScrollFrameTemplate")
    -- 上方留给说明文字 + 球池蓄力显示；列表放在它们下面
    chooseScroll:SetPoint("TOPLEFT", chooseFrame, "TOPLEFT", 30, -352)
    chooseScroll:SetSize(340, 140)
    local chooseChild = CreateFrame("Frame", nil, chooseScroll)
    chooseChild:SetWidth(320)
    chooseChild:SetHeight(1)
    chooseScroll:SetScrollChild(chooseChild)

    local chooseEmpty = chooseFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    chooseEmpty:SetPoint("TOP", chooseFrame, "TOP", 0, -200)
    chooseEmpty:SetFont(chooseEmpty:GetFont(), 14, "")
    chooseEmpty:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
    chooseEmpty:SetText(AP_L["SPOT_CORE_CHOOSE_EMPTY"])
    chooseEmpty:Hide()

    -- 扫描当前客户端法术书：用于判断候选技能是否已经学会。
    local function BuildSpellBookInfoMap()
        local map = {}

        -- 1) 现代法术书
        if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
            and C_SpellBook.GetSpellBookSkillLineInfo
            and C_SpellBook.GetSpellBookItemInfo then
            local okLines, lineCount = pcall(C_SpellBook.GetNumSpellBookSkillLines)
            if okLines and type(lineCount) == "number" then
                for lineIndex = 1, lineCount do
                    local okLine, lineInfo = pcall(C_SpellBook.GetSpellBookSkillLineInfo, lineIndex)
                    if okLine and type(lineInfo) == "table" then
                        local offset = lineInfo.itemIndexOffset or 0
                        local count = lineInfo.numSpellBookItems or 0
                        local isRace = type(lineInfo.name) == "string" and lineInfo.name:find("种族") ~= nil
                        for j = 1, count do
                            local okItem, itemInfo = pcall(C_SpellBook.GetSpellBookItemInfo, offset + j, "spell")
                            if okItem and type(itemInfo) == "table" and itemInfo.spellID then
                                local name = FetchSpellName(itemInfo.spellID)
                                if name and not map[name] then
                                    local passive = false
                                    local harmful = false
                                    if C_Spell and C_Spell.IsSpellPassive then
                                        local okP, p = pcall(C_Spell.IsSpellPassive, itemInfo.spellID)
                                        passive = okP and p or false
                                    end
                                    if C_Spell and C_Spell.IsSpellHarmful then
                                        local okH, h = pcall(C_Spell.IsSpellHarmful, itemInfo.spellID)
                                        harmful = okH and h or false
                                    end
                                    map[name] = {
                                        spellID = itemInfo.spellID,
                                        passive = passive,
                                        harmful = harmful,
                                        race = isRace,
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end

        -- 1.5) 旧内核（1.12 / 3.3.5 等）的法术书：按页扫描每一条已学会的技能
        if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines) then
            local getNumTabs = rawget(_G, "GetNumSpellTabs")
            local getTabInfo = rawget(_G, "GetSpellTabInfo")
            local getItemName = rawget(_G, "GetSpellBookItemName")
            if type(getNumTabs) == "function" and type(getTabInfo) == "function"
                and type(getItemName) == "function" then
                local okTabs, tabCount = pcall(getNumTabs)
                if okTabs and type(tabCount) == "number" then
                    for tab = 1, tabCount do
                        local okTab, _, _, offset, numSpells = pcall(getTabInfo, tab)
                        if okTab and type(offset) == "number" and type(numSpells) == "number" then
                            for j = offset + 1, offset + numSpells do
                                local okName, name, _, spellID = pcall(getItemName, j, "spell")
                                if okName and type(name) == "string" and name ~= "" and not map[name] then
                                    map[name] = { spellID = type(spellID) == "number" and spellID or 0 }
                                end
                            end
                        end
                    end
                end
            end
        end

        -- 2) 旧版天赋树：补上法术书里没有的天赋技能
        if type(GetNumTalentTabs) == "function" and type(GetTalentInfo) == "function" then
            local okTabs, tabCount = pcall(GetNumTalentTabs)
            if okTabs and type(tabCount) == "number" then
                for tab = 1, tabCount do
                    for index = 1, 30 do
                        local ok, name = pcall(GetTalentInfo, tab, index)
                        if not ok or type(name) ~= "string" or name == "" then break end
                        if not map[name] then
                            map[name] = { talent = true }
                        end
                    end
                end
            end
        end

        return map
    end

    -- 判断候选技能是否已学会：优先看它是否出现在法术书扫描结果里，
    -- 再退回到客户端的 IsPlayerSpell / IsSpellKnown 逐个 ID 查询。
    local function IsCoreEntryLearned(entry, spellInfo)
        if not entry then return false end
        local info = spellInfo and spellInfo[entry.official]
        if info and info.spellID then return true end
        if entry.ids then
            for _, id in ipairs(entry.ids) do
                if type(IsPlayerSpell) == "function" then
                    local ok, learned = pcall(IsPlayerSpell, id)
                    if ok and learned then return true end
                end
                if C_SpellBook and C_SpellBook.IsSpellKnown then
                    local ok, learned = pcall(C_SpellBook.IsSpellKnown, id)
                    if ok and learned then return true end
                end
                if type(IsSpellKnown) == "function" then
                    local ok, learned = pcall(IsSpellKnown, id)
                    if ok and learned then return true end
                end
            end
        end
        return false
    end

    local chooseButtons = {}
    for i = 1, 9 do
        local btn = CreateFrame("Button", nil, chooseChild, "UIPanelButtonTemplate")
        btn:SetSize(320, 30)
        btn:SetPoint("TOPLEFT", 0, -(i - 1) * 34)
        local fs = btn:GetFontString()
        if fs then
            fs:SetFont(fs:GetFont(), 12, "")
        end
        btn:SetScript("OnClick", function(self)
            local entry = self.coreEntry
            if not entry or not self.learned then return end
            local currentOfficial = GetCoreSpellName()
            if choosingChange then
                -- 换核心：同一个技能直接忽略，保持旧核心不动
                if currentOfficial and entry.official == currentOfficial then
                    print("|cffffd700[AP]|r " .. AP_L["SPOT_CORE_CHANGE_SAME"])
                    return
                end
                -- 一次性完成切换：旧核心直接换成新核心，核心熟练度清零
                SelectCoreEntry(entry, true)
                choosingChange = false
                RefreshCoreUI()
            else
                SelectCoreEntry(entry, false)
                RefreshCoreUI()
            end
        end)
        chooseButtons[i] = btn
    end

    -- 换核心时的「取消」按钮：不选就保持原核心，不会出现空状态
    local chooseCancelBtn = CreateFrame("Button", nil, chooseFrame, "UIPanelButtonTemplate")
    chooseCancelBtn:SetSize(120, 28)
    chooseCancelBtn:SetPoint("BOTTOM", chooseFrame, "BOTTOM", 0, 12)
    chooseCancelBtn:SetFrameLevel(chooseFrame:GetFrameLevel() + 5)
    chooseCancelBtn:SetText(AP_L["SPOT_CORE_CHANGE_CANCEL"])
    chooseCancelBtn:Hide()
    chooseCancelBtn:SetScript("OnClick", function()
        choosingChange = false
        RefreshCoreUI()
    end)

    -- ---------- 已选：核心技能名 ----------
    local coreName = coreFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    coreName:SetPoint("TOP", coreFrame, "TOP", 0, -44)
    coreName:SetWidth(210)   -- 右侧留给「换核心」按钮
    coreName:SetJustifyH("CENTER")
    coreName:SetFont(coreName:GetFont(), 28, "OUTLINE")
    coreName:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    coreName:SetText(AP_L["SPOT_CORE_NAME"])

    -- ---------- 核心球池 ----------
    -- 新规则：球池只用于「解锁前 / 解锁但还没选核心」的蓄力显示；
    -- 选定核心技能后球池废弃不再显示。
    -- 球池挂在左页上而不是 coreFrame 下，并且抬高显示层级，
    -- 这样锁层（Fate.lua，比整页高 +35 层）盖下来时球池仍然露在最上面。
    -- 旧客户端没有圆形遮罩，所以把球拆成 64 条横条：
    -- 每条按圆的弦长算宽度，拼起来就是一个圆。
    -- 液面以上是深色玻璃，液面以下是职业色液体。
    local WHITE_TEX = "Interface\\Buttons\\WHITE8x8"
    local ORB_R = 68                      -- 球的半径
    local ORB_BARS = 64                   -- 横条数量，越多越圆滑
    local ORB_BAR_H = (ORB_R * 2) / ORB_BARS
    local ORB_DIAMETER = ORB_R * 2

    local orbFrame = CreateFrame("Frame", nil, left)
    orbFrame:SetSize(ORB_DIAMETER + 30, ORB_DIAMETER + 16)
    orbFrame:SetPoint("TOP", left, "TOP", 0, -140)
    orbFrame:SetFrameLevel(panel:GetFrameLevel() + 40)

    -- 球池下方文字：显示蓄力百分比 + 解锁/选择提示
    local poolText = orbFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    poolText:SetPoint("TOP", orbFrame, "TOP", 0, -144)
    poolText:SetWidth(340)
    poolText:SetJustifyH("CENTER")
    poolText:SetSpacing(3)
    poolText:SetFont(poolText:GetFont(), 13, "")
    poolText:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
    poolText:SetText("")

    -- 球底阴影：两条半透明黑条，让球看起来是“放在”书页上的
    local orbShadowWide = orbFrame:CreateTexture(nil, "BACKGROUND")
    orbShadowWide:SetTexture(WHITE_TEX)
    orbShadowWide:SetSize(104, 5)
    orbShadowWide:SetPoint("TOP", orbFrame, "TOP", 0, ORB_DIAMETER + 4)
    orbShadowWide:SetVertexColor(0, 0, 0, 0.10)
    orbShadowWide:Hide() -- 按需求先不显示球底的两条半透明阴影

    local orbShadowDeep = orbFrame:CreateTexture(nil, "BACKGROUND")
    orbShadowDeep:SetTexture(WHITE_TEX)
    orbShadowDeep:SetSize(72, 8)
    orbShadowDeep:SetPoint("TOP", orbFrame, "TOP", 0, ORB_DIAMETER + 3)
    orbShadowDeep:SetVertexColor(0, 0, 0, 0.12)
    orbShadowDeep:Hide()

    local orbOutline, orbLiquid = {}, {}
    for i = 1, ORB_BARS do
        -- cy 是这条横条中心相对球心的高度；越靠近球顶/球底，弦长越短
        local cy = (i - 0.5) * ORB_BAR_H - ORB_R
        local half = math.sqrt(math.max(0, ORB_R * ORB_R - cy * cy))
        local y = -(i - 1) * ORB_BAR_H

        -- 1) 外圈描边：比玻璃略宽，勾出球的轮廓
        local outline = orbFrame:CreateTexture(nil, "BACKGROUND")
        outline:SetTexture(WHITE_TEX)
        outline:SetSize(half * 2 + 3, ORB_BAR_H + 0.6)
        outline:SetPoint("TOP", orbFrame, "TOP", 0, y)
        outline:SetVertexColor(0.34, 0.24, 0.14, 0.55)
        orbOutline[i] = outline

        -- 2) 玻璃底色：没有液体时看到的深色球体
        local glass = orbFrame:CreateTexture(nil, "ARTWORK")
        glass:SetTexture(WHITE_TEX)
        glass:SetSize(math.max(1, half * 2 - 1), ORB_BAR_H + 0.6)
        glass:SetPoint("TOP", orbFrame, "TOP", 0, y)
        glass:SetVertexColor(0.09, 0.07, 0.05, 0.92)

        -- 3) 液体：比玻璃再窄一点，留出玻璃壁的厚度
        local liquid = orbFrame:CreateTexture(nil, "ARTWORK")
        liquid:SetTexture(WHITE_TEX)
        liquid:SetSize(math.max(1, half * 2 - 4), ORB_BAR_H + 0.6)
        liquid:SetPoint("TOP", orbFrame, "TOP", 0, y)
        liquid:SetVertexColor(0.55, 0.82, 1, 1)
        liquid:SetAlpha(0)   -- 具体哪些横条显示由液面动画决定
        orbLiquid[i] = liquid

        -- 4) 左上方的一小块反光，只画球体上 1/3，增加玻璃质感
        if i <= math.floor(ORB_BARS * 0.33) then
            local shine = orbFrame:CreateTexture(nil, "OVERLAY")
            shine:SetTexture(WHITE_TEX)
            shine:SetSize(math.max(2, half * 0.45), ORB_BAR_H + 0.6)
            shine:SetPoint("TOP", orbFrame, "TOP", -half * 0.45, y)
            shine:SetVertexColor(1, 1, 1, 0.09)
        end
    end

    -- 「换核心」按钮：点了进入九选一界面；选完新核心才一次性切换，取消则原核心不动
    local coreResetBtn = CreateFrame("Button", nil, coreFrame, "UIPanelButtonTemplate")
    coreResetBtn:SetSize(60, 22)
    coreResetBtn:SetPoint("TOPRIGHT", coreFrame, "TOPRIGHT", -24, -42)
    coreResetBtn:SetFrameLevel(coreFrame:GetFrameLevel() + 8)
    coreResetBtn:SetText(AP_L["SPOT_CORE_CHANGE"])
    local coreResetText = coreResetBtn:GetFontString()
    if coreResetText then coreResetText:SetFont(coreResetText:GetFont(), 11, "") end
    coreResetBtn:SetScript("OnClick", function()
        if OpenChangeCore then OpenChangeCore() end
    end)

    -- 核心等级文字（球池已废弃，删掉球池后整体上移）
    local coreLevelText = coreFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    coreLevelText:SetPoint("TOP", coreFrame, "TOP", 0, -150)
    coreLevelText:SetWidth(320)
    coreLevelText:SetJustifyH("CENTER")
    coreLevelText:SetFont(coreLevelText:GetFont(), 13, "")
    coreLevelText:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
    coreLevelText:SetText("")

    -- ---------- 核心描述：普通文本 + 小方块编辑 ----------
    -- 平时就是书页上的一段普通文字，不画输入框；
    -- 右边有个小方块「改」，点一下才出现编辑框，回车或失焦保存。
    local descCard = CreateFrame("Frame", nil, coreFrame)
    descCard:SetSize(340, 64)
    descCard:SetPoint("TOPLEFT", coreFrame, "TOPLEFT", 30, -70)
    descCard.currentDesc = ""

    local descLabel = descCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    descLabel:SetPoint("TOPLEFT", descCard, "TOPLEFT", 0, 0)
    descLabel:SetWidth(310)
    descLabel:SetHeight(62)
    descLabel:SetJustifyH("LEFT")
    descLabel:SetSpacing(4)
    descLabel:SetFont(descLabel:GetFont(), 13, "")
    descLabel:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    descLabel:SetText("")

    local descEditBtn = CreateFrame("Button", nil, descCard, "UIPanelButtonTemplate")
    descEditBtn:SetSize(22, 20)
    descEditBtn:SetPoint("TOPRIGHT", descCard, "TOPRIGHT", 0, -2)
    descEditBtn:SetText(AP_L["SPOT_CORE_EDIT"])
    local descEditText = descEditBtn:GetFontString()
    if descEditText then descEditText:SetFont(descEditText:GetFont(), 10, "") end

    local coreDescInput = CreateFrame("EditBox", nil, descCard, "BackdropTemplate")
    coreDescInput:SetSize(340, 64)
    coreDescInput:SetPoint("TOPLEFT", descCard, "TOPLEFT", 0, 0)
    coreDescInput:SetFontObject("GameFontNormalSmall")
    coreDescInput:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    coreDescInput:SetTextInsets(5, 5, 4, 4)
    coreDescInput:SetAutoFocus(false)
    coreDescInput:SetMultiLine(true)
    coreDescInput:SetMaxLetters(80)
    coreDescInput:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    coreDescInput:SetBackdropColor(1, 0.96, 0.85, 0.70)
    coreDescInput:SetBackdropBorderColor(0.30, 0.20, 0.10, 0.70)
    coreDescInput:Hide()

    -- 编辑中标记：防止回车和失焦各保存一次
    local descEditing = false

    local function StopEditDesc()
        descEditing = false
        coreDescInput:Hide()
        descLabel:Show()
        descEditBtn:Show()
    end

    local function SaveCoreDesc()
        if not descEditing then return end
        descEditing = false
        local value = Trim(Sanitize(coreDescInput:GetText() or "", 80))
        AP_DB.spotlight.coreDesc = value
        StopEditDesc()
        if RefreshCoreUI then RefreshCoreUI() end
    end

    descEditBtn:SetScript("OnClick", function()
        descEditing = true
        descEditBtn:Hide()
        descLabel:Hide()
        coreDescInput:Show()
        -- 用当前实际描述进入编辑；没有描述就从空框开始
        coreDescInput:SetText(descCard.currentDesc or "")
        coreDescInput:SetCursorPosition(0)
        coreDescInput:SetFocus()
        coreDescInput:HighlightText()
    end)

    coreDescInput:SetScript("OnEnterPressed", function(self)
        SaveCoreDesc()
        self:ClearFocus()
    end)
    coreDescInput:SetScript("OnEscapePressed", function(self)
        StopEditDesc()
        self:ClearFocus()
    end)
    coreDescInput:SetScript("OnEditFocusLost", function()
        if descEditing then SaveCoreDesc() end
    end)

    -- ---------- 左页：等级解锁功能（只读） ----------
    local unlockTitle = coreFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    unlockTitle:SetPoint("TOPLEFT", coreFrame, "TOPLEFT", 30, -182)
    unlockTitle:SetFont(unlockTitle:GetFont(), 13, "")
    unlockTitle:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
    unlockTitle:SetText(AP_L["SPOT_CORE_UNLOCK_TITLE"])

    local unlockText = coreFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    unlockText:SetPoint("TOPLEFT", coreFrame, "TOPLEFT", 30, -204)
    unlockText:SetWidth(340)
    unlockText:SetJustifyH("LEFT")
    unlockText:SetSpacing(5)
    unlockText:SetFont(unlockText:GetFont(), 13, "")
    unlockText:SetText("")

    -- ---------- 球池动态 ----------
    -- 液体高度用 orbFill（0~1）表示：0 级留一点底液，60 级接近满溢。
    -- 液面、气泡和图标都在 OnUpdate 里缓缓动，平时几乎不耗性能。
    local orbFill = 0.05
    local orbTargetFill = 0.05
    local orbElapsed = 0
    local orbAcc = 0

    -- 取液体颜色：优先职业色，客户端没给职业色时退回流派主题色
    local function GetCoreThemeColor()
        local classToken = CurrentClass()
        local classColor = classToken and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
        if classColor then
            return classColor.r, classColor.g, classColor.b
        end
        local factionID = AP_DB.flavor and AP_DB.flavor.currentFaction
        if AP_Aura and AP_Aura.GetTheme then
            local theme = AP_Aura.GetTheme(classToken, factionID)
            if theme and theme.color then
                return theme.color[1], theme.color[2], theme.color[3]
            end
        end
        return AP_Theme.accent[1], AP_Theme.accent[2], AP_Theme.accent[3]
    end

    -- 设置等级（0~60）和液体颜色；液面会自己慢慢涨过去
    local function SetOrbLevel(level, r, g, b)
        level = math.max(0, math.min(MAX_CORE_LEVEL, tonumber(level) or 0))
        orbTargetFill = 0.05 + (level / MAX_CORE_LEVEL) * 0.92
        if r then
            for i = 1, ORB_BARS do
                -- 液体越往下越暗，模拟球体底部的阴影，立体感更强
                local shade = 0.72 + (1 - i / ORB_BARS) * 0.30
                orbLiquid[i]:SetVertexColor(r * shade, g * shade, b * shade, 1)
                -- 外圈用职业色的暗调，像玻璃壁映出的颜色
                orbOutline[i]:SetVertexColor(r * 0.30 + 0.10, g * 0.30 + 0.07, b * 0.30 + 0.05, 0.62)
            end
        end
    end

    -- 刷新球池蓄力显示（只在还没选核心时调用）：
    -- 液面最大只到 30 级（球池的一半），并显示当前百分比。
    local function UpdatePoolDisplay(unlocked)
        local ratio = GetCorePoolRatio()
        local percent = math.floor(ratio * 100 + 0.5)
        local r, g, b = GetCoreThemeColor()
        -- 把 0~0.5 的比例换算到 0~60 级的液面高度：0.5 正好是 30 级
        SetOrbLevel(ratio * MAX_CORE_LEVEL, r, g, b)
        if unlocked then
            poolText:SetText(string.format(AP_L["SPOT_CORE_POOL_CHARGE"], percent)
                .. "\n" .. AP_L["SPOT_CORE_POOL_UNLOCKED"])
        else
            poolText:SetText(string.format(AP_L["SPOT_CORE_POOL_CHARGE"], percent))
        end
    end

    -- 气泡：几颗小白点，在液体里从球底往上浮
    local orbBubbles = {}
    for i = 1, 6 do
        local tex = orbFrame:CreateTexture(nil, "OVERLAY")
        tex:SetTexture(WHITE_TEX)
        tex:SetSize(4, 4)
        tex:SetVertexColor(1, 1, 1, 0.30)
        orbBubbles[i] = {
            tex = tex,
            pos = math.random(),
            side = math.random() * 2 - 1,
            speed = 0.12 + math.random() * 0.10,
        }
    end

    orbFrame:SetScript("OnUpdate", function(self, dt)
        -- 每秒更新约 20 次就够了，既顺滑又不浪费性能
        orbAcc = orbAcc + dt
        if orbAcc < 0.05 then return end
        local step = orbAcc
        orbAcc = 0

        -- 液面平滑追上目标高度：升级时会看到液体缓缓上涨
        if math.abs(orbTargetFill - orbFill) > 0.0005 then
            orbFill = orbFill + (orbTargetFill - orbFill) * math.min(1, step * 3)
        end

        orbElapsed = orbElapsed + step
        local fillPx = orbFill * ORB_DIAMETER
        local liquidTop = ORB_R - fillPx        -- 液面相对球心的 y（向下为正）
        local sway = math.sin(orbElapsed * 1.8) * 2.2

        for i = 1, ORB_BARS do
            local cy = (i - 0.5) * ORB_BAR_H - ORB_R
            local barBottom = cy + ORB_BAR_H / 2
            -- 每条横条按自己的相位轻微起伏，液面就不是一条死板的直线
            local wave = math.sin(orbElapsed * 2.6 + i * 0.65) * 1.8
            local surface = liquidTop + sway + wave
            local coverage = (barBottom - surface) / ORB_BAR_H
            coverage = math.max(0, math.min(1, coverage))
            orbLiquid[i]:SetAlpha(coverage * 0.88)
        end

        -- 气泡只在液体够多时出现
        local showBubbles = fillPx > ORB_BAR_H * 2
        for i = 1, #orbBubbles do
            local bubble = orbBubbles[i]
            if not showBubbles then
                bubble.tex:Hide()
            else
                bubble.tex:Show()
                bubble.pos = bubble.pos + bubble.speed * step
                if bubble.pos > 1 then
                    bubble.pos = 0
                    bubble.side = math.random() * 2 - 1
                end
                local yOff = ORB_R - bubble.pos * fillPx
                local half = math.sqrt(math.max(0, ORB_R * ORB_R - yOff * yOff))
                bubble.tex:SetPoint("CENTER", orbFrame, "TOP",
                    bubble.side * half * 0.62, -(ORB_R + yOff))
                bubble.tex:SetAlpha(math.min(1, math.sin(bubble.pos * math.pi)) * 0.35)
            end
        end
    end)

    -- ---------- 右页：等级操作 + 两个总设置 ----------
    local function EnableText()
        return AP_DB.spotlight.enabled and AP_L["SPOT_CORE_ENABLED"] or AP_L["SPOT_CORE_DISABLED"]
    end
    local function ScopeText()
        return AP_DB.spotlight.groupOnly and AP_L["SPOT_CORE_SCOPE_GROUP"] or AP_L["SPOT_CORE_SCOPE_ALL"]
    end

    local soundNames = { AP_L["SPOT_CORE_SOUND_RANDOM"], "sound1.ogg", "sound2.ogg", "sound3.ogg" }
    local function SoundButtonText()
        local index = AP_DB.spotlight.soundIndex or 0
        if index == -1 then return AP_L["SPOT_CORE_DISABLED"] end
        return soundNames[index + 1] or AP_L["SPOT_CORE_SOUND_RANDOM"]
    end
    local function CycleSound()
        if GetCoreLevel() < 40 then return end
        local index = AP_DB.spotlight.soundIndex or 0
        if index == 3 then
            index = -1
        elseif index == -1 then
            index = 0
        else
            index = index + 1
        end
        AP_DB.spotlight.soundIndex = index
        if index ~= -1 and AP_DB.spotlight.sound then
            PlaySpotSound("EPIC")
        end
    end

    -- 左标签 + 右值，点整行切换；值文字用暗金色提示可点
    local function MakeToggleRow(parent, label, y, valueFunc, onClick)
        local host = parent or coreFrame
        local labelFS = host:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        labelFS:SetPoint("TOPLEFT", host, "TOPLEFT", 30, y)
        labelFS:SetFont(labelFS:GetFont(), 14, "")
        labelFS:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
        labelFS:SetText(label)

        local valueFS = host:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        valueFS:SetPoint("LEFT", labelFS, "RIGHT", 14, 0)
        valueFS:SetFont(valueFS:GetFont(), 14, "OUTLINE")
        valueFS:SetTextColor(0.50, 0.30, 0.10)
        valueFS:SetText(valueFunc())

        local btn = CreateFrame("Button", nil, host)
        btn:SetPoint("TOPLEFT", labelFS, "TOPLEFT", -4, 4)
        btn:SetPoint("BOTTOMRIGHT", valueFS, "BOTTOMRIGHT", 16, -4)
        btn:SetScript("OnClick", function()
            onClick()
            valueFS:SetText(valueFunc())
        end)
        btn:SetScript("OnEnter", function() valueFS:SetTextColor(0.85, 0.42, 0.10) end)
        btn:SetScript("OnLeave", function() valueFS:SetTextColor(0.50, 0.30, 0.10) end)
        btn.labelFS = labelFS
        btn.valueFS = valueFS
        return valueFS, btn
    end

    -- 整行显隐：未解锁的等级功能在右页完全不显示
    local function SetRowShown(valueFS, btn, shown)
        if btn and btn.labelFS then
            if shown then btn.labelFS:Show() else btn.labelFS:Hide() end
        end
        if valueFS then
            if shown then valueFS:Show() else valueFS:Hide() end
        end
        if btn then
            if shown then btn:Show() else btn:Hide() end
        end
    end

    -- 广播默认开启
    if AP_DB.spotlight.broadcast == nil then AP_DB.spotlight.broadcast = true end

    -- ---------- 15 级：改名 ----------
    local aliasLabel = right:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    aliasLabel:SetPoint("TOPLEFT", right, "TOPLEFT", 30, -114)
    aliasLabel:SetFont(aliasLabel:GetFont(), 14, "")
    aliasLabel:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    aliasLabel:SetText(AP_L["SPOT_CORE_ALIAS_LABEL"])

    local aliasInput = CreateFrame("EditBox", nil, right, "BackdropTemplate")
    aliasInput:SetSize(150, 28)
    aliasInput:SetPoint("TOPLEFT", right, "TOPLEFT", 30, -136)
    aliasInput:SetFontObject("GameFontNormal")
    aliasInput:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    aliasInput:SetTextInsets(6, 6, 0, 0)
    aliasInput:SetAutoFocus(false)
    aliasInput:SetMaxLetters(40)
    aliasInput:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    aliasInput:SetBackdropColor(1, 0.96, 0.85, 0.55)
    aliasInput:SetBackdropBorderColor(0.30, 0.20, 0.10, 0.8)
    local aliasSavedText -- 先声明，下面的保存函数会用到

    local function SaveCoreAlias()
        if GetCoreLevel() < 15 then return end
        local value = Trim(Sanitize(aliasInput:GetText() or "", 40))
        local old = AP_DB.spotlight.coreAlias or ""
        AP_DB.spotlight.coreAlias = value
        aliasInput:SetText(value)
        aliasInput:SetCursorPosition(0)   -- 失焦后从开头显示，不要停在末尾
        if value ~= old then
            print("|cffffd700[AP]|r " .. string.format(AP_L["SPOT_CORE_ALIAS_PRINT"],
                value ~= "" and value or AP_L["SPOT_CORE_ALIAS_CLEARED"]))
        end
        aliasSavedText:SetText(AP_L["SPOT_CORE_ALIAS_SAVED"])
        ClearAliasCache()
        RefreshCoreUI()
    end
    aliasInput:SetScript("OnEnterPressed", function(self)
        SaveCoreAlias()
        self:ClearFocus()
    end)
    aliasInput:SetScript("OnEditFocusLost", SaveCoreAlias)

    -- 不再放“保存”按钮：输入后回车/失焦自动保存，旁边只显示状态
    aliasSavedText = right:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    aliasSavedText:SetPoint("LEFT", aliasInput, "RIGHT", 10, 0)
    aliasSavedText:SetFont(aliasSavedText:GetFont(), 12, "")
    aliasSavedText:SetTextColor(0.25, 0.45, 0.2)
    aliasSavedText:SetText("")
    aliasInput:SetScript("OnEditFocusGained", function() aliasSavedText:SetText("") end)

    -- ---------- 20 级：高光时刻总开关 ----------
    local highLightValue, highLightRowBtn = MakeToggleRow(right, AP_L["SPOT_CORE_HIGHLIGHT_ROW"], -176,
        EnableText, function()
            AP_DB.spotlight.enabled = not AP_DB.spotlight.enabled
        end)

    -- ---------- 40 级：本地音效 ----------
    local soundValue, soundRowBtn = MakeToggleRow(right, AP_L["SPOT_CORE_SOUND_ROW"], -220,
        SoundButtonText, CycleSound)
    soundRowBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(AP_L["SPOT_CORE_SOUND_TOOLTIP_TITLE"], 1, 0.82, 0.2)
        GameTooltip:AddLine(AP_L["SPOT_CORE_SOUND_TOOLTIP_PATH"], 1, 1, 1)
        GameTooltip:AddLine("sound1.ogg / sound2.ogg / sound3.ogg", 1, 1, 1)
        GameTooltip:AddLine(AP_L["SPOT_CORE_SOUND_TOOLTIP_CLICK"], 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    soundRowBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- ---------- 30 级：流派施放特效（核心奥义 / 已关闭 / 光环ID） ----------
    local OpenAuraInferPanel
    local RefreshAuraSetButton
    local function AuraText()
        if not (AP_Aura and AP_Aura.IsUnlocked and AP_Aura.IsUnlocked()) then
            return AP_L["SPOT_CORE_UNLOCKED"]
        end
        local mode = (AP_Aura and AP_Aura.GetMode and AP_Aura.GetMode()) or "core"
        if mode == "off" then return AP_L["SPOT_CORE_DISABLED"] end
        if mode == "custom" then
            local id = (AP_Aura and AP_Aura.GetMonitorID and AP_Aura.GetMonitorID()) or 0
            if id > 0 then return AP_L["SPOT_CORE_AURA_SAVED"] end
            return AP_L["SPOT_CORE_AURA_CUSTOM"]
        end
        return AP_L["SPOT_CORE_AURA_CORE"]
    end

    local auraValue, auraRowBtn = MakeToggleRow(right, AP_L["SPOT_CORE_AURA_ROW"], -262,
        AuraText, function()
            if AP_Aura and AP_Aura.CycleMode then AP_Aura.CycleMode() end
        end)

    -- 光环ID 模式右侧的「设置」按钮：打开弹窗填写光环ID与推算规则
    local auraSetBtn = CreateFrame("Button", nil, right, "UIPanelButtonTemplate")
    auraSetBtn:SetSize(52, 20)
    auraSetBtn:SetPoint("LEFT", auraValue, "RIGHT", 12, 0)
    auraSetBtn:SetFrameLevel(auraRowBtn:GetFrameLevel() + 5)
    auraSetBtn:SetText(AP_L["SPOT_CORE_AURA_SET"])
    local auraSetText = auraSetBtn:GetFontString()
    if auraSetText then auraSetText:SetFont(auraSetText:GetFont(), 10, "") end
    auraSetBtn:Hide()
    auraSetBtn:SetScript("OnClick", function()
        if OpenAuraInferPanel then OpenAuraInferPanel() end
    end)
    RefreshAuraSetButton = function()
        local unlocked = AP_Aura and AP_Aura.IsUnlocked and AP_Aura.IsUnlocked()
        local mode = (AP_Aura and AP_Aura.GetMode and AP_Aura.GetMode()) or "core"
        if unlocked and mode == "custom" then
            auraSetBtn:Show()
        else
            auraSetBtn:Hide()
        end
    end

    auraRowBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    auraRowBtn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if OpenAuraInferPanel then
                OpenAuraInferPanel()
            else
                print("|cffffd700[AP]|r 推算规则面板尚未初始化")
            end
            return
        end
        if AP_Aura and AP_Aura.CycleMode then AP_Aura.CycleMode() end
        auraValue:SetText(AuraText())
        RefreshAuraSetButton()
    end)
    auraRowBtn:SetScript("OnEnter", function()
        auraValue:SetTextColor(0.85, 0.42, 0.10)
        GameTooltip:SetOwner(auraRowBtn, "ANCHOR_RIGHT")
        GameTooltip:AddLine(AP_L["SPOT_CORE_AURA_TOOLTIP_TITLE"], 1, 0.82, 0.2)
        GameTooltip:AddLine(AP_L["SPOT_CORE_AURA_TOOLTIP_DESC"], 1, 1, 1, true)
        GameTooltip:AddLine(AP_L["SPOT_CORE_AURA_TOOLTIP_INFER"], 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    auraRowBtn:SetScript("OnLeave", function()
        auraValue:SetTextColor(0.50, 0.30, 0.10)
        GameTooltip:Hide()
    end)

    ;(function()
        local inferPanel = CreateFrame("Frame", "AP_AuraInferPanel", UIParent, "BackdropTemplate")
        inferPanel:SetSize(380, 560)
        inferPanel:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
        inferPanel:SetFrameStrata("DIALOG")
        inferPanel:SetFrameLevel(210)
        inferPanel:EnableMouse(true)
        inferPanel:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
        })
        inferPanel:SetBackdropColor(0.96, 0.92, 0.80, 0.98)
        inferPanel:SetBackdropBorderColor(0.30, 0.20, 0.10, 0.9)
        inferPanel:Hide()
        if UISpecialFrames then tinsert(UISpecialFrames, "AP_AuraInferPanel") end

        local function AddText(text, x, y, size, color)
            local fs = inferPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            fs:SetPoint("TOPLEFT", inferPanel, "TOPLEFT", x, y)
            fs:SetFont(fs:GetFont(), size or 13, "")
            local c = color or AP_Theme.ink
            fs:SetTextColor(c[1], c[2], c[3])
            fs:SetText(text)
            return fs
        end
        local function AddInput(x, y, w, numeric)
            local eb = CreateFrame("EditBox", nil, inferPanel, "BackdropTemplate")
            eb:SetSize(w, 22)
            eb:SetPoint("TOPLEFT", inferPanel, "TOPLEFT", x, y)
            eb:SetFontObject("GameFontNormalSmall")
            eb:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
            eb:SetTextInsets(5, 5, 0, 0)
            eb:SetAutoFocus(false)
            if numeric then eb:SetNumeric(true) end
            eb:SetMaxLetters(120)
            eb:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8x8",
                edgeFile = "Interface\\Buttons\\WHITE8x8",
                edgeSize = 1,
            })
            eb:SetBackdropColor(1, 0.97, 0.88, 0.85)
            eb:SetBackdropBorderColor(0.30, 0.20, 0.10, 0.8)
            return eb
        end
        AddText(AP_L["SPOT_CORE_AURA_INFER_TITLE"], 20, -16, 17)
        AddText(AP_L["SPOT_CORE_AURA_INFER_AURA_ID"], 20, -44, 12)
        local auraIdField = AddInput(20, -64, 120, true)
        auraIdField:SetMaxLetters(9)
        local hint = AddText(AP_L["SPOT_CORE_AURA_INFER_HINT"], 20, -94, 12, AP_Theme.inkSoft)
        hint:SetWidth(340)
        hint:SetJustifyH("LEFT")
        hint:SetSpacing(2)
        AddText(AP_L["SPOT_CORE_AURA_INFER_TRIGGER"], 20, -216, 12)
        local triggerInput = AddInput(20, -236, 340, false)
        AddText(AP_L["SPOT_CORE_AURA_INFER_DURATION"], 20, -268, 12)
        local durationInput = AddInput(20, -288, 100, false)
        AddText(AP_L["SPOT_CORE_AURA_INFER_CHARGES"], 140, -268, 12)
        local chargesInput = AddInput(140, -288, 70, true)
        AddText(AP_L["SPOT_CORE_AURA_INFER_MAX"], 230, -268, 12)
        local maxInput = AddInput(230, -288, 70, true)
        AddText(AP_L["SPOT_CORE_AURA_INFER_CONSUME"], 20, -320, 12)
        local consumeInput = AddInput(20, -340, 340, false)

        local function AddInputTip(eb, localeKey)
            eb:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(AP_L[localeKey], 1, 1, 1, true)
                GameTooltip:Show()
            end)
            eb:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        AddInputTip(auraIdField, "SPOT_CORE_AURA_INFER_HINT_ID")
        AddInputTip(triggerInput, "SPOT_CORE_AURA_INFER_HINT_TRIGGER")
        AddInputTip(durationInput, "SPOT_CORE_AURA_INFER_DURATION_HINT")
        AddInputTip(chargesInput, "SPOT_CORE_AURA_INFER_HINT_CHARGES")
        AddInputTip(maxInput, "SPOT_CORE_AURA_INFER_HINT_MAX")
        AddInputTip(consumeInput, "SPOT_CORE_AURA_INFER_HINT_CONSUME")

        local refreshCheck = CreateFrame("CheckButton", "AP_AuraInferRefreshCheck", inferPanel, "ChatConfigCheckButtonTemplate")
        refreshCheck:SetPoint("TOPLEFT", inferPanel, "TOPLEFT", 14, -368)
        local refreshText = _G["AP_AuraInferRefreshCheckText"]
        if refreshText then
            refreshText:SetText(AP_L["SPOT_CORE_AURA_INFER_REFRESH"])
            refreshText:SetFont(refreshText:GetFont(), 12, "")
            refreshText:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
        end
        local clearCheck = CreateFrame("CheckButton", "AP_AuraInferClearCheck", inferPanel, "ChatConfigCheckButtonTemplate")
        clearCheck:SetPoint("TOPLEFT", inferPanel, "TOPLEFT", 14, -394)
        local clearText = _G["AP_AuraInferClearCheckText"]
        if clearText then
            clearText:SetText(AP_L["SPOT_CORE_AURA_INFER_CLEAR_ALL"])
            clearText:SetFont(clearText:GetFont(), 12, "")
            clearText:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
        end
        local status = AddText("", 20, -424, 12, AP_Theme.accent)
        status:SetWidth(340)
        status:SetJustifyH("LEFT")
        status:SetSpacing(2)

        local saveBtn = CreateFrame("Button", nil, inferPanel, "UIPanelButtonTemplate")
        saveBtn:SetSize(120, 28)
        saveBtn:SetPoint("BOTTOMRIGHT", inferPanel, "BOTTOMRIGHT", -20, 16)
        saveBtn:SetText(AP_L["SPOT_CORE_AURA_INFER_SAVE"])
        local cancelBtn = CreateFrame("Button", nil, inferPanel, "UIPanelButtonTemplate")
        cancelBtn:SetSize(100, 28)
        cancelBtn:SetPoint("RIGHT", saveBtn, "LEFT", -10, 0)
        cancelBtn:SetText(AP_L["SPOT_CORE_CANCEL"])
        cancelBtn:SetScript("OnClick", function() inferPanel:Hide() end)
        saveBtn:SetScript("OnClick", function()
            if not (AP_Aura and AP_Aura.GetMonitorID and AP_Aura.SetInferRule) then return end
            local id = tonumber(auraIdField:GetText() or "") or 0
            if id <= 0 then
                status:SetText(AP_L["SPOT_CORE_AURA_INFER_ERR_ID"])
                return
            end
            id = math.floor(id)
            local ok = AP_Aura.SetInferRule(id, {
                trigger = triggerInput:GetText() or "",
                consume = consumeInput:GetText() or "",
                duration = durationInput:GetText() or "",
                chargesPerTrigger = chargesInput:GetText() or "",
                maxCharges = maxInput:GetText() or "",
                refreshOnRetrigger = refreshCheck:GetChecked() and true or false,
                consumeClearsAll = clearCheck:GetChecked() and true or false,
            })
            if ok then
                AP_Aura.SetMonitorID(id)
                if AP_Aura.SetMode then AP_Aura.SetMode("custom") end
                print("|cffffd700[AP]|r " .. AP_L["SPOT_CORE_AURA_INFER_SAVED"])
                inferPanel:Hide()
                if RefreshCoreUI then RefreshCoreUI() end
            else
                status:SetText(AP_L["SPOT_CORE_AURA_INFER_ERR_TRIGGER"])
            end
        end)
        for _, eb in ipairs({ auraIdField, triggerInput, durationInput, chargesInput, maxInput, consumeInput }) do
            eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
            eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        end
        OpenAuraInferPanel = function()
            if not (AP_Aura and AP_Aura.GetMonitorID) then return end
            local id = AP_Aura.GetMonitorID() or 0
            local rule = (id > 0 and AP_Aura.GetInferRule and AP_Aura.GetInferRule(id)) or {}
            auraIdField:SetText(id > 0 and tostring(id) or "")
            triggerInput:SetText(rule.trigger or "")
            consumeInput:SetText(rule.consume or "")
            durationInput:SetText(tostring(rule.duration or 15))
            chargesInput:SetText(tostring(rule.chargesPerTrigger or 1))
            maxInput:SetText(tostring(rule.maxCharges or 1))
            -- 长内容赋值后把光标放回开头，避免只看到末尾（例如一长串技能ID）
            auraIdField:SetCursorPosition(0)
            triggerInput:SetCursorPosition(0)
            consumeInput:SetCursorPosition(0)
            durationInput:SetCursorPosition(0)
            chargesInput:SetCursorPosition(0)
            maxInput:SetCursorPosition(0)
            refreshCheck:SetChecked(rule.refreshOnRetrigger ~= false)
            clearCheck:SetChecked(rule.consumeClearsAll == true)
            status:SetText("")
            inferPanel:Show()
            if inferPanel.Raise then inferPanel:Raise() end
        end
        AP_OpenAuraInferPanel = OpenAuraInferPanel
    end)()

    local function HeadAuraText()
        if not (AP_HeadAura and AP_HeadAura.IsUnlocked and AP_HeadAura.IsUnlocked()) then
            return AP_L["SPOT_CORE_UNLOCKED"]
        end
        return (AP_HeadAura.IsEnabled and AP_HeadAura.IsEnabled()) and AP_L["SPOT_CORE_ENABLED"] or AP_L["SPOT_CORE_DISABLED"]
    end

    local headAuraValue, headAuraRowBtn = MakeToggleRow(right, AP_L["SPOT_CORE_HEADAURA_ROW"], -304,
        HeadAuraText, function()
            if AP_HeadAura and AP_HeadAura.Toggle then AP_HeadAura.Toggle() end
        end)

    -- ---------- 60 级：高光特写开关 ----------
    local function ArtText()
        return AP_DB.spotlight.artEnabled ~= false and AP_L["SPOT_CORE_ENABLED"] or AP_L["SPOT_CORE_DISABLED"]
    end

    local artValue, artRowBtn = MakeToggleRow(right, AP_L["SPOT_CORE_ART_ROW"], -346,
        ArtText, function()
            AP_DB.spotlight.artEnabled = (AP_DB.spotlight.artEnabled == false)
        end)

    -- ---------- 核心特效来源（主流派 / 已兼修流派） ----------
    -- 兼修只是多开一个流派的声望，称谓和身份不变；这里决定 30/50 特效用谁的风格
    local function EffectFactionText()
        local selected = GetSelectedEffectFaction()
        if not selected then return AP_L["SPOT_CORE_DISABLED"] end
        for _, f in ipairs(GetEffectFactionOptions()) do
            if f.id == selected then return EffectFactionLabel(f) end
        end
        return tostring(selected)
    end

    local function CycleEffectFaction()
        -- 循环顺序：主流派 → 所有已兼修流派 → 已关闭
        local ids = {}
        for _, f in ipairs(GetEffectFactionOptions()) do
            ids[#ids + 1] = f.id
        end
        ids[#ids + 1] = "OFF"
        local selected = GetSelectedEffectFaction()
        local nextID = ids[1]
        if selected then
            for i, id in ipairs(ids) do
                if id == selected then
                    nextID = ids[i + 1] or ids[1]
                    break
                end
            end
        end
        AP_DB.spotlight.coreEffectFaction = nextID
    end

    local effectFactionValue, effectFactionRowBtn = MakeToggleRow(right, AP_L["SPOT_CORE_EFFECT_ROW"], -388,
        EffectFactionText, CycleEffectFaction)

    -- ---------- 触发范围 / 释放间隔 ----------
    local scopeValue, scopeRowBtn = MakeToggleRow(right, AP_L["SPOT_CORE_SCOPE_ROW"], -30, ScopeText, function()
        AP_DB.spotlight.groupOnly = not AP_DB.spotlight.groupOnly
    end)

    local function CooldownText()
        local minutes = AP_DB.spotlight.cooldownMinutes or 1
        if minutes <= 0 then return AP_L["SPOT_CORE_COOLDOWN_UNLIMITED"] end
        return string.format(AP_L["SPOT_CORE_COOLDOWN_LIMITED"], minutes)
    end
    local function CycleCooldown()
        local value = (AP_DB.spotlight.cooldownMinutes or 1) + 1
        if value > 10 then value = 0 end
        AP_DB.spotlight.cooldownMinutes = value
    end

    local cooldownValue, cooldownRowBtn = MakeToggleRow(right, AP_L["SPOT_CORE_COOLDOWN_ROW"], -62,
        CooldownText, CycleCooldown)

    -- ---------- 右页：核心球池说明（可展开 / 收起） ----------
    -- 只在还没选核心技能时出现；锁定时右页被 Fate 锁层盖住，锁层上另有一份同样的说明。
    local poolIntroOpen = false
    local poolIntroToggle = right:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    poolIntroToggle:SetPoint("TOPLEFT", right, "TOPLEFT", 30, -40)
    poolIntroToggle:SetFont(poolIntroToggle:GetFont(), 15, "")
    poolIntroToggle:SetTextColor(0.50, 0.30, 0.10)

    local poolIntroText = right:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    poolIntroText:SetPoint("TOPLEFT", right, "TOPLEFT", 30, -68)
    poolIntroText:SetWidth(340)
    poolIntroText:SetJustifyH("LEFT")
    poolIntroText:SetSpacing(4)
    poolIntroText:SetFont(poolIntroText:GetFont(), 13, "")
    poolIntroText:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    poolIntroText:SetText(AP_L["SPOT_CORE_POOL_INTRO_TEXT"])
    poolIntroText:Hide()

    local function RefreshPoolIntroUI()
        poolIntroToggle:SetText((poolIntroOpen and "[-] " or "[+] ") .. AP_L["SPOT_CORE_POOL_INTRO_TITLE"])
        poolIntroText:SetShown(poolIntroOpen)
    end
    RefreshPoolIntroUI()

    local poolIntroBtn = CreateFrame("Button", nil, right)
    poolIntroBtn:SetPoint("TOPLEFT", poolIntroToggle, "TOPLEFT", -4, 4)
    poolIntroBtn:SetPoint("BOTTOMRIGHT", poolIntroToggle, "BOTTOMRIGHT", 6, -4)
    poolIntroBtn:SetScript("OnClick", function()
        poolIntroOpen = not poolIntroOpen
        RefreshPoolIntroUI()
    end)

    -- 隐藏右页全部设置行（还没选核心技能时用）
    local function HideCoreSettings()
        aliasLabel:Hide()
        aliasInput:Hide()
        aliasSavedText:Hide()
        if auraSetBtn then auraSetBtn:Hide() end
        SetRowShown(highLightValue, highLightRowBtn, false)
        SetRowShown(soundValue, soundRowBtn, false)
        SetRowShown(auraValue, auraRowBtn, false)
        SetRowShown(headAuraValue, headAuraRowBtn, false)
        SetRowShown(artValue, artRowBtn, false)
        SetRowShown(effectFactionValue, effectFactionRowBtn, false)
        SetRowShown(scopeValue, scopeRowBtn, false)
        SetRowShown(cooldownValue, cooldownRowBtn, false)
    end

    -- ---------- 视图刷新 ----------
    FillChooseList = function()
        local classToken = CurrentClass()
        local specs = classToken and CORE_CHOICES[classToken] or {}
        local spellInfo = BuildSpellBookInfoMap()
        local list = {}
        for _, spec in ipairs(specs) do
            for _, entry in ipairs(spec.list) do
                list[#list + 1] = entry
            end
        end
        local currentOfficial = GetCoreSpellName()
        for i, btn in ipairs(chooseButtons) do
            local entry = list[i]
            if entry then
                local learned = IsCoreEntryLearned(entry, spellInfo)
                btn.coreEntry = entry
                btn.learned = learned
                local name = entry.official
                if AP_UseEnglish then
                    name = entry.en or FetchSpellName(entry.id) or entry.official
                end
                local text = (entry.spec or "") .. " · " .. name
                if currentOfficial and entry.official == currentOfficial then
                    text = "★ " .. text
                end
                if not learned then
                    text = text .. " " .. AP_L["SPOT_CORE_UNLEARNED_TAG"]
                end
                btn:SetText(text)
                if learned then btn:Enable() else btn:Disable() end
                btn:Show()
            else
                btn.coreEntry = nil
                btn.learned = false
                btn:Hide()
            end
        end
        chooseChild:SetHeight(math.max(1, #list * 34 + 10))
        if #list == 0 then chooseEmpty:Show() else chooseEmpty:Hide() end
    end

    -- 进入「换核心」选择状态：旧核心保持不动，直到玩家选到新核心才一次性切换；
    -- 也可以点「取消」直接回到原核心，不会出现中间的空状态。
    OpenChangeCore = function()
        if not GetCoreSpellName() then return end
        choosingChange = true
        coreFrame:Hide()
        descCard:Hide()
        descEditing = false
        coreDescInput:Hide()
        if previewBtn then previewBtn:Hide() end
        if posBtn then posBtn:Hide() end
        orbFrame:Hide()
        poolIntroToggle:Hide()
        poolIntroText:Hide()
        poolIntroBtn:Hide()
        chooseIntro:SetText(AP_L["SPOT_CORE_CHANGE_TITLE"])
        chooseScroll:SetPoint("TOPLEFT", chooseFrame, "TOPLEFT", 30, -130)
        chooseCancelBtn:Show()
        chooseFrame:Show()
        FillChooseList()
    end

    -- 已选定核心技能时刷新左页卡片和右页设置行。
    -- 单独拆成一个函数：Lua 5.1 每个函数最多 60 个 upvalue，
    -- 全部塞进 RefreshCoreUI 会在加载时报 "more than 60 upvalues"。
    local function RefreshChosenCoreUI(official)
        local level = GetCoreLevel()
        local points = GetCorePoints()
        local maxProf = 300
        local okLevel, playerLevel = pcall(UnitLevel, "player")
        if okLevel and type(playerLevel) == "number" and not IsSecret(playerLevel) then
            maxProf = math.max(5, playerLevel * 5)
        end

        local displayName
        if not AP_UseEnglish then
            displayName = ResolveFactionAlias(official, official) or official
        else
            -- 英文环境不翻译流派别名，直接用客户端官方技能名
            displayName = FetchSpellName(AP_DB.spotlight.coreSpellID) or official
        end
        if (AP_DB.spotlight.coreAlias or "") ~= "" then
            displayName = AP_DB.spotlight.coreAlias
        end
        coreName:SetText("【" .. displayName .. "】")
        coreLevelText:SetText(string.format(AP_L["SPOT_CORE_LEVEL"], level, points, maxProf))

        -- 描述没填过时，默认用当前流派「称谓典籍」里这个技能的新介绍（note）
        local descText = AP_DB.spotlight.coreDesc or ""
        if descText == "" and AP_FlavorManager and AP_FlavorManager.GetTermList then
            local factionID = AP_DB.flavor and AP_DB.flavor.currentFaction
            local terms = AP_FlavorManager.GetTermList(CurrentClass(), factionID)
            if terms then
                for _, term in ipairs(terms) do
                    if term.official == official and term.note and term.note ~= "" then
                        descText = Sanitize(term.note, 80)
                        break
                    end
                end
            end
        end
        -- 编辑中不覆盖玩家没打完的字；非编辑时显示普通文本
        descCard.currentDesc = descText
        if not descEditing then
            coreDescInput:Hide()
            descLabel:Show()
            descEditBtn:Show()
            if descText == "" then
                descLabel:SetText(AP_L["SPOT_CORE_DESC_EMPTY"])
                descLabel:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
            else
                descLabel:SetText(descText)
                descLabel:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
            end
        end

        local function LevelState(n)
            if level >= n then return AP_L["SPOT_CORE_LEVEL_UNLOCKED"] end
            return string.format(AP_L["SPOT_CORE_LEVEL_REMAIN"], n - level)
        end
        unlockText:SetText(string.format(AP_L["SPOT_CORE_UNLOCK_LINES"],
            LevelState(15), LevelState(20), LevelState(30), LevelState(40), LevelState(50), LevelState(60)))

        local showAlias = level >= 15
        if showAlias then
            aliasLabel:Show()
            aliasInput:Show()
            aliasSavedText:Show()
            aliasLabel:SetText(AP_L["SPOT_CORE_ALIAS_LABEL"])
            if not aliasInput:HasFocus() then
                aliasInput:SetText(AP_DB.spotlight.coreAlias or "")
                aliasInput:SetCursorPosition(0)
            end
            if (AP_DB.spotlight.coreAlias or "") ~= "" then
                aliasSavedText:SetText(AP_L["SPOT_CORE_ALIAS_SAVED"])
            else
                aliasSavedText:SetText("")
            end
        else
            aliasLabel:Hide()
            aliasInput:Hide()
            aliasSavedText:Hide()
        end
        SetRowShown(scopeValue, scopeRowBtn, true)
        scopeValue:SetText(ScopeText())
        SetRowShown(cooldownValue, cooldownRowBtn, true)
        cooldownValue:SetText(CooldownText())

        local showHighLight = level >= 20
        SetRowShown(highLightValue, highLightRowBtn, showHighLight)
        if showHighLight then highLightValue:SetText(EnableText()) end

        local showSound = level >= 40
        SetRowShown(soundValue, soundRowBtn, showSound)
        if showSound then soundValue:SetText(SoundButtonText()) end

        local showAura = level >= 30
        SetRowShown(auraValue, auraRowBtn, showAura)
        if showAura then
            auraValue:SetText(AuraText())
            if RefreshAuraSetButton then RefreshAuraSetButton() end
        elseif auraSetBtn then
            auraSetBtn:Hide()
        end

        local showHead = level >= 50
        SetRowShown(headAuraValue, headAuraRowBtn, showHead)
        if showHead then headAuraValue:SetText(HeadAuraText()) end

        local showArt = level >= MAX_CORE_LEVEL
        SetRowShown(artValue, artRowBtn, showArt)
        if showArt then artValue:SetText(ArtText()) end

        -- 只有兼修过别的流派，才有“来源流派”可切换；30 级施放特效解锁后出现
        local showEffectFaction = level >= 30 and #GetEffectFactionOptions() > 1
        SetRowShown(effectFactionValue, effectFactionRowBtn, showEffectFaction)
        if showEffectFaction then effectFactionValue:SetText(EffectFactionText()) end
    end

    RefreshCoreUI = function()
        if RefreshSkillList then RefreshSkillList() end
        local official = GetCoreSpellName()
        local unlocked = AP_IsCoreUnlocked and AP_IsCoreUnlocked() and true or false

        if not official then
            -- 还没选核心技能：球池显示蓄力进度。
            -- 未解锁时整页被 Fate 锁层盖住，只剩球池和锁层文字露在上面；
            -- 已解锁（30 级 + 核心解锁卡）但还没选时，这里显示九个候选和球池。
            choosingChange = false
            chooseFrame:Show()
            coreFrame:Hide()
            descCard:Hide()
            descEditing = false
            coreDescInput:Hide()
            if previewBtn then previewBtn:Hide() end
            if posBtn then posBtn:Hide() end
            chooseCancelBtn:Hide()
            chooseIntro:SetText(AP_L["SPOT_CORE_CHOOSE_INTRO"])
            chooseScroll:SetPoint("TOPLEFT", chooseFrame, "TOPLEFT", 30, -352)
            orbFrame:Show()
            UpdatePoolDisplay(unlocked)
            FillChooseList()
            -- 右侧设置全部隐藏，只显示可展开的球池说明
            HideCoreSettings()
            poolIntroOpen = false
            RefreshPoolIntroUI()
            poolIntroToggle:Show()
            poolIntroBtn:Show()
            return
        end

        -- 已选核心技能：解锁后球池废弃，不再显示
        choosingChange = false
        chooseFrame:Hide()
        chooseCancelBtn:Hide()
        orbFrame:Hide()
        coreFrame:Show()
        descCard:Show()
        if previewBtn then previewBtn:Show() end
        if posBtn then posBtn:Show() end
        poolIntroToggle:Hide()
        poolIntroText:Hide()
        poolIntroBtn:Hide()

        RefreshChosenCoreUI(official)
    end

    -- 兼修状态变化时，让核心页立刻刷新“核心特效”选择器（Flavor 里会调用）
    function AP_RefreshCoreEffectChoice()
        if RefreshCoreUI then RefreshCoreUI() end
    end

    -- 面板重新显示时刷新等级（战斗里核心熟练度可能涨了）
    if left.HookScript then
        left:HookScript("OnShow", function() RefreshCoreUI() end)
    end
    RefreshCoreUI()
    -- 试放按钮：不用真进战斗，点一下就能看特效
    -- 连续试放的计数：2 秒内连续点，第 2 次开始用组队槽位，第 5 次触发彩蛋
    local previewCount = 0
    local lastPreviewAt = 0
    local lastPreviewSoundAt = 0
    local eggShown = false

    -- 试放时模拟队友的奥义动画用独立帧池：不同队友的 cutin 可以在各自槽位位置上同时播放，
    -- 不会被同一个 SpotArt 帧互相覆盖。
    local previewCutinPool = {}
    local function GetPreviewCutin(index)
        local inst = previewCutinPool[index]
        if inst then return inst end
        local f = CreateFrame("Frame", nil, UIParent)
        f:SetFrameStrata("HIGH")
        f:EnableMouse(false)
        f:Hide()
        local tex = f:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints()
        inst = { frame = f, tex = tex, elapsed = 0, index = 0, playing = false, fps = 25, frames = 1 }
        local texInset = SpotArt.texInset or (0.5 / 1024)
        inst.ApplyFrame = function(idx)
            idx = math.max(0, math.min(inst.frames - 1, idx))
            local col = idx % inst.cols
            local row = math.floor(idx / inst.cols)
            local cellW = 1 / inst.cols
            local cellH = 1 / inst.rows
            local texLeft = col * cellW + inst.cropLeft + texInset
            local texRight = (col + 1) * cellW - inst.cropRight - texInset
            local top = row * cellH + inst.cropTop + texInset
            local bottom = (row + 1) * cellH - inst.cropBottom - texInset
            bottom = top + (bottom - top) * inst.trimBottom
            inst.tex:SetTexCoord(texLeft, texRight, top, bottom)
        end
        f:SetScript("OnUpdate", function(_, elapsed)
            if not inst.playing then return end
            inst.elapsed = inst.elapsed + elapsed
            local idx = math.floor(inst.elapsed * inst.fps)
            if idx >= inst.frames - 1 then
                idx = inst.frames - 1
                inst.playing = false
            end
            if idx ~= inst.index then
                inst.index = idx
                inst.ApplyFrame(idx)
            end
        end)
        inst.appear = f:CreateAnimationGroup()
        local fa = inst.appear:CreateAnimation("Alpha")
        fa:SetFromAlpha(0)
        fa:SetToAlpha(1)
        fa:SetDuration(0.18)
        inst.appear:SetScript("OnFinished", function()
            if f:IsShown() then f:SetAlpha(1) end
        end)
        inst.fade = f:CreateAnimationGroup()
        local ff = inst.fade:CreateAnimation("Alpha")
        ff:SetFromAlpha(1)
        ff:SetToAlpha(0)
        ff:SetDuration(0.35)
        inst.fade:SetScript("OnFinished", function() f:Hide() end)
        previewCutinPool[index] = inst
        return inst
    end
    local function ShowPreviewCutin(index, classToken, anchor)
        local sheet = classToken and SpotArt.sheets[classToken]
        if not sheet then return end
        local inst = GetPreviewCutin(index)
        local f = inst.frame
        local cols = sheet.cols
        local rows = sheet.rows
        local frames = sheet.frames or (cols * rows)
        inst.cols, inst.rows, inst.frames = cols, rows, frames
        inst.fps = sheet.fps or (sheet.duration and (frames / sheet.duration)) or 25
        inst.cropTop = sheet.cropTop or 0
        inst.cropBottom = sheet.cropBottom or 0
        inst.cropLeft = sheet.cropLeft or 0
        inst.cropRight = sheet.cropRight or 0
        inst.trimBottom = sheet.trimBottom or 1
        f:SetSize(sheet.width, sheet.height)
        f:ClearAllPoints()
        if anchor then
            f:SetPoint(anchor[1], UIParent, anchor[1], anchor[2], anchor[3])
        end
        inst.fade:Stop()
        inst.appear:Stop()
        inst.tex:SetTexture(sheet.path)
        inst.elapsed = 0
        inst.index = 0
        inst.playing = true
        inst.ApplyFrame(0)
        f:SetAlpha(0)
        f:Show()
        inst.appear:Play()
    end
    local function HidePreviewCutin(index)
        local inst = previewCutinPool[index]
        if not inst or not inst.frame:IsShown() then return end
        inst.playing = false
        inst.appear:Stop()
        inst.frame:SetAlpha(1)
        inst.fade:Stop()
        inst.fade:Play()
    end

    previewBtn = CreateFrame("Button", nil, left, "UIPanelButtonTemplate")
    previewBtn:SetSize(150, 30)
    previewBtn:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 30, 22)
    previewBtn:SetText(AP_L["SPOT_CORE_PREVIEW"])
    previewBtn:SetScript("OnClick", function()
        -- 试放不再检查核心等级：不管解锁没解锁，都演示全部高光效果，激励玩家提升熟练度
        local classToken = CurrentClass()
        local custom = GetCustomSpell()
        local label, official, previewID
        if custom then
            local entry = FindCoreEntry(custom, classToken)
            local customID = tonumber(custom)
            official = customID and FetchSpellName(customID) or custom
            label = official or custom
            previewID = (entry and entry.id) or customID
        else
            label = AP_L["SPOT_CORE_FALLBACK_LABEL"]
            official = label
        end
        -- 试放同样走核心技能改名的优先级
        local displayLabel = GetCoreDisplayLabel(official, label)

        -- 书本界面会挡住特效，先收起；整个序列结束后再恢复
        if AP_MainFrame then AP_MainFrame:Hide() end

        -- 试放总是演示 30 级施放特效与 50 级头顶特效：respectLock 传 false，不按等级拦
        if AP_Aura and AP_Aura.Trigger then
            local effectFaction = GetSelectedEffectFaction()
            if effectFaction then
                AP_Aura.Trigger(classToken, effectFaction, true, 6, false)
            end
        end

        -- 本地音效只属于自己：只有自己的高光会播音效，队友槽位和彩蛋只演示画面
        ShowHighlight(GetDisplayName(), displayLabel, classToken, "player", "EPIC",
            previewID and PORTRAIT_IMAGES[previewID], true)

        local order = GetRemoteSlotOrder()
        local artEnabled = AP_DB.spotlight.artEnabled ~= false
        if not artEnabled then
            -- 关闭奥义动画开关时：保持原来的试放节奏，不插动画
            local function ShowTeammate(n, delay)
                After(delay, function()
                    local idx = order[n - 1] or 5
                    ShowRemoteHighlight(string.format(AP_L["SPOT_OVERLAY_PREVIEW_TEAMMATE"], n), displayLabel, classToken, nil, idx)
                end)
            end
            ShowTeammate(2, 0.9)
            ShowTeammate(3, 1.8)
            ShowTeammate(4, 2.7)
            After(3.6, function()
                ShowRemoteHighlight(AP_L["SPOT_OVERLAY_EGG_NAME"], AP_L["SPOT_OVERLAY_EGG_LABEL"], "DEATHKNIGHT", nil, 5)
            end)
            After(6.5, function()
                if AP_MainFrame then AP_MainFrame:Show() end
            end)
            return
        end

        -- 开启奥义动画时：模拟的其他四位队友前面各加一段奥义动画再出他们的高光槽位。
        -- 前三位队友的职业随机抽取；最后一位阿尔萨斯的奥义动画固定用圣骑士。
        -- 槽位本身的职业色/图标/文字完全保持原样。
        local artClasses = {
            "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST",
            "SHAMAN", "MAGE", "WARLOCK", "DRUID",
        }
        local teammates = {
            { name = string.format(AP_L["SPOT_OVERLAY_PREVIEW_TEAMMATE"], 2), label = displayLabel,
              classToken = classToken, idx = order[1] or 5 },
            { name = string.format(AP_L["SPOT_OVERLAY_PREVIEW_TEAMMATE"], 3), label = displayLabel,
              classToken = classToken, idx = order[2] or 5 },
            { name = string.format(AP_L["SPOT_OVERLAY_PREVIEW_TEAMMATE"], 4), label = displayLabel,
              classToken = classToken, idx = order[3] or 5 },
            { name = AP_L["SPOT_OVERLAY_EGG_NAME"], label = AP_L["SPOT_OVERLAY_EGG_LABEL"],
              classToken = "DEATHKNIGHT", idx = 5, cutinClass = "PALADIN" },
        }
        -- 等自己的奥义动画播完（高光面板接上）后，四段队友 cutin 错开出现、可以重叠：
        -- 每段 cutin 仍是 1.8 秒 + 0.35 秒淡出；间距按 (1.8 + 0.35) / 3 安排，
        -- 保证第 4 段刚出现时第 1 段刚好淡出消失（ぎりぎり不重叠）。
        local CUTIN_DURATION = 1.8
        local CUTIN_FADE = 0.35
        local startAt = (SpotArt.duration or CUTIN_DURATION) + 0.05
        local step = (CUTIN_DURATION + CUTIN_FADE) / 3
        for i, item in ipairs(teammates) do
            local delay = startAt + (i - 1) * step
            local cutinClass = item.cutinClass or artClasses[math.random(#artClasses)]
            -- 奥义动画放在这位队友高光槽位所在的同一位置（右上/右中/左上/左中/顶部中央）
            After(delay, function()
                local sheet = SpotArt.sheets[cutinClass]
                local dur = (sheet and sheet.duration) or CUTIN_DURATION
                ShowPreviewCutin(i, cutinClass, SLOT_POINTS[item.idx])
                After(dur, function()
                    HidePreviewCutin(i)
                    ShowRemoteHighlight(item.name, item.label, item.classToken, nil, item.idx)
                end)
            end)
        end
        -- 最后一位队友的 cutin 结束、高光槽位出现后，再留 3.4 秒让槽位淡出完再恢复书本
        local lastSlotDelay = startAt + 3 * step + CUTIN_DURATION
        After(lastSlotDelay + 3.4, function()
            if AP_MainFrame then AP_MainFrame:Show() end
        end)
    end)
    -- 放在左页最上层，避免被核心卡片/选择列表挡住点击
    previewBtn:SetFrameLevel(left:GetFrameLevel() + 30)

    -- 位置切换：右上 / 左上
    posBtn = CreateFrame("Button", nil, left, "UIPanelButtonTemplate")
    posBtn:SetSize(140, 28)
    posBtn:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 192, 23)
    posBtn:SetFrameLevel(left:GetFrameLevel() + 30)
    posBtn:SetText(AP_DB.spotlight.position == "TOPLEFT" and AP_L["SPOT_CORE_POS_LEFT"] or AP_L["SPOT_CORE_POS_RIGHT"])
    posBtn:SetScript("OnClick", function(self)
        AP_DB.spotlight.position = (AP_DB.spotlight.position == "TOPLEFT") and "TOPRIGHT" or "TOPLEFT"
        ApplyPosition()
        self:SetText(AP_DB.spotlight.position == "TOPLEFT" and AP_L["SPOT_CORE_POS_LEFT"] or AP_L["SPOT_CORE_POS_RIGHT"])
    end)

    -- 两个按钮创建完成后再刷一次，决定未选核心技能时是否隐藏
    RefreshCoreUI()

    -- 右页：本职业的触发技能清单（只读）
    local rightTitle = right:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    rightTitle:SetPoint("TOPLEFT", right, "TOPLEFT", 30, -30)
    rightTitle:SetFont(rightTitle:GetFont(), 22, "")
    rightTitle:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    rightTitle:SetText(AP_L["SPOT_CORE_RIGHT_TITLE"])

    local hint = right:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hint:SetPoint("TOPLEFT", rightTitle, "BOTTOMLEFT", 0, -10)
    hint:SetFont(hint:GetFont(), 13, "")
    hint:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
    hint:SetText(AP_L["SPOT_CORE_RIGHT_HINT"])

    local listText = right:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    listText:SetPoint("TOPLEFT", right, "TOPLEFT", 30, -105)
    listText:SetWidth(340)
    listText:SetJustifyH("LEFT")
    listText:SetSpacing(7)
    listText:SetFont(listText:GetFont(), 16, "")

    -- 右页已经改成设置页，旧的三行清单不再显示（函数保留，避免其他引用报错）
    rightTitle:Hide()
    hint:Hide()
    listText:Hide()
    listText:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])

    -- 英文客户端提示：核心页英文化仍在开发中，部分技能名暂时还是中文
    local wipNotice = right:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    wipNotice:SetPoint("BOTTOMLEFT", right, "BOTTOMLEFT", 30, 14)
    wipNotice:SetWidth(340)
    wipNotice:SetJustifyH("LEFT")
    wipNotice:SetSpacing(3)
    wipNotice:SetFont(wipNotice:GetFont(), 12, "")
    wipNotice:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
    if AP_UseEnglish then
        wipNotice:SetText(AP_L["SPOT_CORE_ENGLISH_WIP"])
    else
        wipNotice:Hide()
    end

    RefreshSkillList = function()
        -- 只显示当前选定的核心技能；没选时就是空提示
        local custom = GetCustomSpell()
        if custom then
            listText:SetText(string.format(AP_L["SPOT_CORE_LIST_CUSTOM"], custom))
            return
        end
        listText:SetText(AP_L["SPOT_CORE_LIST_EMPTY"])
    end
    RefreshSkillList()

    -- 职业切换后（比如小号），打开面板时刷新一次清单
    local refreshFrame = CreateFrame("Frame")
    SafeRegister(refreshFrame, "PLAYER_LOGIN")
    refreshFrame:SetScript("OnEvent", RefreshSkillList)
end
end)()

-- ==========================================
-- 9. 对外接口（方便调试和以后扩展）
-- ==========================================
-- 判断某个 spellID 是不是当前核心技能（给 Emotes 的正面形象让位逻辑用）
local function IsCoreSpell(spellID)
    if type(spellID) ~= "number" then return false end
    local official = GetCoreSpellName()
    if not official then return false end
    local entry = FindCoreEntry(official, CurrentClass())
    if entry and entry.ids then
        for _, id in ipairs(entry.ids) do
            if id == spellID then return true end
        end
    end
    if type(AP_DB.spotlight.coreSpellIDs) == "table" then
        for _, id in ipairs(AP_DB.spotlight.coreSpellIDs) do
            if id == spellID then return true end
        end
    end
    local customID = tonumber(official)
    if customID and customID == spellID then return true end
    local name = FetchSpellName(spellID)
    if not name then return false end
    if name == official or name:find(official, 1, true) ~= nil then return true end
    return entry and entry.en and name == entry.en and true or false
end

AP_Spotlight = {
    Show = ShowHighlight,
    ApplyPosition = ApplyPosition,
    -- 登录/重新绑定角色存档后刷新高光位置（否则会沿用加载时的默认右上，和存好的左上对不上）
    RefreshPosition = function()
        EnsureDB()
        ApplyPosition()
        if posBtn then
            posBtn:SetText(AP_DB.spotlight.position == "TOPLEFT" and AP_L["SPOT_CORE_POS_LEFT"] or AP_L["SPOT_CORE_POS_RIGHT"])
        end
    end,
    GetCoreLevel = GetCoreLevel,
    GetCorePoints = GetCorePoints,
    GetCorePoolRatio = GetCorePoolRatio,
    GetCorePoolTotal = GetCorePoolTotal,
    SelectCoreEntry = SelectCoreEntry,
    MigrateCoreRules = MigrateCoreRules,
    IsCoreSpell = IsCoreSpell,
    -- 核心技能显示名：15 级改名的优先，其次用称谓典籍里当前流派的称呼
    GetCoreDisplayLabel = GetCoreDisplayLabel,
    -- 调试用：/run AP_Spotlight.ShowRemote("名字", "技能", "DRUID")
    -- 连续执行 5 次可以检查 1~5 号槽位是否互不重叠
    ShowRemote = ShowRemoteHighlight,
    RefreshList = RefreshSkillList,
    RefreshCoreUI = RefreshCoreUI,
    -- 调试面板 / 命运奇遇用的加核心熟练度接口
    AddCoreProf = function(amount)
        EnsureDB()
        local delta = tonumber(amount) or 10
        local official = GetCoreSpellName()
        if not official then
            -- 30 级前还没选核心技能：先记下来，第一次选核心时一起补发
            AP_DB.fate = AP_DB.fate or {}
            AP_DB.fate.pendingCoreProf = (tonumber(AP_DB.fate.pendingCoreProf) or 0) + delta
            return
        end
        local current = tonumber(AP_DB.spotlight.coreProf) or 0
        local value = math.max(0, current + delta)
        AP_DB.spotlight.coreProf = value
        if RefreshCoreUI then RefreshCoreUI() end
        print("|cffffd700[AP]|r " .. string.format(AP_L["SPOT_CORE_PROF_VALUE"], official, value))
    end,
    -- 流派页「特效预览」在 admin 调试身份下调用：顺带播放该职业自己的 60 级高光特写。
    -- 只认精确职业图，没配图的职业不显示；非 admin 不显示。
    PreviewArt = function(classToken)
        EnsureDB()
        -- 流派职业预览也能看奥义动画：不再需要 admin/nuliai 调试身份
        if AP_DB.spotlight.artEnabled == false then return end
        local token = SpotArt.Show(classToken)
        if not token then return end
        After(3, function()
            if SpotArt.token == token then
                SpotArt.FadeOut()
            end
        end)
    end,
}
