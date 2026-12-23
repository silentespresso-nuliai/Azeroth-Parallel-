-- ==========================================
-- Fate.lua: 命运抉择（第四个书签「灵魂武器」系列）
-- ==========================================
-- 玩法说明（小白版）：
--   1. 角色升到指定等级时，屏幕中央会压暗并弹出一张「抉择卡片」；
--   2. 每个职业的数据打包在 CLASS_CONFIGS 里：德鲁伊、圣骑士已实装到 45 级；
--   3. 1 级抉择按「种族」决定看哪一组出身（group），5 级再自由选择流派（faction）；
--   4. 选完之后永久记录，不可以改；弹窗不会写进书页；
--   5. 书页第四个书签（现在叫「灵魂武器」）：
--        左页 → 灵魂武器；
--        右页 → 留空（抉择记录已搬到「设定 → 命运抉择」子书架）。
--   6. 以后加新职业时，只要在 CLASS_CONFIGS 里补一份配置；
--      加新等级时，往该职业的 levels 里补数据即可。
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
    AP_DB.fate.conversions = AP_DB.fate.conversions or {}
end

-- 第四个书签对应的面板号是 3（视觉顺序里排最后）。
-- Core.lua 已经按 1~4 建好四个面板，这里直接拿第 3 个来用。
local panel = AP_Panels and AP_Panels[3]
if not panel then return end


-- ==========================================
-- 1. 数据：种族 → 流派 → 三条渊源
-- ==========================================
-- 1 级时流派还没解锁（5 级才选流派），所以按玩家种族决定看到哪一组。
-- 种族映射现在统一写在后面的 CLASS_CONFIGS 里（每个职业一份），
-- 这里保留德鲁伊的流派显示名，供配置表引用。

local FACTION_NAMES = {
    Cenarius   = "塞纳里奥",
    Runetotem  = "符文图腾",
    Loa        = "洛阿祭司",
    Nightclaw  = "夜爪德鲁伊",
}

-- 属性名只在“选择之后”的结果里出现，选项卡片上只显示故事标题。
local ATTRIBUTE_NAMES = {
    luck    = "幸运",
    charm   = "魅力",
    bravery = "勇猛",
    cunning = "狡诈",
}

-- ==========================================
-- 命中注定：创建角色时随机抽取的资质
-- ==========================================
-- 每个角色只抽一次并存进 AP_DB.fate.birthTrait；通用 10 个 + 本职业 2 个，
-- 默认等概率。属性加成只进设定页雷达图，不改变灵魂武器和危机判定。
AP_BirthTraits = {
    -- 通用
    allrounder = { name = "全能者", effect = "幸运、魅力、勇猛、狡诈全部 +1。",
        text = "你什么都会一点，什么都不精。但在艾泽拉斯，全能就是生存的资本。",
        attr = { ["幸运"] = 1, ["魅力"] = 1, ["勇猛"] = 1, ["狡诈"] = 1 } },
    favored = { name = "天命之子", effect = "幸运 +3。",
        text = "你走路都能踢到宝箱，连暗影都对你青睐有加。世界仿佛围着你转。",
        attr = { ["幸运"] = 3 } },
    charmer = { name = "交际花", effect = "魅力 +3。",
        text = "也许你不能打，但只要一个眼神，敌人都会心甘情愿放下武器听你忽悠。",
        attr = { ["魅力"] = 3 } },
    warmachine = { name = "战争机器", effect = "勇猛 +3。",
        text = "遇到困难？把挡路的全劈了，困难就解决了。你的字典里没有“退后”。",
        attr = { ["勇猛"] = 3 } },
    oldfox = { name = "老油条", effect = "狡诈 +3。",
        text = "你在这片大陆上混了很久，比起正面硬刚，你更擅长“兵不厌诈”。",
        attr = { ["狡诈"] = 3 } },
    grindking = { name = "卷王之王", effect = "技能熟练度获取速度 +5%。",
        text = "别人在睡觉，你在练木桩。你发誓要把每一个技能练到满级。",
        skill = 0.05 },
    officehunter = { name = "官迷", effect = "流派声望获取速度 +5%。",
        text = "你天生就懂得如何讨好长老。在组织里，你永远是最快晋升的那个。",
        rep = 0.05 },
    mastercraft = { name = "神匠", effect = "灵魂专武耐久度上限 +2（10 → 12）。",
        text = "你花重金给武器做了最顶级的保养，它比别人的更抗造。",
        durability = 2 },
    latebloom = { name = "大器晚成", effect = "40 级时，非主属性的另外两项各 +5。",
        text = "你起步并不快，但到了第四十年，你会把别人忽略的那两项补回来。",
        latebloom = true },
    crippled = { name = "天残", effect = "四维全为 0。限制：流派只能选择「中立」。",
        text = "被所有正统组织拒之门外。你一无所有，唯有一条烂命。去泥沼里挣扎吧，这是你唯一的出路。",
        crippled = true },

    -- 德鲁伊
    naturefriend = { name = "自然之友", effect = "勇猛 +1，魅力 +1。",
        text = "你生来就能听懂林间的低语，野兽在你面前总是异常温顺。",
        attr = { ["勇猛"] = 1, ["魅力"] = 1 }, class = "DRUID" },
    wildblood = { name = "狂野之血", effect = "勇猛 +2。",
        text = "你的血液里流淌着原始的狂怒，一旦变形，连你自己都害怕。",
        attr = { ["勇猛"] = 2 }, class = "DRUID" },

    -- 圣骑士
    chosenlight = { name = "圣光选民", effect = "魅力 +2。",
        text = "你的信仰无比虔诚，圣光的光芒在你身上总是比旁人更耀眼。",
        attr = { ["魅力"] = 2 }, class = "PALADIN" },
    ascetic = { name = "苦修者", effect = "勇猛 +1，狡诈 +1。",
        text = "你深知对付邪恶不能只靠光明正大，你曾在暗处受过常人无法忍受的折磨。",
        attr = { ["勇猛"] = 1, ["狡诈"] = 1 }, class = "PALADIN" },

    -- 牧师
    merciful = { name = "悲悯之心", effect = "魅力 +2。",
        text = "你见不得世间疾苦，你的治疗如春风化雨，总能让绝望的人重拾希望。",
        attr = { ["魅力"] = 2 }, class = "PRIEST" },
    voidscholar = { name = "虚空学者", effect = "狡诈 +2。",
        text = "你窥探过暗影的深渊，你知道如何用敌人的恐惧来滋养自己的信仰。",
        attr = { ["狡诈"] = 2 }, class = "PRIEST" },

    -- 术士
    demonpact = { name = "恶魔契约者", effect = "幸运 +2。",
        text = "你签下了一份危险但暴利的契约，恶魔的低语总能在关键时刻给你启发。",
        attr = { ["幸运"] = 2 }, class = "WARLOCK" },
    cursemaster = { name = "诅咒大师", effect = "狡诈 +2。",
        text = "明刀易躲，暗咒难防。你最喜欢看敌人在无声无息中绝望死去。",
        attr = { ["狡诈"] = 2 }, class = "WARLOCK" },

    -- 法师
    prodigy = { name = "魔法天才", effect = "技能熟练度获取速度 +3%。",
        text = "别人苦读十年的法典，你翻一晚就懂了。知识是你最锋利的武器。",
        skill = 0.03, class = "MAGE" },
    arcaneflow = { name = "奥术洪流", effect = "幸运 +1，勇猛 +1。",
        text = "你的魔力回路天生宽阔，施法时总伴随着华丽而致命的法术暴击。",
        attr = { ["幸运"] = 1, ["勇猛"] = 1 }, class = "MAGE" },

    -- 战士
    ironwill = { name = "钢铁意志", effect = "勇猛 +1，魅力 +1。",
        text = "你哪怕浑身是血也绝不倒下，你的存在本身就是战友的定海神针。",
        attr = { ["勇猛"] = 1, ["魅力"] = 1 }, class = "WARRIOR" },
    tactician = { name = "战术大师", effect = "狡诈 +2。",
        text = "真正的战士靠脑子打仗。你总是能一眼看穿敌人的破绽。",
        attr = { ["狡诈"] = 2 }, class = "WARRIOR" },

    -- 潜行者
    shadowpet = { name = "暗影宠儿", effect = "幸运 +2。",
        text = "你藏在阴影里时，连命运都找不到你。你总能摸到别人摸不到的好东西。",
        attr = { ["幸运"] = 2 }, class = "ROGUE" },
    deadlypoison = { name = "致命毒药", effect = "狡诈 +2。",
        text = "你不仅用刀杀人，还用毒。被你盯上的猎物，从来没有活过第二天的。",
        attr = { ["狡诈"] = 2 }, class = "ROGUE" },

    -- 猎人
    sharpshooter = { name = "神射手", effect = "幸运 +2。",
        text = "你的箭仿佛长了眼睛，闭着眼睛都能射中猎物的要害。",
        attr = { ["幸运"] = 2 }, class = "HUNTER" },
    beastguard = { name = "兽群守护", effect = "魅力 +2。",
        text = "你和你的宠物有着超越语言的默契，任何人都无法离间你们。",
        attr = { ["魅力"] = 2 }, class = "HUNTER" },

    -- 萨满
    elementalfriend = { name = "元素亲和", effect = "勇猛 +1，幸运 +1。",
        text = "风暴为你欢呼，大地为你震颤，元素把你当成最宠爱的孩子。",
        attr = { ["勇猛"] = 1, ["幸运"] = 1 }, class = "SHAMAN" },
    ancestorblessing = { name = "先祖祝福", effect = "魅力 +2。",
        text = "你的祖灵从未离开。在黑暗中，那些古老的声音会指引你。",
        attr = { ["魅力"] = 2 }, class = "SHAMAN" },
}

AP_BirthTraitUniversal = {
    "allrounder", "favored", "charmer", "warmachine", "oldfox",
    "grindking", "officehunter", "mastercraft", "latebloom", "crippled",
}
AP_BirthTraitByClass = {
    DRUID   = { "naturefriend", "wildblood" },
    PALADIN = { "chosenlight", "ascetic" },
    PRIEST  = { "merciful", "voidscholar" },
    WARLOCK = { "demonpact", "cursemaster" },
    MAGE    = { "prodigy", "arcaneflow" },
    WARRIOR = { "ironwill", "tactician" },
    ROGUE   = { "shadowpet", "deadlypoison" },
    HUNTER  = { "sharpshooter", "beastguard" },
    SHAMAN  = { "elementalfriend", "ancestorblessing" },
}

-- 英文悬停辅助函数挂在 AP_FateText 表上，避免增加 Fate.lua 顶层 local 数量
-- （Lua 5.1 单个文件最多 200 个顶层 local，之前已经顶到上限）。
AP_FateText = AP_FateText or {}

-- 按职业 + 年份 + 中文选项标题查译文；查不到再退回通用条目。
function AP_FateText.GetOption(classToken, level, chineseTitle)
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    if not texts or not chineseTitle then return nil end
    local function LookupIn(classTable, title)
        local levelText = classTable and classTable.levels and classTable.levels[level]
        return levelText and levelText[title]
    end
    local entry = LookupIn(texts[classToken], chineseTitle)
    if not entry then
        -- 其他职业复用了德鲁伊的通用年份，只把「部族」换成了「同伴」
        entry = LookupIn(texts.DRUID, (chineseTitle:gsub("同伴", "部族")))
    end
    if not entry then
        entry = texts.common and texts.common[chineseTitle]
    end
    return entry
end

-- 出生资质：在中文提示末尾追加英文名与一句摘要，不翻译效果数值。
function AP_FateText.AppendTraitTooltip(traitId)
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    local entry = texts and texts.traits and traitId and texts.traits[traitId]
    if not entry then return end
    GameTooltip:AddLine(" ", 1, 1, 1)
    GameTooltip:AddLine(entry[1], 1, 0.82, 0.25)
    if entry[2] then GameTooltip:AddLine(entry[2], 0.88, 0.84, 0.75, true) end
end

-- 第二窗口（危机 / 奇遇）的英文悬停：按事件 kind 取标题和一句摘要。
function AP_FateText.GetEncounter(kind)
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    return texts and texts.encounters and kind and texts.encounters[kind]
end

function AP_FateText.GetCrisis(kind)
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    return texts and texts.crises and kind and texts.crises[kind]
end

function AP_FateText.GetAttribute(attr)
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    return texts and texts.attributes and attr and texts.attributes[attr]
end

function AP_FateText.GetEncounterResult(kind, resultKey)
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    local byKind = texts and texts.encounterResults and texts.encounterResults[kind]
    return byKind and resultKey and byKind[resultKey]
end

function AP_FateText.GetCrisisResult(win, kind, highest)
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    local results = texts and texts.crisisResults
    if not results then return nil end
    if win then
        local winTable = results.win
        local attrKey = ({ ["幸运"] = "luck", ["魅力"] = "charm",
            ["勇猛"] = "bravery", ["狡诈"] = "cunning" })[highest]
        return winTable and (winTable[kind] or (attrKey and winTable[attrKey]) or winTable.bravery)
    end
    local loseTable = results.lose
    return loseTable and (loseTable[kind] or loseTable.other)
end

function AP_FateText.GetAlignment(alignKey)
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    return texts and texts.alignments and alignKey and texts.alignments[alignKey]
end

-- 按年份 + 中文标题找英文条目；普通选项、危机、奇遇都走这里。
function AP_FateText.GetHistoryEntry(level, title)
    if not title then return nil end
    local texts = AP_FateText[AP_LocaleCode] or AP_FateText.enUS
    if level == 10
        and texts and texts.weaponStories and texts.weaponStories[10] then
        return texts.weaponStories[10]
    end
    if title == "核心技能" and texts and texts.weaponStories and texts.weaponStories[30] then
        return texts.weaponStories[30]
    end
    if title == "武器的奇遇" and texts and texts.weaponStories and texts.weaponStories[level] then
        return texts.weaponStories[level]
    end
    local _, classToken = UnitClass("player")
    local entry = AP_FateText.GetOption(classToken, level, title)
    if entry then return entry end
    local crisisName = title:match("^危机 · (.+)$")
    if crisisName then
        local kinds = {
            ["食人魔"] = "ogre", ["吸血鬼"] = "vampire",
            ["狼人"] = "werewolf", ["流派冲突"] = "rival",
        }
        return AP_FateText.GetCrisis(kinds[crisisName])
    end
    local encounterName = title:match("^奇遇 · (.+)$")
    if encounterName then
        local kinds = {
            ["酒馆色子"] = "dice", ["熊猫人怒里哀"] = "panda",
            ["武器消耗"] = "weapon", ["敌人偷袭"] = "ambush",
            ["流派的危机"] = "crisis",
        }
        return AP_FateText.GetEncounter(kinds[encounterName])
    end
    return nil
end

-- 第一/第二/第五年履历行：在中文 tooltip 末尾追加英文标题与一句摘要。
function AP_FateText.AppendRecordTooltip(level, title)
    if not AP_UseEnglish then return end
    local entry = AP_FateText.GetHistoryEntry(level, title)
    if not entry then return end
    GameTooltip:AddLine(" ", 1, 1, 1)
    GameTooltip:AddLine(entry[1], 1, 0.82, 0.25)
    if entry[2] then GameTooltip:AddLine(entry[2], 0.88, 0.84, 0.75, true) end
end

function AP_GetBirthTrait()
    local id = AP_DB and AP_DB.fate and AP_DB.fate.birthTrait
    return id and AP_BirthTraits[id] or nil
end

-- 第二命中注定：第 40 年抉择完成后翻开的天赋
function AP_GetSecondBirthTrait()
    local id = AP_DB and AP_DB.fate and AP_DB.fate.secondBirthTrait
    return id and AP_BirthTraits[id] or nil
end

function AP_GetBirthTraitSkillBonus()
    local t = AP_GetBirthTrait()
    local s = AP_GetSecondBirthTrait()
    return (t and t.skill or 0) + (s and s.skill or 0)
end

function AP_GetBirthTraitRepBonus()
    local t = AP_GetBirthTrait()
    local s = AP_GetSecondBirthTrait()
    return (t and t.rep or 0) + (s and s.rep or 0)
end

function AP_GetBirthTraitDurabilityBonus()
    local t = AP_GetBirthTrait()
    local s = AP_GetSecondBirthTrait()
    return (t and t.durability or 0) + (s and s.durability or 0)
end

function AP_IsCrippledTrait()
    local t = AP_GetBirthTrait()
    return (t and t.crippled) and true or false
end

function AP_IsNeutralFactionID(factionID)
    local classToken = AP_DB and AP_DB.flavor and AP_DB.flavor.currentClass
    local data = classToken and AP_FlavorData and AP_FlavorData[classToken]
    if not data or not factionID then return false end
    for _, f in ipairs(data.factions or {}) do
        if f.id == factionID then return f.reqFaction == "Neutral" end
    end
    return false
end

function AP_HasNeutralFaction()
    local classToken = AP_DB and AP_DB.flavor and AP_DB.flavor.currentClass
    local data = classToken and AP_FlavorData and AP_FlavorData[classToken]
    if not data then return false end
    for _, f in ipairs(data.factions or {}) do
        if f.reqFaction == "Neutral" then return true end
    end
    return false
end

-- 抽一次并保存。老角色首次登录也会补抽；抽到天残时确保他有中立流派可走。
function AP_EnsureBirthTrait()
    EnsureFateDB()
    local existing = AP_DB.fate.birthTrait
    if existing and AP_BirthTraits[existing] then return existing end

    local classToken = (AP_DB.flavor and AP_DB.flavor.currentClass)
        or select(2, UnitClass("player"))
    local pool = {}
    for _, id in ipairs(AP_BirthTraitUniversal) do pool[#pool + 1] = id end
    local extra = classToken and AP_BirthTraitByClass[classToken]
    if extra then
        for _, id in ipairs(extra) do pool[#pool + 1] = id end
    end

    -- 天残的前置条件：本职业有中立流派；已经选了非中立流派的老角色不抽天残
    local hasIdentity = AP_DB.fate.factionChosen
        or (AP_DB.fate.choices and AP_DB.fate.choices[5])
    local current = AP_DB.flavor and AP_DB.flavor.currentFaction
    local nonNeutralIdentity = hasIdentity and current
        and not AP_IsNeutralFactionID(current)
    if not AP_HasNeutralFaction() or nonNeutralIdentity then
        local filtered = {}
        for _, id in ipairs(pool) do
            if id ~= "crippled" then filtered[#filtered + 1] = id end
        end
        if #filtered > 0 then pool = filtered end
    end

    local chosen = pool[math.random(#pool)]
    AP_DB.fate.birthTrait = chosen
    AP_DB.fate.birthTraitRevealed = true
    local trait = AP_BirthTraits[chosen]
    -- 神匠：给初始耐久直接抬到 12
    if trait and trait.durability then
        local dur = AP_DB.fate.durability
        if not dur or dur <= 10 then
            AP_DB.fate.durability = 10 + trait.durability
        end
    end
    return chosen
end

-- 第二命中注定：同一池子随机，排除 1 级已抽；天残/大器晚成不进入第二池。
function AP_EnsureSecondBirthTrait()
    EnsureFateDB()
    local existing = AP_DB.fate.secondBirthTrait
    if existing and AP_BirthTraits[existing] then return existing end

    local classToken = (AP_DB.flavor and AP_DB.flavor.currentClass)
        or select(2, UnitClass("player"))
    local firstID = AP_DB.fate.birthTrait
    local pool = {}
    for _, id in ipairs(AP_BirthTraitUniversal) do
        if id ~= "crippled" and id ~= "latebloom" and id ~= firstID then
            pool[#pool + 1] = id
        end
    end
    local extra = classToken and AP_BirthTraitByClass[classToken]
    if extra then
        for _, id in ipairs(extra) do
            if id ~= firstID then pool[#pool + 1] = id end
        end
    end
    if #pool == 0 then pool = { "favored" } end

    local chosen = pool[math.random(#pool)]
    AP_DB.fate.secondBirthTrait = chosen
    AP_DB.fate.secondBirthTraitRevealed = true
    return chosen
end

-- 第十年的灵魂武器：按 5 级选定的流派生成名字与描述。
local WEAPONS = {
    Cenarius  = { name = "月影之泪", type = "法杖",
                  desc = "一柄被月光灌注的橡木杖，每一片叶脉都呼吸着翡翠梦境。" },
    Runetotem = { name = "地母之誓", type = "单手锤",
                  desc = "图腾棒上的符文流转着先祖的低语，沉重如莫高雷的群山。" },
    Loa       = { name = "贡克之獠", type = "匕首",
                  desc = "骨刃上涂抹着永不褪色的巫毒，隐约能听见丛林深处的嘶吼。" },
    Nightclaw = { name = "繁星之华", type = "副手",
                  desc = "夜色凝成的一颗法球，表面浮着细碎的星光，握在掌心像握住一小片夜空。" },
}

-- 武器图标：不再借用技能图标，直接用游戏里的武器图标。
local WEAPON_ICONS = {
    Cenarius  = "Interface\\Icons\\INV_Staff_13",
    Runetotem = "Interface\\Icons\\INV_Hammer_04",
    Loa       = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
    Nightclaw = "Interface\\Icons\\INV_Misc_Orb_01",
}

-- 25 级绿字后替换的武器描述
local WEAPON_UPGRADE_DESCS = {
    Cenarius  = "月影之泪的橡木纹路里渗出一线绿光，像春天从裂缝里长出来。",
    Runetotem = "地母之誓的符文亮起，大地在低声应和。",
    Loa       = "贡克之獠的骨刃上，巫毒的颜色更深了。",
    Nightclaw = "繁星之华的表面浮起一缕绿光，像夜色里长出一颗很小的星。",
}

-- 35 级蓝色品质：武器描述换成更沉重的写法
local WEAPON_LEGEND_DESCS = {
    Cenarius  = "月影之泪的绿光沉成深蓝，像翡翠梦境闭上的一只眼睛。你握着它时，能听见很远的地方有树根翻动。",
    Runetotem = "地母之誓的符文由绿转蓝，沉重得像整座雷霆崖压在你的掌心。",
    Loa       = "贡克之獠的骨刃泛起深蓝，巫毒的颜色沉进骨缝里，像丛林屏住了呼吸。",
    Nightclaw = "繁星之华的星光沉成深蓝，像影风森林最深处的夜第一次睁开眼。",
}

-- 35 级蓝色品质：署名换成各流派代表人物的沉重台词
local WEAPON_LEGEND_QUOTES = {
    Cenarius  = { text = "自然从不偏爱谁，它只是记得每一次选择。", author = "玛法里奥·怒风" },
    Runetotem = { text = "大地不会催促种子，但它从不忘记任何一条根。", author = "哈缪尔·符文图腾" },
    Loa       = { text = "洛阿不替你选路，它只在你走错时笑一声。", author = "沃金" },
    Nightclaw = { text = "荒野不记得你的名字，它只记得你有没有回来。", author = "影风森林的守夜人" },
}

-- 第十年的故事：这只是一件用着顺手的旧武器，玩家还不知道它以后意味着什么。
-- 第一年选的过去会接进来，最后收在“就到此为止”。
local WEAPON_STORIES = {
    Cenarius  = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧橡木枝。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    Runetotem = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧图腾棒。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    Loa       = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧骨刃。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    Nightclaw = "你从第一年那段「%s」的过去一路走来，身边一直带着这件旧法器。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
}

-- 第三十年的故事：旧武器第一次回应，核心技能由此解锁。
local CORE_STORY = "你从第一年那段「%s」的过去一路走来，手里那件旧武器在这一年第一次回应了你。不是声音，也不是光——只是你握紧它时，胸口有什么东西跟着动了一下。你试着沉下心，某个技能的名字慢慢浮了上来。它一直在那里，等你走到第三十年。就到此为止吧，剩下的路，得你自己选了。"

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
                    icon = "Interface\\Icons\\INV_Staff_13",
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
                    icon = "Interface\\Icons\\INV_Hammer_04",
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
                    icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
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
                    icon = "Interface\\Icons\\INV_Weapon_ShortBlade_15",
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

    -- 第二年：选择第二故乡。四个流派都能选；选本族是“留在故乡”，
    -- 选其他流派就是第二故乡，5 级再选它不算异类。
    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            Cenarius = {
                title = "月光林地的低语",
                icon = "Interface\\Icons\\INV_Staff_13",
                textHome = "你生来便流淌着月光，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但机缘巧合下你随着难民来到了这里，玛法里奥的视线恰好落在了你身上。",
            },
            Runetotem = {
                title = "大地母亲的青睐",
                icon = "Interface\\Icons\\INV_Hammer_04",
                textHome = "你生来便流淌着大地的血液，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但机缘巧合下你随着难民来到了这里，大地母亲的视线恰好落在了你身上。",
            },
            Loa = {
                title = "洛阿神谕的丛林",
                icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
                textHome = "你生来便流淌着神灵的契约，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但机缘巧合下你随着难民来到了这里，洛阿的视线恰好落在了你身上。",
            },
            Nightclaw = {
                title = "影风森林的夜色",
                icon = "Interface\\Icons\\INV_Weapon_ShortBlade_15",
                textHome = "你生来便流淌着荒野的低语，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但机缘巧合下你随着难民来到了这里，高等精灵长老的视线恰好落在了你身上。",
            },
        },
    },

    -- 第三、四年：各职业共通的家庭与战友态度。选项顺序固定，选完只加四维。
    [3] = {
        title = "大战之后 · 第三年",
        prompt = "战火暂歇，你收到一封从故乡寄来的信。",
        options = {
            { title = "回去看看", attribute = "charm", bonus = 2,
              icon = "Interface\\Icons\\INV_Misc_Key_14",
              text = "你把信折好，沿记忆里的路走回故乡。门还在，人少了。你没有久留，只把门口的灰扫干净。" },
            { title = "把信收好", attribute = "luck", bonus = 2,
              icon = "Interface\\Icons\\INV_Letter_15",
              text = "你没有回去，只把信放进贴身的口袋。你知道有些人不必见面，也能撑过很多年。" },
            { title = "烧掉信", attribute = "cunning", bonus = 2,
              icon = "Interface\\Icons\\Spell_Fire_FireBolt02",
              text = "你在火堆前站了很久，最后把信丢了进去。不是不记得，而是不打算再被它牵住。" },
        },
    },
    [4] = {
        title = "大战之后 · 第四年",
        prompt = "队伍在一次任务里折损过半，剩下的人等你决定下一步。",
        options = {
            { title = "先带他们回家", attribute = "charm", bonus = 2,
              icon = "Interface\\Icons\\Spell_Holy_Heal",
              text = "你先把伤员和遗体送回营地，再谈报仇。活着的人比胜利重要。" },
            { title = "继续完成任务", attribute = "bravery", bonus = 2,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你没有停下，带着还能走的人把任务做完。胜利换不回死者，但能保住他们守的东西。" },
            { title = "各走各路", attribute = "cunning", bonus = 2,
              icon = "Interface\\Icons\\INV_Misc_Map_01",
              text = "你解散了队伍，把剩下的补给平分。有些路只能一个人走。" },
        },
    },

    -- 第五年：流派开启。选本族默认流派或第二故乡都正常；
    -- 其他流派会标为异类，成长速度减半。
    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            Cenarius = {
                title = "塞纳里奥",
                icon = "Interface\\Icons\\INV_Staff_13",
                text = "你宣誓加入议会，翡翠梦境的微风拂过你的额头。",
                alienText = "议会长老对你皱眉，你感到异类般的排挤。",
            },
            Runetotem = {
                title = "符文图腾",
                icon = "Interface\\Icons\\INV_Hammer_04",
                text = "你通过了图腾试炼，大地母亲认可了你作为子嗣的忠诚。",
                alienText = "你触碰图腾时，大地传来了微弱的抗拒。",
            },
            Loa = {
                title = "洛阿祭司",
                icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
                text = "你与洛阿签下真名契约，从此你的獠牙将为其而战。",
                alienText = "洛阿对你发出了警告的低吼。",
            },
            Nightclaw = {
                title = "夜爪德鲁伊",
                icon = "Interface\\Icons\\INV_Weapon_ShortBlade_15",
                text = "你步入影风森林深处，暗影与利爪接纳了你的灵魂。",
                alienText = "荒野的阴影对你感到陌生。",
            },
        },
    },

    -- 第六、七年：各职业共通的爱好与邪恶抉择。选项顺序固定，选完只加四维。
    [6] = {
        title = "大战之后 · 第六年",
        prompt = "没有任务的日子里，你总会回到自己最熟悉的那件事上。",
        options = {
            { title = "找个人打一架", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你在大街上找人切磋，输了请酒，赢了再来一场。一天不出汗，你就浑身不自在。" },
            { title = "去没去过的地方", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Map_01",
              text = "你收拾行囊，沿地图边缘走了一段没有名字的路。路上的人比路本身更有意思。" },
            { title = "翻烂一本旧书", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在营地角落待了一整个季节，把一本旧书翻到散页。答案总在下一行。" },
        },
    },
    [7] = {
        title = "大战之后 · 第七年",
        prompt = "你在一处废弃营地抓住了三个曾向无辜者下手的匪徒，他们跪在你面前。",
        options = {
            { title = "放了他们", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你割断绳子。不是仁慈，只是不想让自己的手变得和他们一样。" },
            { title = "杀了他们", attribute = "cunning", bonus = 2,
              icon = "Interface\\Icons\\Ability_BackStab",
              text = "你没有多说，一人一刀。干净，但不轻松。" },
            { title = "折磨他们", attribute = "cunning", bonus = 3,
              icon = "Interface\\Icons\\Spell_Shadow_ShadowWordPain",
              text = "你让他们把做过的事一件件说出来，再让他们用同样的方式偿还。天亮时，营地安静得像没人来过。" },
        },
    },

    -- 以下等级都是四属性抉择。卡片上只写故事标题，不把属性名暴露给玩家；
    -- 选完才在聊天框和右页显示“幸运 +5”这类结果。神器属性效果以后再做。
    [8] = {
        title = "大战之后 · 第八年",
        prompt = "巡逻时遭遇一头受伤的古老野兽。",
        mode = "attribute",
        options = {
            { title = "止血草", attribute = "luck", bonus = 5,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你恰巧在草丛里摸到了一株止血草，顺手救了它。" },
            { title = "轻声安抚", attribute = "charm", bonus = 5,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你柔声安抚了它，它温顺地向你低下了头。" },
            { title = "正面相持", attribute = "bravery", bonus = 5,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你拔剑与它展开对峙，用纯力量击退了它。" },
            { title = "可疑血迹", attribute = "cunning", bonus = 5,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你看出这是敌人的陷阱，顺着血迹找到了幕后黑手。" },
        },
    },
    [9] = {
        title = "大战之后 · 第九年",
        prompt = "长老派你去取圣物，路遇塌方。",
        mode = "attribute",
        options = {
            { title = "发光宝石", attribute = "luck", bonus = 5,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你毫发无伤，甚至在碎石中捡到一块发光的宝石。" },
            { title = "土元素", attribute = "charm", bonus = 5,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "路过的土元素感受到了你的善意，为你搬开了巨石。" },
            { title = "徒手开路", attribute = "bravery", bonus = 5,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你硬生生用双手挖开了通道，毫发无伤。" },
            { title = "绕过正门", attribute = "cunning", bonus = 5,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你没有挖，而是绕道从敌人的后门偷偷溜了进去。" },
        },
    },
    [10] = {
        title = "大战之后 · 第十年",
        prompt = "你给自己弄了把顺手的旧武器。",
        mode = "weapon",
    },
    [11] = {
        title = "大战之后 · 第十一年",
        prompt = "你发现了一处正在被伐木机破坏的古树。",
        mode = "attribute",
        options = {
            { title = "没油的机器", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "伐木机刚好没油了。" },
            { title = "地精司机", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你感化了伐木机里的地精司机，他答应换个地方。" },
            { title = "手撕铁壳", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你手撕了伐木机。" },
            { title = "卡住齿轮", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你破坏了机器的齿轮，让它自己砸向了敌人。" },
        },
    },
    [12] = {
        title = "大战之后 · 第十二年",
        prompt = "你在暴风雨中遇到一个迷路的旅人。",
        mode = "attribute",
        options = {
            { title = "大炼金师", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "他是著名的大炼金师，送你一瓶珍贵药剂。" },
            { title = "篝火营地", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你把他安全带到了营地，获得了一段深厚的友谊。" },
            { title = "泥石流", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你背着他硬生生扛过了泥石流。" },
            { title = "稀有矿石", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你趁他睡着，偷偷拿走了他包裹里的一块稀有矿石。" },
        },
    },
    -- 第十五年留空：核心解锁卡已改到第三十年；这里以后会补灵魂武器相关文案。
    [16] = {
        title = "大战之后 · 第十六年",
        prompt = "你在荒野深处发现了一处被藤蔓覆盖的上古遗迹。",
        mode = "attribute",
        options = {
            { title = "坍塌的入口", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你刚到，入口上方的碎石就自己塌开了一条缝。" },
            { title = "守旧石像", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你向石像低声问候，它缓缓让开了路。" },
            { title = "封死石门", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你用力推开了封死的石门，灰尘落了满肩。" },
            { title = "侧面裂缝", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你没有走正门，从侧面的裂缝钻了进去。" },
        },
    },
    [17] = {
        title = "大战之后 · 第十七年",
        prompt = "遗迹外，一队敌对阵营的斥候正在搜寻你的踪迹。",
        mode = "attribute",
        options = {
            { title = "受惊的马", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "斥候的马突然受惊，把他的位置暴露了出来。" },
            { title = "隔空喊话", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你隔空喊话，说服他放下了武器。" },
            { title = "正面迎击", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你正面迎上去，把他逼退到岩壁边。" },
            { title = "背后的地图", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你绕到他背后，先一步按住了他的地图。" },
        },
    },
    [18] = {
        title = "大战之后 · 第十八年",
        prompt = "斥候留下的记号，把你引到了遗迹最深处。",
        mode = "attribute",
        options = {
            { title = "碰对的机关", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "石壁上的机关恰好被你碰对了。" },
            { title = "守灵的低语", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "守灵的低声回应了你的呼唤。" },
            { title = "锁死的门", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你砸开了那道锁死的门。" },
            { title = "另一条暗路", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你顺着记号，找到了另一条暗路。" },
        },
    },
    [19] = {
        title = "大战之后 · 第十九年",
        prompt = "遗迹核心的力量苏醒，你握紧了那把旧武器。",
        mode = "attribute",
        options = {
            { title = "遗迹的选择", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "最后一刻，遗迹站在了你这边。" },
            { title = "意志的和解", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你与遗迹的意志达成了和解。" },
            { title = "挡路的守卫", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你正面击碎了挡路的守卫。" },
            { title = "暗处的一击", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你从暗处给了它最脆弱的一击。" },
        },
    },
    [20] = {
        title = "大战之后 · 第二十年",
        prompt = "你的旧武器在战斗中发出了一阵微光。",
        mode = "upgrade",
    },
    [21] = {
        title = "大战之后 · 第二十一年",
        prompt = "一场山火过后，你走进焦黑的林地。",
        mode = "attribute",
        options = {
            { title = "没烧透的种子", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在灰烬里翻出一把还没烧透的种子。" },
            { title = "幸存的树灵", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "幸存的树灵在你掌心安静下来，替你指了条路。" },
            { title = "冲进火里", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你冲进火里，把最后一窝幼兽抱了出来。" },
            { title = "火线暗道", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你顺着野兽踩出的暗道绕过了火线。" },
        },
    },
    [22] = {
        title = "大战之后 · 第二十二年",
        prompt = "一条河突然干涸，鱼群在泥里翻白。",
        mode = "attribute",
        options = {
            { title = "上游的雨", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "上游的雨恰好落了下来，河水慢慢回来了。" },
            { title = "河灵", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "河灵告诉你水去了哪里。" },
            { title = "徒手掘河", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你徒手挖开堵塞的河道。" },
            { title = "泥里的脚印", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你顺着泥里的脚印找到了下毒的人。" },
        },
    },
    [23] = {
        title = "大战之后 · 第二十三年",
        prompt = "月蚀之夜，林中的影子开始自己走动。",
        mode = "attribute",
        options = {
            { title = "散开的云", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "云恰好在最关键的时候散开。" },
            { title = "影子的条件", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你与影子里的古老意志谈了条件。" },
            { title = "正面击散", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你正面击散了最浓的那团暗影。" },
            { title = "等它破绽", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你假装没看见，等它先露出破绽。" },
        },
    },
    [24] = {
        title = "大战之后 · 第二十四年",
        prompt = "一个旧敌带着伤倒在你门前。",
        mode = "attribute",
        options = {
            { title = "认得的毒", attribute = "luck", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "他身上的毒恰好是你认得的。" },
            { title = "听完故事", attribute = "charm", bonus = 1,
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你听完他的故事，放他走了。" },
            { title = "捆起来", attribute = "bravery", bonus = 1,
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你把他捆起来，交给了该交的人。" },
            { title = "问出秘密", attribute = "cunning", bonus = 1,
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你从他嘴里问出了更大的秘密。" },
        },
    },
    [25] = {
        title = "大战之后 · 第二十五年",
        prompt = "你擦拭武器时，刃口亮起了一层绿色的光。",
        mode = "upgrade",
    },
    [26] = {
        title = "大战之后 · 第二十六年",
        prompt = "你参加了一场没有名字的葬礼。",
        options = {
            { title = "替部族守夜", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你把这场葬礼办得体面，部族开始把难事交给你。" },
            { title = "独自练到天亮", effect = "core", hint = "技能熟练度 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "葬礼之后你练了很久，像是要把什么留住。" },
            { title = "遗物里的信", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在遗物里发现了一封没寄出的信，读完后有什么东西沉了下来。" },
        },
    },
    [27] = {
        title = "大战之后 · 第二十七年",
        prompt = "海边的潮水退去，露出一条不该存在的路。",
        options = {
            { title = "带回潮水的东西", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你带回来的东西让部族过了个安稳的冬天。" },
            { title = "浪声里的练习", effect = "core", hint = "技能熟练度 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在浪声里练到听不见别的，技能更顺了。" },
            { title = "退潮的收获", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你趁退潮把能拿的都拿了。" },
        },
    },
    [28] = {
        title = "大战之后 · 第二十八年",
        prompt = "瘟疫顺着风进了营地。",
        options = {
            { title = "守住营地", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "营地活下来了，所有人看你的眼神都不一样了。" },
            { title = "病床边", effect = "core", hint = "技能熟练度 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在病床边练着技能，直到它能稳住一口气。" },
            { title = "营地的药草", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在瘟疫里翻出了几样有用的东西。" },
        },
    },
    [29] = {
        title = "大战之后 · 第二十九年",
        prompt = "旧遗迹的深处，有什么东西又醒了一次。",
        options = {
            { title = "火塘边的名字", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "部族把你的名字刻在了火塘边。" },
            { title = "旧武器的教诲", effect = "core", hint = "技能熟练度 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你终于明白那件旧武器想教你的东西。" },
            { title = "遗迹的遗物", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你拿走了它最在意的东西。" },
        },
    },
    [30] = {
        title = "大战之后 · 第三十年",
        prompt = "你在旅途中听到了一些不一样的传闻。",
        options = {
            { title = "替部族跑一趟", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你替部族跑了一趟远路，回来时长老拍了拍你的肩。" },
            { title = "闭门修炼", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你把自己关起来练了很久，核心技能更听话了。" },
            { title = "捡来的东西", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在路边捡到一件说不上来的东西，拿着它总觉得有点不一样。" },
            { title = "去看看传闻", effect = "encounter", hint = "随机奇遇",
              icon = "Interface\\Icons\\INV_Misc_QuestionMark",
              text = "你顺着传闻走进了一条没走过的路。" },
        },
    },
    [31] = {
        title = "大战之后 · 第三十一年",
        prompt = "雪线以上，你发现一串不属于野兽的脚印。",
        options = {
            { title = "替部族跑腿", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你替部族跑了一趟雪线，回来时长老对你点了点头。" },
            { title = "雪地修炼", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在雪地里练到很晚，核心技能更顺手了。" },
            { title = "雪里的东西", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在雪里捡到一些有用的小东西。" },
            { title = "跟着脚印", effect = "encounter", hint = "随机奇遇",
              icon = "Interface\\Icons\\INV_Misc_QuestionMark",
              text = "你顺着脚印走进了一片没走过的雪林。" },
        },
    },
    [32] = {
        title = "大战之后 · 第三十二年",
        prompt = "一个村庄在夜里敲响了警钟。",
        options = {
            { title = "守住村子", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你帮村里守了一夜，第二天他们送了你好远。" },
            { title = "借着警钟修炼", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在警钟声里练了一夜，心反而静了下来。" },
            { title = "钟声的来源", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你顺着钟声找到了些有意思的线索。" },
        },
    },
    [33] = {
        title = "大战之后 · 第三十三年",
        prompt = "你在一场交易里听到有人在打听你的名字。",
        options = {
            { title = "替部族出面", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你替部族把这件事压了下去，长老欠了你一个人情。" },
            { title = "闭门不出", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你关起门来练了很久，把外面的风声都关在了门外。" },
            { title = "交易里的东西", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在交易里摸到了一件说不清用处的东西。" },
            { title = "去看看是谁", effect = "encounter", hint = "随机奇遇",
              icon = "Interface\\Icons\\INV_Misc_QuestionMark",
              text = "你顺着话头找了过去。" },
        },
    },
    [34] = {
        title = "大战之后 · 第三十四年",
        prompt = "雨季提前来了，山道开始塌方。",
        options = {
            { title = "疏通山道", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你带着人把山道疏通了，过路的商队记住了你。" },
            { title = "雨声里修炼", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在雨声里练到天亮，技能好像也跟着顺了。" },
            { title = "塌方里的东西", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在塌方里翻出了一些还能用的东西。" },
        },
    },
    [35] = {
        title = "大战之后 · 第三十五年",
        prompt = "武器的绿光慢慢沉了下去，变成一层更深的蓝。",
        mode = "upgrade",
    },
    [36] = {
        title = "大战之后 · 第三十六年",
        prompt = "你在一处废弃的哨站里过夜。",
        options = {
            { title = "替部族守哨", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你把哨站重新点上了火，过路的部族成员记住了这盏灯。" },
            { title = "哨站里修炼", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在空哨站里练到后半夜，回声听起来像有人陪着。" },
            { title = "哨站的旧物", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在哨站的角落里翻出了一些旧东西。" },
            { title = "外面有动静", effect = "crisis", hint = "随机危机",
              icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
              text = "你听见哨站外面有什么东西在走动。" },
        },
    },
    [37] = {
        title = "大战之后 · 第三十七年",
        prompt = "有人在半夜敲响你的门。",
        options = {
            { title = "替部族接待", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你替部族接待了这位不速之客，事情办得很体面。" },
            { title = "关上门修炼", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你没有开门，在屋里练到了天亮。" },
            { title = "门外的包裹", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "门外留下了一个包裹，里面的东西说不上好坏。" },
            { title = "开门看看", effect = "encounter", hint = "随机奇遇",
              icon = "Interface\\Icons\\INV_Misc_QuestionMark",
              text = "你把门打开了。" },
        },
    },
    [38] = {
        title = "大战之后 · 第三十八年",
        prompt = "你走进了一片连鸟都不叫的林子。",
        options = {
            { title = "替部族探路", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你把这片林子的情况带回了部族，没人再走错路。" },
            { title = "林子里修炼", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在死寂的林子里练了很久，技能反而更清楚了。" },
            { title = "林中的遗物", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在林子里捡到了一些奇怪的东西。" },
            { title = "林子深处", effect = "crisis", hint = "随机危机",
              icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
              text = "越往里走，越像有什么在等着你。" },
        },
    },
    [39] = {
        title = "大战之后 · 第三十九年",
        prompt = "你回到了第一次出发的地方。",
        options = {
            { title = "替部族立碑", effect = "rep", hint = "流派声望 +5%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你在出发的地方立了一块碑，部族把你的名字刻在了上面。" },
            { title = "原地修炼", effect = "core", hint = "核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Book_09",
              text = "你在原地练到日落，像是把这三十年重新走了一遍。" },
            { title = "旧地方的东西", effect = "attr", hint = "随机属性 +2",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你在旧地方找回了一些早就忘了的东西。" },
            { title = "再走一次", effect = "encounter", hint = "随机奇遇",
              icon = "Interface\\Icons\\INV_Misc_QuestionMark",
              text = "你沿着当年那条路又走了一次。" },
        },
    },
    [40] = {
        title = "大战之后 · 第四十年",
        prompt = "第四十年，你在一个没有任务的清晨醒来，第一次认真回想自己走过的路。",
        options = {
            { title = "人比路重要", attribute = "charm", bonus = 2,
              effect = "rep10", hint = "魅力 +2 / 流派声望 +10%",
              icon = "Interface\\Icons\\INV_Misc_Note_01",
              text = "你想起那些在路上遇见又走散的人。路还会继续，但你已经学会先停下来看看身边的人。" },
            { title = "路还长", attribute = "bravery", bonus = 2,
              effect = "core10", hint = "勇猛 +2 / 核心修炼 +10%",
              icon = "Interface\\Icons\\INV_Sword_04",
              text = "你没有停在原地。每一次挥动武器，都像是替过去的自己再往前迈一步。" },
            { title = "命里有时", attribute = "luck", bonus = 2,
              effect = "core", hint = "幸运 +2 / 核心修炼 +5%",
              icon = "Interface\\Icons\\INV_Misc_Dice_02",
              text = "你终于承认，有些事不是靠努力就能改变的。该来的会来，该走的留不住。" },
            { title = "人总得留一手", attribute = "cunning", bonus = 2,
              effect = "rep15", hint = "狡诈 +2 / 流派声望 +15%",
              icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
              text = "你不再把所有的底牌都摊在桌上。不是变坏了，只是终于懂得给自己留一条退路。" },
        },
    },
    [41] = {
        title = "大战之后 · 第四十一年",
        prompt = "你回到部族，发现火塘边多了一些新面孔。",
        mode = "high",
    },
    [42] = {
        title = "大战之后 · 第四十二年",
        prompt = "边境传来警讯，路上到处是烧过的痕迹。",
        mode = "high",
    },
    [43] = {
        title = "大战之后 · 第四十三年",
        prompt = "一个陌生人带来口信，说有人在等你。",
        mode = "high",
    },
    [44] = {
        title = "大战之后 · 第四十四年",
        prompt = "夜里营地被围，火把从四面亮起。",
        mode = "high",
    },
    [45] = {
        title = "大战之后 · 第四十五年",
        prompt = "你站在四十多年前出发的地方，脚下已经不是当年的路。",
        mode = "high",
    },
}

-- ==========================================
-- 1.5 职业配置：命运系统按“当前职业”取数据
-- ==========================================
-- 小白版说明：
--   以前这里只有德鲁伊一份数据，函数里到处直接写 LEVEL_DATA / WEAPONS。
--   现在把每个职业的数据打包成一份“配置”，用 UnitClass 的返回值来取。
--   以后加牧师、战士……只要在 CLASS_CONFIGS 里再补一份配置即可，
--   下面那些流程函数都不用再改。
--
--   group    = 1 级“出身”分组。德鲁伊一个流派一组；
--              圣骑士把白银之手拆成“人类组 / 矮人组”，所以 group 和 faction 分开。
--   faction  = 5 级真正选择的流派，和 Data.lua 里的 factions[].id 对应。
--   order    = 2 / 5 级弹窗里流派卡的固定排列顺序；
--              必须按「联盟 → 部落 → 中立」排列，并与 Data.lua 的 factions 顺序一致。
local CLASS_CONFIGS = {}

CLASS_CONFIGS.DRUID = {
    order = { "Cenarius", "Runetotem", "Loa", "Nightclaw" },
    factionNames = FACTION_NAMES,
    groupNames = FACTION_NAMES,

    -- 种族 → 出身组。match 里的词会同时和本地化种族名、raceFile 做包含匹配，
    -- 这样自定义种族（比如天裔）认不准时也能兜住。
    raceGroups = {
        { match = { "nightelf", "night elf", "暗夜精灵" }, group = "Cenarius",   faction = "Cenarius" },
        { match = { "tauren", "牛头人" },                  group = "Runetotem",  faction = "Runetotem" },
        { match = { "troll", "巨魔" },                     group = "Loa",        faction = "Loa" },
        { match = { "tianyi", "天裔", "skyborn" },         group = "Nightclaw",  faction = "Nightclaw" },
    },
    fallbackAlliance = "Cenarius",
    fallbackHorde = "Runetotem",

    weapons = WEAPONS,
    weaponIcons = WEAPON_ICONS,
    upgradeDescs = WEAPON_UPGRADE_DESCS,
    legendDescs = WEAPON_LEGEND_DESCS,
    legendQuotes = WEAPON_LEGEND_QUOTES,
    weaponStories = WEAPON_STORIES,
    coreStory = CORE_STORY,
    levels = LEVEL_DATA,

    -- 调试面板的“预览流派”按钮：group 给 1 级用，faction 给 2 / 5 级用。
    debugFactions = {
        { label = "塞纳里奥", group = "Cenarius",  faction = "Cenarius" },
        { label = "符文图腾", group = "Runetotem", faction = "Runetotem" },
        { label = "洛阿",     group = "Loa",       faction = "Loa" },
        { label = "夜爪",     group = "Nightclaw", faction = "Nightclaw" },
    },
}

-- 取当前角色的职业配置；未实装命运系统的职业返回 nil，所有入口会安静跳过。
local function GetClassConfig()
    local _, classFile = UnitClass("player")
    return classFile and CLASS_CONFIGS[classFile]
end

-- ==========================================
-- 1.6 圣骑士：白银之手 / 烈日行者 / 灰烬誓约 / 独行誓者
-- ==========================================
-- 武器类型在同一职业内不重复：
--   白银之手 → 单手锤，烈日行者 → 长柄武器，
--   灰烬誓约 → 双手剑，独行誓者 → 双手锤。
-- 注意：圣骑士的武器名、图标、升级描述都直接内联在下面的
-- CLASS_CONFIGS.PALADIN 里，不再单独占顶层 local 名额。
-- Lua 5.1 一个文件顶层最多 200 个 local，职业一多就会顶到上限。

-- 复用德鲁伊 8~45 级的通用旅程时，复制一份并把“部族”换成更中性的“同伴”。
-- 这样人类/矮人/亡灵等职业读起来不别扭，同时不修改德鲁伊原来的数据。
-- 这个函数放在顶层，圣骑士、牧师以及以后的职业都能共用。
local function CloneCommonLevel(value)
    if type(value) == "string" then
        return (value:gsub("部族", "同伴"))
    elseif type(value) == "table" then
        local copy = {}
        for k, v in pairs(value) do copy[k] = CloneCommonLevel(v) end
        return copy
    end
    return value
end

local PALADIN_LEVELS = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            -- 人类：白银之手的创立者，强调骑士精神与圣契美德
            SilverHand_Human = {
                {
                    title = "洛丹伦的侍从",
                    icon = "Interface\\Icons\\INV_Hammer_01",
                    text = "你在洛丹伦的圣光教堂长大，替骑士们擦过铠甲、喂过战马，也在晨祷时听过乌瑟尔的旧事。",
                },
                {
                    title = "提尔之手的守军",
                    icon = "Interface\\Icons\\Ability_Warrior_ShieldWall",
                    text = "你在提尔之手服役过。你见过白银之手最体面的年代，也见过它一夜之间分崩离析。",
                },
                {
                    title = "战争中的遗孤",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "兽人的战火带走了你的家人，一位老圣骑士把你从废墟里抱出来。你的誓言，从那天起就埋下了。",
                },
            },
            -- 矮人：后期加入的学徒，把圣光信仰和锻造、重锤武艺结合
            SilverHand_Dwarf = {
                {
                    title = "铁炉堡的铸锤匠",
                    icon = "Interface\\Icons\\INV_Hammer_04",
                    text = "你在铁炉堡的熔炉边长大，替圣骑士打了一辈子战锤。终于有一天，你决定自己也抡起一把。",
                },
                {
                    title = "泰坦遗迹的学徒",
                    icon = "Interface\\Icons\\INV_Misc_Gem_Stone_01",
                    text = "你跟着勘探队进过泰坦遗迹，在冰冷的石壁上见过与圣光相似的符文。",
                },
                {
                    title = "丹莫罗的巡逻兵",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你是丹莫罗山道的巡逻兵，用一把重锤守住过被雪崩封死的隘口。",
                },
            },
            -- 亡灵：死亡没有解除誓言
            UndeadPaladin = {
                {
                    title = "洛丹伦的旧骑士",
                    icon = "Interface\\Icons\\Spell_Shadow_DeathCoil",
                    text = "你曾是白银之手的骑士。在斯坦索姆之后，你以另一种样子醒来，却仍记得自己发过的誓。",
                },
                {
                    title = "守墓人",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你死在瘟疫里，醒来时手里还攥着给战友立碑的锤子。",
                },
                {
                    title = "不肯熄灭的人",
                    icon = "Interface\\Icons\\Spell_Shadow_Shadowform",
                    text = "黑暗游侠把你从战场上拖回来，想看看你什么时候熄灭。你偏偏没有。",
                },
            },
            -- 独行誓者：没有种族概念，属于自认“不属于任何地方”的人
            LoneOath = {
                {
                    title = "没有来处的人",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你不记得自己属于哪个种族，也说不上来家乡在哪儿。你在路上长大，谁给你一口热汤，你就替谁挡一次刀。",
                },
                {
                    title = "被通缉的异端",
                    icon = "Interface\\Icons\\Spell_Holy_SealOfSalvation",
                    text = "教会在通缉你，罪名是「不服从」。你只是不愿向一面没见过的旗帜下跪。",
                },
                {
                    title = "拾到誓言的人",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你在战场上捡到一枚断掉的圣契徽章，把它擦干净别在胸口。没有人给你授勋——这个誓，是你自己发的。",
                },
            },
        },
    },

    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            SilverHand = {
                title = "圣光初照的故土",
                icon = "Interface\\Icons\\INV_Hammer_01",
                textHome = "你生来便在圣光的钟声里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但机缘巧合下你被一名白银之手骑士收养，他的视线恰好落在了你身上。",
            },
            Sunwalker = {
                title = "烈日下的金黄沙丘",
                icon = "Interface\\Icons\\Spell_Holy_HolyBolt",
                textHome = "你生来便追逐着草原的晨曦，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但机缘巧合下你随商队走进了莫高雷，太阳神安舍的视线恰好落在了你身上。",
            },
            UndeadPaladin = {
                title = "灰烬墓园的收留",
                icon = "Interface\\Icons\\Spell_Shadow_DeathCoil",
                textHome = "你生来便背负着未散的誓言，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但死亡没能带走你全部的东西，灰烬里那点光恰好落在了你身上。",
            },
            LoneOath = {
                title = "孤灯照亮的荒原",
                icon = "Interface\\Icons\\Spell_Holy_SealOfSalvation",
                textHome = "你生来便不属于任何旗帜，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但你从不觉得自己属于哪里，孤灯恰好照在了你身上。",
            },
        },
    },

    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            SilverHand = {
                title = "白银之手",
                icon = "Interface\\Icons\\INV_Hammer_01",
                text = "你在圣光教堂前跪下，白银之手的誓言重新系在你肩上。",
                alienText = "教堂的门在你面前关上了，他们闻得出你身上不属于这里的气味。",
            },
            Sunwalker = {
                title = "烈日行者",
                icon = "Interface\\Icons\\Spell_Holy_HolyBolt",
                text = "你走上晨光里的高地，太阳神安舍认可了你。",
                alienText = "烈日刺得你睁不开眼，草原对你保持着沉默。",
            },
            UndeadPaladin = {
                title = "灰烬誓约",
                icon = "Interface\\Icons\\Spell_Shadow_DeathCoil",
                text = "你把最后一点体温压进誓言里，灰烬誓约接纳了你。",
                alienText = "灰烬在你掌心冷了下去。",
            },
            LoneOath = {
                title = "独行誓者",
                icon = "Interface\\Icons\\Spell_Holy_SealOfSalvation",
                text = "你没有向任何旗帜下跪，只是把誓言刻在了自己身上。",
                alienText = "孤灯摇曳了一下，像在犹豫要不要认你。",
            },
        },
    },
}

-- 8~45 级复用德鲁伊的通用旅程（中间等级复用通用故事）。
-- 10 / 15 / 20 / 25 / 35 是模式驱动的自动节点，文本在通用逻辑里。
for lv = 3, 45 do
    if lv ~= 5 and LEVEL_DATA[lv] then
        PALADIN_LEVELS[lv] = CloneCommonLevel(LEVEL_DATA[lv])
    end
end

CLASS_CONFIGS.PALADIN = {
    order = { "SilverHand", "Sunwalker", "UndeadPaladin", "LoneOath" },

    factionNames = {
        SilverHand = "白银之手",
        Sunwalker = "烈日行者",
        UndeadPaladin = "灰烬誓约",
        LoneOath = "独行誓者",
    },
    -- 1 级出身组名：人类和矮人都属于白银之手，但历史上是两拨人，
    -- 所以两组各有自己的显示名。
    groupNames = {
        SilverHand_Human = "白银之手·人类",
        SilverHand_Dwarf = "白银之手·矮人",
        UndeadPaladin = "灰烬誓约",
        LoneOath = "独行誓者",
    },

    -- 种族 → 出身组。亡灵在客户端的 raceFile 是 Scourge，
    -- 本地化名可能是“亡灵”或“被遗忘者”，所以都列进 match。
    raceGroups = {
        { match = { "human", "人类" }, group = "SilverHand_Human", faction = "SilverHand" },
        { match = { "dwarf", "矮人" }, group = "SilverHand_Dwarf", faction = "SilverHand" },
        { match = { "scourge", "undead", "亡灵", "被遗忘者" }, group = "UndeadPaladin", faction = "UndeadPaladin" },
    },
    -- 其他种族（包括自定义种族）玩圣骑士时统一落到独行誓者：
    -- 那一组出身就是“不记得自己属于哪个种族”的人。
    fallbackAlliance = "LoneOath",
    fallbackHorde = "LoneOath",

    -- 武器类型在同一职业内不重复：
    --   白银之手 → 单手锤，烈日行者 → 长柄武器，
    --   灰烬誓约 → 双手剑，独行誓者 → 双手锤。
    weapons = {
        SilverHand = { name = "黎明誓锤", type = "单手锤",
                       desc = "锤头刻着一圈褪色的圣契铭文，握柄被无数只手磨得发亮。" },
        Sunwalker = { name = "正午之矛", type = "长柄武器",
                      desc = "矛杆是草原上最直的硬木，矛尖在正午的日光下白得刺眼。" },
        UndeadPaladin = { name = "余烬之誓", type = "双手剑",
                          desc = "剑身有一道烧不化的裂痕，像一截还没冷透的灰。" },
        LoneOath = { name = "孤灯", type = "双手锤",
                     desc = "锤柄上绑着一盏小小的旧灯，灯芯早就不亮了，也没人舍得换。" },
    },
    weaponIcons = {
        SilverHand = "Interface\\Icons\\INV_Hammer_04",
        Sunwalker = "Interface\\Icons\\INV_Spear_05",
        UndeadPaladin = "Interface\\Icons\\INV_Sword_04",
        LoneOath = "Interface\\Icons\\INV_Hammer_02",
    },
    -- 25 级绿字后替换的武器描述
    upgradeDescs = {
        SilverHand = "黎明誓锤上的铭文渗出一层绿光，像清晨第一缕照进教堂的光。",
        Sunwalker = "正午之矛的矛尖亮起绿光，像草原尽头升起的一小片晨色。",
        UndeadPaladin = "余烬之誓的裂痕里透出绿光，那截灰好像又烫了一点。",
        LoneOath = "孤灯那盏旧灯忽然亮起一点绿光，灯芯明明早就断了。",
    },
    -- 35 级蓝色品质：武器描述换成更沉重的写法
    legendDescs = {
        SilverHand = "黎明誓锤的绿光沉成深蓝，铭文像被重新刻了一遍。你握住它时，能听见很远的地方有人在晨祷。",
        Sunwalker = "正午之矛的绿光沉成深蓝，矛尖映出的不再是太阳，而是一片安静的夜空。",
        UndeadPaladin = "余烬之誓的裂痕彻底裂开，蓝光从灰里透出来，像有人替你把最后一口冷气续上了。",
        LoneOath = "孤灯的蓝光很轻，照不亮路，只照得清你自己的手。",
    },
    -- 35 级蓝色品质：署名换成各流派代表人物的台词
    legendQuotes = {
        SilverHand = { text = "圣光从不要求你完美，只要求你站起来。", author = "乌瑟尔·光明使者" },
        Sunwalker = { text = "太阳落下去，是为了让守夜的人看清星星。", author = "烈日行者长老" },
        UndeadPaladin = { text = "身体会冷，誓言不会。", author = "灰烬誓约的守誓者" },
        LoneOath = { text = "你不必向谁证明什么，只要别背弃自己发过的誓。", author = "孤灯下的守夜人" },
    },
    -- 第十年的故事模板：第一年选的过去会接进来，最后收在“就到此为止”。
    weaponStories = {
        SilverHand = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧战锤。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Sunwalker = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧长矛。它不锋利，也不漂亮，只是用得顺手。你随手在杆上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        UndeadPaladin = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧巨剑。它不锋利，也不漂亮，只是用得顺手。你随手在剑脊上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        LoneOath = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧重锤。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    },
    coreStory = CORE_STORY,
    levels = PALADIN_LEVELS,
    -- 35 级蓝品质的升级故事：圣骑士版，避免出现树根、鼓声这类德鲁伊意象
    legendStory = "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：钟声、跪下的膝盖、还有一句没能说完的誓言。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。",

    -- 烈日行者暂时没有牛头人可选，所以没有 1 级出身组；
    -- 但 2 / 5 级仍然允许任何人选它（会被标成异类），调试面板保留这一项。
    debugFactions = {
        { label = "人类",     group = "SilverHand_Human", faction = "SilverHand" },
        { label = "矮人",     group = "SilverHand_Dwarf", faction = "SilverHand" },
        { label = "亡灵",     group = "UndeadPaladin",    faction = "UndeadPaladin" },
        { label = "烈日行者", group = nil,                 faction = "Sunwalker" },
        { label = "独行誓者", group = "LoneOath",         faction = "LoneOath" },
    },
}

-- ==========================================
-- 1.7 牧师：圣光牧师 / 月之女祭司 / 遗忘之影 / 巫毒祭司 / 虚空隐修会
-- ==========================================
-- 1 级出身按种族拆成六组：人类 / 矮人 / 侏儒 / 暗夜精灵 / 亡灵 / 巨魔。
-- 人类、矮人、侏儒都属于圣光教会，但传统不同，所以各写一组。
-- 虚空隐修会是中立流派，1 级不出身，5 级可选。
local PRIEST_LEVELS = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            -- 人类：圣光教会的正统传承
            HolyChurch_Human = {
                {
                    title = "洛丹伦的初信徒",
                    icon = "Interface\\Icons\\Spell_Holy_HolyBolt",
                    text = "你在洛丹伦的教堂里长大，第一次听见钟声就学会了跪下。",
                },
                {
                    title = "暴风城的抄经人",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你替教会抄了半辈子祷词，字写得比刀口还整齐。",
                },
                {
                    title = "战地看护",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你在兽人战争的伤兵营里学会了止血与祈祷，也学会了什么时候闭嘴。",
                },
            },
            -- 矮人：圣光信仰与铁炉堡的锻造、山道生活结合
            HolyChurch_Dwarf = {
                {
                    title = "铁炉堡的晨祷者",
                    icon = "Interface\\Icons\\INV_Hammer_04",
                    text = "你在铁炉堡的圣光教堂长大，熔炉的热气里混着祷词。",
                },
                {
                    title = "山道随军牧师",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你跟着矮人部队走过雪线，替伤员包扎，也替死者念词。",
                },
                {
                    title = "圣徽匠",
                    icon = "Interface\\Icons\\INV_Hammer_01",
                    text = "你不只会祈祷，还会修圣徽与护甲，教会离不开你的手。",
                },
            },
            -- 侏儒：流亡与辐射之后的信仰
            HolyChurch_Gnome = {
                {
                    title = "诺莫瑞根的幸存者",
                    icon = "Interface\\Icons\\INV_Misc_Gem_Stone_01",
                    text = "辐射与流亡没有熄灭你的信仰，反而让你更想弄明白圣光到底是什么。",
                },
                {
                    title = "教会的抄写员",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你替教会整理典籍，用小字在页边写下自己的疑问。",
                },
                {
                    title = "旅行医者",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你带着药箱走遍联盟的营地，祈祷和绷带一起用。",
                },
            },
            -- 暗夜精灵：艾露恩的月之女祭司
            MoonPriestess = {
                {
                    title = "月神殿的见习者",
                    icon = "Interface\\Icons\\INV_Misc_Gem_Stone_01",
                    text = "你在泰达希尔的月神殿长大，祷词里全是月光。",
                },
                {
                    title = "哨兵的随行祭司",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你跟随哨兵巡逻灰谷，替受伤的战士止血，也替倒下的同伴合眼。",
                },
                {
                    title = "艾露恩的梦者",
                    icon = "Interface\\Icons\\Spell_Nature_StarFall",
                    text = "你常做同一个梦，梦里月亮在森林上方停留了很久，像是在等你。",
                },
            },
            -- 亡灵：被遗忘者的暗影信仰
            ShadowPriest = {
                {
                    title = "被遗忘者的听者",
                    icon = "Interface\\Icons\\Spell_Shadow_Shadowform",
                    text = "你死后听见了很多声音，最后决定把其中一个留下。",
                },
                {
                    title = "瘟疫中的诵经人",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你在瘟疫里替死者念完了最后一段祷词，然后自己也死了。",
                },
                {
                    title = "暗影中的抄写者",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你把那些低语抄在发黄的纸上，越抄越像自己说的话。",
                },
            },
            -- 巨魔：洛阿与鼓声
            VoodooPriest = {
                {
                    title = "暗矛的鼓手",
                    icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                    text = "你从小在鼓声里长大，知道哪个节奏能让洛阿回头。",
                },
                {
                    title = "巫毒学徒",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你跟着巫医学徒，第一次看见神灵的影子落在自己的手上。",
                },
                {
                    title = "流亡的祭司",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你的部族没了，洛阿却没有离开你。",
                },
            },
        },
    },

    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            HolyChurch = {
                title = "圣光教堂的钟声",
                icon = "Interface\\Icons\\Spell_Holy_HolyBolt",
                textHome = "你生来便在圣光的钟声里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但机缘巧合下你被教会收养，晨祷的钟声恰好为你响起。",
            },
            MoonPriestess = {
                title = "月光圣殿的静谧",
                icon = "Interface\\Icons\\Spell_Nature_StarFall",
                textHome = "你生来便沐浴在月光里，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一场迁徙把你带到了泰达希尔，艾露恩的月光恰好落在了你身上。",
            },
            ShadowPriest = {
                title = "暗影低语的栖身",
                icon = "Interface\\Icons\\Spell_Shadow_Shadowform",
                textHome = "你生来便听得见暗影里的低语，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但死亡没有带走你全部的听觉，暗影里的低语恰好叫了你的名字。",
            },
            VoodooPriest = {
                title = "巫毒鼓声的召唤",
                icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                textHome = "你生来便听着洛阿的鼓声长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一场风暴把你带到了回音群岛，洛阿的鼓声恰好为你响了一次。",
            },
            VoidMonastery = {
                title = "虚空静修堂的灯",
                icon = "Interface\\Icons\\INV_Misc_Orb_03",
                textHome = "你生来便相信光与影本是一体，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一次偶然的辩经让你走进了隐修会，那盏不灭的灯恰好为你留着。",
            },
        },
    },

    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            HolyChurch = {
                title = "圣光牧师",
                icon = "Interface\\Icons\\Spell_Holy_HolyBolt",
                text = "你在祭坛前跪下，圣光教会的祷词从你口中自然地流出来。",
                alienText = "钟声在你耳边停了一拍，像是没有认出你。",
            },
            MoonPriestess = {
                title = "月之女祭司",
                icon = "Interface\\Icons\\Spell_Nature_StarFall",
                text = "你在月光下完成了仪式，艾露恩的银色视线落在你肩上。",
                alienText = "月光从你身上滑开了。",
            },
            ShadowPriest = {
                title = "遗忘之影",
                icon = "Interface\\Icons\\Spell_Shadow_Shadowform",
                text = "你把名字交给了暗影，低语们终于安静下来。",
                alienText = "暗影对你保持着礼貌的沉默。",
            },
            VoodooPriest = {
                title = "巫毒祭司",
                icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                text = "你在鼓声里与洛阿签下名字，它们笑了。",
                alienText = "鼓声乱了半拍，洛阿没有回应。",
            },
            VoidMonastery = {
                title = "虚空隐修会",
                icon = "Interface\\Icons\\INV_Misc_Orb_03",
                text = "你在光与影的交界处坐下，两边的低语同时安静了。",
                alienText = "交界处的光暗都绕开了你。",
            },
        },
    },
}

-- 8~45 级复用德鲁伊的通用旅程
for lv = 3, 45 do
    if lv ~= 5 and LEVEL_DATA[lv] then
        PRIEST_LEVELS[lv] = CloneCommonLevel(LEVEL_DATA[lv])
    end
end

CLASS_CONFIGS.PRIEST = {
    order = { "HolyChurch", "MoonPriestess", "ShadowPriest", "VoodooPriest", "VoidMonastery" },

    factionNames = {
        HolyChurch = "圣光牧师",
        MoonPriestess = "月之女祭司",
        ShadowPriest = "遗忘之影",
        VoodooPriest = "巫毒祭司",
        VoidMonastery = "虚空隐修会",
    },
    -- 1 级出身组名：圣光教会三个种族各一组
    groupNames = {
        HolyChurch_Human = "圣光牧师·人类",
        HolyChurch_Dwarf = "圣光牧师·矮人",
        HolyChurch_Gnome = "圣光牧师·侏儒",
        MoonPriestess = "月之女祭司",
        ShadowPriest = "遗忘之影",
        VoodooPriest = "巫毒祭司",
    },

    -- 种族 → 出身组。侏儒的 raceFile 是 Gnome。
    raceGroups = {
        { match = { "human", "人类" }, group = "HolyChurch_Human", faction = "HolyChurch" },
        { match = { "dwarf", "矮人" }, group = "HolyChurch_Dwarf", faction = "HolyChurch" },
        { match = { "gnome", "侏儒" }, group = "HolyChurch_Gnome", faction = "HolyChurch" },
        { match = { "nightelf", "night elf", "暗夜精灵" }, group = "MoonPriestess", faction = "MoonPriestess" },
        { match = { "scourge", "undead", "亡灵", "被遗忘者" }, group = "ShadowPriest", faction = "ShadowPriest" },
        { match = { "troll", "巨魔" }, group = "VoodooPriest", faction = "VoodooPriest" },
    },
    -- 天裔没有牧师；这里只是代码兜底，按阵营给一个合理的组
    fallbackAlliance = "HolyChurch_Human",
    fallbackHorde = "ShadowPriest",

    -- 武器类型在同一职业内不重复：
    --   圣光牧师 → 单手锤，月之女祭司 → 法杖，
    --   遗忘之影 → 魔杖，巫毒祭司 → 副手。
    weapons = {
        HolyChurch = { name = "晨祷", type = "单手锤",
                       desc = "锤身很短，敲钟和敲人都够用。" },
        MoonPriestess = { name = "月痕", type = "法杖",
                          desc = "杖头嵌着一块被月光磨圆的石头，摸上去总是凉的。" },
        ShadowPriest = { name = "低语", type = "魔杖",
                         desc = "杖尖缠着一段发暗的布，凑近耳边能听见很轻的声音。" },
        VoodooPriest = { name = "洛阿骨匣", type = "副手",
                         desc = "一只用兽骨和藤条编成的小匣，摇起来有细碎的响声。" },
        VoidMonastery = { name = "共生经文", type = "法书",
                          desc = "书页一面写圣光祷词，一面写暗影低语；翻到中间时，两边的墨迹会连成一句。" },
    },
    weaponIcons = {
        HolyChurch = "Interface\\Icons\\INV_Hammer_04",
        MoonPriestess = "Interface\\Icons\\INV_Staff_13",
        ShadowPriest = "Interface\\Icons\\INV_Wand_01",
        VoodooPriest = "Interface\\Icons\\INV_Misc_Orb_01",
        VoidMonastery = "Interface\\Icons\\INV_Misc_Book_07",
    },
    -- 25 级绿字后替换的武器描述
    upgradeDescs = {
        HolyChurch = "晨祷的锤柄上渗出一层绿光，像有人替你把祷词念了一遍。",
        MoonPriestess = "月痕的杖头亮起绿光，那块石头像是醒了一下。",
        ShadowPriest = "低语的杖尖浮起一缕绿光，布条里的声音清楚了一点。",
        VoodooPriest = "洛阿骨匣的缝隙里透出绿光，匣子自己响了一声。",
        VoidMonastery = "共生经文的书页亮起绿光，光与影两面的墨迹同时浮了起来。",
    },
    -- 35 级蓝色品质：武器描述换成更沉重的写法
    legendDescs = {
        HolyChurch = "晨祷的绿光沉成深蓝，锤身上的祷词像被重新刻了一遍。你握住它时，能听见很远的地方有人在低声祈祷。",
        MoonPriestess = "月痕的绿光沉成深蓝，杖头的石头不再发凉，而是像一小片夜空。",
        ShadowPriest = "低语的绿光沉成深蓝，布条安静下来。你第一次觉得那些低语是在等你回答。",
        VoodooPriest = "洛阿骨匣的绿光沉成深蓝，匣子里的响声停了。洛阿这次没有笑。",
        VoidMonastery = "共生经文的绿光沉成深蓝，两面的字迹在中间合拢。你合上书时，听见两种祈祷同时停下。",
    },
    -- 35 级蓝色品质：署名换成各流派代表人物的台词
    legendQuotes = {
        HolyChurch = { text = "祈祷不能替你走路，但它能让你走得久一点。", author = "阿隆索斯·法奥" },
        MoonPriestess = { text = "月亮不催促潮水，它只是每晚都来。", author = "泰兰德·语风" },
        ShadowPriest = { text = "在暗影里，你终于能听清自己。", author = "遗忘之影的影祭司" },
        VoodooPriest = { text = "洛阿在听，但你要先开口。", author = "沃金" },
        VoidMonastery = { text = "光与影不是敌人，是彼此的影子。", author = "虚空隐修会的第一位修士" },
    },
    -- 第十年的故事模板
    weaponStories = {
        HolyChurch = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧短锤。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        MoonPriestess = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧法杖。它不锋利，也不漂亮，只是用得顺手。你随手在杆上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        ShadowPriest = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧魔杖。它不锋利，也不漂亮，只是用得顺手。你随手在杖上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        VoodooPriest = "你从第一年那段「%s」的过去一路走来，身边一直带着这只旧骨匣。它不锋利，也不漂亮，只是用得顺手。你随手在匣盖上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        VoidMonastery = "你从第一年那段「%s」的过去一路走来，身边一直带着这本旧经文。它不锋利，也不漂亮，只是翻得顺手。你在扉页上写下「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    },
    coreStory = CORE_STORY,
    levels = PRIEST_LEVELS,
    -- 35 级蓝品质的升级故事：牧师版
    legendStory = "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：钟声、低头的背影、还有一句没能说出口的祷词。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。",

    debugFactions = {
        { label = "人类",       group = "HolyChurch_Human", faction = "HolyChurch" },
        { label = "矮人",       group = "HolyChurch_Dwarf", faction = "HolyChurch" },
        { label = "侏儒",       group = "HolyChurch_Gnome", faction = "HolyChurch" },
        { label = "月之女祭司", group = "MoonPriestess",    faction = "MoonPriestess" },
        { label = "遗忘之影",   group = "ShadowPriest",     faction = "ShadowPriest" },
        { label = "巫毒祭司",   group = "VoodooPriest",     faction = "VoodooPriest" },
        { label = "虚空隐修会", group = nil,                faction = "VoidMonastery" },
    },
}

-- ==========================================
-- 1.8 术士：暗影密谋者 / 邪能技师 / 契约术士 / 死灵法师 / 暗影议会 / 魅魔常客 / 军团信徒
-- ==========================================
-- 术士有 7 个流派。1 级只做四个有明确种族归属的出身组：
--   人类 → 暗影密谋者，侏儒 → 邪能技师，兽人/巨魔 → 暗影议会，亡灵 → 死灵法师。
-- 契约术士、魅魔常客、军团信徒是中立的“路上遇到”的流派，1 级没有出身组，5 级可选。
local WARLOCK_LEVELS = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            -- 人类：暗影密谋者（联盟）
            ShadowCabalist = {
                {
                    title = "街头的小骗子",
                    icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
                    text = "你从小在暴风城的巷子里混，第一次用一张假契约骗到一顿饭，也第一次听见恶魔在背后笑。",
                },
                {
                    title = "教会的叛逆抄写员",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你替教会抄了多年祷词，却在页边记满了那些不许问的问题。",
                },
                {
                    title = "地下酒馆的掮客",
                    icon = "Interface\\Icons\\INV_Misc_Note_01",
                    text = "你在酒馆后门替人牵线，知道谁的秘密值多少钱，也知道什么时候该闭嘴。",
                },
            },
            -- 侏儒：邪能技师（联盟）
            FelTechnician = {
                {
                    title = "侏儒实验室的助手",
                    icon = "Interface\\Icons\\INV_Misc_Gem_Stone_01",
                    text = "你在诺莫瑞根的实验室里打下手，亲眼见过一次失败的召唤把整间屋子烧成蓝色。",
                },
                {
                    title = "废料场的发明家",
                    icon = "Interface\\Icons\\INV_Misc_Wrench_01",
                    text = "你从废料堆里拼出过一台会自己念咒的机器，它只爆炸过七次。",
                },
                {
                    title = "走投无路的学者",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你读过太多禁书，知道得太多，最后只能自己走进那个圈子。",
                },
            },
            -- 兽人 / 巨魔：暗影议会
            ShadowCouncil = {
                {
                    title = "术士学徒",
                    icon = "Interface\\Icons\\Spell_Shadow_DemonicTactics",
                    text = "你在暗影议会的阴影里长大，替长老们提着装灵魂的灯。",
                },
                {
                    title = "喝下邪能的战士",
                    icon = "Interface\\Icons\\Spell_Fire_FireBolt02",
                    text = "你喝过一口邪能，活了下来，从此看什么都像在看一堆可以烧掉的东西。",
                },
                {
                    title = "巨魔的巫毒学徒",
                    icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                    text = "你原本跟着巫医学毒，后来发现恶魔的契约比洛阿直接得多。",
                },
            },
            -- 亡灵：死灵法师
            Necromancer = {
                {
                    title = "瘟疫中的抄尸人",
                    icon = "Interface\\Icons\\Spell_Shadow_RaiseDead",
                    text = "你替天灾收拾过尸体，后来自己成了其中一具，又爬了起来。",
                },
                {
                    title = "被遗忘者的骨匠",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你把战友的骨头做成工具，因为他们生前答应过要帮你到最后。",
                },
                {
                    title = "不肯安息的灵魂",
                    icon = "Interface\\Icons\\Spell_Shadow_Shadowform",
                    text = "你死的时候有一句话没说出口，于是就一直没走。",
                },
            },
        },
    },

    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            StandardWarlock = {
                title = "旧书页上的契约",
                icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
                textHome = "你生来便听得见契约在耳边翻页，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一场交易把你带到了术士的圈子，某份契约恰好写上了你的名字。",
            },
            Necromancer = {
                title = "墓园深处的低语",
                icon = "Interface\\Icons\\Spell_Shadow_RaiseDead",
                textHome = "你生来便对死亡之后的世界好奇，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一次瘟疫让你离死亡太近，骸骨的低语恰好被你听见。",
            },
            ShadowCouncil = {
                title = "暗影集会的邀请",
                icon = "Interface\\Icons\\Spell_Shadow_DemonicTactics",
                textHome = "你生来便在邪能的阴影里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但暗影议会的密使看中了你的手艺，把你带进了那间没有窗的屋子。",
            },
            SuccubusFan = {
                title = "玫瑰色的诱惑",
                icon = "Interface\\Icons\\Spell_Shadow_SummonSuccubus",
                textHome = "你生来便对某位恶魔念念不忘，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一次失败的召唤让她注意到了你，那句「你又来了」恰好落在你耳边。",
            },
            LegionCultist = {
                title = "邪能裂隙的呼唤",
                icon = "Interface\\Icons\\INV_Misc_Orb_01",
                textHome = "你生来便相信这世界终将燃烧，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一支军团信徒的布道恰好说中了你心里最暗的那句话。",
            },
            ShadowCabalist = {
                title = "地下酒馆的暗门",
                icon = "Interface\\Icons\\INV_Misc_Note_01",
                textHome = "你生来便习惯在人群背后交换秘密，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一次交易把你带进了那间没有招牌的酒馆，暗门恰好在你面前打开。",
            },
            FelTechnician = {
                title = "爆炸实验室的火花",
                icon = "Interface\\Icons\\INV_Misc_Wrench_01",
                textHome = "你生来便想把所有禁忌拆开看看，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一台失控的召唤机器把你卷进了侏儒的工坊，火花恰好点亮了你的图纸。",
            },
        },
    },

    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            StandardWarlock = {
                title = "契约术士",
                icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
                text = "你在一张写满小字的契约上按下手印，墨迹像活的一样收紧了。",
                alienText = "契约在你指尖犹豫了一下。",
            },
            Necromancer = {
                title = "死灵法师",
                icon = "Interface\\Icons\\Spell_Shadow_RaiseDead",
                text = "你把第一根骨头埋进土里，又把它叫了起来。",
                alienText = "土里的东西没有回应你。",
            },
            ShadowCouncil = {
                title = "暗影议会",
                icon = "Interface\\Icons\\Spell_Shadow_DemonicTactics",
                text = "你走进那间没有窗的屋子，议会的席位为你空出了一个。",
                alienText = "屋里的低语停了一瞬。",
            },
            SuccubusFan = {
                title = "魅魔常客",
                icon = "Interface\\Icons\\Spell_Shadow_SummonSuccubus",
                text = "她笑了，说这次可以多陪你一会儿。",
                alienText = "召唤圈里只剩下一阵冷风。",
            },
            LegionCultist = {
                title = "军团信徒",
                icon = "Interface\\Icons\\INV_Misc_Orb_01",
                text = "你在火前跪下，火焰弯下腰来碰了碰你的额头。",
                alienText = "火焰没有认你。",
            },
            ShadowCabalist = {
                title = "暗影密谋者",
                icon = "Interface\\Icons\\INV_Misc_Note_01",
                text = "你在酒馆后门签下名字，整座城的秘密同时向你低了一次头。",
                alienText = "暗门在你面前关上了。",
            },
            FelTechnician = {
                title = "邪能技师",
                icon = "Interface\\Icons\\INV_Misc_Wrench_01",
                text = "你把最后一颗阀门拧紧，笼子里的恶魔第一次没有挣扎。",
                alienText = "阀门卡住了，笼子里传来很轻的嘲笑。",
            },
        },
    },
}

-- 8~45 级复用德鲁伊的通用旅程
for lv = 3, 45 do
    if lv ~= 5 and LEVEL_DATA[lv] then
        WARLOCK_LEVELS[lv] = CloneCommonLevel(LEVEL_DATA[lv])
    end
end

CLASS_CONFIGS.WARLOCK = {
    order = { "ShadowCabalist", "FelTechnician", "Necromancer", "ShadowCouncil", "StandardWarlock", "SuccubusFan", "LegionCultist" },

    factionNames = {
        ShadowCabalist = "暗影密谋者",
        FelTechnician = "邪能技师",
        StandardWarlock = "契约术士",
        Necromancer = "死灵法师",
        ShadowCouncil = "暗影议会",
        SuccubusFan = "魅魔常客",
        LegionCultist = "军团信徒",
    },
    -- 1 级出身组：人类 → 暗影密谋者，侏儒 → 邪能技师，兽人/巨魔 → 暗影议会，亡灵 → 死灵法师。
    -- 契约术士、魅魔常客、军团信徒是中立流派，1 级不出身，5 级可选。
    groupNames = {
        ShadowCabalist = "暗影密谋者",
        FelTechnician = "邪能技师",
        StandardWarlock = "契约术士",
        ShadowCouncil = "暗影议会",
        Necromancer = "死灵法师",
    },

    -- 种族 → 出身组
    raceGroups = {
        { match = { "human", "人类" }, group = "ShadowCabalist", faction = "ShadowCabalist" },
        { match = { "gnome", "侏儒" }, group = "FelTechnician", faction = "FelTechnician" },
        { match = { "orc", "兽人" }, group = "ShadowCouncil", faction = "ShadowCouncil" },
        { match = { "troll", "巨魔" }, group = "ShadowCouncil", faction = "ShadowCouncil" },
        { match = { "scourge", "undead", "亡灵", "被遗忘者" }, group = "Necromancer", faction = "Necromancer" },
    },
    fallbackAlliance = "ShadowCabalist",
    fallbackHorde = "ShadowCouncil",

    -- 武器类型在同一职业内不重复：
    --   暗影密谋者 → 拳套，邪能技师 → 工程锤，契约术士 → 法杖，死灵法师 → 匕首，
    --   暗影议会 → 单手剑，魅魔常客 → 魔杖，军团信徒 → 副手。
    weapons = {
        ShadowCabalist = { name = "暗账", type = "拳套",
                           desc = "拳套内侧缝着一本薄薄的账册，每解决一个人就划掉一行。" },
        FelTechnician = { name = "保险丝", type = "工程锤",
                          desc = "一把缠满铜线和警告标签的扳手，敲下去之前最好先拔掉引信。" },
        StandardWarlock = { name = "契约之杖", type = "法杖",
                            desc = "杖身刻满了小字，最后一行是空的，留给下一次签字。" },
        Necromancer = { name = "剔骨", type = "匕首",
                        desc = "刀柄有磨旧的指痕，刀刃上总带着一点洗不掉的黑。" },
        ShadowCouncil = { name = "邪誓", type = "单手剑",
                          desc = "剑脊里嵌着一线暗绿色的光，靠近时会轻轻发烫。" },
        SuccubusFan = { name = "回音", type = "魔杖",
                        desc = "杖尖是一小截弯角，凑近能听见女人很轻的笑声。" },
        LegionCultist = { name = "燃烧之眼", type = "副手",
                          desc = "一颗被封在琥珀里的邪能火种，闭上眼也能看见它在烧。" },
    },
    weaponIcons = {
        ShadowCabalist = "Interface\\Icons\\INV_Misc_Note_01",
        FelTechnician = "Interface\\Icons\\INV_Misc_Wrench_01",
        StandardWarlock = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
        Necromancer = "Interface\\Icons\\Spell_Shadow_RaiseDead",
        ShadowCouncil = "Interface\\Icons\\Spell_Shadow_DemonicTactics",
        SuccubusFan = "Interface\\Icons\\Spell_Shadow_SummonSuccubus",
        LegionCultist = "Interface\\Icons\\INV_Misc_Orb_01",
    },
    -- 25 级绿字后替换的武器描述
    upgradeDescs = {
        ShadowCabalist = "暗账的封皮渗出绿光，账册自己翻到了空白的一页。",
        FelTechnician = "保险丝上的铜线亮起绿光，警告标签被烤得卷了起来。",
        StandardWarlock = "契约之杖上的小字渗出一层绿光，最后一行空着的地方好像多了个名字。",
        Necromancer = "剔骨的刀刃亮起绿光，那点洗不掉的黑变得更深了。",
        ShadowCouncil = "邪誓的剑脊亮起绿光，暗绿色的光开始自己流动。",
        SuccubusFan = "回音的弯角亮起绿光，笑声清楚了一点。",
        LegionCultist = "燃烧之眼的琥珀裂开一道细缝，里面的火种更亮了。",
    },
    -- 35 级蓝色品质：武器描述换成更沉重的写法
    legendDescs = {
        ShadowCabalist = "暗账的绿光沉成深蓝，账册上的名字一个接一个淡去，只剩你的笔迹。",
        FelTechnician = "保险丝的绿光沉成深蓝，扳手不再发烫。你听见笼子里传来一声很轻的认命。",
        StandardWarlock = "契约之杖的绿光沉成深蓝，最后一行空着的地方终于写满了。你握住它时，能听见很多人在很远的地方同时签下名字。",
        Necromancer = "剔骨的绿光沉成深蓝，刀刃上的黑不再像污迹，而像一道睁开的眼缝。",
        ShadowCouncil = "邪誓的绿光沉成深蓝，剑身里那线光安静下来，像古尔丹终于闭上了眼。",
        SuccubusFan = "回音的绿光沉成深蓝，弯角里不再有笑声，只剩很轻的呼吸。",
        LegionCultist = "燃烧之眼的绿光沉成深蓝，琥珀碎了，火种却没有熄灭。它在你掌心烧得很安静。",
    },
    -- 35 级蓝色品质：署名换成各流派代表人物的台词
    legendQuotes = {
        ShadowCabalist = { text = "秘密不会消失，只会换个主人。", author = "暗影密谋者的账簿" },
        FelTechnician = { text = "如果它炸了，说明数据还不够。", author = "邪能技师的实验记录" },
        StandardWarlock = { text = "力量是借来的，债总要还。但你可以先花着。", author = "契约术士的记账人" },
        Necromancer = { text = "死亡不是结束，只是换了一种姿势继续存在。", author = "死灵法师的骨匠" },
        ShadowCouncil = { text = "力量就在眼前，代价由别人来付。", author = "古尔丹" },
        SuccubusFan = { text = "她说下次还来，我知道那不是客套。", author = "魅魔常客" },
        LegionCultist = { text = "世界终将燃烧，而你只需要站对一边。", author = "军团信徒的布道者" },
    },
    -- 第十年的故事模板
    weaponStories = {
        ShadowCabalist = "你从第一年那段「%s」的过去一路走来，身边一直带着这只旧拳套。它不锋利，也不漂亮，只是用得顺手。你随手在内侧刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        FelTechnician = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧扳手。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        StandardWarlock = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧法杖。它不锋利，也不漂亮，只是用得顺手。你随手在杆上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Necromancer = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧匕首。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        ShadowCouncil = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧剑。它不锋利，也不漂亮，只是用得顺手。你随手在剑脊上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        SuccubusFan = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧魔杖。它不锋利，也不漂亮，只是用得顺手。你随手在杖上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        LegionCultist = "你从第一年那段「%s」的过去一路走来，身边一直带着这件旧法器。它不锋利，也不漂亮，只是用得顺手。你随手在匣上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    },
    coreStory = CORE_STORY,
    levels = WARLOCK_LEVELS,
    -- 35 级蓝品质的升级故事：术士版
    legendStory = "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：低语、契约上的墨迹、还有一扇没有窗的门。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。",

    debugFactions = {
        { label = "暗影密谋者", group = "ShadowCabalist", faction = "ShadowCabalist" },
        { label = "邪能技师",   group = "FelTechnician",  faction = "FelTechnician" },
        { label = "暗影议会",   group = "ShadowCouncil",  faction = "ShadowCouncil" },
        { label = "死灵法师",   group = "Necromancer",    faction = "Necromancer" },
        { label = "契约术士",   group = nil,               faction = "StandardWarlock" },
        { label = "魅魔常客",   group = nil,               faction = "SuccubusFan" },
        { label = "军团信徒",   group = nil,               faction = "LegionCultist" },
    },
}

-- ==========================================
-- 1.9 法师：肯瑞托学者 / 流浪奥术士 / 雇佣兵法师
-- ==========================================
-- 1 级有两个有明确种族归属的出身组：
--   人类/侏儒/矮人 → 紫罗兰之眼，亡灵/巨魔/兽人 → 流浪奥术士。
-- 肯瑞托学者的出身组保留在数据里，但当前没有种族映射，走 2/5 级选择。
-- 提里斯法守护者、魔导师、雇佣兵法师是中立流派，1 级没有出身组，2/5 级可选。
local MAGE_LEVELS = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            -- 肯瑞托学者：保留的出身组，当前没有种族映射（人类/侏儒/矮人已改走紫罗兰之眼）
            StandardMage = {
                {
                    title = "达拉然的旁听生",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你在达拉然的图书馆里旁听了十年，没人赶你走，也没人记得你的名字。",
                },
                {
                    title = "老师最喜欢的学生",
                    icon = "Interface\\Icons\\INV_Misc_Gem_Stone_01",
                    text = "你从小就是老师最喜欢的学生，直到你问了一个不该问的问题。",
                },
                {
                    title = "跑腿的学徒",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你替大法师们跑了太多腿，学会的法术比课本上多得多。",
                },
            },
            -- 亡灵 / 巨魔 / 兽人：流浪奥术士
            WildMage = {
                {
                    title = "落难的学徒",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你被学院除名，带着半本没抄完的书离开了达拉然。",
                },
                {
                    title = "部落的流亡者",
                    icon = "Interface\\Icons\\Spell_Fire_FireBolt02",
                    text = "你从部落的营地里逃出来，没人教你，你只能自己试。",
                },
                {
                    title = "营地里的野法师",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你在部落的营地里长大，第一次施法就把帐篷点着了。",
                },
            },
            -- 人类 / 侏儒 / 矮人：紫罗兰之眼
            VioletEye = {
                {
                    title = "卡拉赞的守夜人",
                    icon = "Interface\\Icons\\Spell_Arcane_Arcane02",
                    text = "你在麦迪文之塔外守过夜，塔里的钟声没有人敲。",
                },
                {
                    title = "紫罗兰之眼的密探",
                    icon = "Interface\\Icons\\INV_Misc_Book_09",
                    text = "你被派去监视一座不该存在的塔，学会了在暗处记下一切。",
                },
                {
                    title = "逆塔而行的学徒",
                    icon = "Interface\\Icons\\INV_Misc_Key_03",
                    text = "所有人都在远离卡拉赞，只有你朝它走。",
                },
            },
        },
    },

    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            StandardMage = {
                title = "紫罗兰书库的灯火",
                icon = "Interface\\Icons\\INV_Misc_Book_09",
                textHome = "你生来便在达拉然的走廊里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一场战争把你带到了达拉然，肯瑞托的图书馆恰好向你开了门。",
            },
            WildMage = {
                title = "荒野法阵的余辉",
                icon = "Interface\\Icons\\Spell_Fire_FireBolt02",
                textHome = "你生来便在规则的缝隙里摸索魔法，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一次意外让你看见了不该看的法术，从此再也放不下。",
            },
            MercenaryMage = {
                title = "佣兵营地的篝火",
                icon = "Interface\\Icons\\INV_Misc_Coin_02",
                textHome = "你生来便知道魔法可以卖钱，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一张悬赏单恰好需要一个会放火的人。",
            },
            VioletEye = {
                title = "卡拉赞的阴影",
                icon = "Interface\\Icons\\Spell_Arcane_Arcane02",
                textHome = "你生来便在卡拉赞的阴影里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一封信把你带到了卡拉赞的塔下。",
            },
            TirisfalGuardian = {
                title = "提里斯法的封印",
                icon = "Interface\\Icons\\Spell_Arcane_Arcane01",
                textHome = "你生来便被提里斯法的誓言选中，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一道旧封印在你面前裂开了。",
            },
            Magister = {
                title = "苏拉玛的魔网",
                icon = "Interface\\Icons\\Spell_Arcane_Arcane04",
                textHome = "你生来便在苏拉玛的魔网下长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一口奥术之泉认出了你。",
            },
        },
    },

    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            StandardMage = {
                title = "肯瑞托学者",
                icon = "Interface\\Icons\\INV_Misc_Book_09",
                text = "你在肯瑞托的议事厅里签下名字，紫罗兰的徽记别在了你的领口。",
                alienText = "议事厅的门为你关了一半。",
            },
            WildMage = {
                title = "流浪奥术士",
                icon = "Interface\\Icons\\Spell_Fire_FireBolt02",
                text = "你在一座荒废的塔里搭好自己的第一个法阵，没有导师，也没有观众。",
                alienText = "法阵亮了一下，又灭了。",
            },
            MercenaryMage = {
                title = "雇佣兵法师",
                icon = "Interface\\Icons\\INV_Misc_Coin_02",
                text = "你在合同上按下手印，金币的声音比任何咒语都清楚。",
                alienText = "对方看了看你，把合同收了回去。",
            },
            VioletEye = {
                title = "紫罗兰之眼",
                icon = "Interface\\Icons\\Spell_Arcane_Arcane02",
                text = "你在紫罗兰之眼的密室里按下手印，从此你的名字只出现在被烧掉的档案里。",
                alienText = "密室里的人看了你一眼，把你的档案合上了。",
            },
            TirisfalGuardian = {
                title = "提里斯法守护者",
                icon = "Interface\\Icons\\Spell_Arcane_Arcane01",
                text = "你在提里斯法的旧誓上补上自己的名字，议会的火盆没有熄灭。",
                alienText = "火盆晃了一下，议会的门没有为你打开。",
            },
            Magister = {
                title = "魔导师",
                icon = "Interface\\Icons\\Spell_Arcane_Arcane04",
                text = "你在苏拉玛的魔网名册上签下名字，从此每一道法术都要记账。",
                alienText = "名册翻到你的名字时停住了。",
            },
        },
    },
}

-- 8~45 级复用德鲁伊的通用旅程
for lv = 3, 45 do
    if lv ~= 5 and LEVEL_DATA[lv] then
        MAGE_LEVELS[lv] = CloneCommonLevel(LEVEL_DATA[lv])
    end
end

CLASS_CONFIGS.MAGE = {
    -- 紫罗兰之眼、提里斯法守护者、魔导师放在肯瑞托学者后面
    order = { "StandardMage", "VioletEye", "WildMage", "TirisfalGuardian", "Magister", "MercenaryMage" },

    factionNames = {
        StandardMage = "肯瑞托学者",
        VioletEye = "紫罗兰之眼",
        TirisfalGuardian = "提里斯法守护者",
        Magister = "魔导师",
        WildMage = "流浪奥术士",
        MercenaryMage = "雇佣兵法师",
    },
    -- 1 级出身组名；StandardMage 的组暂时没有种族映射，保留作回退
    groupNames = {
        StandardMage = "肯瑞托学者",
        VioletEye = "紫罗兰之眼",
        WildMage = "流浪奥术士",
    },

    -- 种族 → 出身组：人类/侏儒/矮人共用紫罗兰之眼，亡灵/巨魔/兽人共用流浪奥术士
    raceGroups = {
        { match = { "human", "人类" }, group = "VioletEye", faction = "VioletEye" },
        { match = { "gnome", "侏儒" }, group = "VioletEye", faction = "VioletEye" },
        { match = { "dwarf", "矮人" }, group = "VioletEye", faction = "VioletEye" },
        { match = { "orc", "兽人" }, group = "WildMage", faction = "WildMage" },
        { match = { "troll", "巨魔" }, group = "WildMage", faction = "WildMage" },
        { match = { "scourge", "undead", "亡灵", "被遗忘者" }, group = "WildMage", faction = "WildMage" },
    },
    fallbackAlliance = "VioletEye",
    fallbackHorde = "WildMage",

    -- 武器类型在同一职业内不重复：
    --   肯瑞托学者 → 法杖，紫罗兰之眼 → 单手剑，提里斯法守护者 → 法书，
    --   魔导师 → 法刃，流浪奥术士 → 匕首，雇佣兵法师 → 魔杖。
    weapons = {
        StandardMage = { name = "紫罗兰之杖", type = "法杖",
                         desc = "杖头是一块打磨过的紫水晶，达拉然的学徒人手一根。" },
        VioletEye = { name = "守夜者之刃", type = "单手剑",
                      desc = "剑脊上刻着一行很小的字：「塔还在」。握柄被守夜人的手磨得发亮。" },
        TirisfalGuardian = { name = "提里斯法封印", type = "法书",
                             desc = "一本没有封面的旧书，翻开时能看到议会几代人的笔迹。" },
        Magister = { name = "月影法刃", type = "法刃",
                     desc = "苏拉玛魔导师的佩刃，刃身像一弯被奥术磨薄的月亮。" },
        WildMage = { name = "半页", type = "匕首",
                     desc = "刀柄里塞着半页没抄完的法术书，纸边已经磨毛了。" },
        MercenaryMage = { name = "报价单", type = "魔杖",
                          desc = "杖身贴着一张卷起来的价目表，最下面一行写着「视情况加价」。" },
    },
    weaponIcons = {
        StandardMage = "Interface\\Icons\\INV_Staff_13",
        VioletEye = "Interface\\Icons\\INV_Sword_04",
        TirisfalGuardian = "Interface\\Icons\\INV_Misc_Book_07",
        Magister = "Interface\\Icons\\INV_Weapon_ShortBlade_01",
        WildMage = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
        MercenaryMage = "Interface\\Icons\\INV_Wand_01",
    },
    -- 25 级绿字后替换的武器描述
    upgradeDescs = {
        StandardMage = "紫罗兰之杖的杖头亮起绿光，水晶里像有一小片森林在长。",
        VioletEye = "守夜者之刃亮起绿光，剑脊上那行小字忽然变得很清楚。",
        TirisfalGuardian = "提里斯法封印亮起绿光，书页自己翻到了写着你名字的那一页。",
        Magister = "月影法刃亮起绿光，刃身上的月牙像活过来一样轻轻弯了一下。",
        WildMage = "半页的刀柄亮起绿光，那半页纸上的字自己动了一下。",
        MercenaryMage = "报价单的杖身亮起绿光，价目表最下面多了一行看不清的小字。",
    },
    -- 35 级蓝色品质：武器描述换成更沉重的写法
    legendDescs = {
        StandardMage = "紫罗兰之杖的绿光沉成深蓝，水晶里不再是森林，而是一片很安静的夜空。你握住它时，能听见很多年前的翻书声。",
        VioletEye = "守夜者之刃的绿光沉成深蓝，你终于看清剑脊上的字：不是「塔还在」，而是「你还在」。",
        TirisfalGuardian = "提里斯法封印的绿光沉成深蓝，书页上的名字一个个淡去，最后只剩下你的。你合上书，听见很远的地方有人念出下一句。",
        Magister = "月影法刃的绿光沉成深蓝，苏拉玛的魔网在你脚下亮了一瞬，像整座城在向你行礼。",
        WildMage = "半页的绿光沉成深蓝，刀柄里的纸自己翻了一页。上面写的不是法术，是你的名字。",
        MercenaryMage = "报价单的绿光沉成深蓝，价目表上的字终于看清了：这一单不收费。",
    },
    -- 35 级蓝色品质：署名换成各流派代表人物的台词
    legendQuotes = {
        StandardMage = { text = "知识不是力量，知道什么时候用才是。", author = "肯瑞托的档案管理员" },
        VioletEye = { text = "塔还在，就还得有人守着。", author = "紫罗兰之眼的守夜人" },
        TirisfalGuardian = { text = "有些名字不能刻在墓碑上。", author = "提里斯法的旧誓" },
        Magister = { text = "魔法不是天赋，是秩序。", author = "苏拉玛的魔网名册" },
        WildMage = { text = "规则是别人写的，你有你的办法。", author = "流浪奥术士" },
        MercenaryMage = { text = "只要金币给够，放火、传送、变面包都行。", author = "雇佣兵法师的经纪人" },
    },
    -- 第十年的故事模板
    weaponStories = {
        StandardMage = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧法杖。它不锋利，也不漂亮，只是用得顺手。你随手在杆上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        VioletEye = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧单手剑。它不锋利，也不漂亮，只是用得顺手。你随手在剑脊上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        TirisfalGuardian = "你从第一年那段「%s」的过去一路走来，身边一直带着这本旧法书。它不锋利，也不漂亮，只是翻得顺手。你在扉页上写下「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Magister = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧法刃。它不锋利，也不漂亮，只是用得顺手。你随手在刃身上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        WildMage = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧匕首。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        MercenaryMage = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧魔杖。它不锋利，也不漂亮，只是用得顺手。你随手在杖上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    },
    coreStory = CORE_STORY,
    levels = MAGE_LEVELS,
    -- 35 级蓝品质的升级故事：法师版
    legendStory = "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：翻书声、法阵的边、还有一句没念完的咒语。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。",

    debugFactions = {
        { label = "肯瑞托学者", group = "StandardMage",  faction = "StandardMage" },
        { label = "紫罗兰之眼", group = "VioletEye",     faction = "VioletEye" },
        { label = "提里斯法守护者", group = nil,          faction = "TirisfalGuardian" },
        { label = "魔导师", group = nil,                  faction = "Magister" },
        { label = "流浪奥术士", group = "WildMage",      faction = "WildMage" },
        { label = "雇佣兵法师", group = nil,              faction = "MercenaryMage" },
    },
}

-- ==========================================
-- 1.10 战士：狮盾近卫 / 血旗战士 / 自由佣兵 / 酒馆打手
-- ==========================================
-- 1 级做三个出身组：
--   联盟种族 → 狮盾近卫，部落种族 → 血旗战士，天裔 → 单独一组。
-- 自由佣兵、酒馆打手是中立流派，1 级没有出身组，5 级可选。
-- 天裔不属于联盟/部落，所以它的出身组没有默认流派（faction = nil）。
local WARRIOR_LEVELS = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            -- 联盟：人类 / 矮人 / 暗夜精灵 / 侏儒
            StandardWarrior = {
                {
                    title = "暴风城的列兵",
                    icon = "Interface\\Icons\\INV_Sword_04",
                    text = "你在暴风城的操场上站过整整一年，靴子磨破了两双。",
                },
                {
                    title = "铁炉堡的盾手",
                    icon = "Interface\\Icons\\INV_Shield_05",
                    text = "你在铁炉堡的城门前举过盾，挡过雪崩，也挡过兽人的斧头。",
                },
                {
                    title = "哨兵的替补",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你原本只是哨兵队里的替补，直到某天前面的人没有回来。",
                },
            },
            -- 部落：兽人 / 亡灵 / 牛头人 / 巨魔
            HordeWarrior = {
                {
                    title = "血旗营的新兵",
                    icon = "Interface\\Icons\\INV_Axe_04",
                    text = "你在血旗营里学会的第一件事，是替倒下的同伴把旗扶起来。",
                },
                {
                    title = "雷霆崖的守卫",
                    icon = "Interface\\Icons\\INV_Mace_01",
                    text = "你在雷霆崖的升降梯旁站过岗，见过太多人从这里离开。",
                },
                {
                    title = "亡灵的掘墓人",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你死后被编进了战斗队列，骨头还没长好就先学会了挥斧。",
                },
            },
            -- 天裔：不属于任何阵营的战士
            TianyiWarrior = {
                {
                    title = "无旗的守卫",
                    icon = "Interface\\Icons\\INV_Sword_04",
                    text = "你没有向任何旗帜宣誓过，只守过一座没有名字的哨塔。",
                },
                {
                    title = "边境的老兵",
                    icon = "Interface\\Icons\\INV_Shield_05",
                    text = "你在边境打了太多年的仗，已经分不清自己是在守什么。",
                },
                {
                    title = "被放逐的队长",
                    icon = "Interface\\Icons\\INV_Axe_04",
                    text = "你带着一队人活了下来，却被自己的族人赶了出来。",
                },
            },
        },
    },

    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            StandardWarrior = {
                title = "狮旗飘扬的故乡",
                icon = "Interface\\Icons\\INV_Sword_04",
                textHome = "你生来便在联盟的号角声里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一场战役让你站进了联盟的队列，军旗恰好在你面前升起。",
            },
            HordeWarrior = {
                title = "战鼓与血旗的回响",
                icon = "Interface\\Icons\\INV_Axe_04",
                textHome = "你生来便在部落的血旗下长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一场厮杀让你和部落的战士背靠背活了下来，血旗恰好没有倒。",
            },
            MercenaryWarrior = {
                title = "佣兵营地的号角",
                icon = "Interface\\Icons\\INV_Misc_Coin_01",
                textHome = "你生来便知道刀剑可以换钱，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一张合同恰好需要一个能打的人。",
            },
            TavernBrawler = {
                title = "酒馆后巷的喧闹",
                icon = "Interface\\Icons\\INV_Mace_01",
                textHome = "你生来便知道拳头能解决大多数问题，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一间酒馆的老板娘恰好缺一个能把人扔出去的家伙。",
            },
        },
    },

    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            StandardWarrior = {
                title = "狮盾近卫",
                icon = "Interface\\Icons\\INV_Sword_04",
                text = "你在联盟的军旗下宣誓，盾牌和身边的人一起立正。",
                alienText = "号角响到一半停了。",
            },
            HordeWarrior = {
                title = "血旗战士",
                icon = "Interface\\Icons\\INV_Axe_04",
                text = "你接过血旗，旗面上的旧血和新血混在一起。",
                alienText = "血旗在你手里沉了一下。",
            },
            MercenaryWarrior = {
                title = "自由佣兵",
                icon = "Interface\\Icons\\INV_Misc_Coin_01",
                text = "你在合同上按下手印，对方把第一袋金币推了过来。",
                alienText = "对方把合同收了回去。",
            },
            TavernBrawler = {
                title = "酒馆打手",
                icon = "Interface\\Icons\\INV_Mace_01",
                text = "老板娘把围裙扔给你，说今晚的场子归你管。",
                alienText = "老板娘看了你一眼，把围裙收了回去。",
            },
        },
    },
}

-- 8~45 级复用德鲁伊的通用旅程
for lv = 3, 45 do
    if lv ~= 5 and LEVEL_DATA[lv] then
        WARRIOR_LEVELS[lv] = CloneCommonLevel(LEVEL_DATA[lv])
    end
end

CLASS_CONFIGS.WARRIOR = {
    order = { "StandardWarrior", "HordeWarrior", "MercenaryWarrior", "TavernBrawler" },

    factionNames = {
        StandardWarrior = "狮盾近卫",
        HordeWarrior = "血旗战士",
        MercenaryWarrior = "自由佣兵",
        TavernBrawler = "酒馆打手",
    },
    groupNames = {
        StandardWarrior = "狮盾近卫",
        HordeWarrior = "血旗战士",
        TianyiWarrior = "天裔",
    },

    -- 种族 → 出身组。天裔是自定义种族，单独一组，没有默认流派。
    raceGroups = {
        { match = { "human", "人类" }, group = "StandardWarrior", faction = "StandardWarrior" },
        { match = { "dwarf", "矮人" }, group = "StandardWarrior", faction = "StandardWarrior" },
        { match = { "nightelf", "night elf", "暗夜精灵" }, group = "StandardWarrior", faction = "StandardWarrior" },
        { match = { "gnome", "侏儒" }, group = "StandardWarrior", faction = "StandardWarrior" },
        { match = { "orc", "兽人" }, group = "HordeWarrior", faction = "HordeWarrior" },
        { match = { "scourge", "undead", "亡灵", "被遗忘者" }, group = "HordeWarrior", faction = "HordeWarrior" },
        { match = { "tauren", "牛头人" }, group = "HordeWarrior", faction = "HordeWarrior" },
        { match = { "troll", "巨魔" }, group = "HordeWarrior", faction = "HordeWarrior" },
        { match = { "tianyi", "天裔", "skyborn" }, group = "TianyiWarrior", faction = nil },
    },
    fallbackAlliance = "StandardWarrior",
    fallbackHorde = "HordeWarrior",

    -- 武器类型在同一职业内不重复：
    --   狮盾近卫 → 盾牌，血旗战士 → 双手斧，
    --   自由佣兵 → 长柄武器，酒馆打手 → 单手锤。
    weapons = {
        StandardWarrior = { name = "狮心之盾", type = "盾牌",
                            desc = "盾面上有一道没补上的裂痕，据说是替某位元帅挡下的。" },
        HordeWarrior = { name = "血旗", type = "双手斧",
                         desc = "斧刃上的缺口一个接一个，每一个都记得一场仗。" },
        MercenaryWarrior = { name = "佣金", type = "长柄武器",
                             desc = "杆上刻着一串数字，是这些年攒下来的报酬，也是没结清的账。" },
        TavernBrawler = { name = "打烊", type = "单手锤",
                          desc = "锤头包着一层铁皮，敲过钉子，也敲过不听话的客人。" },
    },
    weaponIcons = {
        StandardWarrior = "Interface\\Icons\\INV_Shield_05",
        HordeWarrior = "Interface\\Icons\\INV_Axe_04",
        MercenaryWarrior = "Interface\\Icons\\INV_Spear_05",
        TavernBrawler = "Interface\\Icons\\INV_Mace_01",
    },
    -- 25 级绿字后替换的武器描述
    upgradeDescs = {
        StandardWarrior = "狮心之盾的裂痕里渗出一层绿光，像有人在里面重新焊了一遍。",
        HordeWarrior = "血旗的刃口亮起绿光，那些缺口看起来不再那么刺眼。",
        MercenaryWarrior = "佣金的杆上亮起绿光，那串数字自己多了一位。",
        TavernBrawler = "打烊的锤头亮起绿光，铁皮下面像是有什么在应和。",
    },
    -- 35 级蓝色品质：武器描述换成更沉重的写法
    legendDescs = {
        StandardWarrior = "狮心之盾的绿光沉成深蓝，裂痕彻底合上了。你举起它时，能听见身后很多人同时站稳的声音。",
        HordeWarrior = "血旗的绿光沉成深蓝，斧刃上的缺口都还在，但你已经不觉得它们难看了。",
        MercenaryWarrior = "佣金的绿光沉成深蓝，杆上的数字终于停住了。最下面多了一行：已结清。",
        TavernBrawler = "打烊的绿光沉成深蓝，锤头安静下来。你听见酒馆里有人在笑，也有人在喊你的名字。",
    },
    -- 35 级蓝色品质：署名换成各流派代表人物的台词
    legendQuotes = {
        StandardWarrior = { text = "你站在哪里，防线就在哪里。", author = "联盟元帅" },
        HordeWarrior = { text = "旗帜在你手里，别让它倒下。", author = "血旗战将" },
        MercenaryWarrior = { text = "报酬收好了，该上路了。", author = "佣兵王" },
        TavernBrawler = { text = "砸坏的东西，记在对方账上。", author = "酒馆老板娘" },
    },
    -- 第十年的故事模板
    weaponStories = {
        StandardWarrior = "你从第一年那段「%s」的过去一路走来，身边一直带着这面旧盾。它不锋利，也不漂亮，只是用得顺手。你随手在背面刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        HordeWarrior = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧斧。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        MercenaryWarrior = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧长柄。它不锋利，也不漂亮，只是用得顺手。你随手在杆上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        TavernBrawler = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧锤。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    },
    coreStory = CORE_STORY,
    levels = WARRIOR_LEVELS,
    -- 35 级蓝品质的升级故事：战士版
    legendStory = "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：号角、盾牌后面的呼吸、还有一句没喊出口的名字。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。",

    debugFactions = {
        { label = "联盟",     group = "StandardWarrior", faction = "StandardWarrior" },
        { label = "部落",     group = "HordeWarrior",    faction = "HordeWarrior" },
        { label = "天裔",     group = "TianyiWarrior",   faction = nil },
        { label = "自由佣兵", group = nil,                faction = "MercenaryWarrior" },
        { label = "酒馆打手", group = nil,                faction = "TavernBrawler" },
    },
}

-- ==========================================
-- 1.11 盗贼：军情七处 / 无冕者密探 / 血帆海盗 / 无耻混蛋
-- ==========================================
-- 1 级只做两个阵营出身组：
--   联盟种族 → 军情七处，部落种族 → 无冕者密探。
-- 天裔不单独列，按 UnitFactionGroup 的阵营走兜底。
-- 血帆海盗、无耻混蛋是中立流派，1 级没有出身组，5 级可选。
local ROGUE_LEVELS = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            -- 联盟：人类 / 矮人 / 暗夜精灵 / 侏儒（以及联盟天裔）
            SI7 = {
                {
                    title = "暴风城的扒手",
                    icon = "Interface\\Icons\\INV_ThrowingKnife_04",
                    text = "你在暴风城的集市里学会了第一门手艺，也学会了被抓住时怎么笑。",
                },
                {
                    title = "铁炉堡的撬锁匠",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你能打开铁炉堡大多数的锁，除了自己房间那把。",
                },
                {
                    title = "哨兵队的斥候",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你替哨兵队跑过最危险的几趟路，回来时没人问你去过哪儿。",
                },
            },
            -- 部落：兽人 / 亡灵 / 巨魔（以及部落天裔）
            Uncrowned = {
                {
                    title = "幽暗城的听墙者",
                    icon = "Interface\\Icons\\Ability_Stealth",
                    text = "你在幽暗城的酒馆里听了太多不该听的，最后被请进了那间没有门牌的房间。",
                },
                {
                    title = "兽人的侦察兵",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你在兽人的侦察队里长大，学会在敌人的营地里待上一整夜。",
                },
                {
                    title = "巨魔的暗影追踪者",
                    icon = "Interface\\Icons\\Ability_Stealth",
                    text = "你跟着巨魔的猎手在丛林里走过，学会了让影子替自己走路。",
                },
            },
        },
    },

    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            SI7 = {
                title = "雨巷里的暗号",
                icon = "Interface\\Icons\\INV_ThrowingKnife_04",
                textHome = "你生来便在暴风城的阴影里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一次任务让你被军情七处看中，那扇没有门牌的门恰好为你开了。",
            },
            Uncrowned = {
                title = "无冕者的耳语",
                icon = "Interface\\Icons\\Ability_Stealth",
                textHome = "你生来便属于部落的阴影，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一场交易让你和无冕者搭上了线，他们没有问你的名字。",
            },
            Pirate = {
                title = "血帆甲板的咸风",
                icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                textHome = "你生来便闻得到海风里的自由，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一艘黑帆船恰好在你走投无路时靠了岸。",
            },
            Scoundrel = {
                title = "下城区的小巷",
                icon = "Interface\\Icons\\Ability_BackStab",
                textHome = "你生来便不讲规矩，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一次顺手牵羊让你认识了城里最不要脸的那群人。",
            },
        },
    },

    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            SI7 = {
                title = "军情七处",
                icon = "Interface\\Icons\\INV_ThrowingKnife_04",
                text = "你在军情七处的档案上按下手印，然后看着自己的名字被划掉。",
                alienText = "档案员翻到你的名字，停了一下。",
            },
            Uncrowned = {
                title = "无冕者密探",
                icon = "Interface\\Icons\\Ability_Stealth",
                text = "你走进无冕者的暗室，桌上没有名字，只有一枚没有纹章的信物。",
                alienText = "暗室里的灯没有为你点亮。",
            },
            Pirate = {
                title = "血帆海盗",
                icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                text = "你在黑帆下割破手掌，把血抹在船舷上。",
                alienText = "海风绕过你，帆没有动。",
            },
            Scoundrel = {
                title = "无耻混蛋",
                icon = "Interface\\Icons\\Ability_BackStab",
                text = "你把手伸进酒馆里最鼓的那个口袋，没人发现。",
                alienText = "所有人的手都按在自己的口袋上。",
            },
        },
    },
}

-- 8~45 级复用德鲁伊的通用旅程
for lv = 3, 45 do
    if lv ~= 5 and LEVEL_DATA[lv] then
        ROGUE_LEVELS[lv] = CloneCommonLevel(LEVEL_DATA[lv])
    end
end

CLASS_CONFIGS.ROGUE = {
    order = { "SI7", "Uncrowned", "Pirate", "Scoundrel" },

    factionNames = {
        SI7 = "军情七处",
        Uncrowned = "无冕者密探",
        Pirate = "血帆海盗",
        Scoundrel = "无耻混蛋",
    },
    groupNames = {
        SI7 = "军情七处",
        Uncrowned = "无冕者密探",
    },

    -- 种族 → 出身组；天裔不列，按阵营兜底
    raceGroups = {
        { match = { "human", "人类" }, group = "SI7", faction = "SI7" },
        { match = { "dwarf", "矮人" }, group = "SI7", faction = "SI7" },
        { match = { "nightelf", "night elf", "暗夜精灵" }, group = "SI7", faction = "SI7" },
        { match = { "gnome", "侏儒" }, group = "SI7", faction = "SI7" },
        { match = { "orc", "兽人" }, group = "Uncrowned", faction = "Uncrowned" },
        { match = { "scourge", "undead", "亡灵", "被遗忘者" }, group = "Uncrowned", faction = "Uncrowned" },
        { match = { "troll", "巨魔" }, group = "Uncrowned", faction = "Uncrowned" },
    },
    fallbackAlliance = "SI7",
    fallbackHorde = "Uncrowned",

    -- 武器类型在同一职业内不重复：
    --   军情七处 → 匕首，无冕者密探 → 单手剑，
    --   血帆海盗 → 拳套，无耻混蛋 → 副手。
    weapons = {
        SI7 = { name = "无名", type = "匕首",
                desc = "刀柄上没有任何标记，连血槽都是磨平的。" },
        Uncrowned = { name = "无冕", type = "单手剑",
                      desc = "剑身很薄，剑格上刻着一顶没有名字的王冠。" },
        Pirate = { name = "潮手", type = "拳套",
                   desc = "拳套上缠着浸过海水的皮条，握紧时有咸味。" },
        Scoundrel = { name = "赃物袋", type = "副手",
                      desc = "一只不起眼的旧布袋，装过金币、毒药，也装过别人的秘密。" },
    },
    weaponIcons = {
        SI7 = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
        Uncrowned = "Interface\\Icons\\INV_Sword_04",
        Pirate = "Interface\\Icons\\INV_Gauntlets_04",
        Scoundrel = "Interface\\Icons\\INV_Misc_Bag_08",
    },
    -- 25 级绿字后替换的武器描述
    upgradeDescs = {
        SI7 = "无名的刀柄渗出一层绿光，血槽里像是有了新的纹路。",
        Uncrowned = "无冕的剑身亮起绿光，剑格上那顶王冠像被人认了出来。",
        Pirate = "潮手的皮条亮起绿光，咸味更重了。",
        Scoundrel = "赃物袋亮起绿光，袋口自己松了一下。",
    },
    -- 35 级蓝色品质：武器描述换成更沉重的写法
    legendDescs = {
        SI7 = "无名的绿光沉成深蓝，刀身上的标记依然没有，但你开始记得自己是谁了。",
        Uncrowned = "无冕的绿光沉成深蓝，剑格上的王冠没有被磨掉，反而更清楚了。",
        Pirate = "潮手的绿光沉成深蓝，皮条安静下来。你握紧它时，听见远处有海浪。",
        Scoundrel = "赃物袋的绿光沉成深蓝，袋底多了一枚不属于你的硬币。",
    },
    -- 35 级蓝色品质：署名换成各流派代表人物的台词
    legendQuotes = {
        SI7 = { text = "从现在起，你的名字到此为止。", author = "军情七处的档案员" },
        Uncrowned = { text = "没有头衔的人，才最清楚头衔有多脆弱。", author = "无冕之王" },
        Pirate = { text = "风向对了，就起航。", author = "血帆船长" },
        Scoundrel = { text = "规矩是写给别人看的。", author = "无耻混蛋的老手" },
    },
    -- 第十年的故事模板
    weaponStories = {
        SI7 = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧匕首。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Uncrowned = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧剑。它不锋利，也不漂亮，只是用得顺手。你随手在剑格上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Pirate = "你从第一年那段「%s」的过去一路走来，身边一直带着这副旧拳套。它不锋利，也不漂亮，只是用得顺手。你随手在皮条上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Scoundrel = "你从第一年那段「%s」的过去一路走来，身边一直带着这只旧袋子。它不锋利，也不漂亮，只是用得顺手。你随手在袋口刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    },
    coreStory = CORE_STORY,
    levels = ROGUE_LEVELS,
    -- 35 级蓝品质的升级故事：盗贼版
    legendStory = "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：脚步声、锁簧弹开的轻响、还有一句没说完的名字。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。",

    debugFactions = {
        { label = "联盟",     group = "SI7",       faction = "SI7" },
        { label = "部落",     group = "Uncrowned", faction = "Uncrowned" },
        { label = "血帆海盗", group = nil,          faction = "Pirate" },
        { label = "无耻混蛋", group = nil,          faction = "Scoundrel" },
    },
}

-- ==========================================
-- 1.12 猎人：游侠 / 火枪手 / 暗影猎手 / 独行猎手 / 哨兵
-- ==========================================
-- 1 级按种族分成五组：
--   人类/天裔 → 游侠，矮人 → 火枪手，巨魔 → 暗影猎手，
--   兽人/牛头人 → 独行猎手，暗夜精灵 → 哨兵。
-- 侏儒、亡灵在 Forever 里没有猎人，所以不列。
local HUNTER_LEVELS = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            -- 人类 / 天裔：游侠
            Ranger = {
                {
                    title = "林地的学徒",
                    icon = "Interface\\Icons\\INV_Weapon_Bow_07",
                    text = "你跟着一位老游侠在林子里走了三年，学会看脚印，也学会闭嘴。",
                },
                {
                    title = "边境的送信人",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你替边境哨所送过信，路上遇见的狼比人多。",
                },
                {
                    title = "猎场的看守",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你替一位贵族看守猎场，直到他把你当成了猎物。",
                },
            },
            -- 矮人：火枪手
            Rifleman = {
                {
                    title = "铁炉堡的试枪员",
                    icon = "Interface\\Icons\\INV_Weapon_Rifle_01",
                    text = "你在铁炉堡的靶场里长大，耳朵到现在还在响。",
                },
                {
                    title = "火药库的学徒",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你替火药库搬过箱子，也偷偷拆过一包火药。",
                },
                {
                    title = "山地狙击手",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你在丹莫罗的雪线上一枪打中过一头熊，也一枪救下过一个人。",
                },
            },
            -- 巨魔：暗影猎手
            ShadowHunter = {
                {
                    title = "暗矛的猎手",
                    icon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath",
                    text = "你跟着暗矛的猎手在荆棘谷追踪过一头伤人的猛兽。",
                },
                {
                    title = "洛阿的侍从",
                    icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                    text = "你在祭坛边长大，知道哪个名字能让丛林安静下来。",
                },
                {
                    title = "流亡的追踪者",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你的部族没了，但你还在追那头该负责的野兽。",
                },
            },
            -- 兽人 / 牛头人：独行猎手
            WildHunter = {
                {
                    title = "荒原的流浪者",
                    icon = "Interface\\Icons\\Ability_Hunter_BeastCall",
                    text = "你一个人走过荒原，身边只有一头不肯离开的老狼。",
                },
                {
                    title = "部族的放牧人",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你替部族放牧，见过比战争更漫长的东西。",
                },
                {
                    title = "失去伙伴的猎人",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你的伙伴死在冬天，你把它埋在了每次出发都会经过的路口。",
                },
            },
            -- 暗夜精灵：哨兵
            Sentinel = {
                {
                    title = "林地的守望者",
                    icon = "Interface\\Icons\\Ability_Hunter_EagleEye",
                    text = "你在灰谷的林线上一守就是一夜，眼睛比月亮还亮。",
                },
                {
                    title = "哨塔的接班者",
                    icon = "Interface\\Icons\\Ability_Hunter_Pathfinding",
                    text = "你接过前任的哨位时，他什么也没说，只指了指远处的烟。",
                },
                {
                    title = "月下的巡林人",
                    icon = "Interface\\Icons\\INV_Weapon_Bow_07",
                    text = "你习惯在别人睡着的时候出门，习惯把弓弦调得很轻。",
                },
            },
        },
    },

    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            Ranger = {
                title = "林间游侠的足迹",
                icon = "Interface\\Icons\\INV_Weapon_Bow_07",
                textHome = "你生来便在林间的小路上长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一位老游侠恰好在你迷路时经过，把你带上了路。",
            },
            Rifleman = {
                title = "硝烟中的山谷",
                icon = "Interface\\Icons\\INV_Weapon_Rifle_01",
                textHome = "你生来便听着枪声长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但铁炉堡的靶场恰好缺一个不怕响的人。",
            },
            ShadowHunter = {
                title = "暗影丛林的猎场",
                icon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath",
                textHome = "你生来便听得见洛阿的指引，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但丛林里的洛阿恰好叫了你的名字。",
            },
            WildHunter = {
                title = "荒野猎手的篝火",
                icon = "Interface\\Icons\\Ability_Hunter_BeastCall",
                textHome = "你生来便属于荒野，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但荒野恰好接纳了一个无处可去的人。",
            },
            Sentinel = {
                title = "哨塔上的月光",
                icon = "Interface\\Icons\\Ability_Hunter_EagleEye",
                textHome = "你生来便习惯在夜里睁着眼，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但边境的哨塔恰好缺一个守夜的人。",
            },
        },
    },

    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            Ranger = {
                title = "游侠",
                icon = "Interface\\Icons\\INV_Weapon_Bow_07",
                text = "你在一棵老树下把箭搭上弦，游侠的规矩从这一刻起跟着你。",
                alienText = "林子安静得不太对。",
            },
            Rifleman = {
                title = "火枪手",
                icon = "Interface\\Icons\\INV_Weapon_Rifle_01",
                text = "你按下第一颗自己装的子弹，枪声在山谷里滚了很久。",
                alienText = "枪没有响。",
            },
            ShadowHunter = {
                title = "暗影猎手",
                icon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath",
                text = "你在洛阿的祭坛前割破手指，把血滴进火里。",
                alienText = "火没有接你的血。",
            },
            WildHunter = {
                title = "独行猎手",
                icon = "Interface\\Icons\\Ability_Hunter_BeastCall",
                text = "你在荒野里停下脚步，第一次觉得身边的位置是留给谁的。",
                alienText = "荒野没有为你留位置。",
            },
            Sentinel = {
                title = "哨兵",
                icon = "Interface\\Icons\\Ability_Hunter_EagleEye",
                text = "你在哨塔上点亮第一盏灯，知道自己会在这里守很久。",
                alienText = "灯没有亮。",
            },
        },
    },
}

-- 8~45 级复用德鲁伊的通用旅程
for lv = 3, 45 do
    if lv ~= 5 and LEVEL_DATA[lv] then
        HUNTER_LEVELS[lv] = CloneCommonLevel(LEVEL_DATA[lv])
    end
end

CLASS_CONFIGS.HUNTER = {
    -- 游侠已改为中立、哨兵改为联盟，排序按「联盟 → 部落 → 中立」。
    order = { "Rifleman", "Sentinel", "ShadowHunter", "Ranger", "WildHunter" },

    factionNames = {
        Ranger = "游侠",
        Rifleman = "火枪手",
        ShadowHunter = "暗影猎手",
        WildHunter = "独行猎手",
        Sentinel = "哨兵",
    },
    groupNames = {
        Ranger = "游侠",
        Rifleman = "火枪手",
        ShadowHunter = "暗影猎手",
        WildHunter = "独行猎手",
        Sentinel = "哨兵",
    },

    -- 种族 → 出身组。侏儒、亡灵没有猎人，所以不列。
    raceGroups = {
        { match = { "human", "人类" }, group = "Ranger", faction = "Ranger" },
        { match = { "tianyi", "天裔", "skyborn" }, group = "Ranger", faction = "Ranger" },
        { match = { "dwarf", "矮人" }, group = "Rifleman", faction = "Rifleman" },
        { match = { "nightelf", "night elf", "暗夜精灵" }, group = "Sentinel", faction = "Sentinel" },
        { match = { "troll", "巨魔" }, group = "ShadowHunter", faction = "ShadowHunter" },
        { match = { "orc", "兽人" }, group = "WildHunter", faction = "WildHunter" },
        { match = { "tauren", "牛头人" }, group = "WildHunter", faction = "WildHunter" },
    },
    -- 游侠是中立流派，联盟兜底改走哨兵；人类/天裔的 1 级出身仍记录为游侠。
    fallbackAlliance = "Sentinel",
    fallbackHorde = "WildHunter",

    -- 武器类型在同一职业内不重复：
    --   游侠 → 弓，火枪手 → 枪，暗影猎手 → 弩，
    --   独行猎手 → 长柄武器，哨兵 → 猫头鹰。
    weapons = {
        Ranger = { name = "长夜", type = "弓",
                   desc = "弓身是深色的硬木，弦上有一道被磨亮的痕迹。" },
        Rifleman = { name = "回响", type = "枪",
                     desc = "枪管很短，装填口磨得发亮，后坐力大得像在骂人。" },
        ShadowHunter = { name = "洛阿之牙", type = "弩",
                         desc = "弩臂上缠着兽骨和羽毛，扣下扳机前能听见很轻的鼓声。" },
        WildHunter = { name = "同行", type = "长柄武器",
                       desc = "杆上有一道深深的爪痕，是某位老伙伴留下的。" },
        Sentinel = { name = "夜眼", type = "猫头鹰",
                     desc = "一只灰白色的猫头鹰，落在你肩头时几乎不发出声音。" },
    },
    weaponIcons = {
        Ranger = "Interface\\Icons\\INV_Weapon_Bow_07",
        Rifleman = "Interface\\Icons\\INV_Weapon_Rifle_01",
        ShadowHunter = "Interface\\Icons\\INV_Weapon_Crossbow_01",
        WildHunter = "Interface\\Icons\\INV_Spear_05",
        Sentinel = "Interface\\Icons\\Ability_Hunter_EagleEye",
    },
    -- 25 级绿字后替换的武器描述
    upgradeDescs = {
        Ranger = "长夜的弓身亮起绿光，弦上那道磨亮的痕迹更深了。",
        Rifleman = "回响的枪管亮起绿光，装填口里像是塞进了一颗会发光的子弹。",
        ShadowHunter = "洛阿之牙的弩臂亮起绿光，那些羽毛自己动了一下。",
        WildHunter = "同行的杆上亮起绿光，那道爪痕像是新的一样。",
        Sentinel = "夜眼的羽毛亮起绿光，它歪了歪头，看着你。",
    },
    -- 35 级蓝色品质：武器描述换成更沉重的写法
    legendDescs = {
        Ranger = "长夜的绿光沉成深蓝，弓弦安静下来。你拉满它时，能听见很远的地方有鹿在跑。",
        Rifleman = "回响的绿光沉成深蓝，枪管不再发烫。你扣下扳机时，山谷没有回音，只有一声很轻的叹息。",
        ShadowHunter = "洛阿之牙的绿光沉成深蓝，鼓声停了。洛阿这次没有给你指路，只是看着你。",
        WildHunter = "同行的绿光沉成深蓝，爪痕里透出一点光。你握住它时，身边像是多了一个影子。",
        Sentinel = "夜眼的绿光沉成深蓝，它在你肩上睡了一会儿，然后睁开眼，看向你身后。",
    },
    -- 35 级蓝色品质：署名换成各流派代表人物的台词
    legendQuotes = {
        Ranger = { text = "箭射出去，就不能后悔。", author = "游侠领主" },
        Rifleman = { text = "听见枪声的时候，就已经晚了。", author = "火枪统领" },
        ShadowHunter = { text = "洛阿指向的方向，就是你的猎场。", author = "神选猎手" },
        WildHunter = { text = "荒野很大，足够你一直走下去。", author = "荒野传说" },
        Sentinel = { text = "一支箭往往不是开始，而是警告。", author = "鹰眼守望" },
    },
    -- 第十年的故事模板
    weaponStories = {
        Ranger = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧弓。它不锋利，也不漂亮，只是用得顺手。你随手在弓身上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Rifleman = "你从第一年那段「%s」的过去一路走来，身边一直带着这支旧枪。它不锋利，也不漂亮，只是用得顺手。你随手在枪托上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        ShadowHunter = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧弩。它不锋利，也不漂亮，只是用得顺手。你随手在弩臂上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        WildHunter = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧长柄。它不锋利，也不漂亮，只是用得顺手。你随手在杆上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Sentinel = "你从第一年那段「%s」的过去一路走来，身边一直跟着这只老猫头鹰。它不锋利，也不漂亮，只是用得顺手。你随手在它的脚环上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    },
    coreStory = CORE_STORY,
    levels = HUNTER_LEVELS,
    -- 35 级蓝品质的升级故事：猎人版
    legendStory = "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：弦响、脚印、还有一声很远的呼唤。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。",

    debugFactions = {
        { label = "游侠",     group = "Ranger",       faction = "Ranger" },
        { label = "火枪手",   group = "Rifleman",     faction = "Rifleman" },
        { label = "暗影猎手", group = "ShadowHunter", faction = "ShadowHunter" },
        { label = "独行猎手", group = "WildHunter",   faction = "WildHunter" },
        { label = "哨兵",     group = "Sentinel",     faction = "Sentinel" },
    },
}

-- ==========================================
-- 1.13 萨满：先祖萨满 / 大地之环 / 灵魂行者 / 萨满祭司 / 巫医 / 蛮锤氏族 / 塑风者
-- ==========================================
-- 1 级按种族分成五组：
--   兽人 → 萨满祭司，牛头人 → 灵魂行者，巨魔 → 巫医，
--   矮人 → 蛮锤氏族，天裔 → 塑风者。
-- 先祖萨满、大地之环是跨种族的流派，1 级没有出身组，5 级可选。
local SHAMAN_LEVELS = {
    [1] = {
        title = "大战之后 · 第一年",
        prompt = "你的过去，决定你从何处出发。",
        factions = {
            -- 兽人：萨满祭司
            ShamanPriest = {
                {
                    title = "火刃氏的学徒",
                    icon = "Interface\\Icons\\Spell_Nature_ChainLightning",
                    text = "你在火刃氏的营地长大，第一次听见元素的低语时，以为是风。",
                },
                {
                    title = "战鼓旁的孩子",
                    icon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02",
                    text = "你从小在战鼓声里睡，梦里全是祖先的名字。",
                },
                {
                    title = "流放的祭司",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你替部族做过一次不该做的决定，然后自己走了。",
                },
            },
            -- 牛头人：灵魂行者
            SpiritWalker = {
                {
                    title = "先祖之魂的学徒",
                    icon = "Interface\\Icons\\Spell_Nature_AncestralGuardian",
                    text = "你在雷霆崖的长老身边长大，学会了听风里的名字。",
                },
                {
                    title = "灵魂世界的向导",
                    icon = "Interface\\Icons\\Spell_Nature_SpiritWolf",
                    text = "你走过一次灵魂世界，回来时带回了不该带的东西。",
                },
                {
                    title = "荒野的守灵人",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你替死在荒野里的旅人守过灵，他们的故事一直跟着你。",
                },
            },
            -- 巨魔：巫医
            WitchDoctor = {
                {
                    title = "暗矛的药巫",
                    icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                    text = "你在暗矛的营地长大，药罐比奶罐还早学会拿。",
                },
                {
                    title = "面具下的学徒",
                    icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                    text = "你戴上面具时，听见了祖先的声音。",
                },
                {
                    title = "被放逐的巫医",
                    icon = "Interface\\Icons\\INV_Misc_Bag_08",
                    text = "你的妖术救错了人，部族把你送出了丛林。",
                },
            },
            -- 矮人：蛮锤氏族
            Wildhammer = {
                {
                    title = "鹰巢山的学徒",
                    icon = "Interface\\Icons\\INV_Hammer_04",
                    text = "你在鹰巢山的风里长大，第一次骑狮鹫就吐了，第二次就笑了。",
                },
                {
                    title = "风暴中的铁匠",
                    icon = "Interface\\Icons\\INV_Hammer_01",
                    text = "你替蛮锤的战士打过锤，锤柄上刻着风暴的纹路。",
                },
                {
                    title = "狮鹫骑手",
                    icon = "Interface\\Icons\\Ability_Hunter_EagleEye",
                    text = "你飞过辛特兰最厚的云层，见过里面藏着的东西。",
                },
            },
            -- 天裔：塑风者
            Windspeaker = {
                {
                    title = "高空的风语者",
                    icon = "Interface\\Icons\\Spell_Nature_Cyclone",
                    text = "你从小听得懂风的语气，知道它什么时候在生气。",
                },
                {
                    title = "气流编织者",
                    icon = "Interface\\Icons\\Spell_Nature_Cyclone",
                    text = "你把风编成绳子，又从绳子里放出风暴。",
                },
                {
                    title = "被天空选中的人",
                    icon = "Interface\\Icons\\INV_Misc_Gem_Stone_01",
                    text = "一场风暴在你头顶停了很久，然后跟着你走了。",
                },
            },
        },
    },

    [2] = {
        title = "大战之后 · 第二年",
        prompt = "选择你的第二故乡。",
        mode = "hometown",
        factions = {
            StandardShaman = {
                title = "先祖之魂的低语",
                icon = "Interface\\Icons\\Spell_Nature_AncestralGuardian",
                textHome = "你生来便在先祖的低语里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一位老萨满恰好在你迷路时点燃了篝火，先祖的名字从火里传出来。",
            },
            EarthenRing = {
                title = "大地之环的召唤",
                icon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02",
                textHome = "你生来便听得见大地的呼吸，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但大地之环的使者恰好路过，问了你一个问题。",
            },
            SpiritWalker = {
                title = "灵魂之雾的指引",
                icon = "Interface\\Icons\\Spell_Nature_SpiritWolf",
                textHome = "你生来便行走在两个世界之间，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一次濒死的经历让你听见了先祖的呼唤。",
            },
            ShamanPriest = {
                title = "黑风中的祷词",
                icon = "Interface\\Icons\\Spell_Nature_ChainLightning",
                textHome = "你生来便在部族的战鼓边长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但部族的萨满恰好需要一个能扛起图腾的人。",
            },
            WitchDoctor = {
                title = "巫毒鼓点的召唤",
                icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                textHome = "你生来便闻得到药罐和香灰的味道，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一位巫医恰好需要一个不怕面具的学徒。",
            },
            Wildhammer = {
                title = "风暴之锤的故乡",
                icon = "Interface\\Icons\\INV_Hammer_04",
                textHome = "你生来便在鹰巢山的风里长大，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一只狮鹫恰好在你头顶落了下来。",
            },
            Windspeaker = {
                title = "风中传来的名字",
                icon = "Interface\\Icons\\Spell_Nature_Cyclone",
                textHome = "你生来便听得懂风的语气，这是你无法逃避的宿命。",
                textOutsider = "你虽然生为（你的种族），但一场风暴恰好在你面前停了下来。",
            },
        },
    },

    [5] = {
        title = "大战之后 · 第五年",
        prompt = "流派在这一年开启。",
        mode = "faction",
        factions = {
            StandardShaman = {
                title = "先祖萨满",
                icon = "Interface\\Icons\\Spell_Nature_AncestralGuardian",
                text = "你在篝火边念出先祖的名字，火焰安静地记住了你。",
                alienText = "火没有回应你的名字。",
            },
            EarthenRing = {
                title = "大地之环",
                icon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02",
                text = "你在世界之树下把手按进泥土，大地认下了你。",
                alienText = "泥土在你指间散开了。",
            },
            SpiritWalker = {
                title = "灵魂行者",
                icon = "Interface\\Icons\\Spell_Nature_SpiritWolf",
                text = "你走过灵魂桥，先祖在另一头等你。",
                alienText = "桥在你脚下散了。",
            },
            ShamanPriest = {
                title = "萨满祭司",
                icon = "Interface\\Icons\\Spell_Nature_ChainLightning",
                text = "你在部族的图腾前立誓，战鼓替你敲了最后一下。",
                alienText = "鼓声没有为你的誓言停下。",
            },
            WitchDoctor = {
                title = "巫医",
                icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                text = "你戴上面具，洛阿在面具后面笑了。",
                alienText = "面具里什么也没有。",
            },
            Wildhammer = {
                title = "蛮锤氏族",
                icon = "Interface\\Icons\\INV_Hammer_04",
                text = "你在鹰巢山的风里举起战锤，雷声替你应了一声。",
                alienText = "风从你身边绕开了。",
            },
            Windspeaker = {
                title = "塑风者",
                icon = "Interface\\Icons\\Spell_Nature_Cyclone",
                text = "你把第一缕风编成绳，天空没有拒绝。",
                alienText = "风从你指间溜走了。",
            },
        },
    },
}

-- 8~45 级复用德鲁伊的通用旅程
for lv = 3, 45 do
    if lv ~= 5 and LEVEL_DATA[lv] then
        SHAMAN_LEVELS[lv] = CloneCommonLevel(LEVEL_DATA[lv])
    end
end

CLASS_CONFIGS.SHAMAN = {
    order = {
        "Wildhammer", "StandardShaman", "SpiritWalker",
        "ShamanPriest", "WitchDoctor", "EarthenRing", "Windspeaker",
    },

    factionNames = {
        StandardShaman = "先祖萨满",
        EarthenRing = "大地之环",
        SpiritWalker = "灵魂行者",
        ShamanPriest = "萨满祭司",
        WitchDoctor = "巫医",
        Wildhammer = "蛮锤氏族",
        Windspeaker = "塑风者",
    },
    groupNames = {
        ShamanPriest = "萨满祭司",
        SpiritWalker = "灵魂行者",
        WitchDoctor = "巫医",
        Wildhammer = "蛮锤氏族",
        Windspeaker = "塑风者",
    },

    -- 种族 → 出身组
    raceGroups = {
        { match = { "orc", "兽人" }, group = "ShamanPriest", faction = "ShamanPriest" },
        { match = { "tauren", "牛头人" }, group = "SpiritWalker", faction = "SpiritWalker" },
        { match = { "troll", "巨魔" }, group = "WitchDoctor", faction = "WitchDoctor" },
        { match = { "dwarf", "矮人" }, group = "Wildhammer", faction = "Wildhammer" },
        { match = { "tianyi", "天裔", "skyborn" }, group = "Windspeaker", faction = "Windspeaker" },
    },
    -- 兜底组必须是 1 级真实存在的组，不能用“先祖萨满/大地之环”这种跨种族流派
    fallbackAlliance = "Wildhammer",
    fallbackHorde = "ShamanPriest",

    -- 武器类型在同一职业内不重复：
    --   先祖萨满=法杖，大地之环=盾牌，灵魂行者=魔法灯笼，
    --   巫医=骷髅头，萨满祭司=图腾，蛮锤氏族=风暴之锤，塑风者=风铃。
    weapons = {
        StandardShaman = { name = "先祖之杖", type = "法杖",
                           desc = "杖身缠着褪色的皮条，每一根都记着一位先祖的名字。" },
        EarthenRing = { name = "环之盾", type = "盾牌",
                        desc = "盾面上的纹路像一圈圈年轮，敲上去会有很低的回声。" },
        SpiritWalker = { name = "引魂灯", type = "魔法灯笼",
                         desc = "灯笼里的火不是火，是一小团会跟着你走的光。" },
        WitchDoctor = { name = "巫毒颅", type = "骷髅头",
                        desc = "一只涂满颜料的旧颅骨，夜里会自己轻轻咬合牙齿。" },
        ShamanPriest = { name = "部族图腾", type = "图腾",
                         desc = "图腾柱上刻满部族的名字，最下面一行留给你。" },
        Wildhammer = { name = "风暴之锤", type = "风暴之锤",
                       desc = "锤头有一道雷击留下的焦痕，握久了会听见很远的雷声。" },
        Windspeaker = { name = "塑风铃", type = "风铃",
                        desc = "一串细长的骨管，没有风的时候也会自己响一下。" },
    },
    weaponIcons = {
        StandardShaman = "Interface\\Icons\\INV_Staff_13",
        EarthenRing = "Interface\\Icons\\INV_Shield_05",
        SpiritWalker = "Interface\\Icons\\INV_Misc_Orb_01",
        WitchDoctor = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
        ShamanPriest = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02",
        Wildhammer = "Interface\\Icons\\INV_Hammer_04",
        Windspeaker = "Interface\\Icons\\Spell_Nature_Cyclone",
    },
    -- 25 级绿字后替换的武器描述
    upgradeDescs = {
        StandardShaman = "先祖之杖的皮条渗出一层绿光，那些名字像被重新念了一遍。",
        EarthenRing = "环之盾的年轮亮起绿光，回声变得更低了。",
        SpiritWalker = "引魂灯的光亮起绿色，它在灯笼里转了一圈。",
        WitchDoctor = "巫毒颅的颜料亮起绿光，牙齿咬合的声音停了。",
        ShamanPriest = "部族图腾亮起绿光，最下面那行字慢慢显了出来。",
        Wildhammer = "风暴之锤的焦痕亮起绿光，雷声近了一点。",
        Windspeaker = "塑风铃自己响了一串绿光，骨管微微发烫。",
    },
    -- 35 级蓝色品质：武器描述换成更沉重的写法
    legendDescs = {
        StandardShaman = "先祖之杖的绿光沉成深蓝，所有皮条同时安静下来。你握住它时，能听见很多人在很远的地方同时开口。",
        EarthenRing = "环之盾的绿光沉成深蓝，年轮不再数了。它只是稳稳地挡在你前面。",
        SpiritWalker = "引魂灯的绿光沉成深蓝，那团光停在灯笼中央，像在等你跟上。",
        WitchDoctor = "巫毒颅的绿光沉成深蓝，面具后面传来很轻的一声笑。",
        ShamanPriest = "部族图腾的绿光沉成深蓝，最下面那行字终于看清了：是你的名字。",
        Wildhammer = "风暴之锤的绿光沉成深蓝，雷声停了。你举起它时，云层自己让开了一条路。",
        Windspeaker = "塑风铃的绿光沉成深蓝，所有骨管同时垂下。风从你指间穿过，没有走。",
    },
    -- 35 级蓝色品质：署名换成各流派代表人物的台词
    legendQuotes = {
        StandardShaman = { text = "祖先不说话，但他们记得。", author = "先祖萨满" },
        EarthenRing = { text = "大地不问出身，只问你站不站得住。", author = "大地之环领袖" },
        SpiritWalker = { text = "风里有名字，大地记得每一个脚印。", author = "先祖之魂" },
        ShamanPriest = { text = "元素看着你，部落也看着你。", author = "大萨满" },
        WitchDoctor = { text = "别随便碰巫医的药罐。", author = "巫毒大师" },
        Wildhammer = { text = "狮鹫认人，风暴也认人。", author = "蛮锤领主" },
        Windspeaker = { text = "风记得每一句话，所以开口之前先听。", author = "塑风之主" },
    },
    -- 第十年的故事模板
    weaponStories = {
        StandardShaman = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧法杖。它不锋利，也不漂亮，只是用得顺手。你随手在杆上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        EarthenRing = "你从第一年那段「%s」的过去一路走来，身边一直带着这面旧盾。它不锋利，也不漂亮，只是用得顺手。你随手在背面刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        SpiritWalker = "你从第一年那段「%s」的过去一路走来，身边一直带着这盏旧灯笼。它不锋利，也不漂亮，只是用得顺手。你随手在灯架上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        WitchDoctor = "你从第一年那段「%s」的过去一路走来，身边一直带着这颗旧骷髅头。它不锋利，也不漂亮，只是用得顺手。你随手在额骨上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        ShamanPriest = "你从第一年那段「%s」的过去一路走来，身边一直带着这根旧图腾。它不锋利，也不漂亮，只是用得顺手。你随手在柱身上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Wildhammer = "你从第一年那段「%s」的过去一路走来，身边一直带着这把旧战锤。它不锋利，也不漂亮，只是用得顺手。你随手在柄上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
        Windspeaker = "你从第一年那段「%s」的过去一路走来，身边一直带着这串旧风铃。它不锋利，也不漂亮，只是用得顺手。你随手在骨管上刻了「%s」，算是给它起了个名字。就到此为止吧，往后的路，还得靠它。",
    },
    coreStory = CORE_STORY,
    levels = SHAMAN_LEVELS,
    -- 35 级蓝品质的升级故事：萨满版
    legendStory = "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：鼓声、风的形状、还有一句没念完的祷词。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。",

    debugFactions = {
        { label = "先祖萨满", group = nil,             faction = "StandardShaman" },
        { label = "大地之环", group = nil,             faction = "EarthenRing" },
        { label = "萨满祭司", group = "ShamanPriest",  faction = "ShamanPriest" },
        { label = "灵魂行者", group = "SpiritWalker",  faction = "SpiritWalker" },
        { label = "巫医",     group = "WitchDoctor",   faction = "WitchDoctor" },
        { label = "蛮锤氏族", group = "Wildhammer",    faction = "Wildhammer" },
        { label = "塑风者",   group = "Windspeaker",   faction = "Windspeaker" },
    },
}

-- ==========================================
-- 一次性修复：清理“别的职业串进来的命运数据”
-- ==========================================
-- 旧版本角色隔离刚上线时，新角色第一次登录会把 AP_DB.fate
-- （退出时保存的最后一个角色数据）误当成账号级老存档收编，
-- 结果新角色看到的是别的职业的履历和武器。
--
-- 这里做一个安全筛子：如果 5 级或 1 级记录里的流派，
-- 在当前职业的配置里完全找不到，就判定为串档，清空当前角色的命运数据。
-- 正常角色（1 级记录流派对得上）不会被碰。
do
    local function PurgeForeignFate()
        EnsureFateDB()
        local C = GetClassConfig()
        if not C then return end

        local probe = (AP_DB.fate.choices[5] and AP_DB.fate.choices[5].faction)
            or (AP_DB.fate.choices[1] and AP_DB.fate.choices[1].faction)
        if not probe then return end

        local known = (C.factionNames and C.factionNames[probe]) ~= nil
        if not known then
            for _, g in ipairs(C.raceGroups) do
                if g.group == probe or g.faction == probe then
                    known = true
                    break
                end
            end
        end
        if known then return end

        -- 流派对不上：清空命运相关字段，保留账号级无关数据
        AP_DB.fate.choices = {}
        AP_DB.fate.conversions = {}
        AP_DB.fate.eventRolls = {}
        AP_DB.fate.weapon = nil
        AP_DB.fate.factionChosen = nil
        AP_DB.fate.alienFaction = nil
        AP_DB.fate.birthTrait = nil
        AP_DB.fate.birthTraitRevealed = nil
        AP_DB.fate.debuffs = {}
        AP_DB.fate.durability = 10
        AP_DB.fate.opportunityAttrs = {}
        AP_DB.fate.opportunityRepBoost = 0
        AP_DB.fate.extraRepBoost = 0
        AP_DB.fate.extraCoreBoost = 0
    end

    PurgeForeignFate()
end

-- 中文数字，用于「第一年 / 第十年 / 第二十五年」这种标题。
-- 所有等级都用汉字，不再出现「第 10 年」这种阿拉伯数字。
local CN_DIGITS = { "零", "一", "二", "三", "四", "五", "六", "七", "八", "九" }
local function ChineseNumber(n)
    if n < 10 then
        return CN_DIGITS[n + 1] or tostring(n)
    elseif n < 20 then
        local ones = n % 10
        if ones == 0 then return "十" end
        return "十" .. CN_DIGITS[ones + 1]
    elseif n < 100 then
        local tens, ones = math.floor(n / 10), n % 10
        local text = CN_DIGITS[tens + 1] .. "十"
        if ones > 0 then text = text .. CN_DIGITS[ones + 1] end
        return text
    end
    return tostring(n) -- 兜底：超过 99 级再显示数字
end
local function LevelToYearText(level)
    return "第" .. ChineseNumber(level) .. "年"
end

-- 拿到玩家种族对应的「1 级出身组」和「5 级流派」；找不到时按配置兜底。
-- 返回：groupKey、factionID、本地化种族名、raceFile。
-- 前两个给抉择用，后两个只给调试面板显示。
local function GetPlayerRaceInfo()
    EnsureFateDB()
    local C = GetClassConfig()
    if not C then return nil end
    local raceName, raceFile = UnitRace("player")

    -- 调试面板里可以手动指定；这比猜自定义种族的 token 可靠。
    if AP_DB.fate.raceOverride then
        for _, g in ipairs(C.raceGroups) do
            if g.group == AP_DB.fate.raceOverride then
                return g.group, g.faction, raceName, raceFile
            end
        end
        -- 兼容老存档：以前 raceOverride 里存的是流派 id，取该流派的第一组。
        for _, g in ipairs(C.raceGroups) do
            if g.faction == AP_DB.fate.raceOverride then
                return g.group, g.faction, raceName, raceFile
            end
        end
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

    -- 按职业配置里的种族顺序逐个匹配
    for _, g in ipairs(C.raceGroups) do
        if Match(g.match) then
            return g.group, g.faction, raceName, raceFile
        end
    end

    -- 兜底：按阵营取配置里的兜底组；圣骑士两边都是独行誓者。
    local factionGroup = UnitFactionGroup("player")
    local fallback = (factionGroup == "Alliance") and C.fallbackAlliance or C.fallbackHorde
    fallback = fallback or C.fallbackAlliance
    for _, g in ipairs(C.raceGroups) do
        if g.group == fallback then
            return g.group, g.faction, raceName, raceFile
        end
    end

    -- 极端情况：配置里连兜底组都没有，就直接用第一组。
    local first = C.raceGroups[1]
    if first then return first.group, first.faction, raceName, raceFile end
    return nil
end

local function GetPlayerFaction()
    local _, faction = GetPlayerRaceInfo()
    return faction
end

-- 命运系统是否支持当前职业：CLASS_CONFIGS 里有配置就支持。
-- 以后新职业只要补配置，这里不用再改。
local function IsFateSupported()
    return GetClassConfig() ~= nil
end

-- 神器属性汇总：8、9 级是主属性，11、12、16~19 是副属性。
-- 20 级奇遇后，主属性各再 +5，其他属性各 +1。
local MAIN_ATTR_LEVELS = { 8, 9 }
local SUB_ATTR_LEVELS = {
    11, 12, 16, 17, 18, 19,
    21, 22, 23, 24, 26, 27, 28, 29,
    30, 31, 32, 33, 34, 36, 37, 38, 39,
    41, 42, 43, 44, 45,
}

-- 30 级解锁的奇遇：每次进入随机抽一类，结果直接改属性或声望速度
local ENCOUNTER_NAMES = {
    dice = "酒馆色子",
    panda = "熊猫人怒里哀",
    weapon = "武器消耗",
    ambush = "敌人偷袭",
    crisis = "流派的危机",
}
local ENCOUNTER_ORDER = { "dice", "panda", "weapon", "ambush", "crisis" }

-- 奇遇属性统一用中文键（和雷达 totals 一致）。
-- 旧存档可能只有英文键，或只有 6610 写入的中文键；这里统一迁移并补齐，
-- 避免 attrs.luck 为 nil 时做算术报错。
local function NormalizeOpportunityAttrs()
    EnsureFateDB()
    local attrs = AP_DB.fate.opportunityAttrs
    if not attrs then attrs = {} end
    if attrs.luck or attrs.charm or attrs.bravery or attrs.cunning then
        attrs["幸运"] = (attrs["幸运"] or 0) + (attrs.luck or 0)
        attrs["魅力"] = (attrs["魅力"] or 0) + (attrs.charm or 0)
        attrs["勇猛"] = (attrs["勇猛"] or 0) + (attrs.bravery or 0)
        attrs["狡诈"] = (attrs["狡诈"] or 0) + (attrs.cunning or 0)
        attrs.luck = nil
        attrs.charm = nil
        attrs.bravery = nil
        attrs.cunning = nil
    end
    attrs["幸运"] = attrs["幸运"] or 0
    attrs["魅力"] = attrs["魅力"] or 0
    attrs["勇猛"] = attrs["勇猛"] or 0
    attrs["狡诈"] = attrs["狡诈"] or 0
    AP_DB.fate.opportunityAttrs = attrs
    return attrs
end

local function RunEncounter()
    EnsureFateDB()
    -- “武器消耗”只在耐久解锁后进入奇遇池
    local durabilityEnabled = (UnitLevel("player") or 1) >= 36
        or (AP_DB.fate.choices[36] ~= nil)
    local pool = { "dice", "panda", "ambush", "crisis" }
    if durabilityEnabled then table.insert(pool, "weapon") end
    local kind = pool[math.random(#pool)]
    local attrs = NormalizeOpportunityAttrs()
    local repBoost = AP_DB.fate.opportunityRepBoost or 0
    local text

    if kind == "dice" then
        if math.random() < 0.5 then
            attrs["幸运"] = attrs["幸运"] + 1
            text = "你在酒馆和地精玩骰子，猜单双。你赢了，幸运跟着你回来了。"
        else
            attrs["魅力"] = attrs["魅力"] - 1
            text = "你在酒馆和地精玩骰子，猜单双。你输了，魅力被地精笑了好一阵。"
        end
    elseif kind == "panda" then
        if math.random() < 0.5 then
            attrs["幸运"] = attrs["幸运"] + 1
            attrs["魅力"] = attrs["魅力"] + 1
            attrs["勇猛"] = attrs["勇猛"] + 1
            attrs["狡诈"] = attrs["狡诈"] + 1
            text = "一个胖胖的熊猫人旅者请你喝茶，说你的某项特质不错。他点了点头，你觉得自己整个人都轻了一点。"
        else
            text = "一个胖胖的熊猫人旅者请你喝茶。他摇了摇头，说时机还没到。"
        end
    elseif kind == "weapon" then
        local maxDur = 10 + ((AP_GetBirthTraitDurabilityBonus and AP_GetBirthTraitDurabilityBonus()) or 0)
        AP_DB.fate.durability = math.min(maxDur, (AP_DB.fate.durability or maxDur) + 1)
        text = "过度战斗让武器出现了裂纹，它在悲鸣。你花了些时间修补，耐久稍微回来了一点。"
    elseif kind == "ambush" then
        repBoost = repBoost - 0.1
        text = "一个黑影盯上了你，你的专精力量暂时被压制。部族对你的信任也慢了一些。"
    else -- crisis
        if math.random() < 0.5 then
            repBoost = repBoost + 0.1
            text = "部族传来急报。你赶回去帮上了忙，长老在火塘边多看了你一眼。"
        else
            text = "部族传来急报。你赶到时已经晚了，好在没有人怪你。"
        end
    end

    AP_DB.fate.opportunityAttrs = attrs
    AP_DB.fate.opportunityRepBoost = repBoost
    return ENCOUNTER_NAMES[kind], text
end

-- ==========================================
-- 神器耐久 / Debuff / 危机
-- ==========================================
local DEBUFF_INFO = {
    wound = { name = "食人魔留下的创伤", icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
              lines = { "主属性 -1" } },
    lethargy = { name = "吸血鬼的吸血后遗症", icon = "Interface\\Icons\\Spell_Shadow_LifeDrain",
                 lines = { "熟练度速度 -10%" } },
    broken = { name = "狼人的咬痕", icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05",
               lines = { "耐久度 -2", "声望速度 -10%" } },
    heresy = { name = "同僚的嘲弄", icon = "Interface\\Icons\\Spell_Shadow_Charm",
               lines = { "魅力 -1" } },
}

-- 神匠资质把耐久上限从 10 提到 12
local function GetDurabilityMax()
    local bonus = (AP_GetBirthTraitDurabilityBonus and AP_GetBirthTraitDurabilityBonus()) or 0
    return 10 + bonus
end

local function GetDurability()
    EnsureFateDB()
    if AP_DB.fate.durability == nil then AP_DB.fate.durability = GetDurabilityMax() end
    return AP_DB.fate.durability
end

local function IsDurabilityEnabled()
    EnsureFateDB()
    local level = UnitLevel("player") or 1
    if level >= 36 then return true end
    return AP_DB.fate.choices[36] ~= nil
end

local function IsBroken()
    return IsDurabilityEnabled() and GetDurability() <= 0
end

local function GetDebuff(key)
    EnsureFateDB()
    return (AP_DB.fate.debuffs and AP_DB.fate.debuffs[key]) or 0
end

local function AddDebuff(key, amount)
    EnsureFateDB()
    -- 同一时间只保留一个 Debuff：新的危机失败会替换掉旧的，不再叠加。
    -- 旧 Debuff 不会保留到第二个，下一次升级时整张表会被清空。
    AP_DB.fate.debuffs = { [key] = amount or 1 }
end

local CRISIS_DATA = {
    ogre = { name = "食人魔", debuff = "wound",
             icon = "Interface\\AddOns\\AzerothParallel\\Media\\fate\\ogre.tga",
             shortText = "你在山路上被食人魔拦住，它举起巨锤想把你砸成肉饼。",
             text = "你在山路上被一个食人魔拦住了去路。它用沾满油污的巨锤指着你，想要把你砸成肉饼。" },
    vampire = { name = "吸血鬼", debuff = "lethargy",
                icon = "Interface\\AddOns\\AzerothParallel\\Media\\fate\\vampire.tga",
                shortText = "树林中，吸血鬼露出獠牙，带着甜腻气息向你扑来。",
                text = "阴暗的树林中，一双猩红的眼睛盯上了你。吸血鬼露出了獠牙，带着令人作呕的甜腻气息向你扑来。" },
    werewolf = { name = "狼人", debuff = "broken",
                 icon = "Interface\\AddOns\\AzerothParallel\\Media\\fate\\werewolf.tga",
                 shortText = "满月下，一头失去理智的狼人从灌木丛中窜出。",
                 text = "满月之下，一头失去理智的狼人从灌木丛中窜出。它的爪子上还沾着上一个受害者的血迹。" },
}

local function GetRivalFactionName()
    local _, classToken = UnitClass("player")
    local data = AP_FlavorData and AP_FlavorData[classToken]
    if not data then
        return "一个陌生流派", "Interface\\Icons\\Spell_Holy_HolyBolt"
    end
    local current = (AP_DB.fate.choices[5] and AP_DB.fate.choices[5].faction)
        or (AP_DB.flavor and AP_DB.flavor.currentFaction)
    local fallback, fallbackIcon
    for _, f in ipairs(data.factions) do
        if f.id ~= current then
            if f.reqFaction == "Alliance" then return f.name, f.icon end
            fallback = fallback or f.name
            fallbackIcon = fallbackIcon or f.icon
        end
    end
    return fallback or "一个陌生流派",
        fallbackIcon or "Interface\\Icons\\Spell_Holy_HolyBolt"
end

local function MakeCrisis(kind)
    if kind == "rival" then
        local rival, rivalIcon = GetRivalFactionName()
        return {
            kind = "rival",
            name = "流派冲突",
            debuff = "heresy",
            shortText = "一位与你截然不同流派的同僚拦住你，嘲笑你的修习是异端。",
            text = "你在旅途中，迎面撞见了一位与你截然不同流派的同僚——" .. rival ..
                "。对方看你的眼神充满敌意，冷嘲热讽道：「你那种偏离正统的异端修习，简直是对这身力量的亵渎！」",
            icon = rivalIcon or "Interface\\Icons\\Spell_Holy_HolyBolt",
        }
    end
    local d = CRISIS_DATA[kind]
    return {
        kind = kind, name = d.name, debuff = d.debuff,
        text = d.text, shortText = d.shortText,
        icon = d.icon,
    }
end

local function PickCrisis()
    local order = { "ogre", "vampire", "werewolf", "rival" }
    return MakeCrisis(order[math.random(#order)])
end

-- 奇遇选项的内容：先随机定下来，存进存档，之后这一年就一直显示同一个
local ENCOUNTER_EVENTS = {
    dice = { name = "酒馆色子", hint = "幸运判定",
             text = "你在酒馆与地精玩骰子。猜猜单双？",
             icon = "Interface\\Icons\\INV_Misc_Dice_02" },
    panda = { name = "熊猫人怒里哀", hint = "随机属性判定",
              text = "一个胖胖的熊猫人旅者出现了：“你的某项特质不错，要喝杯茶聊聊吗？”",
              icon = "Interface\\AddOns\\AzerothParallel\\Media\\fate\\nuliai.tga" },
    weapon = { name = "武器消耗", hint = "耐久 +1",
               text = "过度战斗让武器出现了裂纹，它在悲鸣。你可以花点时间修补一下。",
               icon = "Interface\\Icons\\INV_Weapon_ShortBlade_05" },
    ambush = { name = "敌人偷袭", hint = "声望速度 -10%",
               text = "一个黑影盯上了你，你的专精力量暂时被压制。",
               icon = "Interface\\Icons\\Ability_Stealth" },
    crisis = { name = "流派的危机", hint = "随机判定",
               text = "部族传来急报，长老需要你的某项特质来化解灾难。",
               icon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02" },
}

local function RollEncounterEvent(level)
    local durabilityEnabled = (UnitLevel("player") or 1) >= 36
        or (AP_DB.fate.choices[36] ~= nil)
    local pool = { "dice", "panda", "ambush", "crisis" }
    if durabilityEnabled then table.insert(pool, "weapon") end

    local kind
    -- 41 级以后，奇遇更容易撞上惩罚事件
    if level and level >= 41 and math.random() < 0.5 then
        kind = "ambush"
    else
        kind = pool[math.random(#pool)]
    end
    local info = ENCOUNTER_EVENTS[kind]
    return {
        kind = kind,
        name = info.name,
        text = info.text,
        hint = info.hint,
        icon = info.icon,
    }
end

local function ApplyEncounter(kind)
    EnsureFateDB()
    local attrs = NormalizeOpportunityAttrs()
    local repBoost = AP_DB.fate.opportunityRepBoost or 0
    local text, resultKey
    local changes = {}

    if kind == "dice" then
        if math.random() < 0.5 then
            attrs["幸运"] = attrs["幸运"] + 1
            text = "你猜对了，幸运跟着你回来了。"
            resultKey = "win"
            changes[1] = { text = "幸运 +1", negative = false }
        else
            attrs["魅力"] = attrs["魅力"] - 1
            text = "你猜错了，魅力被地精笑了好一阵。"
            resultKey = "lose"
            changes[1] = { text = "魅力 -1", negative = true }
        end
    elseif kind == "panda" then
        if math.random() < 0.5 then
            attrs["幸运"] = attrs["幸运"] + 1
            attrs["魅力"] = attrs["魅力"] + 1
            attrs["勇猛"] = attrs["勇猛"] + 1
            attrs["狡诈"] = attrs["狡诈"] + 1
            text = "他点了点头，你觉得自己整个人都轻了一点。"
            resultKey = "win"
            changes[1] = { text = "全属性 +1", negative = false }
        else
            text = "他摇了摇头，说时机还没到。"
            resultKey = "lose"
        end
    elseif kind == "weapon" then
        AP_DB.fate.durability = math.min(GetDurabilityMax(), (AP_DB.fate.durability or GetDurabilityMax()) + 1)
        text = "你花了些时间修补，耐久稍微回来了一点。"
        resultKey = "done"
        changes[1] = { text = "耐久 +1", negative = false }
    elseif kind == "ambush" then
        repBoost = repBoost - 0.1
        text = "你的专精力量被压制，部族对你的信任也慢了一些。"
        resultKey = "done"
        changes[1] = { text = "声望速度 -10%", negative = true }
    else
        if math.random() < 0.5 then
            repBoost = repBoost + 0.1
            text = "你赶回去帮上了忙，长老在火塘边多看了你一眼。"
            resultKey = "win"
            changes[1] = { text = "声望速度 +10%", negative = false }
        else
            text = "你赶到时已经晚了，好在没有人怪你。"
            resultKey = "lose"
        end
    end

    AP_DB.fate.opportunityAttrs = attrs
    AP_DB.fate.opportunityRepBoost = repBoost
    return text, changes, resultKey
end

local function GetFixedEvent(level, effect)
    EnsureFateDB()
    AP_DB.fate.eventRolls = AP_DB.fate.eventRolls or {}
    local key = tostring(level) .. ":" .. effect
    local cached = AP_DB.fate.eventRolls[key]
    if cached then return cached end

    local ev
    if effect == "encounter" then
        ev = RollEncounterEvent(level)
    else
        ev = PickCrisis()
        ev.icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
    end
    AP_DB.fate.eventRolls[key] = ev
    return ev
end

-- 41~45：单数是「2 个普通 + 1 个奇遇」，双数是「1 个普通 + 2 个不同危机」
local NORMAL_DEFS = {
    rep = { title = "替部族跑腿", hint = "流派声望 +5%", effect = "rep",
            icon = "Interface\\Icons\\INV_Misc_Note_01",
            text = "你替部族跑了一趟远路，回来时长老对你点了点头。" },
    core = { title = "闭门修炼", hint = "核心修炼 +5%", effect = "core",
             icon = "Interface\\Icons\\INV_Misc_Book_09",
             text = "你把自己关起来练了很久，核心技能更顺手了。" },
    attr = { title = "路边的东西", hint = "随机属性 +2", effect = "attr",
             icon = "Interface\\Icons\\INV_Misc_Dice_02",
             text = "你在路边捡到一件说不上来的东西。" },
}
local NORMAL_KEYS = { "rep", "core", "attr" }
local CRISIS_KINDS = { "ogre", "vampire", "werewolf", "rival" }

local function BuildHighLevelOptions(data, level)
    EnsureFateDB()
    AP_DB.fate.eventRolls = AP_DB.fate.eventRolls or {}
    local key = tostring(level) .. ":high"
    local roll = AP_DB.fate.eventRolls[key]
    local odd = (level % 2 == 1)

    if not roll then
        roll = {}
        if odd then
            local a = math.random(#NORMAL_KEYS)
            local b = a
            while b == a do b = math.random(#NORMAL_KEYS) end
            roll.normals = { NORMAL_KEYS[a], NORMAL_KEYS[b] }
            roll.encounter = RollEncounterEvent(level)
        else
            roll.normals = { NORMAL_KEYS[math.random(#NORMAL_KEYS)] }
            local i = math.random(#CRISIS_KINDS)
            local j = i
            while j == i do j = math.random(#CRISIS_KINDS) end
            roll.crises = { MakeCrisis(CRISIS_KINDS[i]), MakeCrisis(CRISIS_KINDS[j]) }
        end
        AP_DB.fate.eventRolls[key] = roll
    end

    local opts = {}
    for _, k in ipairs(roll.normals or {}) do
        local d = NORMAL_DEFS[k]
        table.insert(opts, {
            title = d.title, text = d.text, hint = d.hint,
            effect = d.effect, icon = d.icon,
        })
    end

    if odd then
        local ev = roll.encounter or RollEncounterEvent(level)
        table.insert(opts, {
            title = "奇遇",
            text = "你不知道前方等着什么，只能走进去看看。",
            hint = "随机奇遇",
            effect = "encounter",
            icon = "Interface\\Icons\\INV_Misc_QuestionMark",
            event = ev,
        })
    else
        for _, crisis in ipairs(roll.crises or {}) do
            table.insert(opts, {
                title = crisis.name,
                text = crisis.shortText or crisis.text,
                hint = "战斗判定 · 耐久 -1",
                effect = "crisis",
                icon = crisis.icon or "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                event = crisis,
            })
        end
    end

    return opts
end

local function GetHighestAttribute()
    EnsureFateDB()
    local totals = { ["幸运"] = 0, ["魅力"] = 0, ["勇猛"] = 0, ["狡诈"] = 0 }
    for _, lv in ipairs(MAIN_ATTR_LEVELS) do
        local c = AP_DB.fate.choices[lv]
        if c and c.attributeName then
            totals[c.attributeName] = totals[c.attributeName] + (c.bonus or 0)
        end
    end
    for _, lv in ipairs(SUB_ATTR_LEVELS) do
        local c = AP_DB.fate.choices[lv]
        if c and c.attributeName then
            totals[c.attributeName] = totals[c.attributeName] + (c.bonus or 0)
        end
    end
    if AP_DB.fate.choices[20] then
        for _, lv in ipairs({ 8, 9 }) do
            local c = AP_DB.fate.choices[lv]
            if c and c.attributeName then
                totals[c.attributeName] = totals[c.attributeName] + 5
            end
        end
    end
    if AP_DB.fate.choices[25] then
        for name, v in pairs(totals) do totals[name] = v + 1 end
    end
    local opp = NormalizeOpportunityAttrs()
    for name, v in pairs(totals) do totals[name] = v + (opp[name] or 0) end
    if GetDebuff("heresy") > 0 then
        totals["魅力"] = totals["魅力"] - GetDebuff("heresy")
    end
    if GetDebuff("wound") > 0 then
        local best, bestVal
        for name, v in pairs(totals) do
            if not bestVal or v > bestVal then best, bestVal = name, v end
        end
        if best then totals[best] = totals[best] - GetDebuff("wound") end
    end
    local best, bestVal
    for name, v in pairs(totals) do
        if not bestVal or v > bestVal then best, bestVal = name, v end
    end
    return best or "幸运", totals
end

-- 26~39 里的三选一（声望/修炼）都会带来对应加速；21~24 只加属性。
local CHOICE_BOOST_LEVELS = {
    26, 27, 28, 29, 30, 31, 32, 33, 34, 36, 37, 38, 39, 40,
    41, 42, 43, 44, 45,
}

local function GetFateBoost()
    EnsureFateDB()
    local rep, core = 0, 0
    for _, lv in ipairs(CHOICE_BOOST_LEVELS) do
        local c = AP_DB.fate.choices[lv]
        if c then
            if c.effect == "rep" then
                rep = rep + 0.05
            elseif c.effect == "core" then
                core = core + 0.05
            elseif c.effect == "rep10" then
                rep = rep + 0.10
            elseif c.effect == "core10" then
                core = core + 0.10
            elseif c.effect == "rep15" then
                rep = rep + 0.15
            end
        end
    end
    -- 奇遇/危机对声望和修炼速度的修正
    local oppRep = AP_DB.fate.opportunityRepBoost
    if oppRep then rep = rep + oppRep end
    rep = rep + (AP_DB.fate.extraRepBoost or 0)
    core = core + (AP_DB.fate.extraCoreBoost or 0)
    -- 吸血鬼留下的萎靡：熟练度速度 -10%/层
    core = core - GetDebuff("lethargy") * 0.1
    return rep, core
end
-- 职业流派页要复用这个结果显示“流派声望 / 核心修炼”加成
AP_GetFateBoost = GetFateBoost

-- 流派页显示用：把“抉择/奇遇加速”和“命中注定天赋加速”分开返回。
-- 声望天赋 = 官迷；修炼天赋 = 卷王之王 / 魔法天才。
function AP_GetFateBoostDetail()
    EnsureFateDB()
    local repChoice, coreChoice = 0, 0
    for _, lv in ipairs(CHOICE_BOOST_LEVELS) do
        local c = AP_DB.fate.choices[lv]
        if c then
            if c.effect == "rep" then
                repChoice = repChoice + 0.05
            elseif c.effect == "core" then
                coreChoice = coreChoice + 0.05
            elseif c.effect == "rep10" then
                repChoice = repChoice + 0.10
            elseif c.effect == "core10" then
                coreChoice = coreChoice + 0.10
            elseif c.effect == "rep15" then
                repChoice = repChoice + 0.15
            end
        end
    end
    local repFate = repChoice
        + (AP_DB.fate.opportunityRepBoost or 0)
        + (AP_DB.fate.extraRepBoost or 0)
    local coreFate = coreChoice
        + (AP_DB.fate.extraCoreBoost or 0)
        - GetDebuff("lethargy") * 0.1
    local repTalent = (AP_GetBirthTraitRepBonus and AP_GetBirthTraitRepBonus()) or 0
    local coreTalent = (AP_GetBirthTraitSkillBonus and AP_GetBirthTraitSkillBonus()) or 0
    return {
        rep = { talent = repTalent, fate = repFate, total = repTalent + repFate },
        core = { talent = coreTalent, fate = coreFate, total = coreTalent + coreFate },
    }
end

-- 种族初始属性：只用于设定页「命运抉择」的四属性框，不参与灵魂武器和危机判定。
-- 键用 UnitRace 的英文 token；找不到时再按本地化种族名兜底。
function AP_GetRaceBaseAttributes()
    local localized, token = UnitRace("player")
    local byToken = {
        human    = { ["幸运"] = 3, ["魅力"] = 3, ["勇猛"] = 2, ["狡诈"] = 2 },
        dwarf    = { ["幸运"] = 2, ["魅力"] = 2, ["勇猛"] = 4, ["狡诈"] = 2 },
        nightelf = { ["幸运"] = 3, ["魅力"] = 2, ["勇猛"] = 2, ["狡诈"] = 3 },
        gnome    = { ["幸运"] = 3, ["魅力"] = 2, ["勇猛"] = 1, ["狡诈"] = 4 },
        orc      = { ["幸运"] = 1, ["魅力"] = 2, ["勇猛"] = 5, ["狡诈"] = 2 },
        scourge  = { ["幸运"] = 1, ["魅力"] = 3, ["勇猛"] = 2, ["狡诈"] = 4 },
        undead   = { ["幸运"] = 1, ["魅力"] = 3, ["勇猛"] = 2, ["狡诈"] = 4 },
        tauren   = { ["幸运"] = 2, ["魅力"] = 4, ["勇猛"] = 3, ["狡诈"] = 1 },
        troll    = { ["幸运"] = 2, ["魅力"] = 2, ["勇猛"] = 2, ["狡诈"] = 4 },
        tianyi   = { ["幸运"] = 4, ["魅力"] = 3, ["勇猛"] = 1, ["狡诈"] = 2 },
        skyborn  = { ["幸运"] = 4, ["魅力"] = 3, ["勇猛"] = 1, ["狡诈"] = 2 },
        -- 部分客户端的天裔 raceFile 是 Skyborne
        skyborne = { ["幸运"] = 4, ["魅力"] = 3, ["勇猛"] = 1, ["狡诈"] = 2 },
    }
    local byName = {
        ["人类"] = byToken.human,
        ["矮人"] = byToken.dwarf,
        ["暗夜精灵"] = byToken.nightelf,
        ["侏儒"] = byToken.gnome,
        ["兽人"] = byToken.orc,
        ["亡灵"] = byToken.scourge,
        ["被遗忘者"] = byToken.scourge,
        ["牛头人"] = byToken.tauren,
        ["巨魔"] = byToken.troll,
        ["天裔"] = byToken.tianyi,
        ["Skyborne"] = byToken.tianyi,
        ["skyborne"] = byToken.tianyi,
    }
    local key = type(token) == "string" and token:lower() or ""
    return byToken[key] or (localized and byName[localized]) or
        { ["幸运"] = 2, ["魅力"] = 3, ["勇猛"] = 3, ["狡诈"] = 2 }
end

-- ==========================================
-- D&D 九宫格阵营：流派默认四维加成 + 阵营判定
-- ==========================================
-- 这里的加成只是“流派给人的第一印象”，只进设定页雷达图；
-- 灵魂武器、危机判定、武器属性行都不读取它。
-- 兼修不叠加：只按当前主流派 currentFaction / 第五年记录的 faction 取一份。
local FATE_FACTION_ATTR_BONUS = {
    -- 德鲁伊
    Cenarius      = { ["魅力"] = 2, ["勇猛"] = 1, ["幸运"] = 1 },
    Runetotem     = { ["勇猛"] = 2, ["魅力"] = 1, ["幸运"] = 1 },
    Loa           = { ["幸运"] = 2, ["狡诈"] = 1, ["勇猛"] = 1 },
    Nightclaw     = { ["幸运"] = 2, ["勇猛"] = 1, ["魅力"] = 1 },
    -- 圣骑士
    SilverHand    = { ["勇猛"] = 2, ["魅力"] = 2 },
    Sunwalker     = { ["勇猛"] = 2, ["魅力"] = 1, ["幸运"] = 1 },
    UndeadPaladin = { ["勇猛"] = 3, ["狡诈"] = 1 },
    LoneOath      = { ["幸运"] = 2, ["勇猛"] = 1, ["魅力"] = 1 },
    -- 牧师
    HolyChurch    = { ["魅力"] = 3, ["勇猛"] = 1 },
    MoonPriestess = { ["魅力"] = 2, ["勇猛"] = 2 },
    ShadowPriest  = { ["狡诈"] = 4, ["勇猛"] = 2 },
    VoodooPriest  = { ["狡诈"] = 3, ["幸运"] = 1 },
    VoidMonastery = { ["幸运"] = 1, ["魅力"] = 1, ["勇猛"] = 1, ["狡诈"] = 1 },
    -- 术士
    StandardWarlock = { ["狡诈"] = 2, ["魅力"] = 1, ["幸运"] = 1 },
    Necromancer     = { ["狡诈"] = 4, ["勇猛"] = 2 },
    ShadowCouncil   = { ["狡诈"] = 3, ["勇猛"] = 1 },
    SuccubusFan     = { ["狡诈"] = 4, ["勇猛"] = 2 },
    LegionCultist   = { ["狡诈"] = 4, ["勇猛"] = 2 },
    ShadowCabalist  = { ["狡诈"] = 3, ["魅力"] = 2, ["幸运"] = 1 },
    FelTechnician   = { ["狡诈"] = 2, ["幸运"] = 2, ["勇猛"] = 2 },
    -- 法师
    StandardMage     = { ["勇猛"] = 3, ["狡诈"] = 1 },
    VioletEye        = { ["幸运"] = 1, ["魅力"] = 1, ["勇猛"] = 1, ["狡诈"] = 1 },
    TirisfalGuardian = { ["魅力"] = 3, ["勇猛"] = 1 },
    Magister         = { ["魅力"] = 2, ["狡诈"] = 1, ["勇猛"] = 1 },
    WildMage         = { ["幸运"] = 3, ["狡诈"] = 1 },
    MercenaryMage    = { ["幸运"] = 1, ["魅力"] = 1, ["勇猛"] = 1, ["狡诈"] = 1 },
    -- 战士
    StandardWarrior  = { ["勇猛"] = 2, ["魅力"] = 1, ["幸运"] = 1 },
    HordeWarrior     = { ["勇猛"] = 3, ["狡诈"] = 1 },
    MercenaryWarrior = { ["幸运"] = 1, ["魅力"] = 1, ["勇猛"] = 1, ["狡诈"] = 1 },
    TavernBrawler    = { ["幸运"] = 2, ["勇猛"] = 2, ["狡诈"] = 1 },
    -- 潜行者
    SI7         = { ["勇猛"] = 3, ["狡诈"] = 1 },
    Uncrowned   = { ["狡诈"] = 2, ["幸运"] = 2 },
    Pirate      = { ["幸运"] = 3, ["狡诈"] = 1 },
    Scoundrel   = { ["狡诈"] = 3, ["幸运"] = 1 },
    -- 猎人
    Ranger      = { ["幸运"] = 2, ["勇猛"] = 1, ["魅力"] = 1 },
    Rifleman    = { ["勇猛"] = 3, ["狡诈"] = 1 },
    ShadowHunter = { ["幸运"] = 2, ["狡诈"] = 1, ["勇猛"] = 1 },
    WildHunter  = { ["幸运"] = 1, ["勇猛"] = 2, ["魅力"] = 1 },
    Sentinel    = { ["勇猛"] = 2, ["魅力"] = 1, ["幸运"] = 1 },
    -- 萨满祭司
    StandardShaman = { ["魅力"] = 2, ["勇猛"] = 1, ["幸运"] = 1 },
    EarthenRing    = { ["幸运"] = 1, ["魅力"] = 1, ["勇猛"] = 1, ["狡诈"] = 1 },
    SpiritWalker   = { ["魅力"] = 2, ["勇猛"] = 1, ["幸运"] = 1 },
    ShamanPriest   = { ["勇猛"] = 3, ["狡诈"] = 1 },
    WitchDoctor    = { ["狡诈"] = 2, ["幸运"] = 1, ["魅力"] = 1 },
    Wildhammer     = { ["勇猛"] = 2, ["幸运"] = 1, ["魅力"] = 1 },
    Windspeaker    = { ["幸运"] = 2, ["魅力"] = 1, ["狡诈"] = 1 },
}

-- 隐藏秩序标签：只参与“守序 / 混乱”判定，不显示在雷达图上。
-- 正数 = 天生更守序；负数 = 天生更混乱。
local FATE_FACTION_ORDER_TAG = {
    SilverHand = 8, Sunwalker = 8, UndeadPaladin = 8,
    MoonPriestess = 8, StandardMage = 8, StandardWarrior = 8,
    HordeWarrior = 8, SI7 = 8, Rifleman = 8, Sentinel = 8,
    ShamanPriest = 8, ShadowCouncil = 8, LegionCultist = 8,
    LoneOath = -4, VoodooPriest = -4, WildMage = -4, TavernBrawler = -4,
    Uncrowned = -4, Pirate = -4, Scoundrel = -4, Ranger = -4,
    WildHunter = -4, WitchDoctor = -4, Wildhammer = -4,
    ShadowCabalist = -4, FelTechnician = -4, VoidMonastery = 4,
}

-- 九宫格文案：name 是阵营全名，title 是框里显示的短称号。
-- color 同时用于框体描边和文字；desc 是鼠标提示里的解释，rp 是举例。
local FATE_ALIGNMENTS = {
    LG = { name = "守序善良", title = "盲信之盾",
           color = { 0.72, 0.55, 0.16 },
           desc = "你相信荣誉、誓言与秩序能让世界变好。保护弱者在你眼里是义务，不是可选项。",
           chronicle = [[在那个瘟疫与泥泞交织的灾厄纪元，秩序是唯一尚未崩塌的信仰。
{Player} 将古老的教条刻入骨髓，视律法为神明降下的冰冷锁链。
{Player} 身披生锈的甲胄，行走在疯癫与绝望的荒原，将庇护弱者视为必须用血偿还的债务。
为了维系那可悲的正义，{Player} 甚至不惜将刀刃对准本该拯救的同胞。
{Player} 早已遗忘仁慈的真正含义，只知道用绝对盲从的牺牲，去填补这千疮百孔的世界。
泥沼中燃尽的残烛，以近乎残忍的执念，徒劳地对抗着无穷无尽的无序深渊。
圣火燃烧，审判异端，哪怕被灼伤的永远是自己干瘪的双手。
绝不妥协，绝不宽恕，因为哪怕是一丝怜悯，都足以让整个王国倾覆。
{Player} 所行的义，是一座用无数白骨砌成的冰冷高塔。
愿那残缺的虚空中，能看见这面无坚不摧的盲信之盾。]],
           rp = "圣武士、白银之手、烈日行者" },
    NG = { name = "中立善良", title = "腐土中的悲悯",
           color = { 0.28, 0.55, 0.28 },
           desc = "你愿意帮人，但不想被规矩或阵营绑住。尽力而为，也量力而行。",
           chronicle = [[没有法典的约束，也缺乏颠覆一切的疯狂，只是在腐烂的大地上蹒跚前行。
{Player} 倾听病态生灵的微弱喘息，医治那些被权贵抛弃的伤者。
不加入任何狂热的教派，也不高举正义的战旗。
{Player} 深知这些受助的生命终将再次化作泥土，但这不妨碍此刻的施救。
这是一种没有颂歌的善举，如同荒野中无人问津的野草。
在无尽的瘟疫中，{Player} 只将一口干净的清水递给濒死之人。
不为了虚无的神明，只为了残存于血肉中的一丝本能。
{Player} 游荡在黑白交界之地，任由污泥染满衣摆。
在吃人的黑夜里，点燃一盏随时会被风吹灭的微弱孤灯。
这就是 {Player} 对抗这荒谬世界的唯一方式。]],
           rp = "好医生、向导、圣光牧师、塞纳里奥" },
    CG = { name = "混乱善良", title = "断头台的野狗",
           color = { 0.20, 0.52, 0.42 },
           desc = "你乐于助人，却从不按套路出牌。规矩只守你心里那一条。",
           chronicle = [[法度与王权早已腐烂生蛆，而 {Player} 选择了用屠刀回应这堕落的时代。
{Player} 不遵循任何章程，只听从粗鄙而暴烈的良知。
游走于绞刑架与贫民窟之间，将贵族的头颅割下喂给野狗。
那些被称为“正义”的教条，在 {Player} 眼中不过是压迫者的遮羞布。
手段残忍且暴虐，却让弱者在阴沟里得以苟延残喘。
{Player} 是教廷通缉名单上的恶徒，却是荒野中被诅咒者唯一的救赎。
不祈求宽恕，也不在乎灵魂的救赎，只是用鲜血去涂抹这荒谬的世道。
规矩只守心里那一条，而那条规矩往往沾满鲜血。
在无序的狂潮中，{Player} 是一把不受控制的利刃，专刺向高塔上的伪善者。
直到流尽最后一滴血，这荒诞的正义才算终结。]],
           rp = "游侠、独行誓者、夜爪德鲁伊" },
    LN = { name = "守序中立", title = "冰冷的提线人",
           color = { 0.26, 0.42, 0.70 },
           desc = "你只认合同、军规和流程。对错先放一边，程序必须走完。",
           chronicle = [[既然世界注定走向毁灭，那不如让所有事物都在条理与契约中运转。
{Player} 不关心善恶，只关注一切是否合乎规章制度的运转。
生与死在 {Player} 眼中不过是羊皮纸上的数据，签字、盖章，然后执行。
在灾厄的狂潮中，{Player} 是那座最严密、也最死气沉沉的堡垒。
从不被情感左右，哪怕面对至亲的求救，只要不符合流程，也会被冷酷地拒之门外。
{Player} 是维系这个疯狂世界最后一丝理智的齿轮，即便这齿轮早已锈迹斑斑。
用冰冷的锁链将所有不可控的因素束缚。
无需赞美，也拒绝怜悯，只有绝对理性的契约，才是不朽的基石。
{Player} 永远站在风暴之外，冷眼旁观着时代的倾覆。
规矩必须走完，哪怕代价是整个世界。]],
           rp = "军情七处、肯瑞托学者、哨兵" },
    NN = { name = "绝对中立", title = "荒野的枯木",
           color = { 0.42, 0.40, 0.36 },
           desc = "四维越平衡，你越懒得站队。事不关己，高高挂起；打工而已，别太认真。",
           chronicle = [[火焰席卷了村庄，神明在云端发出咆哮，而 {Player} 只是在角落静静地看着。
不加入任何阵营的狂欢，也不为任何一方的陨落而悲泣。
{Player} 如同荒野中一棵枯死的树，既不为旅人遮阴，也不阻挡风暴的降临。
万物皆有其生灭的规律，{Player} 只是这条大河中随波逐流的一粒沙。
没有信仰，没有誓言，只有本能的呼吸与存活。
无论是教廷的钟声还是邪教徒的嘶吼，都无法在 {Player} 枯竭的眼眸中激起半点涟漪。
在这个疯狂的纪元，不参与，便是最大的抗争。
{Player} 不在乎历史的车轮碾向何方，只在乎今晚能否有避雨之所。
天地不仁，而 {Player} 只是顺应这残酷的自然法则。
在无尽的轮回中，化作最无情、也最自由的尘埃。]],
           rp = "大地之环、自由佣兵、雇佣兵法师" },
    CN = { name = "混乱中立", title = "瘟疫中的赌徒",
           color = { 0.52, 0.35, 0.68 },
           desc = "运气和狡诈是你的航海图。天下越乱，你越有活路。",
           chronicle = [[没有什么是永恒的，除了变化本身与未知的死亡。
{Player} 将命运掷向那盘满是鲜血的骰子，赌注是自己的性命。
不服从教条的束缚，也不屑于道德的定义。
{Player} 在废墟中搜寻财富，在乱军之中寻找生机。
无论神明的教条还是恶魔的契约，在 {Player} 眼中都不如一枚金币来得真实。
在混乱的秩序中如鱼得水，用狡诈和运气骗过死神一次又一次的收割。
{Player} 是一团无法被定义的火焰，谁试图掌控，便会被灼伤。
在这个烂透了的世道，只有自己的直觉和好运才是真实的存在。
踩着别人的尸体向上爬，或者被别人踩在脚下。
{Player} 的航海图上，没有港湾，只有下一场风暴。]],
           rp = "血帆海盗、酒馆打手、流浪奥术师" },
    LE = { name = "守序邪恶", title = "镀金的刽子手",
           color = { 0.52, 0.12, 0.10 },
           desc = "你坏得很有条理：有编制、有章程、有自己的规矩。为了力量，灵魂也可以开发票。",
           chronicle = [[鲜血灌溉了权力的根基，而 {Player} 正是那个手握灌溉权的执权者。
用最严苛的律法、最冠冕堂皇的教义，将勒索与压榨粉饰为神圣的职责。
{Player} 是腐败的当权者，用编制与章程，把整个世界变成一个巨大的屠宰场。
不为此感到愧疚，因为所有的牺牲都是为了维持那高贵的秩序。
哪怕灵魂被邪能污染，只要能将利益最大化，也会毫不犹豫地与深渊交易。
{Player} 的辞典里没有仁慈，只有等价交换与铁血手腕。
在尸骨堆砌的王座上，审视着那些在泥潭中挣扎的卑微蝼蚁。
制定规则的人，永远享受规则带来的献祭。
{Player} 的坏是有条理的，是有编制的，是连深渊都惊叹的严谨。
用最体面的方式，收割最无辜的灵魂。]],
           rp = "暗影议会、军团信徒" },
    NE = { name = "中立邪恶", title = "食腐的鬣狗",
           color = { 0.42, 0.16, 0.40 },
           desc = "你没有立场，只有报价。钱给够，什么都干；良心？那是什么价位？",
           chronicle = [[当火焰吞噬房屋时，{Player} 只想从灰烬中刨出未燃尽的金币。
没有阵营，没有信仰，只有一张冷酷的价目表。
他人眼中的灾难，是 {Player} 眼中绝佳的商机；他人的绝望，是谈判的筹码。
只要报酬足够丰厚，无论是拯救无辜的孩童，还是割断恩人的咽喉，都可以毫不犹豫地执行。
在这片尸体堆积的荒野上，{Player} 就像一只嗅着血腥味而行的食腐鬣狗。
世人的咒骂犹如风过耳畔，毕竟在这个地狱里，善良换不来一块发霉的面包。
{Player} 的刀刃永远指向利益最丰厚的那一边。
不关心恶魔的阴谋，也不在乎王国的覆灭，只关心自己的口袋。
将最后一点活人的体面，踩在泥泞的靴子底下。
在绝对的自私中，{Player} 活得比任何人都长久。]],
           rp = "死灵法师、魅魔常客、遗忘之影" },
    CE = { name = "混乱邪恶", title = "剥皮者的狂欢",
           color = { 0.62, 0.08, 0.08 },
           desc = "规则、承诺、人命，在你眼里都不值一提。你不是不在乎后果，你根本不等后果。",
           chronicle = [[星辰在头顶碎裂，规则在脚下崩塌，而 {Player} 在这乱世中纵情狂舞。
没有理由，没有目的，仅仅是为了将一切美好撕成碎片而行动。
{Player} 不制定任何计划，因为心中那团狂暴的业火足以将眼前所有的生命烧成灰烬。
当浓雾遮蔽理智时，对鲜血的渴望将驱使 {Player} 去收割一切能呼吸的活物。
屠戮、剥皮、燃烧，如同深渊中爬出的邪魔，用最残忍的手段去嘲弄文明与良知。
没人能预言 {Player} 会在这片大地上留下怎样的悲惨印记。
规则、承诺、人命，皆如草芥般微不足道。
{Player} 不在乎后果，因为根本不等后果发生，一切便已化为火海。
在毁灭的盛宴中，仅有那癫狂的尖笑，在死寂的废墟上空回荡。
世界本就是一场充满血肉的荒诞剧，而 {Player} 只是扯断了最后的提线。]],
           rp = "无耻混蛋、巫毒祭司" },
}

-- 阵营判定：返回 LG / NG / CG / LN / NN / CN / LE / NE / CE。
-- 思路沿用“占比”判定：
--   道德轴：善良方 = 魅力 + 勇猛，邪恶方 = 狡诈；
--   秩序轴：守序方 = 勇猛 + 流派隐藏标签，混乱方 = 幸运 + 狡诈。
-- 阈值给善良方留了余量，因为善良方天然有两项属性、邪恶方只有一项。
local function GetFateAlignment(totals)
    local luck    = math.max(0, totals["幸运"] or 0)
    local charm   = math.max(0, totals["魅力"] or 0)
    local bravery = math.max(0, totals["勇猛"] or 0)
    local cunning = math.max(0, totals["狡诈"] or 0)
    local total = luck + charm + bravery + cunning

    -- 天残 / 四维全 0：直接绝对中立。
    if total < 1 then return "NN" end

    -- 四维极度平衡（最高和最低相差不超过 1）：也是绝对中立。
    local hi = math.max(luck, charm, bravery, cunning)
    local lo = math.min(luck, charm, bravery, cunning)
    if hi - lo <= 1 then return "NN" end

    -- 道德轴：只在“善良方 vs 邪恶方”之间算占比。
    local moralTotal = charm + bravery + cunning
    local goodRatio = moralTotal > 0 and (charm + bravery) / moralTotal or 0.5
    local moral
    if goodRatio >= 0.75 then
        moral = "G"
    elseif goodRatio <= 0.55 then
        moral = "E"
    else
        moral = "N"
    end

    -- 秩序轴：守序方 vs 混乱方。
    local fate = AP_DB and AP_DB.fate
    local factionID = (fate and fate.choices and fate.choices[5] and fate.choices[5].faction)
        or (AP_DB and AP_DB.flavor and AP_DB.flavor.currentFaction)
    local orderTag = factionID and FATE_FACTION_ORDER_TAG[factionID] or 0
    local lawful = math.max(0, bravery + orderTag)
    local chaotic = luck + cunning
    local orderTotal = lawful + chaotic
    local order
    if orderTotal <= 0 then
        order = "N"
    else
        local lawfulRatio = lawful / orderTotal
        if lawfulRatio >= 0.54 then
            order = "L"
        elseif lawfulRatio <= 0.30 then
            order = "C"
        else
            order = "N"
        end
    end

    return order .. moral
end

-- 书页主题的映射规则：善良阵营用「善良」书，邪恶阵营用「邪恶」书，其余用「中立」书。
local function ThemeKeyForAlignment(alignKey)
    if alignKey == "LG" or alignKey == "NG" or alignKey == "CG" then return "good" end
    if alignKey == "LE" or alignKey == "NE" or alignKey == "CE" then return "evil" end
    return "neutral"
end

-- 把书页主题同步成当前九宫格阵营。
-- 普通玩家没有手动切换入口，主题完全由阵营决定；
-- 调试身份（/AP nuliai）下先不覆盖，方便用设定页按钮预览三套书图。
-- 还没有完成 30 级阵营奇遇时，统一回到中立。
function AP_SyncAlignmentTheme(totals)
    if not (AP_DB and AP_DB.fate) then return end
    if AP_DB.fate.nuliai then return end
    local hasAlign = AP_DB.fate.choices and AP_DB.fate.choices[30] ~= nil
    local themeKey = "neutral"
    if hasAlign then
        totals = totals or AP_GetFateAttributeTotals(true)
        themeKey = ThemeKeyForAlignment(GetFateAlignment(totals))
    end
    if AP_ApplyTheme then AP_ApplyTheme(themeKey) end
end

-- 命运抉择属性总值的统一计算。
-- includeBase=false 时保持灵魂武器原来的“只算抉择加成”行为；
-- includeBase=true 时额外加上种族初始值，供设定页四属性框使用。
function AP_GetFateAttributeTotals(includeBase, weaponOnly)
    EnsureFateDB()
    local totals, order, isMain = {}, {}, {}
    local mainPicks = {}

    for _, lv in ipairs(MAIN_ATTR_LEVELS) do
        local c = AP_DB.fate.choices[lv]
        if c and c.attributeName and (c.bonus or 0) > 0 then
            local name = c.attributeName
            -- 8、9 级主属性属于人物本身，雷达图已经显示；
            -- 灵魂武器只统计武器解锁（10 级）之后的加点，weaponOnly 时不重复加。
            if not weaponOnly then
                if not totals[name] then
                    totals[name] = 0
                    table.insert(order, name)
                end
                totals[name] = totals[name] + c.bonus
            end
            isMain[name] = true
            table.insert(mainPicks, name)
        end
    end

    for _, lv in ipairs(SUB_ATTR_LEVELS) do
        local c = AP_DB.fate.choices[lv]
        if c and c.attributeName and (c.bonus or 0) > 0 then
            local name = c.attributeName
            if not totals[name] then
                totals[name] = 0
                table.insert(order, name)
            end
            totals[name] = totals[name] + c.bonus
        end
    end

    if AP_DB.fate.choices[20] then
        for _, name in ipairs(mainPicks) do
            -- weaponOnly 时主属性可能还没进 totals（8、9 级没算），这里补一个 0 条目
            if not totals[name] then
                totals[name] = 0
                table.insert(order, name)
            end
            totals[name] = totals[name] + 5
        end
        for name, value in pairs(totals) do
            if not isMain[name] then
                totals[name] = value + 1
            end
        end
    end

    -- 25 级奇遇：全属性各 +1
    if AP_DB.fate.choices[25] then
        for name, value in pairs(totals) do
            totals[name] = value + 1
        end
    end

    -- 武器觉醒四选一带来的额外属性（+2）
    local awaken = AP_DB.fate.weaponAwaken
    if awaken and awaken.stage == "done" and awaken.awaken and awaken.awaken.attribute then
        local name = ATTRIBUTE_NAMES[awaken.awaken.attribute] or awaken.awaken.attribute
        if not totals[name] then
            totals[name] = 0
            table.insert(order, name)
        end
        totals[name] = totals[name] + (awaken.awaken.bonus or 2)
    end

    -- 30 级奇遇带来的属性修正（可能为负）
    local opp = NormalizeOpportunityAttrs()
    for _, name in ipairs(order) do
        local delta = opp[name] or 0
        if delta ~= 0 then
            totals[name] = totals[name] + delta
        end
    end

    -- 危机留下的 Debuff：异端扣魅力，重伤扣最高属性
    local debuffs = AP_DB.fate.debuffs
    if debuffs then
        if (debuffs.heresy or 0) > 0 and totals["魅力"] then
            totals["魅力"] = totals["魅力"] - debuffs.heresy
        end
        if (debuffs.wound or 0) > 0 then
            local best
            for _, name in ipairs(order) do
                if not best or totals[name] > totals[best] then best = name end
            end
            if best then totals[best] = totals[best] - debuffs.wound end
        end
    end

    local base
    if includeBase then
        local trait = AP_GetBirthTrait and AP_GetBirthTrait()
        local zeroBase = trait and trait.crippled
        if zeroBase then
            base = { ["幸运"] = 0, ["魅力"] = 0, ["勇猛"] = 0, ["狡诈"] = 0 }
        else
            base = AP_GetRaceBaseAttributes()
        end

        -- 资质自带的四维加成（只进雷达图）
        if trait and trait.attr then
            for name, value in pairs(trait.attr) do
                totals[name] = (totals[name] or 0) + value
            end
        end

        -- 第二命中注定的四维加成
        local secondTrait = AP_GetSecondBirthTrait and AP_GetSecondBirthTrait()
        if secondTrait and secondTrait.attr then
            for name, value in pairs(secondTrait.attr) do
                totals[name] = (totals[name] or 0) + value
            end
        end

        -- 大器晚成：40 级时，把非主属性的另外两项各 +5。
        if trait and trait.latebloom and (UnitLevel("player") or 0) >= 40 then
            local mainSet = {}
            local mainCount = 0
            for _, lv in ipairs({ 8, 9 }) do
                local c = AP_DB.fate.choices[lv]
                local name = c and c.attributeName
                if name and not mainSet[name] then
                    mainSet[name] = true
                    mainCount = mainCount + 1
                end
            end
            -- 主属性不足两个时，用当前最高的属性补齐
            if mainCount < 2 then
                local candidates = {}
                for _, name in ipairs({ "幸运", "魅力", "勇猛", "狡诈" }) do
                    if not mainSet[name] then
                        candidates[#candidates + 1] = { name = name, value = totals[name] or 0 }
                    end
                end
                table.sort(candidates, function(a, b) return a.value > b.value end)
                for i = 1, math.min(2 - mainCount, #candidates) do
                    mainSet[candidates[i].name] = true
                end
            end
            for _, name in ipairs({ "幸运", "魅力", "勇猛", "狡诈" }) do
                if not mainSet[name] then
                    totals[name] = (totals[name] or 0) + 5
                end
            end
        end

        for name, value in pairs(base) do
            totals[name] = (totals[name] or 0) + value
        end

        -- 流派默认加成：只进设定页雷达图，不参与灵魂武器和危机判定。
        -- 兼修不叠加，只取当前主流派（第五年记录优先，其次 currentFaction）。
        local factionID = (AP_DB.fate.choices[5] and AP_DB.fate.choices[5].faction)
            or (AP_DB.flavor and AP_DB.flavor.currentFaction)
        local factionBonus = factionID and FATE_FACTION_ATTR_BONUS[factionID]
        if factionBonus then
            for name, value in pairs(factionBonus) do
                totals[name] = (totals[name] or 0) + value
            end
        end
    end
    return totals, order, base
end

local function GetWeaponAttributeLines()
    -- 灵魂武器只显示武器解锁（10 级）之后通过命运抉择加的点数；
    -- 8、9 级主属性归人物的雷达图，不重复加到武器上。
    local totals, order = AP_GetFateAttributeTotals(false, true)

    -- 第 1、2 条属性跟随品质；第 3 条浮动属性绿色；第 4 条起白色
    local qualityColor
    if AP_DB.fate.choices[35] then
        qualityColor = "|cff0070dd"
    elseif AP_DB.fate.choices[25] then
        qualityColor = "|cff1eff00"
    else
        qualityColor = "|cffffffff"
    end

    local lines = {}
    for index, name in ipairs(order) do
        local color
        if index <= 2 then
            color = qualityColor
        elseif index == 3 then
            color = "|cff1eff00"
        else
            color = "|cffffffff"
        end
        table.insert(lines, color .. name .. " +" .. totals[name] .. "|r")
    end

    -- 20 级奇遇：核心技能 +1，橙色，和属性之间空一行。
    -- 名字和「核心奥义 / 称谓典籍」用同一套规则：
    --   15 级改过名 → 玩家取的新名字；否则 → 当前流派在称谓典籍里的称呼。
    if AP_DB.fate.choices[20] then
        local coreName = "技能"
        local spot = AP_DB.spotlight
        local official = spot and spot.coreSpell or ""
        if AP_Spotlight and AP_Spotlight.GetCoreDisplayLabel then
            local label = AP_Spotlight.GetCoreDisplayLabel(official, official)
            if label and label ~= "" then coreName = label end
        elseif spot then
            -- 兼容旧加载顺序：拿不到 Spotlight 时退回存档里的名字
            if spot.coreAlias and spot.coreAlias ~= "" then
                coreName = spot.coreAlias
            elseif official ~= "" then
                coreName = official
            end
        end
        table.insert(lines, "")
        table.insert(lines, "|cffff8000核心·" .. coreName .. " +1|r")
        -- 第 40 年抉择完成后：核心行下一行居左显示一个空心星（升星）。
        if AP_DB.fate.choices and AP_DB.fate.choices[40] then
            table.insert(lines, "☆")
        end
    end

    -- 武器觉醒后的词条
    local awaken = AP_DB.fate.weaponAwaken
    if awaken and awaken.stage == "done" and awaken.awaken and awaken.awaken.text then
        table.insert(lines, "|cff4fa3ff" .. awaken.awaken.text .. "|r")
    end

    return lines
end

-- 攻击力随角色等级缓慢增长：15 + 等级的一半
local function GetWeaponAttack()
    local level = UnitLevel("player") or 1
    local attack = 15 + math.floor(level * 0.5)
    return math.max(1, attack)
end

-- 武器名：10~19 灰，20~34 白，35 起蓝
local function GetWeaponNameColor()
    EnsureFateDB()
    if AP_DB.fate.choices[35] then return 0, 0.44, 0.87 end
    if AP_DB.fate.choices[25] then return 0.12, 1, 0 end
    if AP_DB.fate.choices[20] then return 1, 1, 1 end
    return 0.62, 0.62, 0.62
end

-- 署名：灰/白/绿还是玩家吐槽；35 级蓝品质换成职业配置里的名人台词
local function GetWeaponSignature()
    EnsureFateDB()
    local C = GetClassConfig()
    local w = AP_DB.fate.weapon
    local faction = w and w.faction or GetPlayerFaction()

    if AP_DB.fate.choices[35] and C then
        local quotes = C.legendQuotes or {}
        local q = quotes[faction] or quotes[C.order[1]]
        if q then return q.text, q.author, 14 end
    end

    local quote
    if AP_DB.fate.choices[25] then
        quote = "看来它还想再陪我走一段"
    elseif AP_DB.fate.choices[20] then
        quote = "居然越用越顺手"
    else
        quote = "这破玩意能用吗"
    end
    return quote, (w and w.owner) or "", 18
end

-- 第十年的武器数据：按 5 级流派取名字与描述，属性走统一的神器汇总。
-- 攻击力先给一个基础值，等神器系统实装后再细调。
local function BuildWeapon()
    EnsureFateDB()
    local C = GetClassConfig()
    if not C then return nil end
    local faction = (AP_DB.fate.choices[5] and AP_DB.fate.choices[5].faction)
        or (AP_DB.flavor and AP_DB.flavor.currentFaction)
        or GetPlayerFaction()
    local info = C.weapons[faction]
    -- 存档里可能残留别的职业的流派 id（比如换了角色或旧版本存档），
    -- 找不到就退回本职业的第一个流派，避免武器页空白。
    if not info then
        faction = C.order[1]
        info = C.weapons[faction]
    end
    if not info then return nil end

    local attrLines = GetWeaponAttributeLines()

    -- 把第一年选的那段过去接进第十年的故事里
    local originTitle = (AP_DB.fate.choices[1] and AP_DB.fate.choices[1].title) or "出身"
    local storyTemplate = C.weaponStories[faction] or C.weaponStories[C.order[1]]
    local story = string.format(storyTemplate, originTitle, info.name)

    return {
        faction = faction,
        icon = C.weaponIcons[faction] or C.weaponIcons[C.order[1]],
        name = info.name,
        type = info.type or "武器",
        desc = info.desc,
        story = story,
        attack = 15,
        attributes = attrLines,
        owner = UnitName("player") or "",
        time = time(),
    }
end

-- 2/5 级弹窗的流派顺序来自各职业配置里的 order，
-- 这里不再写死德鲁伊的四个流派。

-- 把 2 级文本里的占位符换成玩家实际种族名。
local function ReplaceRaceToken(text)
    local raceName = UnitRace("player")
    return (text or ""):gsub("（你的种族）", raceName or "你的种族")
end

-- 2 级：四个流派各一张卡。选本族显示“默认种族”文本，选他族显示“非默认种族”文本。
local function BuildHometownOptions(data)
    local C = GetClassConfig()
    if not C then return {} end
    local playerDefault = GetPlayerFaction()
    local options = {}
    for _, id in ipairs(C.order) do
        local info = data.factions[id]
        -- 天残：只能看到中立流派
        if info and (not (AP_IsCrippledTrait and AP_IsCrippledTrait()) or AP_IsNeutralFactionID(id)) then
            local isHome = (id == playerDefault)
            table.insert(options, {
                title = info.title,
                icon = info.icon,
                text = isHome and info.textHome or ReplaceRaceToken(info.textOutsider),
                faction = id,
                isHome = isHome,
            })
        end
    end
    return options
end

-- 5 级：每个流派各一张卡。本族默认和第二故乡都正常，其余标记为异类。
local function BuildFactionOptions(data)
    EnsureFateDB()
    local C = GetClassConfig()
    if not C then return {} end
    local playerDefault = GetPlayerFaction()
    local hometown = (AP_DB.fate.choices[2] and AP_DB.fate.choices[2].faction) or playerDefault
    local options = {}
    for _, id in ipairs(C.order) do
        local info = data.factions[id]
        -- 天残：只能看到中立流派
        if info and (not (AP_IsCrippledTrait and AP_IsCrippledTrait()) or AP_IsNeutralFactionID(id)) then
            local alien = (id ~= playerDefault and id ~= hometown)
            local text = info.text or ""
            if alien and info.alienText then
                text = text .. "\n\n" .. info.alienText
            end
            table.insert(options, {
                title = info.title,
                icon = info.icon,
                text = text,
                faction = id,
                alien = alien,
            })
        end
    end
    return options
end

-- ==========================================
-- 2. 书页：左页灵魂武器占位，右页抉择历史
-- 抉择记录已经从主书第四页搬到「设定 → 命运抉择」子页；
-- 主书第四页改名「灵魂武器」，右页留空，只保留左页的武器内容。
-- ==========================================
local leftPage = panel.LeftPage
local rightPage = AP_FateSettingsPage or panel.RightPage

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

local weaponPageTitle = NewPageTitle(leftPage, AP_L["FATE_WEAPON_TITLE"])
-- 标题往下让半行，给顶部圆环留空间
weaponPageTitle:SetPoint("TOP", leftPage, "TOP", 0, -32)

-- 灵魂武器右页：武器觉醒任务进度（默认隐藏）
-- 整块包进 IIFE，避免 Fate.lua 主函数超过 Lua 5.1 的 200 个 local。
;(function()
local weaponQuestPage = panel.RightPage
local weaponQuestPageTitle = weaponQuestPage:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
-- 与左页「灵魂武器」标题同一水平线；水平对齐到任务条中心（任务条左边缘 2、宽 370）
weaponQuestPageTitle:SetPoint("TOP", weaponQuestPage, "TOP", -13, -32)
weaponQuestPageTitle:SetFont(weaponQuestPageTitle:GetFont(), 22, "OUTLINE")
AP_Theme.Paint(weaponQuestPageTitle, "accent")
weaponQuestPageTitle:SetText("任务一览")
weaponQuestPageTitle:Hide()

-- 任务条目：图标 + 标题/描述 + 进度条 + 右侧按钮
local weaponQuestRow = CreateFrame("Frame", nil, weaponQuestPage, "BackdropTemplate")
weaponQuestRow:SetSize(370, 90)
weaponQuestRow:SetPoint("TOPLEFT", weaponQuestPage, "TOPLEFT", 2, -64)
weaponQuestRow:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
weaponQuestRow:SetBackdropColor(0.96, 0.88, 0.66, 0.95)
weaponQuestRow:SetBackdropBorderColor(0.55, 0.38, 0.18, 1)
weaponQuestRow:EnableMouse(true)
weaponQuestRow:Hide()

local weaponQuestRowIconFrame = CreateFrame("Frame", nil, weaponQuestRow, "BackdropTemplate")
weaponQuestRowIconFrame:SetSize(58, 58)
weaponQuestRowIconFrame:SetPoint("TOPLEFT", 10, -10)
weaponQuestRowIconFrame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 8,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
weaponQuestRowIconFrame:SetBackdropColor(0.20, 0.16, 0.10, 1)
weaponQuestRowIconFrame:SetBackdropBorderColor(0.55, 0.38, 0.18, 1)

local weaponQuestRowIcon = weaponQuestRowIconFrame:CreateTexture(nil, "ARTWORK")
weaponQuestRowIcon:SetPoint("TOPLEFT", 4, -4)
weaponQuestRowIcon:SetPoint("BOTTOMRIGHT", -4, 4)
weaponQuestRowIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

local weaponQuestRowTitle = weaponQuestRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponQuestRowTitle:SetPoint("TOPLEFT", weaponQuestRowIconFrame, "TOPRIGHT", 10, -2)
weaponQuestRowTitle:SetFont(weaponQuestRowTitle:GetFont(), 18, "")
AP_Theme.Paint(weaponQuestRowTitle, "ink")
weaponQuestRowTitle:SetText("武器觉醒")

local weaponQuestRowDesc = weaponQuestRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
weaponQuestRowDesc:SetPoint("TOPLEFT", weaponQuestRowTitle, "BOTTOMLEFT", 0, -4)
weaponQuestRowDesc:SetWidth(200)
weaponQuestRowDesc:SetJustifyH("LEFT")
weaponQuestRowDesc:SetFont(weaponQuestRowDesc:GetFont(), 12, "")
AP_Theme.Paint(weaponQuestRowDesc, "inkSoft")
weaponQuestRowDesc:SetText("击杀 100 个绿色难度以上的敌人。")

local weaponQuestRowBar = CreateFrame("StatusBar", nil, weaponQuestRow, "BackdropTemplate")
weaponQuestRowBar:SetSize(110, 12)
weaponQuestRowBar:SetPoint("TOPLEFT", weaponQuestRowDesc, "BOTTOMLEFT", 0, -8)
weaponQuestRowBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
weaponQuestRowBar:SetStatusBarColor(0.32, 0.68, 0.32)
weaponQuestRowBar:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
})
weaponQuestRowBar:SetBackdropColor(0.35, 0.24, 0.12, 0.35)
weaponQuestRowBar:SetBackdropBorderColor(0.45, 0.30, 0.14, 0.8)

local weaponQuestRowProgress = weaponQuestRow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
weaponQuestRowProgress:SetPoint("LEFT", weaponQuestRowBar, "RIGHT", 8, 0)
weaponQuestRowProgress:SetFont(weaponQuestRowProgress:GetFont(), 12, "")
AP_Theme.Paint(weaponQuestRowProgress, "ink")
weaponQuestRowProgress:SetText("0 / 100")

local weaponQuestRowBtn = CreateFrame("Button", nil, weaponQuestRow, "UIPanelButtonTemplate")
weaponQuestRowBtn:SetSize(82, 28)
weaponQuestRowBtn:SetPoint("RIGHT", weaponQuestRow, "RIGHT", -12, 0)
weaponQuestRowBtn:SetText("查看进度")
weaponQuestRowBtn:SetScript("OnClick", function()
    local wa = AP_DB and AP_DB.fate and AP_DB.fate.weaponAwaken
    if not wa then return end
    if wa.stage == "deliver" then
        if AP_ShowWeaponAwakenCard then AP_ShowWeaponAwakenCard() end
    elseif wa.stage == "kill" then
        local kills = wa.kills or 0
        local needed = wa.needed or 100
        local msg = string.format("武器觉醒：击杀 %d / %d", kills, needed)
        if UIErrorsFrame then
            UIErrorsFrame:AddMessage(msg, 0.8, 0.9, 1)
        end
        if AP_Alerts and AP_Alerts.Addon then AP_Alerts.Addon(msg, 0.8, 0.9, 1) end
    end
end)
-- 完成后的圆印章
local weaponQuestStamp = CreateFrame("Frame", nil, weaponQuestRow)
weaponQuestStamp:SetSize(64, 64)
weaponQuestStamp:SetPoint("RIGHT", weaponQuestRow, "RIGHT", -18, 0)
weaponQuestStamp:Hide()

local weaponQuestStampRing = weaponQuestStamp:CreateTexture(nil, "ARTWORK")
weaponQuestStampRing:SetTexture("Interface\\Buttons\\UI-RadioButton")
weaponQuestStampRing:SetTexCoord(0, 0.25, 0, 1)
weaponQuestStampRing:SetPoint("TOPLEFT", 4, -4)
weaponQuestStampRing:SetPoint("BOTTOMRIGHT", -4, 4)
weaponQuestStampRing:SetVertexColor(0.62, 0.45, 0.18, 0.9)

local weaponQuestStampText = weaponQuestStamp:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponQuestStampText:SetPoint("CENTER")
weaponQuestStampText:SetFont(weaponQuestStampText:GetFont(), 14, "OUTLINE")
weaponQuestStampText:SetTextColor(0.62, 0.45, 0.18)
weaponQuestStampText:SetText("完成")

weaponQuestRow:SetScript("OnMouseUp", function()
    if weaponQuestRowBtn:IsShown() and weaponQuestRowBtn:IsEnabled() then
        weaponQuestRowBtn:Click()
    end
end)

function AP_RefreshWeaponQuestPanel()
    local wa = AP_DB and AP_DB.fate and AP_DB.fate.weaponAwaken
    if not wa then
        weaponQuestPageTitle:Hide()
        weaponQuestRow:Hide()
        return
    end
    local kills = wa.kills or 0
    local needed = wa.needed or 100
    if kills > needed then kills = needed end
    local w = AP_DB.fate.weapon
    weaponQuestPageTitle:Show()
    weaponQuestRow:Show()
    weaponQuestRowIcon:SetTexture((w and w.icon) or "Interface\\Icons\\INV_Sword_04")
    weaponQuestRowBar:SetMinMaxValues(0, needed)
    weaponQuestRowBar:SetValue(kills)
    weaponQuestRowProgress:SetText(string.format("%d / %d", kills, needed))
    if wa.stage == "done" then
        weaponQuestRowDesc:SetText("武器已经回应了你。")
        weaponQuestRowBtn:Hide()
        weaponQuestStamp:Show()
    elseif wa.stage == "deliver" or kills >= needed then
        weaponQuestRowDesc:SetText("你已经听见武器的回应。")
        weaponQuestRowBtn:SetText("交付")
        weaponQuestRowBtn:Enable()
        weaponQuestRowBtn:Show()
        weaponQuestStamp:Hide()
    else
        weaponQuestRowDesc:SetText(string.format("击杀 %d 个绿色难度以上的敌人。", needed))
        weaponQuestRowBtn:SetText("查看进度")
        weaponQuestRowBtn:Enable()
        weaponQuestRowBtn:Show()
        weaponQuestStamp:Hide()
    end
end

if panel.RightPage then
    panel.RightPage:HookScript("OnShow", function()
        if AP_RefreshWeaponQuestPanel then AP_RefreshWeaponQuestPanel() end
    end)
end
AP_RefreshWeaponQuestPanel()
end)()

local weaponEmptyText = leftPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponEmptyText:SetPoint("TOP", leftPage, "TOP", 0, -80)
weaponEmptyText:SetWidth(340)
weaponEmptyText:SetJustifyH("CENTER")
weaponEmptyText:SetJustifyV("TOP")
weaponEmptyText:SetSpacing(4)
weaponEmptyText:SetFont(weaponEmptyText:GetFont(), 14, "")
AP_Theme.Paint(weaponEmptyText, "inkSoft")
weaponEmptyText:SetText(AP_L["FATE_WEAPON_EMPTY"])

local weaponDescText = leftPage:CreateFontString(nil, "OVERLAY", "GameFontNormal")
-- 先临时放在页面顶部；等下面 weaponTip 创建后再移到提示框右侧
weaponDescText:SetPoint("TOP", leftPage, "TOP", 0, -60)
weaponDescText:SetWidth(170)
weaponDescText:SetJustifyH("LEFT")
weaponDescText:SetSpacing(4)
weaponDescText:SetFont(weaponDescText:GetFont(), 20, "")
AP_Theme.Paint(weaponDescText, "ink")
weaponDescText:Hide()

-- 声望/修炼速度加成，显示在描述下方
local weaponBoostText = leftPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
weaponBoostText:SetPoint("TOP", leftPage, "TOP", 0, -120)
weaponBoostText:SetWidth(340)
weaponBoostText:SetJustifyH("CENTER")
weaponBoostText:SetFont(weaponBoostText:GetFont(), 15, "OUTLINE")
weaponBoostText:SetTextColor(0.85, 0.65, 0.15)
weaponBoostText:Hide()

-- 物品属性提示框：借用暴雪自带的 tooltip 背景与边框纹理，整体左右居中
local weaponTip = CreateFrame("Frame", nil, leftPage, "BackdropTemplate")
weaponTip:SetSize(240, 390)
weaponTip:SetPoint("TOP", leftPage, "TOP", -110, -138)
weaponTip:SetBackdrop({
    bgFile   = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 5, right = 5, top = 5, bottom = 5 },
})
weaponTip:SetBackdropColor(0, 0, 0, 0.92)
weaponTip:SetBackdropBorderColor(1, 0.82, 0.5, 0.9)
-- 整块提示框缩小到原来的 70%，锚点仍在顶部居中
weaponTip:SetScale(0.7)
weaponTip:Hide()

-- 描述放在提示框右侧，和提示框顶部对齐
weaponDescText:ClearAllPoints()
weaponDescText:SetPoint("TOPLEFT", weaponTip, "TOPRIGHT", 14, 0)

-- 图标放在提示框内部的左上角
local weaponIconRing = weaponTip:CreateTexture(nil, "ARTWORK")
weaponIconRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
weaponIconRing:SetSize(64, 64)
weaponIconRing:SetPoint("TOPLEFT", weaponTip, "TOPLEFT", 10, -10)
weaponIconRing:SetVertexColor(0.85, 0.68, 0.35)
weaponIconRing:Hide()

local weaponIconTex = weaponTip:CreateTexture(nil, "ARTWORK")
weaponIconTex:SetSize(46, 46)
weaponIconTex:SetPoint("CENTER", weaponIconRing, "CENTER", 0, 0)
weaponIconTex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
weaponIconTex:Hide()

-- 25 级后武器轮廓的绿色微光
local weaponGlow = weaponTip:CreateTexture(nil, "ARTWORK")
weaponGlow:SetTexture("Interface\\Buttons\\UI-Quickslot2")
weaponGlow:SetSize(96, 96)
weaponGlow:SetPoint("CENTER", weaponIconRing, "CENTER", 0, 0)
weaponGlow:SetVertexColor(0.12, 1, 0, 0.55)
weaponGlow:SetBlendMode("ADD")
weaponGlow:Hide()

local tipNameText = weaponTip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
tipNameText:SetPoint("TOPLEFT", weaponTip, "TOPLEFT", 82, -12)
tipNameText:SetWidth(146)
tipNameText:SetJustifyH("LEFT")
tipNameText:SetFont(tipNameText:GetFont(), 24, "OUTLINE")
tipNameText:SetTextColor(0.62, 0.62, 0.62)

local tipTypeText = weaponTip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
tipTypeText:SetPoint("TOPLEFT", weaponTip, "TOPLEFT", 82, -46)
tipTypeText:SetWidth(146)
tipTypeText:SetJustifyH("LEFT")
tipTypeText:SetFont(tipTypeText:GetFont(), 16, "")
tipTypeText:SetTextColor(0.82, 0.82, 0.82)

-- 耐久度：和武器类别同一行，靠右显示
local tipDurabilityText = weaponTip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
tipDurabilityText:SetPoint("TOPRIGHT", weaponTip, "TOPRIGHT", -12, -46)
tipDurabilityText:SetJustifyH("RIGHT")
tipDurabilityText:SetFont(tipDurabilityText:GetFont(), 14, "")
tipDurabilityText:SetTextColor(0.82, 0.82, 0.82)
tipDurabilityText:Hide()

local tipAttackText = weaponTip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
tipAttackText:SetPoint("TOPLEFT", weaponTip, "TOPLEFT", 12, -80)
tipAttackText:SetWidth(216)
tipAttackText:SetJustifyH("LEFT")
tipAttackText:SetFont(tipAttackText:GetFont(), 18, "")
tipAttackText:SetTextColor(1, 1, 1)

local tipAttrText = weaponTip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
tipAttrText:SetPoint("TOPLEFT", weaponTip, "TOPLEFT", 12, -102)
tipAttrText:SetWidth(216)
tipAttrText:SetJustifyH("LEFT")
tipAttrText:SetSpacing(4)
tipAttrText:SetFont(tipAttrText:GetFont(), 18, "")
tipAttrText:SetTextColor(1, 1, 1)

-- 署名两行：吐槽居左，玩家名居右，都放在提示框内部最下面
local weaponSignLeft = weaponTip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
weaponSignLeft:SetPoint("BOTTOMLEFT", weaponTip, "BOTTOMLEFT", 12, 30)
weaponSignLeft:SetWidth(216)
weaponSignLeft:SetJustifyH("LEFT")
weaponSignLeft:SetFont(weaponSignLeft:GetFont(), 18, "")
weaponSignLeft:SetTextColor(0.66, 0.62, 0.56)
weaponSignLeft:SetText("这破玩意能用吗")
weaponSignLeft:Hide()

local weaponSignRight = weaponTip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
weaponSignRight:SetPoint("BOTTOMRIGHT", weaponTip, "BOTTOMRIGHT", -12, 8)
weaponSignRight:SetWidth(216)
weaponSignRight:SetJustifyH("RIGHT")
weaponSignRight:SetFont(weaponSignRight:GetFont(), 18, "")
weaponSignRight:SetTextColor(0.66, 0.62, 0.56)
weaponSignRight:Hide()

-- Debuff 小图标：红色边框，显示在武器页右上角
local DEBUFF_ORDER = { "wound", "lethargy", "broken", "heresy" }
local debuffIcons = {}
for i = 1, #DEBUFF_ORDER do
    local btn = CreateFrame("Button", nil, leftPage, "BackdropTemplate")
    btn:SetSize(26, 26)
    btn:SetPoint("TOPRIGHT", leftPage, "TOPRIGHT", -8 - (i - 1) * 30, -8)
    btn:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 2,
    })
    btn:SetBackdropColor(0.15, 0.03, 0.03, 0.95)
    btn:SetBackdropBorderColor(0.55, 0.10, 0.08, 1)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 3, -3)
    btn.icon:SetPoint("BOTTOMRIGHT", -3, 3)
    btn.count = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    btn.count:SetPoint("BOTTOMRIGHT", 2, -2)
    btn.count:SetFont(btn.count:GetFont(), 12, "OUTLINE")
    btn.count:SetTextColor(1, 0.9, 0.4)
    btn:Hide()
    btn:SetScript("OnEnter", function(self)
        if not self.tipText then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tipText, 1, 0.35, 0.3)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    debuffIcons[i] = btn
end

local function RefreshDebuffIcons()
    for i, key in ipairs(DEBUFF_ORDER) do
        local btn = debuffIcons[i]
        local stacks = GetDebuff(key)
        local info = DEBUFF_INFO[key]
        if stacks > 0 and info then
            btn.icon:SetTexture(info.icon)
            btn.count:SetText(tostring(stacks))
            btn.tipText = info.name .. "\n" .. table.concat(info.lines or {}, "\n")
            btn:Show()
        else
            btn:Hide()
        end
    end
end

local function RefreshWeaponPage()
    EnsureFateDB()
    RefreshDebuffIcons()
    local w = AP_DB.fate.weapon
    if not w then
        weaponEmptyText:Show()
        weaponIconRing:Hide()
        weaponIconTex:Hide()
        weaponGlow:Hide()
        weaponDescText:Hide()
        weaponBoostText:Hide()
        weaponTip:Hide()
        weaponSignLeft:Hide()
        weaponSignRight:Hide()
        return
    end

    weaponEmptyText:Hide()
    weaponIconTex:SetTexture(w.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    -- 只显示武器图标本身，不再套 UI-Quickslot2 的小外框
    weaponIconRing:Hide()
    weaponIconTex:Show()
    -- 25 级绿光，35 级深蓝光
    if AP_DB.fate.choices[35] then
        weaponGlow:SetVertexColor(0.04, 0.22, 0.78, 0.72)
        weaponGlow:Show()
    elseif AP_DB.fate.choices[25] then
        weaponGlow:SetVertexColor(0.12, 1, 0, 0.55)
        weaponGlow:Show()
    else
        weaponGlow:Hide()
    end

    weaponDescText:SetText(w.desc or "")

    -- 声望/修炼速度加成已经移到职业流派页的分割线下面，武器页不再重复显示。
    weaponBoostText:Hide()
    local hasBoost = false

    -- 描述长了就把提示框往下让一点；高度稍后按内容再算
    local descHeight = weaponDescText:GetStringHeight()
    if not descHeight or descHeight <= 0 then descHeight = 48 end
    local boostHeight = hasBoost and 26 or 0
    local tipTop = -(60 + descHeight + boostHeight + 12)
    weaponTip:ClearAllPoints()
    -- 锚在左页左侧，保证每次刷新都保持完全居左
    weaponTip:SetPoint("TOP", leftPage, "TOP", -110, tipTop)

    -- 提示框里的武器名：10~19 灰，20~34 白，35 蓝
    local nr, ng, nb = GetWeaponNameColor()
    tipNameText:SetTextColor(nr, ng, nb)
    -- 属性行自带颜色码（主/副/核心），这里用白色当底色
    tipAttrText:SetTextColor(1, 1, 1)

    local displayName = w.name or ""
    if IsBroken() then displayName = "破碎·" .. displayName end
    tipNameText:SetText(displayName)
    tipTypeText:SetText(w.type or "武器")

    -- 耐久度：和武器类别同一行右侧；7 以上正常，6 以下淡黄，3 以下红色
    if IsDurabilityEnabled() then
        local dur = GetDurability()
        tipDurabilityText:SetText("耐久度 " .. dur .. "/" .. GetDurabilityMax())
        if dur <= 3 then
            tipDurabilityText:SetTextColor(1, 0.25, 0.20)
        elseif dur <= 6 then
            tipDurabilityText:SetTextColor(0.95, 0.85, 0.35)
        else
            tipDurabilityText:SetTextColor(0.82, 0.82, 0.82)
        end
        tipDurabilityText:Show()
    else
        tipDurabilityText:Hide()
    end

    tipAttackText:SetText("攻击力 " .. tostring(GetWeaponAttack()))
    -- 所有属性抉择实时汇总到神器上，一条一行
    tipAttrText:SetText(table.concat(GetWeaponAttributeLines(), "\n"))

    local sigText, sigAuthor, sigSize = GetWeaponSignature()
    weaponSignLeft:SetText(sigText)
    weaponSignLeft:SetFont(weaponSignLeft:GetFont(), sigSize, "")

    weaponDescText:Show()
    weaponTip:Show()
    weaponSignLeft:Show()
    weaponSignRight:SetText("———— " .. sigAuthor)
    weaponSignRight:Show()

    -- 框高按内容自适应：署名之后只留一点内边距，不再留大块空白
    local attrH = tipAttrText:GetStringHeight() or 80
    local signLeftH = weaponSignLeft:GetStringHeight() or 22
    local signRightH = weaponSignRight:GetStringHeight() or 22
    weaponTip:SetHeight(102 + attrH + 10 + signLeftH + 4 + signRightH + 10)
end

-- ==========================================
-- 顶部：角色名（从职业流派左页整体搬来）+ 三个抉择框
-- ==========================================
-- Lua 5.1 每个函数最多 200 个 local。这块控件太多，
-- 单独包成一个立即执行的构建函数，避免 Fate.lua 主函数超限。
local fateHeader = (function()
-- 名牌区域：和原来一样只留墨水字 + 一条细分割线。点名字或羽毛笔都能改名。
local NAME_W = 340
local namePlate = CreateFrame("Frame", nil, rightPage, "BackdropTemplate")
namePlate:SetSize(NAME_W, 44)
namePlate:SetPoint("TOP", rightPage, "TOP", 0, 6)

local nameLine = namePlate:CreateTexture(nil, "ARTWORK")
nameLine:SetTexture("Interface\\Buttons\\WHITE8x8")
nameLine:SetHeight(1)
nameLine:SetPoint("BOTTOMLEFT", namePlate, "BOTTOMLEFT", 0, 2)
nameLine:SetPoint("BOTTOMRIGHT", namePlate, "BOTTOMRIGHT", 0, 2)
nameLine:SetVertexColor(AP_Theme.line[1], AP_Theme.line[2], AP_Theme.line[3], 0.45)

-- 名字宽度留出右侧羽毛笔的位置
local nameLabel = namePlate:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
nameLabel:SetPoint("LEFT", 2, 2)
nameLabel:SetJustifyH("LEFT")
nameLabel:SetWidth(300)
nameLabel:SetWordWrap(false)
nameLabel:SetFont(nameLabel:GetFont(), 26, "")
nameLabel:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
nameLabel:SetText(AP_DB.flavor.customName)

local nameInput = CreateFrame("EditBox", nil, namePlate)
nameInput:SetSize(300, 30)
nameInput:SetPoint("LEFT", 2, 2)
nameInput:SetFontObject("GameFontNormalLarge")
nameInput:SetFont(nameInput:GetFont(), 26, "")
nameInput:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
nameInput:SetAutoFocus(false)
nameInput:SetMaxLetters(12)
nameInput:Hide()

-- 名字改完/取消后的统一收尾
local function FinishNameEdit(save)
    if save and nameInput:GetText() ~= "" then
        AP_DB.flavor.customName = nameInput:GetText()
    end
    nameLabel:SetText(AP_DB.flavor.customName or UnitName("player") or "")
    nameInput:Hide(); nameLabel:Show(); nameInput:ClearFocus()
    -- 名字改了就立刻广播给装了插件的人
    if save and AP_Network and AP_Network.Broadcast then AP_Network.Broadcast() end
end

nameInput:SetScript("OnEnterPressed", function(self) FinishNameEdit(true) end)
nameInput:SetScript("OnEscapePressed", function(self) FinishNameEdit(false) end)

-- 存档可能在文件加载后才注入，登录/切页/重开书时都重新读一次
local function RefreshNameDisplay()
    if nameInput:IsShown() then return end
    nameLabel:SetText(AP_DB.flavor.customName or UnitName("player") or "")
end

local function StartEditName()
    nameLabel:Hide()
    nameInput:Show()
    nameInput:SetText(AP_DB.flavor.customName or "")
    nameInput:SetCursorPosition(0)
    nameInput:SetFocus()
    nameInput:HighlightText()
end

namePlate:EnableMouse(true)
namePlate:SetScript("OnMouseUp", function(self, button)
    if button == "LeftButton" then StartEditName() end
end)

-- 羽毛笔按钮
local pencilBtn = CreateFrame("Button", nil, namePlate)
pencilBtn:SetSize(24, 24)
pencilBtn:SetPoint("RIGHT", -2, 2)
local pencilIcon = pencilBtn:CreateTexture(nil, "ARTWORK")
pencilIcon:SetAllPoints()
pencilIcon:SetTexture("Interface\\Icons\\INV_Misc_Quill_01")
pencilBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
pencilBtn:SetScript("OnClick", StartEditName)
pencilBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("修改名字", 1, 0.82, 0)
    GameTooltip:AddLine("点击后输入你的 RP 名字。", 1, 1, 1)
    GameTooltip:Show()
end)
pencilBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- 先按当前存档刷一次，避免加载时显示默认角色名
RefreshNameDisplay()

-- ==========================================
-- 设定页顶部正中的金边红底徽章：命运抉择时显示玩家 2D 头像
-- 只在「设定 → 命运抉择」子页显示；其他子页恢复 Deco_2 原来的红底交叉剑图案。
-- ==========================================
-- 2D 头像：黑底由客户端绘制，无法去掉；以后有透明素材可换成 SetTexture
local portrait = AP_MainFrame:CreateTexture(nil, "ARTWORK")
portrait:SetSize(70, 70)
portrait:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", 510, -79)
portrait:Hide()
pcall(portrait.SetMaskTexture, portrait, "Interface\\CharacterFrame\\TempPortraitAlphaMask")
-- 2D 头像的黑底来自客户端，无法用代码去掉；
-- 若以后提供透明背景的角色图，可改用 SetTexture 并去掉这一行注释的混合设置。

local portraitReady = false
local portraitHasPending = false
local function RefreshPortrait()
    if type(SetPortraitTexture) == "function" then
        local ok = pcall(SetPortraitTexture, portrait, "player")
        portraitReady = ok and true or false
    else
        portraitReady = false
    end
    if AP_UpdateFatePortrait then AP_UpdateFatePortrait() end
end

-- 有待选抉择时，头像周围脉动金色光圈，并向外扩散一圈光晕
local glow = AP_MainFrame:CreateTexture(nil, "BORDER")
glow:SetTexture("Interface\\Buttons\\UI-Quickslot2")
glow:SetSize(126, 126)
glow:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", 510, -79)
glow:SetBlendMode("ADD")
glow:SetVertexColor(1, 0.88, 0.35, 1)
glow:Hide()

-- 向外扩散的光晕：不断变大、变淡
local glowHalo = AP_MainFrame:CreateTexture(nil, "BORDER")
glowHalo:SetTexture("Interface\\Buttons\\UI-Quickslot2")
glowHalo:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", 510, -79)
glowHalo:SetBlendMode("ADD")
glowHalo:SetVertexColor(1, 0.86, 0.40, 1)
glowHalo:Hide()

local glowPulse = CreateFrame("Frame", nil, AP_MainFrame)
glowPulse:Hide()
glowPulse:SetScript("OnUpdate", function()
    local t = GetTime()
    local period = 1.6
    local wave = 0.5 + 0.5 * math.sin(t * (2 * math.pi / period))
    -- 内圈：变亮并轻微呼吸
    glow:SetAlpha(0.6 + 0.4 * wave)
    local inner = 123 + 9 * wave
    glow:SetSize(inner, inner)
    -- 外圈：从内向外扩散，越往外越淡
    local phase = (t % period) / period
    local outer = 135 + phase * 72
    glowHalo:SetSize(outer, outer)
    glowHalo:SetAlpha((1 - phase) * 0.7)
end)

-- 金色闪耀点：围绕头像缓慢旋转、明灭的小星星，比单纯的光圈更明显
local sparkHost = CreateFrame("Frame", nil, AP_MainFrame)
sparkHost:SetSize(1, 1)
sparkHost:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", 510, -79)
sparkHost:SetFrameLevel(AP_MainFrame:GetFrameLevel() + 18)
sparkHost:Hide()
local portraitSparks = {}
for i = 1, 8 do
    local s = sparkHost:CreateTexture(nil, "OVERLAY")
    s:SetTexture("Interface\\Cooldown\\star4")
    s:SetBlendMode("ADD")
    local size = 10 + (i % 3) * 3
    s:SetSize(size, size)
    s:SetVertexColor(1, 0.85, 0.35, 1)
    s.phase = (i - 1) * (2 * math.pi / 8)
    s.radius = 31 + (i % 2) * 4
    s:SetPoint("CENTER", 0, 0)
    portraitSparks[i] = s
end
sparkHost:SetScript("OnUpdate", function()
    local t = GetTime()
    for i, s in ipairs(portraitSparks) do
        local a = t * 0.8 + s.phase
        s:ClearAllPoints()
        s:SetPoint("CENTER", sparkHost, "CENTER", math.cos(a) * s.radius, math.sin(a) * s.radius)
        s:SetAlpha(0.25 + 0.75 * (0.5 + 0.5 * math.sin(t * (2 * math.pi / 1.2) + s.phase)))
    end
end)

-- 头像点击：有待选时直接打开抉择（替代原来名字旁边的「开启抉择」按钮）
local portraitBtn = CreateFrame("Button", nil, AP_MainFrame)
portraitBtn:SetSize(84, 84)
portraitBtn:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", 510, -79)
portraitBtn:SetFrameLevel(AP_MainFrame:GetFrameLevel() + 20)
portraitBtn:Hide()
portraitBtn:SetScript("OnClick", function()
    if AP_Fate and AP_Fate.OpenPending then AP_Fate.OpenPending() end
end)
portraitBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(AP_L["FATE_PORTRAIT_TITLE"], 1, 0.82, 0.25)
    if portraitHasPending then
        GameTooltip:AddLine(AP_L["FATE_PORTRAIT_PENDING"], 1, 1, 1, true)
    else
        GameTooltip:AddLine(AP_L["FATE_PORTRAIT_NONE"], 0.7, 0.7, 0.7, true)
    end
    GameTooltip:AddLine(AP_L["FATE_PORTRAIT_HISTORY"], 1, 1, 1, true)
    GameTooltip:Show()
end)
portraitBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- 给主题切换用：不同书图的圆环高度不同，这里统一微调头像和光圈
function AP_ApplyPortraitOffset(dy)
    local x, y = 510, -79 + (dy or 0)
    portrait:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", x, y)
    glow:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", x, y)
    glowHalo:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", x, y)
    sparkHost:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", x, y)
    portraitBtn:SetPoint("CENTER", AP_MainFrame, "TOPLEFT", x, y)
end

-- 应用一次当前主题，让存下来的主题偏移立刻生效
if AP_ApplyTheme then
    AP_ApplyTheme((AP_DB and AP_DB.ui and AP_DB.ui.theme) or "neutral")
end

-- 只在「设定 → 命运抉择」时露出头像；切到其他页签/子页都恢复红色徽章
function AP_UpdateFatePortrait()
    local active = AP_MainFrame and AP_MainFrame:IsShown()
        and AP_Panels and AP_Panels[1] and AP_Panels[1]:IsShown()
        and AP_GetSettingsTab and AP_GetSettingsTab() == "fate"
    if active and portraitReady then portrait:Show() else portrait:Hide() end
    if active then portraitBtn:Show() else portraitBtn:Hide() end
    if active and portraitHasPending then
        glow:Show()
        glowHalo:Show()
        glowPulse:Show()
        sparkHost:Show()
    else
        glow:Hide()
        glowHalo:Hide()
        glowPulse:Hide()
        sparkHost:Hide()
    end
end

-- 给 RefreshPendingEntry 用：有待选才让头像周围闪光
function AP_SetFatePortraitPending(hasPending)
    portraitHasPending = hasPending and true or false
    AP_UpdateFatePortrait()
end

RefreshPortrait()

-- 登录/进世界/重新打开书时刷新头像（换装备、换外观后也能更新）
local portraitEvents = CreateFrame("Frame")
portraitEvents:RegisterEvent("PLAYER_LOGIN")
portraitEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
portraitEvents:SetScript("OnEvent", function() RefreshPortrait() end)
AP_MainFrame:HookScript("OnShow", function()
    RefreshPortrait()
    AP_UpdateFatePortrait()
end)
AP_MainFrame:HookScript("OnHide", function() AP_UpdateFatePortrait() end)

-- ---------- 雷达图 + 右侧五个条目：第一年 / 第二年 / 第五年 / 主属性称号 / 预留 ----------
local ATTR_ORDER = { "幸运", "魅力", "勇猛", "狡诈" }
local ATTR_COLORS = {
    ["幸运"] = { 0.18, 0.52, 0.22 },
    ["魅力"] = { 0.66, 0.47, 0.14 },
    ["勇猛"] = { 0.62, 0.15, 0.12 },
    ["狡诈"] = { 0.48, 0.28, 0.66 },
}
local ATTR_TITLES = {
    ["幸运"] = "欧皇",
    ["魅力"] = "倾城",
    ["勇猛"] = "霸王",
    ["狡诈"] = "奇谋",
}
local ATTR_FLAVOR = {
    ["幸运"] = "你运气特别好，连倒霉事都绕着你走。",
    ["魅力"] = "你开口有人应，酒馆老板都愿意给你免单。",
    ["勇猛"] = "你敢迎难而上，山挡在面前也得让路。",
    ["狡诈"] = "你总能留后手，别人还在数数你已经赢了。",
}

-- 命运抉择右页当前显示模式：false=人物面板，true=整页抉择履历。
-- 提前声明：RefreshChoiceBoxes 也要用它决定 D&D 阵营框是否显示。
local historyMode = false

local ROW_W, ROW_H, ROW_GAP = 116, 26, 6
local ROW_X, ROW_Y = 244, -48
local RADAR_SIZE = 232
local RADAR_X, RADAR_Y = 4, -58

local function ChoiceBoxValue(record)
    if not record then return "尚未选择" end
    return record.title or record.factionName or "已选择"
end

-- 右侧条目：原来的彩色描边样式，但内部透明（不要背景）
local fateRows = {}
local function NewFateRow(index, color)
    local row = CreateFrame("Frame", nil, rightPage, "BackdropTemplate")
    row:SetSize(ROW_W, ROW_H)
    row:SetPoint("TOPLEFT", rightPage, "TOPLEFT", ROW_X, ROW_Y - (index - 1) * (ROW_H + ROW_GAP))
    row:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    -- 五个条目统一去掉米白底，只留边框和文字，让书页透出来
    row:SetBackdropColor(0.96, 0.88, 0.66, 0)
    row:SetBackdropBorderColor(color[1], color[2], color[3], 1)
    row.color = color
    return row
end

local rowLevels = { 1, 2, 5 }
local rowColors = {
    { 0.24, 0.46, 0.78 }, -- 第一年：蓝色（避开通用资质的绿色）
    { 0.66, 0.47, 0.14 }, -- 第二年
    { 0.62, 0.15, 0.12 }, -- 第五年
}

-- 第一行：命中注定（点击后才翻开资质）
local TRAIT_GOLD = { 1, 0.90, 0.30 }
local traitRow = NewFateRow(1, TRAIT_GOLD)
local traitText = traitRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
traitText:SetPoint("CENTER")
traitText:SetJustifyH("CENTER")
traitText:SetFont(traitText:GetFont(), 13, "")
traitText:SetTextColor(TRAIT_GOLD[1], TRAIT_GOLD[2], TRAIT_GOLD[3])
traitText:SetText("命中注定")
traitRow.title = traitText

-- 和框体同形状的金色闪光：内部金色填充 + 外圈亮金边，随框宽自动贴合
local traitGlow = traitRow:CreateTexture(nil, "BACKGROUND")
traitGlow:SetTexture("Interface\\Buttons\\WHITE8x8")
traitGlow:SetAllPoints()
traitGlow:SetBlendMode("ADD")
traitGlow:SetVertexColor(1, 0.90, 0.32, 1)

local traitHalo = CreateFrame("Frame", nil, traitRow, "BackdropTemplate")
traitHalo:SetPoint("TOPLEFT", traitRow, "TOPLEFT", -2, 2)
traitHalo:SetPoint("BOTTOMRIGHT", traitRow, "BOTTOMRIGHT", 2, -2)
traitHalo:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
traitHalo:SetBackdropColor(0, 0, 0, 0)
traitHalo:SetBackdropBorderColor(1, 0.86, 0.22, 1)
traitHalo:SetFrameLevel(traitRow:GetFrameLevel() + 1)

local traitPulse = CreateFrame("Frame", nil, traitRow)
traitPulse:SetScript("OnUpdate", function()
    local t = GetTime()
    local wave = 0.5 + 0.5 * math.sin(t * (2 * math.pi / 1.1))
    traitGlow:SetAlpha(0.25 + 0.35 * wave)
    traitHalo:SetBackdropBorderColor(1, 0.86, 0.22, 0.65 + 0.35 * wave)
end)

-- 资质颜色：通用绿、职业橙、全能/天残金；未翻开时用亮金闪光诱导点击
local function GetBirthTraitColor(trait)
    if not trait then return TRAIT_GOLD end
    local id = AP_DB and AP_DB.fate and AP_DB.fate.birthTrait
    if id == "allrounder" or id == "crippled" then
        return { 0.78, 0.58, 0.14 }
    elseif trait.class then
        return { 0.88, 0.48, 0.15 }
    end
    return { 0.18, 0.52, 0.22 }
end

-- 翻开后框内文字换成资质名，框宽跟着文字走；金闪闪只保留在未翻开时
function AP_RefreshBirthTraitBox()
    -- 旧版自动分配的资质没有“已翻开”标记：清掉，等玩家自己点开
    if AP_DB and AP_DB.fate and AP_DB.fate.birthTrait
        and AP_DB.fate.birthTraitRevealed ~= true then
        AP_DB.fate.birthTrait = nil
        if AP_DB.fate.durability and AP_DB.fate.durability > 10 then
            AP_DB.fate.durability = 10
        end
    end
    local trait = AP_GetBirthTrait and AP_GetBirthTrait()
    if trait then
        local c = GetBirthTraitColor(trait)
        traitText:SetText(trait.name)
        traitText:SetTextColor(c[1], c[2], c[3])
        traitRow:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        traitRow.color = c
        traitGlow:Hide()
        traitHalo:Hide()
        traitPulse:Hide()
    else
        traitText:SetText("命中注定")
        traitText:SetTextColor(TRAIT_GOLD[1], TRAIT_GOLD[2], TRAIT_GOLD[3])
        traitRow:SetBackdropBorderColor(TRAIT_GOLD[1], TRAIT_GOLD[2], TRAIT_GOLD[3], 1)
        traitRow.color = TRAIT_GOLD
        traitGlow:Show()
        traitHalo:Show()
        traitPulse:Show()
    end
    -- 所有资质/条目框统一宽度，避免长短不一
    traitRow:SetWidth(ROW_W)
end
AP_RefreshBirthTraitBox()

traitRow:EnableMouse(true)
traitRow:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(AP_L["FATE_TRAIT_TITLE"], TRAIT_GOLD[1], TRAIT_GOLD[2], TRAIT_GOLD[3])
    GameTooltip:AddLine(AP_L["FATE_TRAIT_INTRO1"], 1, 1, 1, true)
    GameTooltip:AddLine(AP_L["FATE_TRAIT_INTRO2"], 1, 1, 1, true)
    local trait = AP_GetBirthTrait and AP_GetBirthTrait()
    if trait then
        GameTooltip:AddLine(" ", 1, 1, 1)
        local tc = GetBirthTraitColor(trait)
        GameTooltip:AddLine("【" .. trait.name .. "】", tc[1], tc[2], tc[3])
        GameTooltip:AddLine(AP_L["FATE_BIRTH_EFFECT_PREFIX"] .. trait.effect, 1, 1, 1, true)
        GameTooltip:AddLine(trait.text, 0.88, 0.84, 0.75, true)
        if AP_UseEnglish and AP_DB.fate then
            AP_FateText.AppendTraitTooltip(AP_DB.fate.birthTrait)
        end
    else
        GameTooltip:AddLine(AP_L["FATE_TRAIT_CLICK"], 1, 1, 1, true)
    end
    GameTooltip:Show()
end)
traitRow:SetScript("OnLeave", function() GameTooltip:Hide() end)
traitRow:SetScript("OnMouseUp", function(self, button)
    if button == "LeftButton" and AP_ShowBirthTraitCard then
        GameTooltip:Hide()
        AP_ShowBirthTraitCard()
    end
end)
fateRows[1] = traitRow

-- 第二到第四行：第一年 / 第二年 / 第五年
for i = 1, 3 do
    local row = NewFateRow(i + 1, rowColors[i])
    local value = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    value:SetPoint("CENTER")
    value:SetJustifyH("CENTER")
    value:SetWordWrap(false)
    value:SetFont(value:GetFont(), 13, "")
    value:SetTextColor(rowColors[i][1], rowColors[i][2], rowColors[i][3])

    row.value = value
    row.choiceLevel = rowLevels[i]
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        local rec = AP_DB.fate and AP_DB.fate.choices and AP_DB.fate.choices[self.choiceLevel]
        local color = self.color
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if rec then
            local title = rec.title or rec.factionName or AP_L["FATE_HISTORY_SELECTED"]
            GameTooltip:AddLine(LevelToYearText(self.choiceLevel) .. " · " .. title, color[1], color[2], color[3])
            if rec.text then GameTooltip:AddLine(rec.text, 1, 1, 1, true) end
            AP_FateText.AppendRecordTooltip(self.choiceLevel, title)
        else
            GameTooltip:AddLine(LevelToYearText(self.choiceLevel), color[1], color[2], color[3])
            GameTooltip:AddLine(AP_L["FATE_HISTORY_EMPTY"], 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    fateRows[i + 1] = row
end

-- 第五行：主属性称号（只显示称号）
local mainRow = NewFateRow(5, AP_Theme.accent)
local mainTitle = mainRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
mainTitle:SetPoint("CENTER")
mainTitle:SetJustifyH("CENTER")
mainTitle:SetFont(mainTitle:GetFont(), 13, "")
mainTitle:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
mainRow.title = mainTitle
mainRow:EnableMouse(true)
mainRow:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local attr = self.attrName
    if attr then
        local c = self.color
        local en = AP_FateText.GetAttribute(attr)
        if AP_UseEnglish and en then
            GameTooltip:AddLine(AP_L["FATE_ATTR_PREFIX"] .. en[1], c[1], c[2], c[3])
            GameTooltip:AddLine(en[2], 0.90, 0.85, 0.70, true)
            GameTooltip:AddLine(en[3], 1, 1, 1, true)
        else
            -- 描述用属性名（幸运/魅力/勇猛/狡诈），框里仍然显示称号（欧皇/倾城…）
            GameTooltip:AddLine(AP_L["FATE_ATTR_PREFIX"] .. attr, c[1], c[2], c[3])
            GameTooltip:AddLine(ATTR_FLAVOR[attr] or "", 1, 1, 1, true)
        end
    else
        GameTooltip:AddLine(AP_L["FATE_ATTR_MAIN"], 0.8, 0.8, 0.8)
        GameTooltip:AddLine(AP_L["FATE_ATTR_EMPTY"], 1, 1, 1, true)
    end
    GameTooltip:Show()
end)
mainRow:SetScript("OnLeave", function() GameTooltip:Hide() end)
fateRows[5] = mainRow

-- 第六行：D&D 九宫格阵营（30 级起才显示，之前整行隐藏）
-- 框内显示短称号（如“纯粹的疯子”），鼠标提示显示阵营全名和解释。
local alignRow = NewFateRow(6, { 0.42, 0.40, 0.36 })
local alignTitle = alignRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
alignTitle:SetPoint("CENTER")
alignTitle:SetJustifyH("CENTER")
alignTitle:SetFont(alignTitle:GetFont(), 13, "")
alignTitle:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
alignRow.title = alignTitle
alignRow:EnableMouse(true)
alignRow:SetScript("OnEnter", function(self)
    local info = self.alignInfo
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if info then
        local c = info.color
        local en = AP_FateText.GetAlignment(self.alignKey)
        if AP_UseEnglish and en then
            GameTooltip:AddLine(AP_L["FATE_ALIGN_PREFIX"] .. en[1], c[1], c[2], c[3])
            GameTooltip:AddLine(en[2], 0.90, 0.85, 0.70, true)
            GameTooltip:AddLine(en[3], 1, 1, 1, true)
        else
            GameTooltip:AddLine(AP_L["FATE_ALIGN_PREFIX"] .. info.name, c[1], c[2], c[3])
            GameTooltip:AddLine(info.desc, 1, 1, 1, true)
        end
    else
        GameTooltip:AddLine(AP_L["FATE_ALIGN_TITLE"], 0.5, 0.5, 0.5)
        GameTooltip:AddLine(AP_L["FATE_ALIGN_EMPTY"], 1, 1, 1, true)
    end
    GameTooltip:Show()
end)
alignRow:SetScript("OnLeave", function() GameTooltip:Hide() end)
alignRow:Hide()
fateRows[6] = alignRow

-- 第七行：第二次命中注定（第 40 年抉择完成后出现）
local secondTraitRow = NewFateRow(7, TRAIT_GOLD)
local secondTraitText = secondTraitRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
secondTraitText:SetPoint("CENTER")
secondTraitText:SetJustifyH("CENTER")
secondTraitText:SetFont(secondTraitText:GetFont(), 13, "")
secondTraitRow.title = secondTraitText
secondTraitText:SetText("逆天改命")
secondTraitRow:Hide()

-- 未翻开时的金色脉动，和 1 级的「命中注定」保持一致
local secondTraitGlow = secondTraitRow:CreateTexture(nil, "BACKGROUND")
secondTraitGlow:SetTexture("Interface\\Buttons\\WHITE8x8")
secondTraitGlow:SetAllPoints()
secondTraitGlow:SetBlendMode("ADD")
secondTraitGlow:SetVertexColor(1, 0.90, 0.32, 1)
secondTraitGlow:Hide()

local secondTraitPulse = CreateFrame("Frame", nil, secondTraitRow)
secondTraitPulse:SetScript("OnUpdate", function()
    local t = GetTime()
    local wave = 0.5 + 0.5 * math.sin(t * (2 * math.pi / 1.1))
    secondTraitGlow:SetAlpha(0.25 + 0.35 * wave)
end)
secondTraitPulse:Hide()

function AP_RefreshSecondTraitBox()
    local unlocked = AP_DB and AP_DB.fate and AP_DB.fate.choices
        and AP_DB.fate.choices[40]
    if not unlocked then
        secondTraitRow:Hide()
        secondTraitPulse:Hide()
        return
    end
    -- 看抉择履历时人物面板整体收起，逆天改命框也不能再被刷新顶出来
    if historyMode then
        secondTraitRow:Hide()
        secondTraitPulse:Hide()
        return
    end
    secondTraitRow:Show()
    local trait = AP_GetSecondBirthTrait and AP_GetSecondBirthTrait()
    if trait then
        local c = { 0.78, 0.58, 0.14 }
        secondTraitText:SetText(trait.name)
        secondTraitText:SetTextColor(c[1], c[2], c[3])
        secondTraitRow:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        secondTraitRow:SetWidth(ROW_W)
        secondTraitGlow:Hide()
        secondTraitPulse:Hide()
    else
        secondTraitText:SetText("逆天改命")
        secondTraitText:SetTextColor(TRAIT_GOLD[1], TRAIT_GOLD[2], TRAIT_GOLD[3])
        secondTraitRow:SetBackdropBorderColor(TRAIT_GOLD[1], TRAIT_GOLD[2], TRAIT_GOLD[3], 1)
        secondTraitRow:SetWidth(ROW_W)
        secondTraitGlow:Show()
        secondTraitPulse:Show()
    end
end

secondTraitRow:EnableMouse(true)
secondTraitRow:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(AP_L["FATE_BIRTH_TITLE_SECOND"], TRAIT_GOLD[1], TRAIT_GOLD[2], TRAIT_GOLD[3])
    local trait = AP_GetSecondBirthTrait and AP_GetSecondBirthTrait()
    if trait then
        GameTooltip:AddLine("【" .. trait.name .. "】", 1, 0.9, 0.3)
        GameTooltip:AddLine(AP_L["FATE_BIRTH_EFFECT_PREFIX"] .. trait.effect, 1, 1, 1, true)
        GameTooltip:AddLine(trait.text, 0.88, 0.84, 0.75, true)
        if AP_UseEnglish and AP_DB.fate then
            AP_FateText.AppendTraitTooltip(AP_DB.fate.secondBirthTrait)
        end
    else
        GameTooltip:AddLine("第四十年，命运又写下了一行字。", 1, 1, 1, true)
        GameTooltip:AddLine("点击后翻开。", 1, 1, 1, true)
    end
    GameTooltip:Show()
end)
secondTraitRow:SetScript("OnLeave", function() GameTooltip:Hide() end)
secondTraitRow:SetScript("OnMouseUp", function(self, button)
    if button == "LeftButton" and AP_ShowSecondTraitCard then
        GameTooltip:Hide()
        AP_ShowSecondTraitCard()
    end
end)
AP_RefreshSecondTraitBox()

-- ---------- 圆形雷达图 ----------
local radar = CreateFrame("Frame", nil, rightPage)
radar:SetSize(RADAR_SIZE, RADAR_SIZE)
radar:SetPoint("TOPLEFT", rightPage, "TOPLEFT", RADAR_X, RADAR_Y)
radar:EnableMouse(true)
local RC = RADAR_SIZE / 2
local RR = RC - 32
local radarValues = {}
local radarDots = {}

-- 底图使用 Media/fate/Radar.tga；数值用顶点星星 + 亮色连线覆盖在上面
local radarArt = radar:CreateTexture(nil, "BACKGROUND")
radarArt:SetTexture("Interface\\AddOns\\AzerothParallel\\Media\\fate\\Radar.tga")
-- 裁掉原图四周的透明边，让雷达最左点和角色名左端对齐
radarArt:SetTexCoord(0.03, 0.97, 0.03, 0.97)
radarArt:SetPoint("CENTER")
radarArt:SetSize(RADAR_SIZE, RADAR_SIZE)

-- 半透明红色填充：四个直角三角拼成属性多边形
local fillColor = { 0.75, 0.20, 0.16, 0.40 }
local fills = {}
for i = 1, 4 do
    local tex = radar:CreateTexture(nil, "ARTWORK")
    tex:SetTexture("Interface\\AddOns\\AzerothParallel\\Media\\fate\\RadarFill.tga")
    tex:SetVertexColor(fillColor[1], fillColor[2], fillColor[3], fillColor[4])
    fills[i] = tex
end

local lineColor = { 0.42, 0.08, 0.06 }
local function RadarAngle(dy, dx)
    if dx > 0 then return math.atan(dy / dx) end
    if dx < 0 then
        if dy >= 0 then return math.atan(dy / dx) + math.pi end
        return math.atan(dy / dx) - math.pi
    end
    if dy >= 0 then return math.pi / 2 end
    return -math.pi / 2
end

local function SetRadarLine(tex, x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", radar, "TOPLEFT", (x1 + x2) / 2, -(y1 + y2) / 2)
    tex:SetSize(math.max(0.1, len), 3)
    if tex.SetRotation then pcall(tex.SetRotation, tex, RadarAngle(dy, dx)) end
end

for _ = 1, 4 do
    local tex = radar:CreateTexture(nil, "OVERLAY")
    tex:SetTexture("Interface\\Buttons\\WHITE8x8")
    tex:SetVertexColor(lineColor[1], lineColor[2], lineColor[3], 1)
end

-- 四轴标签
local function AddRadarLabel(name, x, y, anchor)
    local c = ATTR_COLORS[name]
    local displayName = name
    if AP_UseEnglish then
        local en = AP_FateText.GetAttribute(name)
        displayName = en and en[1] or name
    end
    local fs = radar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetFont(fs:GetFont(), (not AP_UseEnglish) and 16 or 13, "OUTLINE")
    fs:SetText(displayName)
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetPoint(anchor, radar, "TOPLEFT", x, -y)
    return fs
end
-- 标签放到雷达图里面，贴着四个方向的内缘
AddRadarLabel("幸运", RC, 8, "TOP")
AddRadarLabel("魅力", RADAR_SIZE - 8, RC - 24, "RIGHT")
AddRadarLabel("勇猛", RC, RADAR_SIZE - 8, "BOTTOM")
AddRadarLabel("狡诈", 8, RC - 24, "LEFT")

-- 顶点小星星
for i, name in ipairs(ATTR_ORDER) do
    local c = ATTR_COLORS[name]
    local dot = radar:CreateTexture(nil, "OVERLAY")
    dot:SetTexture("Interface\\Cooldown\\star4")
    dot:SetBlendMode("ADD")
    dot:SetSize(18, 18)
    dot:SetVertexColor(c[1], c[2], c[3], 1)
    dot:SetPoint("CENTER", radar, "TOPLEFT", RC, -RC)
    radarDots[i] = dot
end

-- 雷达提示：四个属性的当前总值
radar:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(AP_L["FATE_RADAR_TITLE"], 0.55, 0.40, 0.18)
    for _, name in ipairs(ATTR_ORDER) do
        local c = ATTR_COLORS[name]
        local displayName = name
        if AP_UseEnglish then
            local en = AP_FateText.GetAttribute(name)
            displayName = en and en[1] or name
        end
        GameTooltip:AddLine(string.format(AP_L["FATE_RADAR_LINE"], displayName,
            tostring(radarValues[name] or 0)), c[1], c[2], c[3], true)
    end
    GameTooltip:Show()
end)
radar:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- ---------- 人物志：右页下方，由抉择、四维和资质拼成的角色小传 ----------
-- 风格偏黑暗奇幻：短句、少形容词，强调活下来、代价和立场。
-- 只读现有存档拼文本，不额外存任何东西；数据一变，下次刷新自动重写。
local chronicleFrame = CreateFrame("Frame", nil, rightPage)
chronicleFrame:SetSize(336, 220)
chronicleFrame:SetPoint("TOPLEFT", rightPage, "TOPLEFT", 32, -292)

local chronicleTitle = chronicleFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
chronicleTitle:SetPoint("TOPLEFT", 0, 0)
chronicleTitle:SetFont(chronicleTitle:GetFont(), 12, "")
chronicleTitle:SetTextColor(AP_Theme.accent[1], AP_Theme.accent[2], AP_Theme.accent[3])
chronicleTitle:SetText("人物志")

local chronicleText = chronicleFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
chronicleText:SetPoint("TOPLEFT", chronicleTitle, "BOTTOMLEFT", 0, -6)
chronicleText:SetWidth(336)
chronicleText:SetJustifyH("LEFT")
chronicleText:SetSpacing(3)
chronicleText:SetFont(chronicleText:GetFont(), 9, "")
chronicleText:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])

-- 人物志只使用当前 D&D 阵营的长文案；{Player} 显示前替换成角色名。
local function FillChronicleName(text)
    local name = AP_DB.flavor and AP_DB.flavor.customName
    if not name or name == "" then name = UnitName("player") or "你" end
    -- 用函数替换，避免名字里的 % 被当成 gsub 的转义符
    return (text:gsub("{Player}", function() return name end))
end

local function BuildChronicle(alignKey)
    local info = alignKey and FATE_ALIGNMENTS[alignKey]
    if info and info.chronicle then
        return FillChronicleName(info.chronicle)
    end
    return "你的阵营还没有显形。等走过第三十年，这页会自己写下答案。"
end

local function RefreshChronicle(alignKey)
    -- 英文客户端暂时不显示这页中文小传；看履历时也一起收起
    if AP_UseEnglish or historyMode then
        chronicleFrame:Hide()
        return
    end
    chronicleText:SetText(BuildChronicle(alignKey))
    chronicleFrame:Show()
end

-- 供 Emotes.lua 的「身份通报」使用：按雷达图右侧 7 个框的显示规则，
-- 返回当前实际显示出来的条目文字（未翻开、未选择、未解锁的框直接跳过）。
function AP_GetFateIdentityTags()
    EnsureFateDB()
    local tags = {}

    -- 第 1 框：命中注定（翻开后才有资质名）
    local trait = AP_GetBirthTrait and AP_GetBirthTrait()
    if trait and trait.name and trait.name ~= "" then
        tags[#tags + 1] = trait.name
    end

    -- 第 2~4 框：第一年 / 第二年 / 第五年
    local choices = AP_DB.fate.choices or {}
    for _, lv in ipairs(rowLevels) do
        local rec = choices[lv]
        local text = rec and (rec.title or rec.factionName)
        if text and text ~= "" then
            tags[#tags + 1] = text
        end
    end

    -- 第 5 框：主属性称号（欧皇 / 倾城 / 霸王 / 奇谋）
    local mainAttr = choices[8] and choices[8].attributeName
    if mainAttr then
        tags[#tags + 1] = ATTR_TITLES[mainAttr] or mainAttr
    end

    -- 第 6 框：九宫格阵营短称号，条件和命运页显示一致
    local totals = AP_GetFateAttributeTotals(true)
    local noLevelLock = AP_DB.fate.nuliai
    if choices[30] ~= nil and ((UnitLevel("player") or 0) >= 30 or noLevelLock) then
        local alignKey = GetFateAlignment(totals)
        local info = FATE_ALIGNMENTS[alignKey] or FATE_ALIGNMENTS.NN
        if info and info.title and info.title ~= "" then
            tags[#tags + 1] = info.title
        end
    end

    -- 第 7 框：逆天改命（40 级抉择完成后翻开才有）
    if choices[40] then
        local second = AP_GetSecondBirthTrait and AP_GetSecondBirthTrait()
        if second and second.name and second.name ~= "" then
            tags[#tags + 1] = second.name
        end
    end

    return tags
end

-- 刷新雷达与右侧条目
local function RefreshChoiceBoxes()
    EnsureFateDB()
    local totals = AP_GetFateAttributeTotals(true)

    -- 第二到第四行：只显示选择名，不再写“第一年/第二年/第五年”。框宽跟着文字长度走。
    for i = 1, 3 do
        local row = fateRows[i + 1]
        row.value:SetText(ChoiceBoxValue(AP_DB.fate.choices[rowLevels[i]]))
        row:SetWidth(ROW_W)
    end

    -- 第五行：第一主属性（第八年选择）的称号
    local mainAttr = AP_DB.fate.choices[8] and AP_DB.fate.choices[8].attributeName
    local titleRow = fateRows[5]
    local titleColor = mainAttr and ATTR_COLORS[mainAttr] or { 0.45, 0.42, 0.38 }
    titleRow.attrName = mainAttr
    titleRow.color = titleColor
    titleRow:SetBackdropBorderColor(titleColor[1], titleColor[2], titleColor[3], 1)
    titleRow.title:SetText(mainAttr and (ATTR_TITLES[mainAttr] or mainAttr) or "尚未选择")
    titleRow.title:SetTextColor(titleColor[1], titleColor[2], titleColor[3])
    titleRow:SetWidth(ROW_W)

    -- 第六行：完成 30 级奇遇后才显示九宫格阵营；清空抉择后会重新隐藏。
    -- 调试身份（/AP nuliai 开启）不受等级限制，但仍要求 30 级记录存在。
    local alignRow = fateRows[6]
    local noLevelLock = AP_DB and AP_DB.fate and AP_DB.fate.nuliai
    local hasAlignChoice = AP_DB and AP_DB.fate and AP_DB.fate.choices
        and AP_DB.fate.choices[30] ~= nil
    if hasAlignChoice and ((UnitLevel("player") or 0) >= 30 or noLevelLock) then
        local alignKey = GetFateAlignment(totals)
        local info = FATE_ALIGNMENTS[alignKey] or FATE_ALIGNMENTS.NN
        alignRow.alignInfo = info
        alignRow.alignKey = alignKey
        alignRow.title:SetText(info.title)
        alignRow.title:SetTextColor(info.color[1], info.color[2], info.color[3])
        alignRow:SetBackdropBorderColor(info.color[1], info.color[2], info.color[3], 1)
        alignRow:SetWidth(ROW_W)
        if historyMode then alignRow:Hide() else alignRow:Show() end
    else
        alignRow.alignInfo = nil
        alignRow.alignKey = nil
        alignRow:Hide()
    end

    -- 雷达数值：按固定满格值缩放，不再用“当前最高项”拉满。
    -- 以前最高项永远顶到边缘，属性才 20 左右看起来就快满了。
    local RADAR_MAX = 50
    for _, name in ipairs(ATTR_ORDER) do
        radarValues[name] = totals[name] or 0
    end

    local d = {}
    for _, name in ipairs(ATTR_ORDER) do
        local v = math.min(math.max(0, radarValues[name]), RADAR_MAX)
        d[name] = math.max(1, RR * v / RADAR_MAX)
    end
    local right, left, top, bottom = d["魅力"], d["狡诈"], d["幸运"], d["勇猛"]

    -- 四个属性点：上=幸运，右=魅力，下=勇猛，左=狡诈
    local points = {
        { RC, RC - top },
        { RC + right, RC },
        { RC, RC + bottom },
        { RC - left, RC },
    }

    -- 填充四个直角三角形：顶点 = 中心 ± 半径 × 属性占比
    local f1 = fills[1]
    f1:ClearAllPoints()
    f1:SetPoint("TOPLEFT", radar, "TOPLEFT", RC, -RC)
    f1:SetSize(math.max(1, right), math.max(1, bottom))
    f1:SetTexCoord(0, 1, 0, 1)

    local f2 = fills[2]
    f2:ClearAllPoints()
    f2:SetPoint("TOPRIGHT", radar, "TOPLEFT", RC, -RC)
    f2:SetSize(math.max(1, left), math.max(1, bottom))
    f2:SetTexCoord(1, 0, 0, 1)

    local f3 = fills[3]
    f3:ClearAllPoints()
    f3:SetPoint("BOTTOMLEFT", radar, "TOPLEFT", RC, -RC)
    f3:SetSize(math.max(1, right), math.max(1, top))
    f3:SetTexCoord(0, 1, 1, 0)

    local f4 = fills[4]
    f4:ClearAllPoints()
    f4:SetPoint("BOTTOMRIGHT", radar, "TOPLEFT", RC, -RC)
    f4:SetSize(math.max(1, left), math.max(1, top))
    f4:SetTexCoord(1, 0, 1, 0)

    -- 不再画深红描边：这条四边形边线在雷达图里看起来像红色相交线，已经去掉。
    -- 属性形状仍由半透明红色填充、顶点星星和标签表示。

    -- 四个顶点星星
    for i = 1, 4 do
        radarDots[i]:ClearAllPoints()
        radarDots[i]:SetPoint("CENTER", radar, "TOPLEFT", points[i][1], -points[i][2])
    end

    -- 第二命中注定框：第 40 年抉择完成后才出现
    if AP_RefreshSecondTraitBox then AP_RefreshSecondTraitBox() end

    -- 人物志：只显示当前 D&D 阵营的长文案
    RefreshChronicle(alignRow.alignKey)

    -- 四维变化会改变九宫格阵营，书页主题跟着一起换。
    AP_SyncAlignmentTheme(totals)
end

RefreshChoiceBoxes()

-- 历史记录滚动框：默认隐藏；右键头像后整页显示。
-- 普通模式顶部在雷达/条目下方；历史模式顶部移到分割线下方（给「回到人物面板」留一行）。
local HISTORY_TOP = ROW_Y - RADAR_SIZE - 12
local HISTORY_TOP_FULL = -96
local historyScroll = CreateFrame("ScrollFrame", "AP_FateHistoryScroll", rightPage, "UIPanelScrollFrameTemplate")
local function AlignHistoryScroll()
    local xhs = AP_AboutXhsLink
    local xhsBottom = xhs and xhs:GetBottom()
    local pageBottom = rightPage:GetBottom()
    historyScroll:ClearAllPoints()
    -- 左边缘对齐角色名（名字牌从页左 30 开始，名字本身再 +2）
    historyScroll:SetPoint("TOPLEFT", rightPage, "TOPLEFT", 32,
        historyMode and HISTORY_TOP_FULL or HISTORY_TOP)
    if xhsBottom and pageBottom then
        historyScroll:SetPoint("BOTTOMRIGHT", rightPage, "BOTTOMRIGHT", -35, xhsBottom - pageBottom)
    else
        historyScroll:SetPoint("BOTTOMRIGHT", rightPage, "BOTTOMRIGHT", -35, 40)
    end
end
AlignHistoryScroll()

-- 「回到人物面板」：历史模式下显示在分割线下方第一行、靠右。
-- 先声明，SetHistoryMode 里要用到。
local backToPanelBtn
local function SetHistoryMode(on)
    historyMode = on and true or false
    if historyMode then
        radar:Hide()
        chronicleFrame:Hide()
        for i = 1, 6 do
            if fateRows[i] then fateRows[i]:Hide() end
        end
        if secondTraitRow then secondTraitRow:Hide() end
        backToPanelBtn:Show()
        historyScroll:Show()
        AlignHistoryScroll()
    else
        radar:Show()
        for i = 1, 5 do
            if fateRows[i] then fateRows[i]:Show() end
        end
        RefreshChoiceBoxes() -- 第 6 行（30 级后的阵营）由它决定显示与否
        backToPanelBtn:Hide()
        historyScroll:Hide()
    end
end

backToPanelBtn = CreateFrame("Button", nil, rightPage, "UIPanelButtonTemplate")
backToPanelBtn:SetSize(130, 24)
backToPanelBtn:SetPoint("TOPRIGHT", rightPage, "TOPRIGHT", -32, -64)
backToPanelBtn:SetText(AP_L["FATE_BACK_TO_PANEL"])
backToPanelBtn:SetScript("OnClick", function() SetHistoryMode(false) end)
backToPanelBtn:Hide()

-- 默认不显示抉择历史；右键头像后再整页展开。
historyScroll:Hide()

-- 每次切回这一页：名字、三个框、滚动区都重新对齐/刷新一次
rightPage:HookScript("OnShow", function()
    RefreshNameDisplay()
    AP_RefreshBirthTraitBox()
    SetHistoryMode(false) -- 每次回到这一页，先显示人物面板
    AlignHistoryScroll()
end)
if AP_MainFrame then
    AP_MainFrame:HookScript("OnShow", function()
        RefreshNameDisplay()
        AP_RefreshBirthTraitBox()
        SetHistoryMode(false)
        AlignHistoryScroll()
    end)
end

-- 登录后再刷新一次，避免字体/存档/角色数据在登录后才最终确定
local alignLogin = CreateFrame("Frame")
alignLogin:RegisterEvent("PLAYER_LOGIN")
alignLogin:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    RefreshNameDisplay()
    AP_RefreshBirthTraitBox()
    RefreshChoiceBoxes()
    AlignHistoryScroll()
end)

-- 把外面还要用的控件/函数交出去，其余全部留在构建函数内部
return {
    historyScroll = historyScroll,
    RefreshChoiceBoxes = RefreshChoiceBoxes,
    SetHistoryMode = SetHistoryMode,
    portraitBtn = portraitBtn,
}
end)()

local historyChild = CreateFrame("Frame", nil, fateHeader.historyScroll)
historyChild:SetWidth(305) -- 右缘给滚动条留位置
fateHeader.historyScroll:SetScrollChild(historyChild)

-- 历史记录控件池：每条抉择 = 一个小标题（比正文大一号）+ 一段正文。
-- 以前整页只有一个 FontString，年份行和正文一样大；拆开后年份行才能放大。
local historyWidgets = {}
local historyFontPath
do
    local first = historyChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    historyFontPath = first:GetFont()
    first:Hide()
    historyWidgets[1] = first
end

local function GetHistoryWidget(index)
    local fs = historyWidgets[index]
    if not fs then
        fs = historyChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        historyWidgets[index] = fs
    end
    return fs
end

-- 找当前等级里最早的一个“已解锁但还没选”的抉择。
-- 数据来自当前职业配置的 levels；补新等级后这里会自动跟着变。
local function GetPendingLevel()
    EnsureFateDB()
    local C = GetClassConfig()
    if not C then return nil end
    -- 神器破碎时暂停所有抉择
    if IsBroken() then return nil end
    local playerLevel = UnitLevel("player") or 1
    local best = nil
    for level in pairs(C.levels) do
        -- 第十年只要武器已经获得，就不再要求重做；
        -- 第三十年分两步：先做核心解锁卡（coreCardDone），再做普通四选一（choices[30]）。
        local done
        if level == 10 then
            done = AP_DB.fate.choices[10] or AP_DB.fate.weapon
        elseif level == 30 then
            done = AP_DB.fate.coreCardDone and AP_DB.fate.choices[30]
        else
            done = AP_DB.fate.choices[level]
        end
        -- 出现条件只看等级：到达对应等级、且还没选过，就进入待选
        if level <= playerLevel and not done then
            if not best or level < best then best = level end
        end
    end
    return best
end

local function RefreshPendingEntry()
    -- 待选状态影响顶部头像的光圈，以及人物卡最后一个「主界面」图标的金光
    if AP_SetFatePortraitPending then
        AP_SetFatePortraitPending(GetPendingLevel() ~= nil)
    end
    if AP_EmoteUI and AP_EmoteUI.RefreshMiniLocks then
        AP_EmoteUI.RefreshMiniLocks()
    end
end

local function RefreshHistory()
    EnsureFateDB()
    local choices = AP_DB.fate.choices
    local conversions = AP_DB.fate.conversions or {}
    local entries = {}
    local isEnglish = AP_UseEnglish
    -- 倒序：最新的一年永远在最上面
    for level = 60, 1, -1 do
        local c = choices[level]
        if c then
            local tag = c.factionName or c.title
            if isEnglish then
                -- 1/2 级优先用选项标题查；tag 里存的是出身组/流派名，容易查不到
                local entry = c.title and AP_FateText.GetHistoryEntry(level, c.title)
                if not entry and tag and tag ~= c.title then
                    entry = AP_FateText.GetHistoryEntry(level, tag)
                end
                local headline = "【" .. string.format(AP_L["FATE_HISTORY_YEAR"], level)
                if entry then headline = headline .. " · " .. entry[1] end
                table.insert(entries, {
                    headline = headline .. "】",
                    body = (entry and entry[2]) or c.text or "",
                })
            else
                local headline = "【" .. LevelToYearText(level)
                if tag then headline = headline .. " · " .. tag end
                local body = {}
                if c.title and c.title ~= c.factionName and c.title ~= tag then
                    table.insert(body, "「" .. c.title .. "」")
                end
                table.insert(body, c.text or "")
                if c.attributeName and (c.bonus or 0) > 0 then
                    table.insert(body, "|cffd4af5a" .. c.attributeName .. " +" .. c.bonus .. "|r")
                end
                if c.weaponStats and c.weaponStats ~= "" then
                    table.insert(body, "|cffd4af5a" .. c.weaponStats .. "|r")
                end
                if c.tribeStory then
                    table.insert(body, "|cff6b5a45" .. c.tribeStory .. "|r")
                end
                if c.trainStory then
                    table.insert(body, "|cff6b5a45" .. c.trainStory .. "|r")
                end
                if c.effect == "rep" then
                    table.insert(body, "|cffffd700流派声望 +5%|r")
                elseif c.effect == "core" then
                    -- 30 级前核心技能还没解锁：这项加成实际作用于技能熟练度，会汇入核心球池影响以后的核心等级
                    if level < 30 then
                        table.insert(body, "|cffffd700技能熟练度 +5%|r")
                    else
                        table.insert(body, "|cffffd700核心修炼 +5%|r")
                    end
                elseif c.effect == "rep10" then
                    table.insert(body, "|cffffd700流派声望 +10%|r")
                elseif c.effect == "core10" then
                    table.insert(body, "|cffffd700核心修炼 +10%|r")
                elseif c.effect == "rep15" then
                    table.insert(body, "|cffffd700流派声望 +15%|r")
                elseif c.effect == "crisis" and c.result then
                    table.insert(body, "|cffff8000" .. c.result .. "|r")
                end
                table.insert(entries, { headline = headline .. "】", body = table.concat(body, "\n") })
            end
        end

        -- 同一年里的转投放在该年抉择之后；多次转投则后发生的先显示
        for i = #conversions, 1, -1 do
            local conv = conversions[i]
            if (conv.level or 5) == level then
                if isEnglish then
                    local classToken = select(2, UnitClass("player"))
                    local ft = AP_FactionText and (AP_FactionText[AP_LocaleCode] or AP_FactionText.enUS)
                    local byClass = ft and ft[classToken]
                    local fromEntry = byClass and conv.from and byClass[conv.from]
                    local toEntry = byClass and conv.to and byClass[conv.to]
                    local fromName = (fromEntry and fromEntry.name) or conv.fromName or "?"
                    local toName = (toEntry and toEntry.name) or conv.toName or "?"
                    table.insert(entries, {
                        headline = "【" .. string.format(AP_L["FATE_HISTORY_YEAR"], level) ..
                            " · " .. AP_L["FATE_HISTORY_CONVERSION_TITLE"] .. "】",
                        body = string.format(AP_L["FATE_HISTORY_CONVERSION_BODY"], fromName, toName),
                    })
                else
                    table.insert(entries, {
                        headline = "【" .. LevelToYearText(level) .. " · 转投】",
                        body = conv.text or
                            ("你从「" .. (conv.fromName or "?") .. "」转投「" .. (conv.toName or "?") .. "」。"),
                    })
                end
            end
        end
    end

    local widgetIndex = 1
    local y = 0

    local function PlaceWidget(text, fontSize, spacing)
        local fs = GetHistoryWidget(widgetIndex)
        widgetIndex = widgetIndex + 1
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", historyChild, "TOPLEFT", 0, -y)
        fs:SetWidth(301)
        fs:SetJustifyH("LEFT")
        fs:SetSpacing(spacing or 4)
        fs:SetFont(historyFontPath, fontSize, "")
        fs:SetText(text)
        fs:Show()
        y = y + fs:GetStringHeight()
        return fs
    end

    if #entries == 0 then
        local fs = PlaceWidget(AP_L["FATE_HISTORY_EMPTY_PAGE"], 13, 4)
        AP_Theme.Paint(fs, "inkSoft")
    else
        for _, entry in ipairs(entries) do
            -- 年份小标题：比正文大一号（15 / 13）
            local head = PlaceWidget(entry.headline, 15, 0)
            AP_Theme.Paint(head, "ink")
            y = y + 2
            if entry.body and entry.body ~= "" then
                local b = PlaceWidget(entry.body, 13, 4)
                AP_Theme.Paint(b, "ink")
                y = y + 10
            else
                y = y + 4
            end
        end
    end

    -- 隐藏本次没用到的旧控件
    for i = widgetIndex, #historyWidgets do
        historyWidgets[i]:Hide()
    end

    -- 根据文字高度撑开滚动子层，并回到顶部
    historyChild:SetHeight(math.max(1, y))
    fateHeader.historyScroll:SetVerticalScroll(0)
    -- 抉择可能刚变化：同步刷新顶部三个框
    fateHeader.RefreshChoiceBoxes()
end

RefreshPendingEntry()
RefreshHistory()
RefreshWeaponPage()

-- 右键设定页中间的头像：右页整页换成命运抉择履历。
-- 左键保留原来的「打开待选抉择」行为。
if fateHeader.portraitBtn then
    local portraitBtn = fateHeader.portraitBtn
    local originalPortraitClick = portraitBtn:GetScript("OnClick")
    portraitBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    portraitBtn:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            fateHeader.SetHistoryMode(true)
            RefreshHistory()
            return
        end
        -- 左键仍只负责打开待选抉择；武器任务改到灵魂武器右页点击完成。
        if GetPendingLevel() and originalPortraitClick then
            originalPortraitClick(self, button)
        end
    end)
end

-- ==========================================
-- 核心培养页的「尚未解锁」占位
-- ==========================================
-- 第三十年核心解锁卡完成之前，整页盖一层接近书页的米黄色，只显示解锁提示和球池蓄力。
-- 书签不再拦入口，玩家点进去看到的就是这一页。
local corePanel = AP_Panels and AP_Panels[4]
if corePanel then
    -- 锁层直接用 Book.tga 的同一块纹理铺回去：书框纹理和书页质感都保留
    local lockLayer = CreateFrame("Frame", "AP_FateCoreLock", corePanel)
    lockLayer:SetAllPoints(corePanel)
    -- 高于核心 UI（左侧按钮最高 left+30），但低于右上角的关闭按钮
    lockLayer:SetFrameLevel(corePanel:GetFrameLevel() + 35)
    lockLayer:EnableMouse(true) -- 挡住下面被盖住的核心 UI 按钮

    local lockBg = lockLayer:CreateTexture(nil, "BACKGROUND")
    lockBg:SetAllPoints()
    lockBg:SetTexCoord(0, 1024 / 1024, 0, 798 / 1024)
    lockBg:SetVertexColor(1, 1, 1)
    AP_FateCoreLockBg = lockBg
    -- 锁层跟随当前书页主题
    if AP_ApplyTheme then
        AP_ApplyTheme((AP_DB and AP_DB.ui and AP_DB.ui.theme) or "neutral")
    end

    -- 锁层下方（左页）居中显示球池；标题放在球池上方，说明放在球池下方，避免互相遮挡。
    -- 坐标相对整本书的左上角（corePanel 的 TOPLEFT）。
    local lockTitle = lockLayer:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    lockTitle:SetPoint("TOP", corePanel, "TOP", -217, -168)
    lockTitle:SetFont(lockTitle:GetFont(), 28, "OUTLINE")
    lockTitle:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    lockTitle:SetText(AP_L["FATE_CORE_LOCK_TITLE"])

    local lockDesc = lockLayer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lockDesc:SetPoint("TOP", corePanel, "TOP", -217, -470)
    lockDesc:SetWidth(340)
    lockDesc:SetJustifyH("CENTER")
    lockDesc:SetSpacing(4)
    lockDesc:SetFont(lockDesc:GetFont(), 16, "")
    lockDesc:SetTextColor(AP_Theme.inkSoft[1], AP_Theme.inkSoft[2], AP_Theme.inkSoft[3])
    lockDesc:SetText(AP_L["FATE_CORE_LOCK_DESC"])

    -- 右页：可展开的「核心球池说明」（锁层盖住右页时也能点开）
    local lockPoolToggle = lockLayer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lockPoolToggle:SetPoint("TOPLEFT", corePanel, "TOPLEFT", 590, -178)
    lockPoolToggle:SetFont(lockPoolToggle:GetFont(), 15, "")
    lockPoolToggle:SetTextColor(0.50, 0.30, 0.10)

    local lockPoolText = lockLayer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lockPoolText:SetPoint("TOPLEFT", corePanel, "TOPLEFT", 590, -206)
    lockPoolText:SetWidth(300)
    lockPoolText:SetJustifyH("LEFT")
    lockPoolText:SetSpacing(4)
    lockPoolText:SetFont(lockPoolText:GetFont(), 13, "")
    lockPoolText:SetTextColor(AP_Theme.ink[1], AP_Theme.ink[2], AP_Theme.ink[3])
    lockPoolText:SetText(AP_L["SPOT_CORE_POOL_INTRO_TEXT"])
    lockPoolText:Hide()

    local lockPoolOpen = false
    local function RefreshLockPoolIntro()
        lockPoolToggle:SetText((lockPoolOpen and "[-] " or "[+] ") .. AP_L["SPOT_CORE_POOL_INTRO_TITLE"])
        lockPoolText:SetShown(lockPoolOpen)
    end
    RefreshLockPoolIntro()

    local lockPoolBtn = CreateFrame("Button", nil, lockLayer)
    lockPoolBtn:SetPoint("TOPLEFT", lockPoolToggle, "TOPLEFT", -4, 4)
    lockPoolBtn:SetPoint("BOTTOMRIGHT", lockPoolToggle, "BOTTOMRIGHT", 6, -4)
    lockPoolBtn:SetFrameLevel(lockLayer:GetFrameLevel() + 1)
    lockPoolBtn:SetScript("OnClick", function()
        lockPoolOpen = not lockPoolOpen
        RefreshLockPoolIntro()
    end)

    function AP_RefreshCoreLock()
        EnsureFateDB()
        -- 解锁条件：30 级 + 第三十年核心解锁卡（与 Core/Emotes 共用 AP_IsCoreUnlocked）
        local unlocked = AP_IsCoreUnlocked and AP_IsCoreUnlocked()
        -- 锁层用书页纹理盖住核心 UI，解锁后收起
        lockLayer:SetShown(not unlocked)
    end
    AP_RefreshCoreLock()
end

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
-- 危机/奇遇卡在弹窗段才创建，这里先声明，关闭弹窗时统一收起来
local crisisCard
local encounterCard
-- 从调试面板打开的奇遇/危机，结算后回到调试面板
local debugReturnToAdmin = false

-- 关闭弹窗后的统一收尾：隐藏危机/奇遇卡，必要时把书还回去。
local function RestoreAfterFateOverlay()
    if crisisCard then crisisCard:Hide() end
    if encounterCard then encounterCard:Hide() end
    if bookWasShownBeforeChoice and AP_MainFrame then
        AP_MainFrame:Show()
    end
    bookWasShownBeforeChoice = false
end

local function CloseFateOverlay()
    if overlay:IsShown() then
        overlay:Hide() -- 触发 OnHide，由它统一收尾
    else
        RestoreAfterFateOverlay()
    end
end

-- 按 ESC 也能关闭命运抉择：加入 UISpecialFrames 后，ESC 会直接隐藏这个窗口。
overlay:SetScript("OnHide", RestoreAfterFateOverlay)
tinsert(UISpecialFrames, "AP_FateOverlay")

-- 不压暗整屏，也不放外层大卡片：三个选项框独立悬浮，
-- 框与框之间直接露出游戏画面。
local card = CreateFrame("Frame", nil, overlay)
card:SetSize(680, 620)
card:SetPoint("CENTER")

-- 右上角 ×：玩家可以关掉稍后再选，书页右页仍会保留入口
local closeFateBtn = CreateFrame("Button", nil, card, "UIPanelCloseButton")
closeFateBtn:SetPoint("TOPRIGHT", card, "TOPRIGHT", -4, -4)
closeFateBtn:SetScript("OnClick", function() CloseFateOverlay() end)

-- 左上角品牌标识：方便玩家截图传播时，让没装插件的人也看到插件名
local cardBrand = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
cardBrand:SetPoint("TOPLEFT", card, "TOPLEFT", 4, -6)
cardBrand:SetWidth(600)
cardBrand:SetJustifyH("CENTER")
cardBrand:SetFont(cardBrand:GetFont(), 13, "OUTLINE")
cardBrand:SetTextColor(0.80, 0.70, 0.50)
cardBrand:SetText("Azeroth Parallel 艾泽拉斯平行宇宙 (C) · 命运抉择")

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
local currentOptions = nil  -- 当前弹窗实际显示的选项（属性抉择会打乱顺序）

local function UpdateOptionVisuals()
    for i, btn in ipairs(optionButtons) do
        local fx = btn.optionEffect
        if i == selectedIndex then
            btn:SetBackdropColor(0.19, 0.15, 0.09, 1)
            if fx == "encounter" then
                btn:SetBackdropBorderColor(1, 0.85, 0.35, 1)
            elseif fx == "crisis" then
                btn:SetBackdropBorderColor(0.85, 0.25, 0.18, 1)
            else
                btn:SetBackdropBorderColor(0.95, 0.78, 0.40, 1)
            end
            if btn.title then btn.title:SetTextColor(1, 0.88, 0.55) end
            btn.text:SetTextColor(0.96, 0.90, 0.76)
        else
            btn:SetBackdropColor(0.09, 0.08, 0.07, 0.98)
            if fx == "encounter" then
                btn:SetBackdropBorderColor(0.85, 0.65, 0.20, 1)
            elseif fx == "crisis" then
                btn:SetBackdropBorderColor(0.55, 0.12, 0.10, 1)
            else
                btn:SetBackdropBorderColor(0.42, 0.36, 0.25, 1)
            end
            if btn.title then btn.title:SetTextColor(0.86, 0.72, 0.40) end
            btn.text:SetTextColor(0.80, 0.76, 0.66)
        end
    end
end

local confirmBtn

-- 按等级取选项：1 级按种族取三条渊源，2/5 级动态生成四张流派卡。
local function GetOptionsFor(data, faction, level)
    if data.options then
        local result = {}
        for i, opt in ipairs(data.options) do
            if opt.effect == "encounter" then
                -- 奇遇在选项里保持神秘：只显示问号，点进去才揭晓
                local ev = GetFixedEvent(level, "encounter")
                result[i] = {
                    title = "奇遇",
                    text = "你不知道前方等着什么，只能走进去看看。",
                    hint = "随机奇遇",
                    effect = "encounter",
                    icon = "Interface\\Icons\\INV_Misc_QuestionMark",
                    event = ev,
                }
            elseif opt.effect == "crisis" then
                local ev = GetFixedEvent(level, "crisis")
                result[i] = {
                    title = ev.name,
                    text = ev.shortText or ev.text,
                    hint = "战斗判定 · 耐久 -1",
                    effect = "crisis",
                    icon = ev.icon,
                    event = ev,
                }
            else
                result[i] = opt
            end
        end
        return result
    end
    if data.mode == "high" then return BuildHighLevelOptions(data, level) end
    if data.mode == "hometown" then return BuildHometownOptions(data) end
    if data.mode == "faction" then return BuildFactionOptions(data) end
    return data.factions[faction]
end

-- 属性抉择每次都打乱四张卡的顺序，避免玩家发现“第一个总是幸运”。
local function ShuffleOptions(options)
    local copy = {}
    for i, v in ipairs(options) do copy[i] = v end
    for i = #copy, 2, -1 do
        local j = math.random(i)
        copy[i], copy[j] = copy[j], copy[i]
    end
    return copy
end

local StartCrisis     -- 危机战斗卡在弹窗段定义，前面先占个名字
local StartEncounter  -- 奇遇结果卡同上

local function CommitChoice(level)
    EnsureFateDB()
    local C = GetClassConfig()
    local d = C and C.levels[level]
    if not d then return end

    local faction = currentFaction or GetPlayerFaction()
    local options = currentOptions or GetOptionsFor(d, faction, level)
    local opt = options and selectedIndex and options[selectedIndex]
    if not opt then return end

    -- 1 级记录的是“出身组”（白银之手·人类 / 白银之手·矮人 ……），
    -- 要顺着配置反查它属于哪个流派；8/9/11/12 是属性抉择，不记录流派。
    local chosen = opt.faction
    local originGroup
    if not chosen and level == 1 then
        originGroup = faction
        for _, g in ipairs(C.raceGroups) do
            if g.group == originGroup then
                chosen = g.faction
                break
            end
        end
        chosen = chosen or GetPlayerFaction()
    end

    local record = {
        option = selectedIndex,
        title = opt.title,
        text = opt.text,
        time = time(),
    }
    if originGroup then record.group = originGroup end
    if chosen then record.faction = chosen end
    -- 1 级优先显示更细的出身组名，比如“白银之手·人类”。
    -- 天裔战士这类没有默认流派的出身组，chosen 会是 nil，
    -- 但仍然要把“天裔”这个名字记进历史里。
    if originGroup or chosen then
        record.factionName = (originGroup and C.groupNames and C.groupNames[originGroup])
            or (C.factionNames and C.factionNames[chosen]) or chosen
    end
    if opt.effect then record.effect = opt.effect end

    if opt.effect == "encounter" then
        -- 奇遇先进入结果卡，告诉玩家发生了什么
        if StartEncounter then StartEncounter(level, opt.event) end
        return
    elseif opt.effect == "crisis" then
        -- 危机先进入战斗卡，结算后再记录
        if StartCrisis then StartCrisis(level, opt.event) end
        return
    elseif opt.effect == "attr" then
        -- 26~29 的属性选项：随机一个属性 +2
        local attrs = { "luck", "charm", "bravery", "cunning" }
        local pick = attrs[math.random(#attrs)]
        record.attribute = pick
        record.attributeName = ATTRIBUTE_NAMES[pick]
        record.bonus = 2
    elseif opt.attribute then
        record.attribute = opt.attribute
        record.attributeName = ATTRIBUTE_NAMES[opt.attribute] or opt.attribute
        record.bonus = opt.bonus or 0
    end
    -- 21~24 的流派故事/修炼故事：自动生效并写进历史
    if d.tribeStory then record.tribeStory = d.tribeStory end
    if d.trainStory then record.trainStory = d.trainStory end

    if level == 2 then
        record.isHome = opt.isHome
    elseif level == 5 and chosen then
        record.alien = opt.alien
        -- 把 5 级选择同步到职业流派页
        AP_DB.flavor = AP_DB.flavor or {}
        AP_DB.flavor.currentFaction = chosen
        AP_DB.flavor.previewFaction = chosen
        AP_DB.flavor.rep = AP_DB.flavor.rep or {}
        if AP_DB.flavor.rep[chosen] == nil then AP_DB.flavor.rep[chosen] = 0 end
        -- 5 级之后，成长减半完全按命运记录判断，不再看阵营
        AP_DB.fate.factionChosen = true
        AP_DB.fate.alienFaction = opt.alien and chosen or nil
        if AP_FlavorUI and AP_FlavorUI.Refresh then AP_FlavorUI.Refresh() end
        -- 第一次拥有流派：卡片风格如果还没手动改过，会自动切到「流派」色
        if AP_EmoteUI and AP_EmoteUI.ApplyTheme then
            AP_EmoteUI.ApplyTheme(AP_DB.emote and AP_DB.emote.theme)
        end
        -- 人物卡上的流派图标从置灰变为可点
        if AP_EmoteUI and AP_EmoteUI.RefreshMiniLocks then
            AP_EmoteUI.RefreshMiniLocks()
        end
    end

    AP_DB.fate.choices[level] = record
    -- 第五年选完流派后，职业流派书签要从淡化状态点亮
    if level == 5 and AP_RefreshFlavorTabLock then AP_RefreshFlavorTabLock() end

    -- 属性抉择会改变神器属性，拿到武器后立即刷新左页
    if AP_DB.fate.weapon then RefreshWeaponPage() end

    CloseFateOverlay()
    RefreshPendingEntry()
    RefreshHistory()

    -- 第 40 年选完：人生感悟的加成照常生效，同时开启武器觉醒任务。
    if level == 40 then
        EnsureFateDB()
        local wa = AP_DB.fate.weaponAwaken
        if not wa or wa.stage ~= "done" then
            wa = wa or {}
            wa.stage = wa.stage or "kill"
            wa.kills = wa.kills or 0
            wa.needed = 100
            AP_DB.fate.weaponAwaken = wa
            if AP_ShowWeaponQuestCard then AP_ShowWeaponQuestCard() end
        end
    end

    -- 只有重要抉择点才在聊天框提示；普通抉择、奇遇、危机只写右页历史
    if (level == 1 or level == 2 or level == 5 or level == 30)
        and opt.effect ~= "encounter" and opt.effect ~= "crisis" then
        local suffix = (level == 5 and opt.alien) and "（异类）" or ""
        local label = record.factionName or record.title or opt.title or "未知"
        local gainText = ""
        if record.attributeName and (record.bonus or 0) > 0 then
            gainText = "，" .. record.attributeName .. " +" .. record.bonus
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd700[AP]|r 你已做出抉择：" ..
            label .. gainText .. suffix .. "。")
    end

    if AP_Fate and AP_Fate.Continue then AP_Fate.Continue() end
end

-- 三张竖卡并排，参考 sample.png：顶部标题、圆形图标、下方正文。
-- 尺寸按 660 宽的卡片算：180×3 + 18×2 = 576，左右各留 42。
local CARD_W, CARD_H, CARD_GAP = 190, 400, 18

-- 先建 7 张卡：萨满有 7 个流派，2/5 级需要同时显示 7 张；
-- 1 级只有 3 条渊源时，多出来的卡会自动隐藏。
for i = 1, 7 do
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

    -- 只保留图标，不再套圆环框
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(50, 50)
    icon:SetPoint("CENTER", btn, "TOP", 0, -82)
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

    -- 选项底部的小字提示：例如“流派声望 +5%”“随机属性 +2”
    local hint = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hint:SetPoint("BOTTOM", btn, "BOTTOM", 0, 12)
    hint:SetWidth(CARD_W - 24)
    hint:SetJustifyH("CENTER")
    hint:SetFont(hint:GetFont(), 12, "")
    hint:SetTextColor(0.88, 0.72, 0.36)
    hint:Hide()
    btn.hint = hint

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

    -- 英文悬停：只追加英文标题与一句摘要，中文卡片保持原样
    btn:HookScript("OnEnter", function(self)
        if not AP_UseEnglish then return end
        local opt = self.optionData
        if not opt or not opt.title then return end
        local entry
        if opt.effect == "crisis" then
            -- 危机事件名是随机的，英文侧先给一个通用说明
            local texts = AP_FateText and (AP_FateText[AP_LocaleCode] or AP_FateText.enUS)
            entry = texts and texts.common and texts.common.crisis
        else
            local _, classToken = UnitClass("player")
            entry = AP_FateText.GetOption(classToken, self.optionLevel, opt.title)
        end
        if not entry then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(entry[1], 1, 0.82, 0.25)
        if entry[2] then GameTooltip:AddLine(entry[2], 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    btn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    optionButtons[i] = btn
end

confirmBtn = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
confirmBtn:SetSize(180, 34)
confirmBtn:SetPoint("BOTTOM", card, "BOTTOM", 0, 28)

-- 品牌行放在红色确定按钮下方，居中，和按钮留一点间隔
cardBrand:ClearAllPoints()
cardBrand:SetPoint("TOP", confirmBtn, "BOTTOM", 0, -4)
confirmBtn:SetText("确认抉择")
confirmBtn:SetAlpha(0.4)
confirmBtn:SetScript("OnClick", function()
    if not selectedIndex or not currentLevel then return end
    CommitChoice(currentLevel)
end)

-- 第十年的武器卡会用到这些故事卡，先声明，稍后再创建
local coreCard
local upgradeCard

-- ==========================================
-- 第十年：灵魂武器展示卡
-- ==========================================
-- 这不是选择题，而是武器成型后的展示；玩家点「收下」才会写入存档。
local weaponCard = CreateFrame("Frame", nil, card, "BackdropTemplate")
weaponCard:SetSize(190, 470)
weaponCard:SetPoint("CENTER", card, "CENTER", 0, -8)
weaponCard:SetBackdrop({
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
weaponCard:SetBackdropColor(0.09, 0.08, 0.07, 0.98)
weaponCard:SetBackdropBorderColor(0.72, 0.55, 0.25, 1)
weaponCard:Hide()

local weaponRing = weaponCard:CreateTexture(nil, "ARTWORK")
weaponRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
weaponRing:SetSize(108, 108)
weaponRing:SetPoint("TOP", weaponCard, "TOP", 0, -20)
weaponRing:SetVertexColor(0.55, 0.55, 0.55) -- 10 级：灰色品质框

local weaponPreviewIcon = weaponCard:CreateTexture(nil, "ARTWORK")
weaponPreviewIcon:SetSize(60, 60)
weaponPreviewIcon:SetPoint("CENTER", weaponRing, "CENTER", 0, 0)
weaponPreviewIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

local weaponNameFS = weaponCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
weaponNameFS:SetPoint("TOP", weaponCard, "TOP", 0, -146)
weaponNameFS:SetWidth(166)
weaponNameFS:SetJustifyH("CENTER")
weaponNameFS:SetFont(weaponNameFS:GetFont(), 18, "OUTLINE")
weaponNameFS:SetTextColor(0.70, 0.70, 0.70)

local weaponStoryFS = weaponCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponStoryFS:SetPoint("TOP", weaponCard, "TOP", 0, -178)
weaponStoryFS:SetWidth(166)
weaponStoryFS:SetJustifyH("CENTER")
weaponStoryFS:SetSpacing(3)
weaponStoryFS:SetFont(weaponStoryFS:GetFont(), 14, "")
weaponStoryFS:SetTextColor(0.85, 0.82, 0.75)

-- 第十年武器卡：英文环境悬停显示通用英文说明，正文保持中文
weaponCard.hover = CreateFrame("Frame", nil, weaponCard)
weaponCard.hover:SetPoint("TOPLEFT", weaponCard, "TOPLEFT", 6, -6)
weaponCard.hover:SetPoint("TOPRIGHT", weaponCard, "TOPRIGHT", -6, -6)
weaponCard.hover:SetHeight(300)
weaponCard.hover:EnableMouse(true)
weaponCard.hover:SetScript("OnEnter", function(self)
    if not AP_UseEnglish then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(AP_L["FATE_WEAPON_HOVER_TITLE"], 1, 0.82, 0.25)
    GameTooltip:AddLine(AP_L["FATE_WEAPON_HOVER_DESC"], 1, 1, 1, true)
    GameTooltip:Show()
end)
weaponCard.hover:SetScript("OnLeave", function() GameTooltip:Hide() end)

local pendingWeapon = nil

local function ShowWeapon()
    local w = BuildWeapon()
    if not w then return end
    pendingWeapon = w

    weaponNameFS:SetText(w.name)
    weaponStoryFS:SetText(w.story or w.desc or "")
    weaponPreviewIcon:SetTexture(w.icon or "Interface\\Icons\\INV_Misc_QuestionMark")

    cardTitle:Hide()
    cardPrompt:Hide()
    for _, btn in ipairs(optionButtons) do btn:Hide() end
    confirmBtn:Hide()
    coreCard:Hide()
    upgradeCard:Hide()
    if crisisCard then crisisCard:Hide() end
    if encounterCard then encounterCard:Hide() end
    weaponCard:Show()

    bookWasShownBeforeChoice = AP_MainFrame and AP_MainFrame:IsShown() or false
    if AP_MainFrame and bookWasShownBeforeChoice then
        AP_MainFrame:Hide()
    end
    overlay:Show()
end

local acceptWeaponBtn = CreateFrame("Button", nil, weaponCard, "UIPanelButtonTemplate")
acceptWeaponBtn:SetSize(160, 32)
acceptWeaponBtn:SetPoint("BOTTOM", weaponCard, "BOTTOM", 0, 22)
acceptWeaponBtn:SetText(AP_L["FATE_WEAPON_ACCEPT"])
acceptWeaponBtn:SetScript("OnClick", function()
    if not pendingWeapon then return end
    EnsureFateDB()
    local w = pendingWeapon
    pendingWeapon = nil

    AP_DB.fate.weapon = w
    AP_DB.fate.choices[10] = {
        faction = w.faction,
        title = w.name,
        -- 书页上只留一句“弄了把顺手的旧武器”，具体描述和属性放在左页
        text = "你给自己弄了把顺手的旧武器。",
        weaponName = w.name,
        icon = w.icon,
        story = w.story,
        attack = w.attack,
        attributes = w.attributes,
        time = time(),
    }

    CloseFateOverlay()
    RefreshWeaponPage()
    RefreshPendingEntry()
    RefreshHistory()
    -- 拿到武器后，灵魂武器书签要从淡化状态点亮
    if AP_RefreshFlavorTabLock then AP_RefreshFlavorTabLock() end
    if AP_EmoteUI and AP_EmoteUI.RefreshMiniLocks then AP_EmoteUI.RefreshMiniLocks() end
    print("|cffffd700[AP]|r 你得到了「" .. tostring(w.name) .. "」，暂时用得顺手。")
    if AP_Fate and AP_Fate.Continue then AP_Fate.Continue() end
end)

-- ==========================================
-- 第三十年：核心技能解锁故事卡
-- ==========================================
coreCard = CreateFrame("Frame", nil, card, "BackdropTemplate")
coreCard:SetSize(190, 470)
coreCard:SetPoint("CENTER", card, "CENTER", 0, -8)
coreCard:SetBackdrop({
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
coreCard:SetBackdropColor(0.09, 0.08, 0.07, 0.98)
coreCard:SetBackdropBorderColor(0.72, 0.55, 0.25, 1)
coreCard:Hide()

local coreRing = coreCard:CreateTexture(nil, "ARTWORK")
coreRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
coreRing:SetSize(76, 76)
coreRing:SetPoint("TOP", coreCard, "TOP", 0, -30)
coreRing:SetVertexColor(0.85, 0.68, 0.35)

local coreIcon = coreCard:CreateTexture(nil, "ARTWORK")
coreIcon:SetSize(54, 54)
coreIcon:SetPoint("CENTER", coreRing, "CENTER", 0, 0)
coreIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

local coreNameFS = coreCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
coreNameFS:SetPoint("TOP", coreCard, "TOP", 0, -110)
coreNameFS:SetWidth(166)
coreNameFS:SetJustifyH("CENTER")
coreNameFS:SetFont(coreNameFS:GetFont(), 18, "OUTLINE")
coreNameFS:SetTextColor(0.92, 0.78, 0.42)

local coreStoryFS = coreCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
coreStoryFS:SetPoint("TOP", coreCard, "TOP", 0, -142)
coreStoryFS:SetWidth(166)
coreStoryFS:SetJustifyH("CENTER")
coreStoryFS:SetSpacing(3)
coreStoryFS:SetFont(coreStoryFS:GetFont(), 14, "")
coreStoryFS:SetTextColor(0.85, 0.82, 0.75)

-- 第三十年核心解锁卡：英文环境悬停显示通用英文说明
coreCard.hover = CreateFrame("Frame", nil, coreCard)
coreCard.hover:SetPoint("TOPLEFT", coreCard, "TOPLEFT", 6, -6)
coreCard.hover:SetPoint("TOPRIGHT", coreCard, "TOPRIGHT", -6, -6)
coreCard.hover:SetHeight(300)
coreCard.hover:EnableMouse(true)
coreCard.hover:SetScript("OnEnter", function(self)
    if not AP_UseEnglish then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(AP_L["FATE_CORE_HOVER_TITLE"], 1, 0.82, 0.25)
    GameTooltip:AddLine(AP_L["FATE_CORE_HOVER_DESC"], 1, 1, 1, true)
    GameTooltip:Show()
end)
coreCard.hover:SetScript("OnLeave", function() GameTooltip:Hide() end)

local pendingCoreUnlock = false
-- 当前这张卡是不是“连续点击待选抉择”链条里弹出来的（完成上一个抉择后由 Continue 自动接上的）
-- 用来区分：30 级核心卡的后续四选一要不要继续自动弹。
local currentChoiceViaContinue = false

local function ShowCoreStory()
    EnsureFateDB()
    local C = GetClassConfig()
    local originTitle = (AP_DB.fate.choices[1] and AP_DB.fate.choices[1].title) or "出身"
    coreNameFS:SetText(AP_L["FATE_CORE_HOVER_TITLE"])
    coreIcon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    coreStoryFS:SetText(string.format((C and C.coreStory) or CORE_STORY, originTitle))
    pendingCoreUnlock = true

    cardTitle:Hide()
    cardPrompt:Hide()
    for _, btn in ipairs(optionButtons) do btn:Hide() end
    confirmBtn:Hide()
    weaponCard:Hide()
    upgradeCard:Hide()
    if crisisCard then crisisCard:Hide() end
    if encounterCard then encounterCard:Hide() end
    coreCard:Show()

    bookWasShownBeforeChoice = AP_MainFrame and AP_MainFrame:IsShown() or false
    if AP_MainFrame and bookWasShownBeforeChoice then
        AP_MainFrame:Hide()
    end
    overlay:Show()
end

local acceptCoreBtn = CreateFrame("Button", nil, coreCard, "UIPanelButtonTemplate")
acceptCoreBtn:SetSize(160, 32)
acceptCoreBtn:SetPoint("BOTTOM", coreCard, "BOTTOM", 0, 22)
acceptCoreBtn:SetText(AP_L["FATE_CORE_ACCEPT"])
acceptCoreBtn:SetScript("OnClick", function()
    if not pendingCoreUnlock then return end
    pendingCoreUnlock = false
    EnsureFateDB()
    -- 记录进入方式：是从攒下来的待选里连续点过来的，还是升级/登录/点头像单独打开的
    local viaContinue = currentChoiceViaContinue

    -- 核心解锁卡单独标记：第 30 年的普通四选一仍记在 choices[30]，两者互不覆盖
    AP_DB.fate.coreCardDone = true
    AP_DB.fate.coreCardTime = time()

    CloseFateOverlay()
    RefreshPendingEntry()
    RefreshHistory()
    if AP_RefreshFlavorTabLock then AP_RefreshFlavorTabLock() end
    if AP_RefreshCoreLock then AP_RefreshCoreLock() end
    if AP_Spotlight and AP_Spotlight.RefreshCoreUI then AP_Spotlight.RefreshCoreUI() end
    if AP_EmoteUI and AP_EmoteUI.RefreshMiniLocks then AP_EmoteUI.RefreshMiniLocks() end
    print("|cffffd700[AP]|r 你解锁了核心技能培养。")
    -- 如果是连续点待选抉择（从 1 级一路点过来）就继续接上第 30 年的普通四选一；
    -- 如果是升级/登录/点头像单独打开的核心卡，则不强制弹，等玩家自己点头像或下次登录。
    if viaContinue and AP_Fate and AP_Fate.Continue then
        AP_Fate.Continue()
    end
end)

-- ==========================================
-- 第二十年：武器奇遇（品质提升）
-- ==========================================
upgradeCard = CreateFrame("Frame", nil, card, "BackdropTemplate")
upgradeCard:SetSize(190, 470)
upgradeCard:SetPoint("CENTER", card, "CENTER", 0, -8)
upgradeCard:SetBackdrop({
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
upgradeCard:SetBackdropColor(0.09, 0.08, 0.07, 0.98)
upgradeCard:SetBackdropBorderColor(0.72, 0.55, 0.25, 1)
upgradeCard:Hide()

local upgradeRing = upgradeCard:CreateTexture(nil, "ARTWORK")
upgradeRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
upgradeRing:SetSize(108, 108)
upgradeRing:SetPoint("TOP", upgradeCard, "TOP", 0, -20)
upgradeRing:SetVertexColor(0.85, 0.68, 0.35)

local upgradeIcon = upgradeCard:CreateTexture(nil, "ARTWORK")
upgradeIcon:SetSize(60, 60)
upgradeIcon:SetPoint("CENTER", upgradeRing, "CENTER", 0, 0)
upgradeIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

local upgradeNameFS = upgradeCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
upgradeNameFS:SetPoint("TOP", upgradeCard, "TOP", 0, -146)
upgradeNameFS:SetWidth(166)
upgradeNameFS:SetJustifyH("CENTER")
upgradeNameFS:SetFont(upgradeNameFS:GetFont(), 18, "OUTLINE")
upgradeNameFS:SetTextColor(0.62, 0.62, 0.62)

local upgradeStoryFS = upgradeCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
upgradeStoryFS:SetPoint("TOP", upgradeCard, "TOP", 0, -178)
upgradeStoryFS:SetWidth(166)
upgradeStoryFS:SetJustifyH("CENTER")
upgradeStoryFS:SetSpacing(3)
upgradeStoryFS:SetFont(upgradeStoryFS:GetFont(), 14, "")
upgradeStoryFS:SetTextColor(0.85, 0.82, 0.75)

local pendingUpgradeLevel = nil
local acceptUpgradeBtn

local function ShowUpgradeStory(level)
    EnsureFateDB()
    local w = AP_DB.fate.weapon or BuildWeapon()
    if not w then return end
    pendingUpgradeLevel = level

    -- 图标框按品质变色：20 白、25 绿、35 蓝
    local rr, rg, rb
    if level == 35 then
        rr, rg, rb = 0, 0.44, 0.87
    elseif level == 25 then
        rr, rg, rb = 0.12, 1, 0
    elseif level == 20 then
        rr, rg, rb = 0.95, 0.95, 0.95
    else
        rr, rg, rb = 0.85, 0.68, 0.35
    end
    upgradeRing:SetVertexColor(rr, rg, rb)

    upgradeNameFS:SetText(w.name or "")
    upgradeIcon:SetTexture(w.icon or "Interface\\Icons\\INV_Misc_QuestionMark")

    -- 故事卡上的武器名直接显示目标品质颜色：20 白、25 绿、35 蓝
    upgradeNameFS:SetTextColor(rr, rg, rb)

    if level == 35 then
        -- 蓝品质的故事按职业换：德鲁伊用树根/鼓声，圣骑士用钟声/誓言
        local C = GetClassConfig()
        upgradeStoryFS:SetText((C and C.legendStory)
            or "绿光没有熄灭，只是慢慢沉了下去，变成一层更深的蓝。你忽然想起一些不属于你的记忆：树根、鼓声、荒野里的脚印。远处似乎有人看着你，又似乎只是风。你握紧武器——它不再是顺手的东西了。")
        acceptUpgradeBtn:SetText("记住它")
    elseif level == 25 then
        upgradeStoryFS:SetText("你原本只是随手擦一擦，刃口却亮起了一层绿色的光。不是火光，也不是月光——像是有什么东西终于从里面醒了过来。它仍然不锋利，也不漂亮，但你握紧它的时候，它回握了你一下。就到此为止吧，往后的路，它会替你记得。")
        acceptUpgradeBtn:SetText("握住它")
    else
        upgradeStoryFS:SetText("这些年的战斗没有白费。你握着那把旧武器时，能感觉到它在回应你——不是声音，也不是光，只是一阵很轻的震动。它吸收了你留下的意志，主属性更沉，副属性也更顺了。核心技能在手里动了一下，像是在说：还能再用很久。就到此为止吧，往后的路，它陪你走。")
        acceptUpgradeBtn:SetText("让它再亮一点")
    end

    cardTitle:Hide()
    cardPrompt:Hide()
    for _, btn in ipairs(optionButtons) do btn:Hide() end
    confirmBtn:Hide()
    weaponCard:Hide()
    coreCard:Hide()
    if crisisCard then crisisCard:Hide() end
    if encounterCard then encounterCard:Hide() end
    upgradeCard:Show()

    bookWasShownBeforeChoice = AP_MainFrame and AP_MainFrame:IsShown() or false
    if AP_MainFrame and bookWasShownBeforeChoice then
        AP_MainFrame:Hide()
    end
    overlay:Show()
end

acceptUpgradeBtn = CreateFrame("Button", nil, upgradeCard, "UIPanelButtonTemplate")
acceptUpgradeBtn:SetSize(160, 32)
acceptUpgradeBtn:SetPoint("BOTTOM", upgradeCard, "BOTTOM", 0, 22)
acceptUpgradeBtn:SetText("让它再亮一点")
acceptUpgradeBtn:SetScript("OnClick", function()
    EnsureFateDB()
    local level = pendingUpgradeLevel
    if not level then return end

    if level == 35 then
        if AP_DB.fate.choices[35] then return end
        AP_DB.fate.choices[35] = {
            title = "武器的奇遇",
            text = "武器的光沉成了深蓝。",
            time = time(),
        }
        local C = GetClassConfig()
        if AP_DB.fate.weapon and C then
            AP_DB.fate.weapon.desc = C.legendDescs[AP_DB.fate.weapon.faction]
                or AP_DB.fate.weapon.desc
        end
        print("|cffffd700[AP]|r 你的武器沉成了深蓝。")
    elseif level == 25 then
        if AP_DB.fate.choices[25] then return end
        AP_DB.fate.choices[25] = {
            title = "武器的奇遇",
            text = "武器泛起了绿色的光，全属性提升。",
            time = time(),
        }
        -- 更新武器描述；左页会显示绿色品质和轮廓微光
        local C = GetClassConfig()
        if AP_DB.fate.weapon and C then
            AP_DB.fate.weapon.desc = C.upgradeDescs[AP_DB.fate.weapon.faction]
                or AP_DB.fate.weapon.desc
        end
        print("|cffffd700[AP]|r 你的武器轮廓亮起了绿光。")
    else
        if AP_DB.fate.choices[20] then return end
        AP_DB.fate.choices[20] = {
            title = "武器的奇遇",
            text = "你的旧武器吸收了你这些年的意志，主属性和副属性都变得更顺了。",
            time = time(),
        }
        -- xlsx 里的“核心技能等级 +1”：这里实际给核心技能加 10 点熟练度（约 1 级）
        if AP_Spotlight and AP_Spotlight.AddCoreProf then
            AP_Spotlight.AddCoreProf(10)
        end
        print("|cffffd700[AP]|r 你的旧武器发出微光，品质提升了。")
    end

    pendingUpgradeLevel = nil
    CloseFateOverlay()
    RefreshWeaponPage()
    RefreshPendingEntry()
    RefreshHistory()
    if AP_Fate and AP_Fate.Continue then AP_Fate.Continue() end
end)

-- ==========================================
-- 第 40 年武器觉醒任务卡（深色蓝边）
-- 选完第 40 年后弹出，后续击杀进度和交任务都在这里刷新。
-- 整块包进 IIFE，避免主函数 local 超限。
-- ==========================================
;(function()
local weaponQuestCard = CreateFrame("Frame", "AP_WeaponQuestCard", UIParent, "BackdropTemplate")
weaponQuestCard:SetSize(360, 420)
weaponQuestCard:SetPoint("CENTER")
weaponQuestCard:SetFrameStrata("DIALOG")
weaponQuestCard:SetFrameLevel(260)
weaponQuestCard:EnableMouse(true)
weaponQuestCard:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
weaponQuestCard:SetBackdropColor(0.07, 0.08, 0.11, 0.98)
weaponQuestCard:SetBackdropBorderColor(0.22, 0.48, 0.85, 1)
weaponQuestCard:Hide()

local weaponQuestTitle = weaponQuestCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
weaponQuestTitle:SetPoint("TOP", weaponQuestCard, "TOP", 0, -22)
weaponQuestTitle:SetFont(weaponQuestTitle:GetFont(), 24, "OUTLINE")
weaponQuestTitle:SetTextColor(0.55, 0.75, 1)
weaponQuestTitle:SetText("武器觉醒")

local weaponQuestIconRing = weaponQuestCard:CreateTexture(nil, "ARTWORK")
weaponQuestIconRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
weaponQuestIconRing:SetSize(84, 84)
weaponQuestIconRing:SetPoint("TOP", weaponQuestCard, "TOP", 0, -62)
weaponQuestIconRing:SetVertexColor(0.35, 0.55, 0.85)

local weaponQuestIcon = weaponQuestCard:CreateTexture(nil, "ARTWORK")
weaponQuestIcon:SetSize(48, 48)
weaponQuestIcon:SetPoint("CENTER", weaponQuestIconRing, "CENTER")
weaponQuestIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

local weaponQuestName = weaponQuestCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponQuestName:SetPoint("TOP", weaponQuestCard, "TOP", 0, -154)
weaponQuestName:SetFont(weaponQuestName:GetFont(), 16, "")
weaponQuestName:SetTextColor(0.75, 0.85, 1)

local weaponQuestText = weaponQuestCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponQuestText:SetPoint("TOP", weaponQuestCard, "TOP", 0, -184)
weaponQuestText:SetWidth(300)
weaponQuestText:SetJustifyH("CENTER")
weaponQuestText:SetSpacing(5)
weaponQuestText:SetFont(weaponQuestText:GetFont(), 14, "")
weaponQuestText:SetTextColor(0.86, 0.88, 0.92)
weaponQuestText:SetText("你的武器在第四十年开始回应你。\n\n它不急着说话，只在你挥动时轻轻震一下。\n\n它需要一场足够长的战斗。")

local weaponQuestGoal = weaponQuestCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponQuestGoal:SetPoint("TOP", weaponQuestText, "BOTTOM", 0, -18)
weaponQuestGoal:SetWidth(300)
weaponQuestGoal:SetJustifyH("CENTER")
weaponQuestGoal:SetSpacing(4)
weaponQuestGoal:SetFont(weaponQuestGoal:GetFont(), 14, "")
weaponQuestGoal:SetTextColor(1, 0.82, 0.3)

local weaponQuestClose = CreateFrame("Button", nil, weaponQuestCard, "UIPanelButtonTemplate")
weaponQuestClose:SetSize(140, 28)
weaponQuestClose:SetPoint("BOTTOM", weaponQuestCard, "BOTTOM", 0, 22)
weaponQuestClose:SetText("知道了")
weaponQuestClose:SetScript("OnClick", function() weaponQuestCard:Hide() end)

function AP_ShowWeaponQuestCard()
    local wa = AP_DB and AP_DB.fate and AP_DB.fate.weaponAwaken
    if not wa or wa.stage == "done" then return end
    local w = AP_DB.fate.weapon
    weaponQuestIcon:SetTexture((w and w.icon) or "Interface\\Icons\\INV_Sword_04")
    weaponQuestName:SetText((w and w.name) or "你的武器")
    local kills = wa.kills or 0
    local needed = wa.needed or 100
    weaponQuestGoal:SetText(string.format(
        "击杀 %d / %d（绿色难度以上）\n\n回到灵魂武器页完成任务。", kills, needed))
    weaponQuestCard:Show()
end

-- 灵魂状态交付后：武器觉醒卡与四选一
local weaponAwakenCard = CreateFrame("Frame", "AP_WeaponAwakenCard", UIParent, "BackdropTemplate")
weaponAwakenCard:SetSize(420, 540)
weaponAwakenCard:SetPoint("CENTER")
weaponAwakenCard:SetFrameStrata("DIALOG")
weaponAwakenCard:SetFrameLevel(270)
weaponAwakenCard:EnableMouse(true)
weaponAwakenCard:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
weaponAwakenCard:SetBackdropColor(0.07, 0.08, 0.11, 0.98)
weaponAwakenCard:SetBackdropBorderColor(0.22, 0.48, 0.85, 1)
weaponAwakenCard:Hide()

local weaponAwakenTitle = weaponAwakenCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
weaponAwakenTitle:SetPoint("TOP", weaponAwakenCard, "TOP", 0, -22)
weaponAwakenTitle:SetFont(weaponAwakenTitle:GetFont(), 24, "OUTLINE")
weaponAwakenTitle:SetTextColor(0.55, 0.75, 1)
weaponAwakenTitle:SetText("武器觉醒")

local weaponAwakenIconRing = weaponAwakenCard:CreateTexture(nil, "ARTWORK")
weaponAwakenIconRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
weaponAwakenIconRing:SetSize(84, 84)
weaponAwakenIconRing:SetPoint("TOP", weaponAwakenCard, "TOP", 0, -62)
weaponAwakenIconRing:SetVertexColor(0.35, 0.55, 0.85)

local weaponAwakenIcon = weaponAwakenCard:CreateTexture(nil, "ARTWORK")
weaponAwakenIcon:SetSize(48, 48)
weaponAwakenIcon:SetPoint("CENTER", weaponAwakenIconRing, "CENTER")
weaponAwakenIcon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

local weaponAwakenName = weaponAwakenCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponAwakenName:SetPoint("TOP", weaponAwakenCard, "TOP", 0, -154)
weaponAwakenName:SetWidth(360)
weaponAwakenName:SetJustifyH("CENTER")
weaponAwakenName:SetFont(weaponAwakenName:GetFont(), 18, "OUTLINE")
weaponAwakenName:SetTextColor(0.75, 0.85, 1)

local weaponAwakenStory = weaponAwakenCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
weaponAwakenStory:SetPoint("TOP", weaponAwakenCard, "TOP", 0, -188)
weaponAwakenStory:SetWidth(340)
weaponAwakenStory:SetJustifyH("CENTER")
weaponAwakenStory:SetSpacing(5)
weaponAwakenStory:SetFont(weaponAwakenStory:GetFont(), 14, "")
weaponAwakenStory:SetTextColor(0.86, 0.88, 0.92)
weaponAwakenStory:SetText("它已经等得够久了。\n\n把你的意志刻进它的名字里。")

local weaponAwakenChoices = {
    { id = "hunt", title = "猎杀", attribute = "bravery", prefix = "猎杀",
      text = "猎杀：武器记住了敌人的要害。" },
    { id = "remember", title = "铭记", attribute = "charm", prefix = "铭记",
      text = "铭记：武器记住了每一个名字。" },
    { id = "fate", title = "天命", attribute = "luck", prefix = "天命",
      text = "天命：武器会在关键时刻替你偏一点。" },
    { id = "shadow", title = "影匿", attribute = "cunning", prefix = "影匿",
      text = "影匿：武器替你藏住最后一手。" },
}
local weaponAwakenOptionBtns = {}

local function CompleteWeaponAwaken(opt)
    local wa = AP_DB and AP_DB.fate and AP_DB.fate.weaponAwaken
    if not wa or wa.stage ~= "deliver" then return end
    wa.stage = "done"
    wa.awaken = {
        id = opt.id,
        title = opt.title,
        attribute = opt.attribute,
        bonus = 2,
        prefix = opt.prefix,
        text = opt.text,
    }
    local w = AP_DB.fate.weapon
    if w then
        local base = w.name or "武器"
        local prefixWithDot = opt.prefix .. "·"
        if base:sub(1, #prefixWithDot) ~= prefixWithDot then
            w.name = prefixWithDot .. base
        end
    end
    weaponAwakenCard:Hide()
    weaponQuestCard:Hide()
    if AP_RefreshWeaponQuestPanel then AP_RefreshWeaponQuestPanel() end
    RefreshWeaponPage()
    if fateHeader and fateHeader.RefreshChoiceBoxes then
        fateHeader.RefreshChoiceBoxes()
    end
    local awakenMsg = "武器觉醒：" .. ((w and w.name) or opt.title)
    if UIErrorsFrame then
        UIErrorsFrame:AddMessage(awakenMsg, 0.35, 0.75, 1)
    end
    if AP_Alerts and AP_Alerts.Addon then AP_Alerts.Addon(awakenMsg, 0.35, 0.75, 1) end
end

local weaponAwakenBtn = CreateFrame("Button", nil, weaponAwakenCard, "UIPanelButtonTemplate")
weaponAwakenBtn:SetSize(160, 32)
weaponAwakenBtn:SetPoint("BOTTOM", weaponAwakenCard, "BOTTOM", 0, 24)
weaponAwakenBtn:SetText("觉醒")
weaponAwakenBtn:SetScript("OnClick", function()
    weaponAwakenBtn:Hide()
    for _, btn in ipairs(weaponAwakenOptionBtns) do btn:Show() end
end)

for i, opt in ipairs(weaponAwakenChoices) do
    local btn = CreateFrame("Button", nil, weaponAwakenCard, "UIPanelButtonTemplate")
    btn:SetSize(300, 34)
    btn:SetPoint("TOP", weaponAwakenCard, "TOP", 0, -300 - (i - 1) * 44)
    btn:SetText(opt.title .. "（" .. (ATTRIBUTE_NAMES[opt.attribute] or opt.attribute) .. " +2）")
    btn:SetScript("OnClick", function() CompleteWeaponAwaken(opt) end)
    btn:Hide()
    weaponAwakenOptionBtns[i] = btn
end

local weaponAwakenClose = CreateFrame("Button", nil, weaponAwakenCard, "UIPanelCloseButton")
weaponAwakenClose:SetPoint("TOPRIGHT", weaponAwakenCard, "TOPRIGHT", -4, -4)

function AP_ShowWeaponAwakenCard()
    local wa = AP_DB and AP_DB.fate and AP_DB.fate.weaponAwaken
    if not wa or wa.stage ~= "deliver" then return end
    local w = AP_DB.fate.weapon
    if not w then
        if UIErrorsFrame then
            UIErrorsFrame:AddMessage("你还没有一件属于自己的武器。", 1, 0.2, 0.2)
        end
        if AP_Alerts and AP_Alerts.Addon then
            AP_Alerts.Addon("你还没有一件属于自己的武器。", 1, 0.2, 0.2)
        end
        return
    end
    weaponAwakenIcon:SetTexture(w.icon or "Interface\\Icons\\INV_Sword_04")
    weaponAwakenName:SetText(w.name or "你的武器")
    weaponAwakenBtn:Show()
    for _, btn in ipairs(weaponAwakenOptionBtns) do btn:Hide() end
    weaponAwakenCard:Show()
end

-- 清空抉择时把两张任务卡一起收起来
function AP_HideWeaponQuestCards()
    if weaponQuestCard then weaponQuestCard:Hide() end
    if weaponAwakenCard then weaponAwakenCard:Hide() end
end

-- 武器觉醒任务：击杀计数。
-- 不使用 COMBAT_LOG_EVENT_UNFILTERED：部分客户端会拦截插件读战斗日志，
-- 登录时弹“该功能只对暴雪UI开放”。改用获得经验事件（灰色怪不给经验）。
local function AddWeaponQuestKill()
    local wa = AP_DB and AP_DB.fate and AP_DB.fate.weaponAwaken
    if not wa or wa.stage ~= "kill" then return end
    wa.kills = (wa.kills or 0) + 1
    local needed = wa.needed or 100
    if wa.kills >= needed then
        wa.kills = needed
        wa.stage = "deliver"
        if UIErrorsFrame then
            UIErrorsFrame:AddMessage("武器觉醒：你听见了武器的回应，可以交付了。", 1, 0.82, 0.2)
        end
        if AP_Alerts and AP_Alerts.Addon then
            AP_Alerts.Addon("武器觉醒：你听见了武器的回应，可以交付了。", 1, 0.82, 0.2)
        end
    elseif wa.kills % 10 == 0 then
        local msg = string.format("武器觉醒：击杀 %d / %d", wa.kills, needed)
        if UIErrorsFrame then
            UIErrorsFrame:AddMessage(msg, 0.8, 0.9, 1)
        end
        if AP_Alerts and AP_Alerts.Addon then AP_Alerts.Addon(msg, 0.8, 0.9, 1) end
    end
    if AP_RefreshWeaponQuestPanel then AP_RefreshWeaponQuestPanel() end
    if weaponQuestCard and weaponQuestCard:IsShown() and AP_ShowWeaponQuestCard then
        AP_ShowWeaponQuestCard()
    end
end

local weaponQuestKillFrame = CreateFrame("Frame")
weaponQuestKillFrame:RegisterEvent("CHAT_MSG_COMBAT_XP_GAIN")
weaponQuestKillFrame:SetScript("OnEvent", function()
    -- 交任务也会给经验；只在当前目标是尸体时算击杀。
    if not (UnitExists("target") and UnitIsDead("target")) then return end
    AddWeaponQuestKill()
end)
end)()

-- ==========================================
-- 危机战斗卡（暗红边框）
-- ==========================================
local pendingCrisis = nil

crisisCard = CreateFrame("Frame", nil, card, "BackdropTemplate")
crisisCard:SetSize(300, 440)
crisisCard:SetPoint("CENTER", card, "CENTER", 0, -8)
crisisCard:SetBackdrop({
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
crisisCard:SetBackdropColor(0.10, 0.05, 0.05, 0.98)
crisisCard:SetBackdropBorderColor(0.55, 0.12, 0.10, 1)
crisisCard:Hide()

-- 危机来源图标（食人魔 / 吸血鬼 / 狼人 / 对方流派）
local crisisIconTex = crisisCard:CreateTexture(nil, "ARTWORK")
crisisIconTex:SetSize(64, 64)
crisisIconTex:SetPoint("TOP", crisisCard, "TOP", 0, -14)

local crisisTitle = crisisCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
crisisTitle:SetPoint("TOP", crisisCard, "TOP", 0, -88)
crisisTitle:SetWidth(260)
crisisTitle:SetJustifyH("CENTER")
crisisTitle:SetFont(crisisTitle:GetFont(), 22, "OUTLINE")
crisisTitle:SetTextColor(0.85, 0.30, 0.22)

local crisisTextFS = crisisCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
crisisTextFS:SetPoint("TOP", crisisTitle, "BOTTOM", 0, -18)
crisisTextFS:SetWidth(250)
crisisTextFS:SetJustifyH("CENTER")
crisisTextFS:SetSpacing(4)
crisisTextFS:SetFont(crisisTextFS:GetFont(), 15, "")
crisisTextFS:SetTextColor(0.86, 0.80, 0.74)

local crisisRollText = crisisCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
crisisRollText:SetPoint("CENTER", crisisCard, "CENTER", 0, -30)
crisisRollText:SetFont(crisisRollText:GetFont(), 40, "OUTLINE")
crisisRollText:SetTextColor(0.95, 0.75, 0.35)
crisisRollText:SetText("")

-- 掷骰后的胜负文本，就显示在骰子数字下面
local crisisResultText = crisisCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
crisisResultText:SetPoint("TOP", crisisRollText, "BOTTOM", 0, -10)
crisisResultText:SetWidth(250)
crisisResultText:SetJustifyH("CENTER")
crisisResultText:SetSpacing(4)
crisisResultText:SetFont(crisisResultText:GetFont(), 14, "")
crisisResultText:SetTextColor(0.86, 0.80, 0.74)
crisisResultText:SetText("")

-- 掷骰子图标：点「战斗」后出现，和数字一起显示
local crisisDiceIcon = crisisCard:CreateTexture(nil, "ARTWORK")
crisisDiceIcon:SetTexture("Interface\\Icons\\INV_Misc_Dice_02")
crisisDiceIcon:SetSize(36, 36)
crisisDiceIcon:SetPoint("RIGHT", crisisRollText, "LEFT", -8, 0)
crisisDiceIcon:Hide()

-- 第二窗口的英文悬停：覆盖图标/标题/说明区域，不改卡片正文
crisisCard.hover = CreateFrame("Frame", nil, crisisCard)
crisisCard.hover:SetPoint("TOPLEFT", crisisCard, "TOPLEFT", 8, -8)
crisisCard.hover:SetPoint("TOPRIGHT", crisisCard, "TOPRIGHT", -8, -8)
crisisCard.hover:SetHeight(150)
crisisCard.hover:EnableMouse(true)
crisisCard.hover:SetScript("OnEnter", function(self)
    if not AP_UseEnglish then return end
    local entry = AP_FateText.GetCrisis(crisisCard.eventKind)
    if not entry then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(entry[1], 1, 0.82, 0.25)
    if entry[2] then GameTooltip:AddLine(entry[2], 1, 1, 1, true) end
    GameTooltip:Show()
end)
crisisCard.hover:SetScript("OnLeave", function() GameTooltip:Hide() end)

local crisisFightBtn = CreateFrame("Button", nil, crisisCard, "UIPanelButtonTemplate")
crisisFightBtn:SetSize(160, 34)
crisisFightBtn:SetPoint("BOTTOM", crisisCard, "BOTTOM", 0, 20)
crisisFightBtn:SetText(AP_L["FATE_CRISIS_FIGHT"])

local crisisPhase = "fight" -- fight = 等玩家点战斗；done = 已结算，等玩家离开

-- 战斗图标：缩小放在战斗按钮左边
local crisisFightIcon = crisisCard:CreateTexture(nil, "ARTWORK")
crisisFightIcon:SetTexture("Interface\\Icons\\INV_Sword_04")
crisisFightIcon:SetSize(24, 24)
crisisFightIcon:SetPoint("RIGHT", crisisFightBtn, "LEFT", -10, 0)

local function FinishCrisis(win)
    if not pendingCrisis then return end
    EnsureFateDB()
    local level = pendingCrisis.level
    local crisis = pendingCrisis.data
    pendingCrisis = nil

    -- 无论输赢，耐久都 -1；36 级危机即使还没记录 choices[36] 也算启用
    local durabilityOn = IsDurabilityEnabled() or (level and level >= 36)
    if durabilityOn then
        AP_DB.fate.durability = math.max(0, GetDurability() - 1)
    end

    local highest, totals = GetHighestAttribute()
    local result, extra
    if win then
        if crisis.kind == "rival" then
            AP_DB.fate.extraCoreBoost = (AP_DB.fate.extraCoreBoost or 0) + 0.1
            extra = "当前流派熟练度速度 +10%。"
        elseif highest == "勇猛" then
            if durabilityOn then
                AP_DB.fate.durability = math.min(GetDurabilityMax(), GetDurability() + 1)
            end
            extra = "耐久补回 1 点。"
        elseif highest == "狡诈" then
            AP_DB.fate.extraCoreBoost = (AP_DB.fate.extraCoreBoost or 0) + 0.1
            extra = "核心熟练度速度 +10%。"
        elseif highest == "幸运" then
            local low, lowVal
            for name, v in pairs(totals) do
                if not lowVal or v < lowVal then low, lowVal = name, v end
            end
            if low then
                AP_DB.fate.opportunityAttrs = AP_DB.fate.opportunityAttrs or {}
                AP_DB.fate.opportunityAttrs[low] = (AP_DB.fate.opportunityAttrs[low] or 0) + 1
            end
            extra = "最低属性 +1。"
        else
            AP_DB.fate.extraRepBoost = (AP_DB.fate.extraRepBoost or 0) + 0.1
            extra = "流派声望速度 +10%。"
        end
        result = "你赢了。"
    else
        AP_DB.fate.extraRepBoost = (AP_DB.fate.extraRepBoost or 0) - 0.1
        AddDebuff(crisis.debuff)
        if crisis.debuff == "broken" and durabilityOn then
            AP_DB.fate.durability = math.max(0, GetDurability() - 2)
        end
        result = "你输了。"
        extra = "流派声望速度 -10%，并留下了负面状态。"
    end

    AP_DB.fate.choices[level] = {
        title = "危机 · " .. crisis.name,
        text = crisis.text,
        effect = "crisis",
        result = result .. extra,
        time = time(),
    }

    RefreshWeaponPage()
    RefreshPendingEntry()
    RefreshHistory()

    -- 在骰子下面显示胜负一句话和奖惩
    local flavor
    if win then
        if crisis.kind == "rival" then
            flavor = "你用你的方式狠狠击碎了对方的傲慢。"
        elseif highest == "勇猛" then
            flavor = "你正面撞开它的攻击，把它逼退进黑暗里。"
        elseif highest == "狡诈" then
            flavor = "你故意露出破绽，等它扑空后从侧面结果了它。"
        elseif highest == "幸运" then
            flavor = "它脚下一滑，你顺势把武器送进了它的要害。"
        else
            flavor = "你几句话扰乱了它的心神，它迟疑的那一瞬已经够了。"
        end
        crisisResultText:SetTextColor(0.92, 0.82, 0.45)
        crisisResultText:SetText(flavor .. "\n" .. (extra or ""))
    else
        if crisis.kind == "rival" then
            flavor = "对方将你击倒在地，用最刻薄的语言嘲笑了你的流派。"
        else
            flavor = "你被它击倒在地，疼得半天没爬起来。"
        end
        local dbName = (DEBUFF_INFO[crisis.debuff] and DEBUFF_INFO[crisis.debuff].name) or "伤势"
        local durLoss = (crisis.debuff == "broken") and 3 or 1
        crisisResultText:SetTextColor(0.90, 0.35, 0.28)
        crisisResultText:SetText(flavor .. "\n耐久 -" .. durLoss ..
            "，声望速度 -10%，获得「" .. dbName .. "」。")
    end

    if AP_UseEnglish then
        local enResult = AP_FateText.GetCrisisResult(win, crisis.kind, highest)
        if enResult then
            local prefix = win and AP_L["FATE_CRISIS_WIN"] or AP_L["FATE_CRISIS_LOSE"]
            crisisResultText:SetText(prefix .. "\n" .. enResult)
        end
    end

    crisisPhase = "done"
    crisisFightBtn:SetText(AP_L["FATE_CRISIS_LEAVE"])
    crisisFightBtn:Enable()
    crisisFightBtn:SetAlpha(1)
end

StartCrisis = function(level, crisis)
    crisis = crisis or PickCrisis()
    if not crisis.icon then
        crisis.icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
    end
    pendingCrisis = { level = level, data = crisis }
    crisisIconTex:SetTexture(crisis.icon or "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01")
    local en = AP_UseEnglish and AP_FateText.GetCrisis(crisis.kind)
    crisisTitle:SetText(en and en[1] or ("危机 · " .. crisis.name))
    crisisCard.eventKind = crisis.kind
    crisisTextFS:SetText(en and en[3] or crisis.text)
    crisisPhase = "fight"
    crisisRollText:SetText("")
    crisisResultText:SetText("")
    crisisResultText:SetTextColor(0.86, 0.80, 0.74)
    crisisDiceIcon:Hide()
    crisisFightBtn:SetText(AP_L["FATE_CRISIS_FIGHT"])
    crisisFightBtn:Enable()
    crisisFightBtn:SetAlpha(1)

    cardTitle:Hide()
    cardPrompt:Hide()
    for _, btn in ipairs(optionButtons) do btn:Hide() end
    confirmBtn:Hide()
    weaponCard:Hide()
    coreCard:Hide()
    upgradeCard:Hide()
    if encounterCard then encounterCard:Hide() end
    crisisCard:Show()

    bookWasShownBeforeChoice = AP_MainFrame and AP_MainFrame:IsShown() or false
    if AP_MainFrame and bookWasShownBeforeChoice then
        AP_MainFrame:Hide()
    end
    overlay:Show()
end

crisisFightBtn:SetScript("OnClick", function()
    -- 已经结算完：按钮变成“离开”，关闭并继续下一个待选
    if crisisPhase == "done" then
        CloseFateOverlay()
        if debugReturnToAdmin then
            debugReturnToAdmin = false
            if AP_Fate and AP_Fate.ShowAdmin then AP_Fate.ShowAdmin() end
        elseif AP_Fate and AP_Fate.Continue then
            AP_Fate.Continue()
        end
        return
    end
    if not pendingCrisis then return end
    crisisFightBtn:Disable()
    crisisFightBtn:SetAlpha(0.5)
    crisisFightBtn:SetText(AP_L["FATE_CRISIS_FIGHTING"])
    crisisDiceIcon:Show()

    local highest = GetHighestAttribute()
    -- 占位：真正的战斗结算在下面的 FinishCrisis 里
    local threshold = (highest == "幸运") and 40 or 50
    local finalRoll = math.random(100)
    local win = finalRoll > threshold

    local ticks = 0
    local function Tick()
        ticks = ticks + 1
        if ticks < 18 then
            crisisRollText:SetText(tostring(math.random(100)))
            C_Timer.After(0.05, Tick)
        else
            crisisRollText:SetText(tostring(finalRoll))
            C_Timer.After(0.35, function() FinishCrisis(win) end)
        end
    end
    Tick()
end)

-- ==========================================
-- 奇遇结果卡（金黄边框）
-- ==========================================
encounterCard = CreateFrame("Frame", nil, card, "BackdropTemplate")
encounterCard:SetSize(300, 380)
encounterCard:SetPoint("CENTER", card, "CENTER", 0, -8)
encounterCard:SetBackdrop({
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
encounterCard:SetBackdropColor(0.10, 0.09, 0.05, 0.98)
encounterCard:SetBackdropBorderColor(0.85, 0.65, 0.20, 1)
encounterCard:Hide()

local encounterIcon = encounterCard:CreateTexture(nil, "ARTWORK")
encounterIcon:SetSize(44, 44)
encounterIcon:SetPoint("TOP", encounterCard, "TOP", 0, -18)

local encounterTitle = encounterCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
encounterTitle:SetPoint("TOP", encounterCard, "TOP", 0, -74)
encounterTitle:SetWidth(260)
encounterTitle:SetJustifyH("CENTER")
encounterTitle:SetFont(encounterTitle:GetFont(), 22, "OUTLINE")
encounterTitle:SetTextColor(0.92, 0.78, 0.35)

local encounterDesc = encounterCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
encounterDesc:SetPoint("TOP", encounterTitle, "BOTTOM", 0, -10)
encounterDesc:SetWidth(250)
encounterDesc:SetJustifyH("CENTER")
encounterDesc:SetSpacing(4)
encounterDesc:SetFont(encounterDesc:GetFont(), 14, "")
encounterDesc:SetTextColor(0.86, 0.80, 0.74)

-- 属性/资源变动的实际结果：正面绿色，负面红色
local encounterChanges = encounterCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
encounterChanges:SetPoint("TOP", encounterDesc, "BOTTOM", 0, -8)
encounterChanges:SetWidth(250)
encounterChanges:SetJustifyH("CENTER")
encounterChanges:SetSpacing(3)
encounterChanges:SetFont(encounterChanges:GetFont(), 15, "OUTLINE")
encounterChanges:Hide()

local encounterResult = encounterCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
encounterResult:SetPoint("TOP", encounterDesc, "BOTTOM", 0, -14)
encounterResult:SetWidth(250)
encounterResult:SetJustifyH("CENTER")
encounterResult:SetSpacing(4)
encounterResult:SetFont(encounterResult:GetFont(), 14, "")
encounterResult:SetTextColor(0.92, 0.82, 0.45)

local encounterLeaveBtn = CreateFrame("Button", nil, encounterCard, "UIPanelButtonTemplate")
encounterLeaveBtn:SetSize(160, 34)
encounterLeaveBtn:SetPoint("BOTTOM", encounterCard, "BOTTOM", 0, 20)
encounterLeaveBtn:SetText(AP_L["FATE_CRISIS_LEAVE"])

-- 第二窗口的英文悬停：覆盖图标/标题/说明区域，不改卡片正文
encounterCard.hover = CreateFrame("Frame", nil, encounterCard)
encounterCard.hover:SetPoint("TOPLEFT", encounterCard, "TOPLEFT", 8, -8)
encounterCard.hover:SetPoint("TOPRIGHT", encounterCard, "TOPRIGHT", -8, -8)
encounterCard.hover:SetHeight(120)
encounterCard.hover:EnableMouse(true)
encounterCard.hover:SetScript("OnEnter", function(self)
    if not AP_UseEnglish then return end
    local entry = AP_FateText.GetEncounter(encounterCard.eventKind)
    if not entry then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(entry[1], 1, 0.82, 0.25)
    if entry[2] then GameTooltip:AddLine(entry[2], 1, 1, 1, true) end
    GameTooltip:Show()
end)
encounterCard.hover:SetScript("OnLeave", function() GameTooltip:Hide() end)

StartEncounter = function(level, ev)
    EnsureFateDB()
    ev = ev or GetFixedEvent(level, "encounter")
    local resultText, changes, resultKey = ApplyEncounter(ev.kind)

    local changeLines = {}
    local hasNegative = false
    for _, c in ipairs(changes or {}) do
        table.insert(changeLines, c.text)
        if c.negative then hasNegative = true end
    end
    local changeText = table.concat(changeLines, "，")

    AP_DB.fate.choices[level] = {
        title = "奇遇 · " .. ev.name,
        text = (ev.text or "") .. "\n" .. resultText ..
            (changeText ~= "" and ("（" .. changeText .. "）") or ""),
        effect = "encounter",
        time = time(),
    }

    encounterIcon:SetTexture(ev.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    encounterCard.eventKind = ev.kind
    local en = AP_UseEnglish and AP_FateText.GetEncounter(ev.kind)
    encounterTitle:SetText(en and en[1] or ("奇遇 · " .. ev.name))
    encounterDesc:SetText(en and en[3] or (ev.text or ""))
    local enResult = en and AP_FateText.GetEncounterResult(ev.kind, resultKey)
    encounterResult:SetText(enResult or resultText)

    if #changeLines > 0 then
        encounterChanges:SetText(table.concat(changeLines, "\n"))
        if hasNegative then
            encounterChanges:SetTextColor(0.92, 0.30, 0.24)
        else
            encounterChanges:SetTextColor(0.55, 0.95, 0.40)
        end
        encounterChanges:Show()
        encounterResult:ClearAllPoints()
        encounterResult:SetPoint("TOP", encounterChanges, "BOTTOM", 0, -10)
    else
        encounterChanges:Hide()
        encounterResult:ClearAllPoints()
        encounterResult:SetPoint("TOP", encounterDesc, "BOTTOM", 0, -14)
    end

    RefreshWeaponPage()
    RefreshPendingEntry()
    RefreshHistory()

    cardTitle:Hide()
    cardPrompt:Hide()
    for _, btn in ipairs(optionButtons) do btn:Hide() end
    confirmBtn:Hide()
    weaponCard:Hide()
    coreCard:Hide()
    upgradeCard:Hide()
    crisisCard:Hide()
    encounterCard:Show()

    bookWasShownBeforeChoice = AP_MainFrame and AP_MainFrame:IsShown() or false
    if AP_MainFrame and bookWasShownBeforeChoice then
        AP_MainFrame:Hide()
    end
    overlay:Show()
end

encounterLeaveBtn:SetScript("OnClick", function()
    CloseFateOverlay()
    if debugReturnToAdmin then
        debugReturnToAdmin = false
        if AP_Fate and AP_Fate.ShowAdmin then AP_Fate.ShowAdmin() end
    elseif AP_Fate and AP_Fate.Continue then
        AP_Fate.Continue()
    end
end)

-- 卡片数量越多，卡片越窄，字体和图标也跟着缩小：
--   3 张 190，4 张 150，5 张 126，7 张（萨满）88。
local function LayoutOptionButtons(count)
    local width, gap, titleSize, textSize, iconSize
    if count >= 7 then
        width, gap = 88, 6
        titleSize, textSize, iconSize = 14, 12, 40
    elseif count >= 5 then
        width, gap = 126, 8
        titleSize, textSize, iconSize = 16, 14, 46
    elseif count == 4 then
        width, gap = 150, 14
        titleSize, textSize, iconSize = 17, 15, 50
    else
        width, gap = 190, 18
        titleSize, textSize, iconSize = 18, 16, 50
    end
    for i, btn in ipairs(optionButtons) do
        if i <= count then
            btn:SetSize(width, CARD_H)
            btn:ClearAllPoints()
            btn:SetPoint("TOP", card, "TOP", (i - (count + 1) / 2) * (width + gap), -92)
            -- 标题、正文、图标都跟着卡片宽度收窄，否则多张时会溢出卡片
            btn.title:SetWidth(width - 12)
            btn.title:SetFont(btn.title:GetFont(), titleSize, "OUTLINE")
            btn.text:SetWidth(width - 16)
            btn.text:SetFont(btn.text:GetFont(), textSize, "")
            if btn.icon then btn.icon:SetSize(iconSize, iconSize) end
            if btn.hint then btn.hint:SetWidth(width - 16) end
            btn:Show()
        else
            btn:Hide()
        end
    end
end

-- 显示指定等级的抉择。正式流程按等级传入；调试面板可以强制预览其他流派。
local function ShowChoice(level, factionOverride, groupOverride, viaContinue)
    -- 记录这次是不是由 Continue 连续弹出的（用于核心卡完成后是否继续接第 30 年四选一）
    currentChoiceViaContinue = viaContinue and true or false
    local C = GetClassConfig()
    local d = C and C.levels[level]
    if not d then
        print("|cffffd700[AP]|r 第 " .. level .. " 级抉择尚未实装。")
        return
    end

    -- 第十年不是选择题，单独走武器展示卡
    if d.mode == "weapon" then
        ShowWeapon()
        return
    end

    -- 第三十年：先弹核心解锁故事卡；做完后再走下面的普通四选一
    if level == 30 then
        EnsureFateDB()
        if not AP_DB.fate.coreCardDone then
            ShowCoreStory()
            return
        end
    end

    -- 第二十年 / 第二十五年：武器奇遇，品质提升
    if d.mode == "upgrade" then
        ShowUpgradeStory(level)
        return
    end

    -- 1 级按「出身组」取三条渊源（人类 / 矮人 / 亡灵 / 兜底）；
    -- 2、5 级按「流派」动态生成对应数量的流派卡。
    local faction
    if level == 1 then
        faction = groupOverride or (GetPlayerRaceInfo())
        -- 选中的调试流派没有 1 级出身组（比如烈日行者）时，退回本族组
        if not faction or not d.factions[faction] then
            faction = (GetPlayerRaceInfo())
        end
    else
        faction = factionOverride or GetPlayerFaction()
    end
    local options = GetOptionsFor(d, faction, level)
    if not options or #options == 0 then return end

    -- 属性类抉择打乱顺序；普通抉择保持固定顺序
    if d.mode == "attribute" then
        options = ShuffleOptions(options)
    end
    currentOptions = options

    currentLevel = level
    currentFaction = faction
    selectedIndex = nil

    -- 从第十年回到普通抉择时，把展示卡收起来、恢复标题和确认按钮
    cardTitle:Show()
    cardPrompt:Show()
    weaponCard:Hide()
    coreCard:Hide()
    upgradeCard:Hide()
    crisisCard:Hide()
    encounterCard:Hide()
    confirmBtn:Show()

    cardTitle:SetText(d.title or ("大战之后 · 第 " .. level .. " 年"))
    cardPrompt:SetText(d.prompt or "")

    LayoutOptionButtons(#options)
    for i, btn in ipairs(optionButtons) do
        local opt = options[i]
        if opt then
            btn.title:SetText(opt.title or "")
            btn.text:SetText(opt.text or "")
            btn.icon:SetTexture(opt.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            -- 本地圆形图不裁边，完整显示；游戏图标保持原来的裁边
            if opt.icon and opt.icon:find("Media\\", 1, true) then
                btn.icon:SetTexCoord(0, 1, 0, 1)
            else
                btn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            end
            btn.optionEffect = opt.effect
            btn.optionData = opt
            btn.optionLevel = level
            if opt.hint then
                btn.hint:SetText(opt.hint)
                btn.hint:Show()
            else
                btn.hint:Hide()
            end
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
    -- 登录重绑角色数据后，武器页也要跟着刷新，
    -- 否则会继续显示上一个角色缓存在界面上的武器。
    RefreshWeaponPage()
end

-- 升级后只在聊天框提醒，玩家方便时再打开书页做抉择。
local function NotifyLevelUp()
    -- 升到 5 级时解锁职业流派书签
    if AP_RefreshFlavorTabLock then AP_RefreshFlavorTabLock() end
    if not IsFateSupported() then return end

    -- Debuff 只持续到下一次升级：升级时清空。
    -- AddDebuff 已经保证同一时间最多一个，所以这里整表清掉即可。
    local debuffs = AP_DB.fate.debuffs
    if debuffs and next(debuffs) ~= nil then
        AP_DB.fate.debuffs = {}
        -- 声望/熟练度速度可能受 Debuff 影响，顺便刷新一下流派页
        if AP_FlavorUI and AP_FlavorUI.Refresh then AP_FlavorUI.Refresh() end
    end

    if GetPendingLevel() then
        print("|cffffd700[AP]|r 你有一个新的抉择点，打开 /AP 查看。")
    end
    -- 30 级会多出“阵营”行；面板开着时立即刷新，不用关掉重开。
    if fateHeader and fateHeader.RefreshChoiceBoxes then
        fateHeader.RefreshChoiceBoxes()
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

-- 展示卡（灵魂武器 10 级 / 品质提升 20、25、35 级 / 核心解锁卡 30 级）
-- 升级时直接弹出；普通四选一不在这里弹，仍由待选机制处理。
local function IsShowcasePending(level)
    local C = GetClassConfig()
    local d = C and C.levels[level]
    if not d then return false end
    EnsureFateDB()
    if level == 30 then
        return not AP_DB.fate.coreCardDone
    end
    if d.mode == "weapon" then
        return not (AP_DB.fate.weapon or AP_DB.fate.choices[10])
    end
    if d.mode == "upgrade" then
        return not AP_DB.fate.choices[level]
    end
    return false
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:SetScript("OnEvent", function(_, event, newLevel)
    if event == "PLAYER_LOGIN" then
        -- 命中注定改成点击后手动翻开；这里只把已经翻开的角色书名同步一下
        if AP_RefreshBirthTraitBox then AP_RefreshBirthTraitBox() end
        -- 先把书页入口刷新好
        RefreshFateEntries()
        -- 登录后自动弹出待选抉择：很多玩家装完插件不知道该从哪里开始。
        -- 延迟 1 秒，避开登录瞬间的加载和界面初始化；
        -- 如果这次没有待选项（已全部选完、或职业还没实装），就安静地不弹。
        SafeAfter(1.0, function()
            if overlay:IsShown() then return end
            local level = GetPendingLevel()
            if level then
                ShowChoice(level)
            end
        end)
    else
        -- 升级时把武器耐久恢复到上限（替代原来的“做任务修复”）
        EnsureFateDB()
        AP_DB.fate.durability = GetDurabilityMax()
        if AP_DB.fate.weapon then RefreshWeaponPage() end
        SafeAfter(0.6, NotifyLevelUp)
        -- 展示卡升级即弹：等提示刷新完，再确认这一级是不是还没做的展示卡
        local levelNum = tonumber(newLevel) or (UnitLevel("player") or 1)
        SafeAfter(0.8, function()
            if overlay:IsShown() then return end
            if IsShowcasePending(levelNum) then
                ShowChoice(levelNum)
            end
        end)
    end
end)

-- ==========================================
-- 5. Admin 调试面板
-- ==========================================
-- 用法：
--   /AP nuliai  → 开启或关闭调试身份（保存在 AP_DB.fate.nuliai）
--   /AP fate   → 打开调试面板，直接点 1~30 级里的任意抉择
-- 未实装的等级会灰掉，点击只提示“尚未实装”，不会写进存档。
-- 普通玩家看不到这个面板；它只是本地调试入口，不影响其他玩家。

local adminPanel = CreateFrame("Frame", "AP_FateAdminPanel", UIParent, "BackdropTemplate")
adminPanel:SetSize(600, 660)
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

-- 预览按钮来自当前职业配置：
--   德鲁伊 4 个流派；圣骑士 5 项（人类 / 矮人 / 亡灵 / 烈日行者 / 独行誓者）。
--   group 给 1 级出身用，faction 给 2、5 级用；烈日行者没有 1 级出身组。
local debugCfg = GetClassConfig() or { levels = {}, debugFactions = {} }
local DEBUG_FACTIONS = { { label = "我的种族" } }
for _, d in ipairs(debugCfg.debugFactions or {}) do
    table.insert(DEBUG_FACTIONS, d)
end
local debugFaction   -- 预览的流派 id
local debugGroup     -- 预览的出身组 key
local debugLabel     -- 预览按钮上的名字
local factionButtons = {}
local forceRaceBtn

local function RefreshDebugInfo()
    EnsureFateDB()
    local group, faction, raceName, raceFile = GetPlayerRaceInfo()
    local groupName = (debugCfg.groupNames and debugCfg.groupNames[group])
        or (debugCfg.factionNames and debugCfg.factionNames[faction])
        or tostring(faction)
    local text = "当前：" .. tostring(raceName) .. "（" .. tostring(raceFile) .. "）→ " .. groupName
    if AP_DB.fate.raceOverride then
        text = text .. "（已强制）"
    end
    if debugLabel then
        text = text .. "　预览：" .. debugLabel
    end
    adminDetect:SetText(text)
    for i, btn in ipairs(factionButtons) do
        local def = DEBUG_FACTIONS[i]
        if def and def.faction == debugFaction and def.group == debugGroup then
            btn:SetAlpha(1)
        else
            btn:SetAlpha(0.55)
        end
    end
    if forceRaceBtn then
        forceRaceBtn:SetText(debugLabel and "强制为预览流派" or "恢复自动识别")
    end

    -- 九宫格阵营调试：显示当前真实四维和判定结果。
    -- 这里按“当前主流派”算，不会跟着上面的预览流派按钮变。
    local totals = AP_GetFateAttributeTotals(true)
    local alignKey = GetFateAlignment(totals)
    local alignInfo = FATE_ALIGNMENTS[alignKey] or FATE_ALIGNMENTS.NN
    text = text .. "　当前阵营：" .. alignInfo.name
    adminHint:SetText(string.format(
        "点击等级开抉择；灰色=未实装　幸%d 魅%d 勇%d 狡%d",
        math.floor(totals["幸运"] or 0), math.floor(totals["魅力"] or 0),
        math.floor(totals["勇猛"] or 0), math.floor(totals["狡诈"] or 0)))
end

for i, def in ipairs(DEBUG_FACTIONS) do
    local btn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
    -- 按钮按数量平均铺开，避免职业的出身组一多就挤出面板：
    -- 德鲁伊 5 个、圣骑士 6 个、牧师 7 个、萨满 8 个，越多越窄。
    local btnW, gap = 88, 6
    local total = #DEBUG_FACTIONS
    if total >= 8 then
        btnW, gap = 68, 3
    elseif total >= 7 then
        btnW, gap = 76, 4
    end
    local startX = (600 - (total * btnW + (total - 1) * gap)) / 2
    btn:SetSize(btnW, 28)
    btn:SetPoint("TOPLEFT", adminPanel, "TOPLEFT", startX + (i - 1) * (btnW + gap), -94)
    btn:SetText(def.label)
    btn:SetScript("OnClick", function()
        -- “我的种族”这一项没有 faction，点它等于回到自动识别
        debugFaction = def.faction
        debugGroup = def.group
        debugLabel = def.faction and def.label or nil
        RefreshDebugInfo()
    end)
    factionButtons[i] = btn
end

-- 1~60 级：6 列 × 10 行，方便以后一直往上加
for level = 1, 60 do
    local lv = level  -- 给闭包单独存一份，避免循环变量捕获问题
    local btn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
    btn:SetSize(80, 32)
    local col = (lv - 1) % 6
    local row = math.floor((lv - 1) / 6)
    btn:SetPoint("TOPLEFT", adminPanel, "TOPLEFT", 40 + col * 88, -140 - row * 38)
    btn:SetText("Lv." .. lv)

    if debugCfg.levels[lv] then
        btn:SetAlpha(1)
    else
        btn:SetAlpha(0.35)
    end

    btn:SetScript("OnClick", function()
        if debugCfg.levels[lv] then
            -- 1 级需要“出身组”；如果预览的是烈日行者这种没有 1 级组的流派，
            -- 会退回本族出身，这里提前提示一句。
            if lv == 1 and debugFaction and not debugGroup then
                print("|cffffd700[AP]|r 该流派没有 1 级出身组，已显示本族出身。")
            end
            adminPanel:Hide()
            ShowChoice(lv, debugFaction, debugGroup)
        else
            print("|cffffd700[AP]|r 第 " .. lv .. " 级抉择尚未实装。")
        end
    end)
end

-- 奇遇调试：直接指定一种奇遇，不用随机抽
local debugEncounters = {
    { key = "dice", label = "酒馆色子" },
    { key = "panda", label = "熊猫人" },
    { key = "weapon", label = "武器消耗" },
    { key = "ambush", label = "敌人偷袭" },
    { key = "crisis", label = "流派的危机" },
}
for i, def in ipairs(debugEncounters) do
    local btn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
    btn:SetSize(100, 28)
    btn:SetPoint("TOPLEFT", adminPanel, "TOPLEFT", 38 + (i - 1) * 106, -530)
    btn:SetText(def.label)
    btn:SetScript("OnClick", function()
        local info = ENCOUNTER_EVENTS[def.key]
        if not info then return end
        local ev = {
            kind = def.key, name = info.name, text = info.text,
            hint = info.hint, icon = info.icon,
        }
        debugReturnToAdmin = true
        adminPanel:Hide()
        StartEncounter(30, ev)
    end)
end

-- 危机调试：直接指定一种危机
local debugCrises = {
    { key = "ogre", label = "食人魔" },
    { key = "vampire", label = "吸血鬼" },
    { key = "werewolf", label = "狼人" },
    { key = "rival", label = "流派冲突" },
}
for i, def in ipairs(debugCrises) do
    local btn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
    btn:SetSize(110, 28)
    btn:SetPoint("TOPLEFT", adminPanel, "TOPLEFT", 71 + (i - 1) * 116, -566)
    btn:SetText(def.label)
    btn:SetScript("OnClick", function()
        local crisis = MakeCrisis(def.key)
        debugReturnToAdmin = true
        adminPanel:Hide()
        StartCrisis(38, crisis)
    end)
end

local clearBtn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
clearBtn:SetSize(150, 30)
clearBtn:SetPoint("BOTTOMLEFT", adminPanel, "BOTTOMLEFT", 34, 22)
clearBtn:SetText("清空全部抉择")
clearBtn:SetScript("OnClick", function()
    EnsureFateDB()
    -- 调试清空连出生资质一起重置，回到「命中注定」重新算命
    AP_DB.fate.birthTrait = nil
    AP_DB.fate.birthTraitRevealed = nil
    AP_DB.fate.secondBirthTrait = nil
    AP_DB.fate.secondBirthTraitRevealed = nil
    AP_DB.fate.choices = {}
    AP_DB.fate.conversions = {}
    AP_DB.fate.eventRolls = {}
    -- 旧武器和异类记录也一起清掉，否则人物卡第二个图标仍会亮
    AP_DB.fate.weapon = nil
    AP_DB.fate.weaponAwaken = nil
    AP_DB.fate.factionChosen = nil
    AP_DB.fate.alienFaction = nil
    -- 核心技能也一起回到“尚未选择”状态：解锁卡标记、待补发熟练度、已选核心和核心熟练度全清
    AP_DB.fate.coreCardDone = nil
    AP_DB.fate.coreCardTime = nil
    AP_DB.fate.pendingCoreProf = nil
    if AP_DB.spotlight then
        AP_DB.spotlight.coreSpell = ""
        AP_DB.spotlight.customSpell = ""
        AP_DB.spotlight.coreSpellID = nil
        AP_DB.spotlight.coreSpellIDs = nil
        AP_DB.spotlight.coreAlias = ""
        AP_DB.spotlight.coreDesc = ""
        AP_DB.spotlight.coreSpec = ""
        AP_DB.spotlight.coreProf = 0
        AP_DB.spotlight.coreChosenOnce = false
    end
    if AP_TooltipAlias and AP_TooltipAlias.SetEnabled and AP_TooltipAlias.IsEnabled then
        AP_TooltipAlias.SetEnabled(AP_TooltipAlias.IsEnabled())
    end

    -- 调试产生的 Debuff、耐久、速度修正也一起重置
    AP_DB.fate.debuffs = {}
    AP_DB.fate.durability = 10 + ((AP_GetBirthTraitDurabilityBonus and AP_GetBirthTraitDurabilityBonus()) or 0)
    AP_DB.fate.opportunityAttrs = {}
    AP_DB.fate.opportunityRepBoost = 0
    AP_DB.fate.extraRepBoost = 0
    AP_DB.fate.extraCoreBoost = 0

    -- 职业流派数据也一起归零：声望、称谓/技能熟练度、履历、兼修和当前流派
    if AP_DB.flavor then
        AP_DB.flavor.rep = {}
        AP_DB.flavor.skillProf = {}
        AP_DB.flavor.history = {}
        AP_DB.flavor.learnedFactions = {}
        AP_DB.flavor.learnFaction = nil
        local classToken = AP_DB.flavor.currentClass
        local classData = classToken and AP_FlavorData and AP_FlavorData[classToken]
        if classData and classData.factions and classData.factions[1] then
            -- 清空后不再保留“当前流派”；右页只做预览，人物卡也不显示流派名。
            AP_DB.flavor.currentFaction = nil
            AP_DB.flavor.previewClass = classToken
            AP_DB.flavor.previewFaction = classData.factions[1].id
        end
    end

    RefreshWeaponPage()
    if AP_RefreshWeaponQuestPanel then AP_RefreshWeaponQuestPanel() end
    if AP_HideWeaponQuestCards then AP_HideWeaponQuestCards() end
    RefreshPendingEntry()
    RefreshHistory()
    if AP_RefreshBirthTraitBox then AP_RefreshBirthTraitBox() end
    if AP_RefreshSecondTraitBox then AP_RefreshSecondTraitBox() end
    -- 清空后立刻刷新书签、核心页锁层和人物卡小图标，不用重载界面
    if AP_FlavorUI and AP_FlavorUI.EnterPage then
        AP_FlavorUI.EnterPage() -- 强制重算右页默认模式（无流派身份时显示流派介绍）
    elseif AP_FlavorUI and AP_FlavorUI.Refresh then
        AP_FlavorUI.Refresh()
    end
    if AP_Spotlight and AP_Spotlight.RefreshCoreUI then AP_Spotlight.RefreshCoreUI() end
    if AP_RefreshFlavorTabLock then AP_RefreshFlavorTabLock() end
    if AP_RefreshCoreLock then AP_RefreshCoreLock() end
    if AP_EmoteUI and AP_EmoteUI.RefreshMiniLocks then AP_EmoteUI.RefreshMiniLocks() end
    if AP_EmoteUI and AP_EmoteUI.UpdateNameplate then AP_EmoteUI.UpdateNameplate() end
    print("|cffffd700[AP]|r 已清空全部抉择记录和出生资质。")
end)

-- 自动识别不准时，把当前预览流派保存为“我的种族”，正式流程也会用它
forceRaceBtn = CreateFrame("Button", nil, adminPanel, "UIPanelButtonTemplate")
forceRaceBtn:SetSize(160, 30)
forceRaceBtn:SetPoint("BOTTOM", adminPanel, "BOTTOM", 0, 22)
forceRaceBtn:SetText("恢复自动识别")
forceRaceBtn:SetScript("OnClick", function()
    EnsureFateDB()
    if debugGroup or debugFaction then
        -- 优先存出身组（人类 / 矮人 各算一组）；没有出身组的流派只能存流派 id。
        AP_DB.fate.raceOverride = debugGroup or debugFaction
        print("|cffffd700[AP]|r 已强制按 " .. (debugLabel or debugFaction) .. " 识别。")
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

-- 给 Core.lua 的 /AP nuliai、/AP fate 命令调用
-- ==========================================
-- 命中注定翻牌窗口：点击第一行后弹出，模仿危机战斗卡的深色样式
-- 整块包进立即执行函数，避免 Fate.lua 主函数超过 Lua 5.1 的 200 个 local
-- ==========================================
;(function()
local birthOverlay = CreateFrame("Frame", "AP_BirthOverlay", UIParent)
birthOverlay:SetAllPoints(UIParent)
birthOverlay:SetFrameStrata("DIALOG")
birthOverlay:SetFrameLevel(220)
birthOverlay:EnableMouse(false)
birthOverlay:Hide()
tinsert(UISpecialFrames, "AP_BirthOverlay")

local birthCard = CreateFrame("Frame", nil, birthOverlay, "BackdropTemplate")
birthCard:SetSize(340, 440)
birthCard:SetPoint("CENTER")
birthCard:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 2,
})
birthCard:SetBackdropColor(0.10, 0.05, 0.05, 0.98)
birthCard:SetBackdropBorderColor(0.55, 0.12, 0.10, 1)

local birthDice = birthCard:CreateTexture(nil, "ARTWORK")
birthDice:SetTexture("Interface\\Icons\\INV_Misc_Dice_02")
birthDice:SetSize(52, 52)
birthDice:SetPoint("TOP", birthCard, "TOP", 0, -14)
birthDice:Hide()

local birthTitle = birthCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
birthTitle:SetPoint("TOP", birthCard, "TOP", 0, -18)
birthTitle:SetFont(birthTitle:GetFont(), 22, "OUTLINE")
birthTitle:SetTextColor(0.95, 0.78, 0.30)
birthTitle:SetText(AP_L["FATE_TRAIT_TITLE"])

local birthIntro = birthCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
birthIntro:SetPoint("TOP", birthTitle, "BOTTOM", 0, -10)
birthIntro:SetWidth(300)
birthIntro:SetJustifyH("CENTER")
birthIntro:SetSpacing(4)
birthIntro:SetFont(birthIntro:GetFont(), 13, "")
birthIntro:SetTextColor(0.88, 0.82, 0.72)
birthIntro:SetText(AP_L["FATE_TRAIT_INTRO1"] .. "\n" .. AP_L["FATE_TRAIT_INTRO2"])

local birthResult = birthCard:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
birthResult:SetPoint("TOP", birthIntro, "BOTTOM", 0, -14)
birthResult:SetWidth(300)
birthResult:SetJustifyH("CENTER")
birthResult:SetFont(birthResult:GetFont(), 19, "OUTLINE")
birthResult:SetTextColor(1, 0.86, 0.35)
birthResult:Hide()

local birthEffect = birthCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
birthEffect:SetPoint("TOP", birthResult, "BOTTOM", 0, -12)
birthEffect:SetWidth(290)
birthEffect:SetJustifyH("CENTER")
birthEffect:SetSpacing(4)
birthEffect:SetFont(birthEffect:GetFont(), 14, "")
birthEffect:SetTextColor(0.92, 0.88, 0.80)
birthEffect:Hide()

local birthFlavor = birthCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
birthFlavor:SetPoint("TOP", birthEffect, "BOTTOM", 0, -10)
birthFlavor:SetWidth(290)
birthFlavor:SetJustifyH("CENTER")
birthFlavor:SetSpacing(4)
birthFlavor:SetFont(birthFlavor:GetFont(), 13, "")
birthFlavor:SetTextColor(0.72, 0.68, 0.62)
birthFlavor:Hide()

local birthConfirm = CreateFrame("Button", nil, birthCard, "UIPanelButtonTemplate")
birthConfirm:SetSize(190, 34)
birthConfirm:SetPoint("BOTTOM", birthCard, "BOTTOM", 0, 18)

local birthBookWasShown = false
local birthPhase = "ask"
local birthMode = "first" -- first=出生资质，second=第 40 年的第二命中注定

local function SetBirthTitle(rolling)
    birthTitle:ClearAllPoints()
    birthTitle:SetPoint("TOP", birthCard, "TOP", 0, rolling and -76 or -18)
end

local function RenderBirthTrait(trait)
    SetBirthTitle(true)
    birthDice:Show()
    local traitId = AP_DB.fate and ((birthMode == "second") and AP_DB.fate.secondBirthTrait
        or AP_DB.fate.birthTrait)
    local texts = AP_FateText and (AP_FateText[AP_LocaleCode] or AP_FateText.enUS)
    local entry = texts and texts.traits and traitId and texts.traits[traitId]
    local displayName = (AP_UseEnglish and entry and entry[1]) or trait.name
    birthResult:SetText(string.format(AP_L["FATE_BIRTH_RESULT"], displayName))
    birthResult:Show()
    birthEffect:SetText(AP_L["FATE_BIRTH_EFFECT_PREFIX"] .. trait.effect)
    birthEffect:Show()
    birthFlavor:SetText((AP_UseEnglish and entry and entry[2]) or trait.text)
    birthFlavor:Show()
    birthConfirm:SetText(trait.crippled and AP_L["FATE_BIRTH_CRIPPLED"] or AP_L["FATE_BIRTH_GOOD_START"])
    birthConfirm:Show()
    birthPhase = "done"
end

local function RenderBirthAsk()
    SetBirthTitle(false)
    birthDice:Hide()
    birthResult:Hide()
    birthEffect:Hide()
    birthFlavor:Hide()
    birthConfirm:SetText(birthMode == "second" and AP_L["FATE_BIRTH_DEFY"] or AP_L["FATE_BIRTH_FORTUNE"])
    birthConfirm:Show()
    birthPhase = "ask"
end

local function CloseBirthCard()
    birthOverlay:Hide()
end

birthConfirm:SetScript("OnClick", function()
    if birthPhase == "done" then
        CloseBirthCard()
        return
    end
    if birthPhase ~= "ask" then return end

    local trait
    if birthMode == "second" then
        trait = AP_GetSecondBirthTrait and AP_GetSecondBirthTrait()
        if not trait then
            AP_EnsureSecondBirthTrait()
            trait = AP_GetSecondBirthTrait()
        end
    else
        trait = AP_GetBirthTrait and AP_GetBirthTrait()
        if not trait then
            AP_EnsureBirthTrait()
            trait = AP_GetBirthTrait()
        end
    end
    if not trait then return end

    -- 先出现骰子，延迟一下再揭晓结果
    birthPhase = "rolling"
    birthConfirm:Hide()
    SetBirthTitle(true)
    birthDice:Show()
    birthResult:SetText(AP_L["FATE_BIRTH_ROLLING"])
    birthResult:Show()
    birthEffect:Hide()
    birthFlavor:Hide()

    local function Reveal()
        if not trait then return end
        RenderBirthTrait(trait)
        if birthMode == "second" then
            if AP_RefreshSecondTraitBox then AP_RefreshSecondTraitBox() end
        else
            if AP_RefreshBirthTraitBox then AP_RefreshBirthTraitBox() end
        end
        if fateHeader and fateHeader.RefreshChoiceBoxes then fateHeader.RefreshChoiceBoxes() end
        RefreshWeaponPage()
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.8, Reveal)
    else
        Reveal()
    end
end)

birthOverlay:SetScript("OnHide", function()
    if birthBookWasShown and AP_MainFrame then AP_MainFrame:Show() end
    birthBookWasShown = false
end)

function AP_ShowBirthTraitCard(mode)
    birthMode = mode or "first"
    local trait
    if birthMode == "second" then
        trait = AP_GetSecondBirthTrait and AP_GetSecondBirthTrait()
        birthTitle:SetText(AP_L["FATE_BIRTH_TITLE_SECOND"])
        birthIntro:SetText(AP_L["FATE_BIRTH_INTRO_SECOND"])
    else
        trait = AP_GetBirthTrait and AP_GetBirthTrait()
        birthTitle:SetText(AP_L["FATE_TRAIT_TITLE"])
        birthIntro:SetText(AP_L["FATE_TRAIT_INTRO1"] .. "\n" .. AP_L["FATE_TRAIT_INTRO2"])
    end
    if trait then
        RenderBirthTrait(trait)
    else
        RenderBirthAsk()
    end
    birthBookWasShown = (AP_MainFrame and AP_MainFrame:IsShown()) and true or false
    if birthBookWasShown and AP_MainFrame then AP_MainFrame:Hide() end
    birthOverlay:Show()
end

function AP_ShowSecondTraitCard()
    AP_ShowBirthTraitCard("second")
end
end)()

AP_Fate = {
    ToggleAdmin = function()
        EnsureFateDB()
        AP_DB.fate.nuliai = not AP_DB.fate.nuliai
        -- 开关调试身份后立刻刷新雷达：低等级也能马上看到阵营行。
        if fateHeader and fateHeader.RefreshChoiceBoxes then
            fateHeader.RefreshChoiceBoxes()
        end
        -- 书页主题切换按钮只对调试身份开放，开关后立刻显示 / 隐藏。
        if AP_RefreshThemeButton then AP_RefreshThemeButton() end
        -- 关闭调试身份后，书页主题立刻回到当前阵营对应的主题。
        AP_SyncAlignmentTheme()
        if AP_DB.fate.nuliai then
            print("|cffffd700[AP]|r 命运调试身份已开启。")
        else
            print("|cffffd700[AP]|r 命运调试身份已关闭。")
        end
    end,
    OpenAdminPanel = function()
        EnsureFateDB()
        if not AP_DB.fate.nuliai then
            print("|cffffd700[AP]|r 需要先输入 /AP nuliai 开启调试身份。")
            return
        end
        if not IsFateSupported() then
            print("|cffffd700[AP]|r 这个职业的命运抉择还没实装。")
            return
        end
        RefreshDebugInfo()
        adminPanel:Show()
    end,
    -- 指定等级开启抉择（调试 / 未来入口用）
    OpenChoice = function(level, faction)
        ShowChoice(level, faction)
    end,
    -- 点击顶部头像时调用：有最早的一个待选抉择就直接打开
    OpenPending = function()
        local level = GetPendingLevel()
        if level then ShowChoice(level) end
    end,
    -- 调试用：/run print(AP_Fate.HasPending()) 看当前是否有未点的抉择
    HasPending = function()
        return GetPendingLevel() ~= nil
    end,
    -- 给 Core / Flavor 用：流派等级或存档变化后重新算待选
    RefreshPending = function()
        RefreshPendingEntry()
        RefreshHistory()
        RefreshWeaponPage()
    end,
    IsBroken = IsBroken,
    ShowAdmin = function()
        adminPanel:Show()
        -- 打开时立刻刷新一次，阵营和四维不会停留在上次的旧值。
        RefreshDebugInfo()
    end,
    -- 一个抉择完成后，如果还有待选，自动连续弹出下一个
    Continue = function()
        SafeAfter(0.25, function()
            if overlay:IsShown() then return end
            local nextLevel = GetPendingLevel()
            if nextLevel then ShowChoice(nextLevel, nil, nil, true) end
        end)
    end,
    -- 玩家从职业流派页转投时，由 Flavor.lua 调用：
    --   1. 保留 1、2 级（出身与第二故乡）；
    --   2. 5 级直接改成新流派，并重新判断是否异类；
    --   3. 5 级之后的抉择（8、9、10……）全部返还，等玩家重新做；
    --   4. 灵魂武器不在这里清理，旧武器继续保留。
    HandleFactionConvert = function(newFactionID, oldFactionID)
        EnsureFateDB()
        local C = GetClassConfig()
        if not C then return end
        local fate = AP_DB.fate
        -- 转投后奇遇/危机会重新随机
        fate.eventRolls = {}

        -- 转投记录写进当年的抉择历史，不单独开小节
        if oldFactionID and oldFactionID ~= newFactionID then
            local oldName = (C.factionNames and C.factionNames[oldFactionID]) or oldFactionID
            local newName = (C.factionNames and C.factionNames[newFactionID]) or newFactionID
            local templates = {
                "你再三考虑，最终还是背弃了「%s」，转身投入「%s」的门下。",
                "你背叛了「%s」，在旧日同伴的注视下走向「%s」。",
                "你与「%s」的缘分到此为止，从今往后，你属于「%s」。",
            }
            local index = (#fate.conversions % #templates) + 1
            table.insert(fate.conversions, {
                level = UnitLevel("player") or 5,
                from = oldFactionID,
                fromName = oldName,
                to = newFactionID,
                toName = newName,
                text = string.format(templates[index], oldName, newName),
                time = time(),
            })
        end

        -- 先收集再删，避免 pairs 遍历时直接改表
        local toRemove = {}
        for level in pairs(fate.choices) do
            -- 第十年记录保留：灵魂武器不随转投重置
            if type(level) == "number" and level > 5 and level ~= 10 then
                table.insert(toRemove, level)
            end
        end
        for _, level in ipairs(toRemove) do
            fate.choices[level] = nil
        end

        -- 20/25/35 的升级记录被清掉了，品质和光效会回到初始状态；
        -- 武器本身要保留（第 10 年物品不随转投消失），所以描述也要跟着退回初始品质，
        -- 否则会出现“品质已经变回灰/白，描述却还是绿/蓝字”的不一致。
        if fate.weapon then
            local weaponInfo = C.weapons and C.weapons[fate.weapon.faction]
            if weaponInfo and weaponInfo.desc then
                fate.weapon.desc = weaponInfo.desc
            end
        end

        -- 5 级已经选过：直接换成新流派，不让玩家再选一次
        if fate.choices[5] then
            local data = C.levels[5]
            local options = BuildFactionOptions(data)
            local opt
            for _, o in ipairs(options) do
                if o.faction == newFactionID then
                    opt = o
                    break
                end
            end
            if opt then
                fate.choices[5] = {
                    faction = newFactionID,
                    factionName = (C.factionNames and C.factionNames[newFactionID]) or newFactionID,
                    title = opt.title,
                    text = opt.text,
                    alien = opt.alien,
                    time = time(),
                }
                fate.factionChosen = true
                fate.alienFaction = opt.alien and newFactionID or nil
                -- 转投后同步刷新卡片风格里的「流派」颜色
                if AP_EmoteUI and AP_EmoteUI.ApplyTheme then
                    AP_EmoteUI.ApplyTheme(AP_DB.emote and AP_DB.emote.theme)
                end
            end
        end

        RefreshPendingEntry()
        RefreshHistory()
        print("|cffffd700[AP]|r 命运抉择已按新流派更新；第五年之后的抉择会重新出现。")
    end,
}
