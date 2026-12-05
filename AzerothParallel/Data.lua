-- ==========================================
-- Data.lua: 职业流派数据表（纯数据，无 UI/逻辑）
-- ==========================================
-- 从 Flavor.lua 抽出来，方便单独查改职业、流派、头衔、图标。
-- 加载顺序见 AzerothParallel.toc：Core → Terms → Data → Flavor。

-- ==========================================
-- 1. 数据层 (Data Layer)
-- ==========================================
-- 头衔生成：前 6 级 = 通用前缀 + base，后 4 级为每个流派手写的专属头衔
-- base: 前 6 级的称呼名词（如 "骑士"）；top: 第 7~10 级的 4 个头衔
-- customNames 可选：给某个流派单独写 1~10 阶的名字（可以只写前 6 阶），
-- 用来替换“见习德鲁伊 / 初级德鲁伊”这种所有流派共用的通用称呼。
local TIER_PREFIXES = { "见习", "初级", "游历", "资深", "精锐", "高阶" }
local function MakeTiers(base, top, customNames)
    local tiers = {}
    for i = 1, 10 do
        local name
        if customNames and customNames[i] then
            name = customNames[i]
        elseif i <= 6 then
            name = TIER_PREFIXES[i] .. base
        else
            name = (top and top[i - 6]) or (base .. "长老")
        end
        local exp = 0
        if i > 1 then exp = (i - 1) * (i - 1) * 500 end
        table.insert(tiers, { level = i, name = name, exp = exp })
    end
    return tiers
end

-- 说明：流派 id 保持不变（存档里的声望是按 id 存的），只改了显示用的 name / description
-- 流派名建议控制在 5 个汉字以内，否则 Tab 按钮会被截断
-- 排列规范：每个职业的 factions 数组一律按「联盟 → 部落 → 中立」排列。
-- 以后新增流派时必须插入到对应阵营的那一段，不要直接追加到数组末尾。
AP_FlavorData = {
    ["DRUID"] = {
        className = "德鲁伊",
        classColor = RAID_CLASS_COLORS["DRUID"],
        -- 无限服的德鲁伊只有四个种族：暗夜精灵、牛头人、巨魔、天裔。
        -- 每个流派用 races 限定种族；Flavor.lua 会按玩家种族只显示对应的一个。
        factions = {
            {
                id = "Cenarius",
                name = "塞纳里奥",
                -- 流派主题色：核心奥义高光优先用它，不配则回退职业色
                themeColor = { r = 0.34, g = 0.72, b = 0.46 }, -- 月林绿
                reqFaction = "Alliance",
                races = { "NightElf" }, -- 暗夜精灵
                icon = "Interface\\Icons\\Spell_Nature_StarFall",
                description =
                "塞纳里奥议会的德鲁伊之道传承自上古之夜。暗夜精灵在月光下沉睡于翡翠梦境，也在海加尔山的树根之间守望世界之树。\n\n他们既是祭司，也是野兽；既向艾露恩祈祷，也倾听每一棵树的声音。\n\n月光照在你的爪尖，森林在等你回去。",
                -- 塞纳里奥：月神、翡翠梦境、世界之树的方向
                tiers = MakeTiers("德鲁伊", { "月林学徒", "塞纳里奥守护者", "大德鲁伊", "半神之友" },
                    { "林间见习者", "晨露学徒", "翡翠行者", "树语者", "月影守卫", "海加尔哨兵" })
            },
            {
                id = "Runetotem",
                name = "符文图腾",
                themeColor = { r = 0.72, g = 0.46, b = 0.22 }, -- 大地棕
                reqFaction = "Horde",
                races = { "Tauren" }, -- 牛头人
                icon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02",
                description =
                "符文图腾部族把德鲁伊之道看作大地母亲的呼吸。牛头人在莫高雷的草原上与科多兽同行，用图腾与先祖对话，把每一场战斗都当作对自然的敬礼。\n\n他们不追求奥术的答案，而是倾听土地的疼痛。\n\n大地母亲在看着你，别让她的孩子白白流血。",
                -- 符文图腾：大地母亲、图腾、科多兽与雷霆崖的方向
                tiers = MakeTiers("德鲁伊", { "大地学徒", "符文行者", "符文长老", "大地之子的回声" },
                    { "草原之子", "图腾见习者", "科多兽伴行者", "大地聆听者", "雷霆崖行者", "先祖之息" })
            },
            {
                id = "Loa",
                name = "洛阿德鲁伊",
                themeColor = { r = 0.62, g = 0.36, b = 0.82 }, -- 洛阿紫
                reqFaction = "Horde",
                races = { "Troll" }, -- 巨魔
                icon = "Interface\\Icons\\Ability_Druid_TigersRoar",
                description =
                "巨魔德鲁伊的力量来自洛阿，尤其是迅猛龙之神贡克。暗矛部族的德鲁伊在丛林中学习野兽的形状，把贡克的狡黠与猎手的耐心一起带进战斗。\n\n他们不崇拜月亮，也不向大地母亲祈祷；他们与神灵讨价还价，然后变成神灵想要的样子。\n\n洛阿在听，你的獠牙准备好了吗？",
                -- 洛阿德鲁伊：丛林、暗矛、贡克与兽形的方向
                tiers = MakeTiers("德鲁伊", { "洛阿侍者", "兽形信徒", "贡克之爪", "洛阿神选" },
                    { "丛林见习者", "暗矛斥候", "兽形学徒", "贡克之影", "丛林猎手", "洛阿低语者" })
            },
            {
                id = "Nightclaw",
                name = "夜爪德鲁伊",
                themeColor = { r = 0.28, g = 0.38, b = 0.78 }, -- 深空蓝（和洛阿紫拉开）
                reqFaction = "Neutral",
                races = { "Tianyi" }, -- 天裔（自定义种族；Flavor.lua 里做兜底归类）
                icon = "Interface\\Icons\\Ability_Druid_Rake",
                description =
                "夜爪不是某个组织的名字，而是一种选择。当天裔的族人分裂为元素与奥术两派时，仍有一小群人选择走入荒野，倾听草木与野兽的低语。\n\n他们不效忠分裂后的任何一方，也不愿被部族的旗帜绑住。他们是夜爪，是申多雷德鲁伊血脉中几乎断绝的回响。现在，荒野在呼唤你。",
                tiers = {
                    { level = 1, name = "荒野旅者", exp = 0 }, { level = 2, name = "月影行者", exp = 500 },
                    { level = 3, name = "林间守望者", exp = 1500 }, { level = 4, name = "自然之友", exp = 3000 },
                    { level = 5, name = "星界引路人", exp = 6000 }, { level = 6, name = "荒野守护者", exp = 10000 },
                    { level = 7, name = "梦境行者", exp = 15000 }, { level = 8, name = "翡翠之友", exp = 25000 },
                    { level = 9, name = "荒野贤者", exp = 40000 }, { level = 10, name = "永恒回响", exp = 60000 },
                }
            },
        }
    },
    ["PALADIN"] = {
        className = "圣骑士",
        classColor = RAID_CLASS_COLORS["PALADIN"],
        factions = {
            {
                id = "SilverHand",
                name = "白银之手",
                reqFaction = "Alliance",
                -- 默认种族（raceFile）：人类是创立者，矮人是后期加入的学徒。
                -- 命运系统的 1 级出身会再细分成“人类组 / 矮人组”。
                races = { "Human", "Dwarf" },
                icon = "Interface\\Icons\\INV_Hammer_01",
                description =
                "白银之手是人类与矮人圣骑士共同的传统，誓言比铠甲更重。\n\n它在第二次战争之后由最初的圣骑士们创立，也曾在背叛与堕落中受过考验，却始终没有熄灭。\n\n现在，圣光选择了你。你要证明这套誓言，在新的战场上依然有分量。",
                -- 白银之手：从侍从、圣印到持盾骑士
                tiers = MakeTiers("圣骑士", { "白银骑士", "圣光护卫", "白银领主", "大领主" },
                    { "见习侍从", "圣光侍从", "圣印学徒", "持盾卫士", "银手巡士", "圣光骑士" })
            },
            {
                id = "Sunwalker",
                name = "烈日行者",
                reqFaction = "Horde",
                -- 默认种族：牛头人。当前版本暂时不能创建牛头人圣骑士，
                -- 但流派本身保留，任何种族都可以在 5 级选择它（会被标为异类）。
                races = { "Tauren" },
                -- 不用 Spell_Holy_Sunwell / SealOfLight：前者是 TBC 图标，
                -- 后者在 Forever 客户端里也是空白；HolyBolt 已确认能显示。
                icon = "Interface\\Icons\\Spell_Holy_HolyBolt",
                description =
                "烈日行者是牛头人圣骑士的传统，他们追随太阳神安舍，把光明看作草原上的第一缕晨曦。\n\n他们不靠厚重的板甲，而是以誓言与部族的信任守护同伴。这个名字既是荣耀，也是承诺。\n\n现在，太阳正在你的身后升起。",
                -- 烈日行者：安舍、日轮与草原晨光
                tiers = MakeTiers("行者", { "晨光之盾", "正午之矛", "黎明使者", "日神化身" },
                    { "晨风学徒", "日轮侍者", "安舍信徒", "草原守卫", "日光巡者", "太阳卫士" })
            },
            {
                id = "UndeadPaladin",
                name = "灰烬誓约",
                reqFaction = "Horde",
                -- 默认种族：亡灵（客户端 raceFile 是 Scourge）。
                races = { "Scourge" },
                icon = "Interface\\Icons\\Spell_Shadow_DeathCoil",
                description =
                "死亡没有解除他们的誓言，只是让誓言变得更沉。灰烬誓约由那些在亡灵之躯中仍守着最后一点光明的圣骑士组成。\n\n他们不被生者完全接纳，也不愿被黑暗彻底吞没。苍白的圣光，是他们仅剩的一点体温。\n\n你守着的，是什么誓言？",
                -- 灰烬誓约：亡者之躯里残存的誓火
                tiers = MakeTiers("守誓者", { "苍白骑士", "灰烬卫士", "誓约统领", "不朽誓者" },
                    { "余烬学徒", "灰誓侍从", "亡者守誓人", "苍白信徒", "残光卫士", "誓火骑士" })
            },
            {
                id = "LoneOath",
                name = "独行誓者",
                reqFaction = "Neutral",
                -- 中立流派没有默认种族：不归属任何旗帜的人都能走上这条路。
                races = {},
                icon = "Interface\\Icons\\Spell_Holy_SealOfSalvation",
                description =
                "没有教会，没有军团，也没有旗帜。独行誓者把誓言刻在自己身上，向圣光负责，也向自己负责。\n\n他们在各个阵营的边境游荡，有人称他们为异端，也有人在最黑暗的夜里等着他们出现。\n\n你的誓言，由你自己来定。",
                -- 独行誓者：无旗、孤灯与长夜里的誓言
                tiers = MakeTiers("誓者", { "无旗骑士", "孤灯守卫", "黎明行者", "不灭之誓" },
                    { "无旗学徒", "路旁侍从", "孤灯行者", "荒野守誓人", "独行卫士", "长夜骑士" })
            },
        }
    },
    ["PRIEST"] = {
        className = "牧师",
        classColor = RAID_CLASS_COLORS["PRIEST"],
        factions = {
            {
                id = "HolyChurch",
                name = "圣光牧师",
                reqFaction = "Alliance",
                -- 默认种族：人类、矮人、侏儒。命运系统的 1 级出身会拆成三组。
                races = { "Human", "Dwarf", "Gnome" },
                icon = "Interface\\Icons\\Spell_Holy_HolyBolt",
                description =
                "圣光教会是人类、矮人与侏儒牧师共同的体系，既治愈伤痛，也守住信念。\n\n教会的钟声在暴风城与铁炉堡的街头回响，那里有最古老的祷词，也有最现实的责任。\n\n现在，轮到你为受伤的人祈祷。",
                -- 圣光牧师：教堂、祷文与教区职责
                tiers = MakeTiers("牧师", { "教会司铎", "圣光主祭", "主教", "大主教" },
                    { "教堂侍童", "祷文学徒", "见习修士", "圣光执事", "教区司祭", "圣堂祭司" })
            },
            {
                id = "MoonPriestess",
                name = "月之女祭司",
                reqFaction = "Alliance",
                -- 默认种族：暗夜精灵
                races = { "NightElf" },
                icon = "Interface\\Icons\\Spell_Nature_StarFall",
                description =
                "暗夜精灵的牧师向月神艾露恩祈祷，她们的祷词里有月光，也有森林的低语。\n\n在月色笼罩的神殿里，月之女祭司守护的不只是信仰，还有一个种族漫长的记忆。\n\n月光照着你，你照着同伴。",
                -- 月之女祭司：月井、银月与艾露恩的祷词
                tiers = MakeTiers("祭司", { "月之侍女", "月神使者", "大祭司", "艾露恩之选" },
                    { "月井侍者", "银月学徒", "月影祷者", "神殿侍女", "艾露恩信徒", "月华祭司" })
            },
            {
                id = "ShadowPriest",
                name = "遗忘之影",
                reqFaction = "Horde",
                -- 默认种族：亡灵（raceFile 是 Scourge）
                races = { "Scourge" },
                icon = "Interface\\Icons\\Spell_Shadow_Shadowform",
                description =
                "亡灵牧师的信仰并非来自光明，而是来自被遗忘者的暗影。他们接受死亡，也利用死亡。\n\n他们倾听无数被抛弃的低语，把它们变成对抗天灾与敌人的力量。\n\n你在暗影中看见的，才是真相。",
                -- 遗忘之影：墓穴、低语与无光的神职
                tiers = MakeTiers("影祭司", { "暗影司铎", "虚空先知", "被遗忘者之声", "遗忘之主" },
                    { "墓穴侍者", "低语学徒", "暗影祷者", "遗忘信徒", "虚空执事", "无光祭司" })
            },
            {
                id = "VoodooPriest",
                name = "巫毒祭司",
                reqFaction = "Horde",
                -- 默认种族：巨魔
                races = { "Troll" },
                icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                description = "巨魔牧师的力量来自洛阿神，来自鼓声、鲜血与古老的契约。\n\n巫毒不是邪术，而是一种与神灵共同呼吸的方式。\n\n洛阿在听，你要对它们说什么？",
                -- 巫毒祭司：鼓声、草药与面具
                tiers = MakeTiers("祭司", { "洛阿侍者", "鼓声先知", "大巫医", "洛阿之选" },
                    { "鼓声学徒", "草药侍者", "面具信徒", "巫毒学徒", "丛林祭司", "洛阿低语者" })
            },
            {
                -- 中立牧师：跨越信仰与派系，追求圣光与暗影的共生平衡。
                id = "VoidMonastery",
                name = "虚空隐修会",
                shortName = "隐修会",
                themeColor = { r = 0.62, g = 0.58, b = 0.76 }, -- 暮光紫
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                icon = "Interface\\Icons\\INV_Misc_Orb_03",
                description =
                "虚空隐修会不属于任何教会，也不属于任何阵营。它收留所有信仰的牧师——圣光的、月神的、洛阿的、暗影的——只要他们愿意承认：光与影不是敌人，而是彼此的影子。\n\n他们在燃烧军团入侵前夕重新聚首，试图让互相敌视的祭司们坐在同一张桌前。有人称他们异端，也有人在最危险的战线上把后背交给他们。\n\n平衡不是妥协，是让世界还能继续呼吸。",
                -- 虚空隐修会：光暗共生、跨信仰议会与军团威胁
                tiers = MakeTiers("修士", { "平衡修士", "光影行者", "虚空导师", "共生圣人" },
                    { "静修者", "双光学徒", "影光侍者", "虚空抄经人", "平衡行者", "共生修士" })
            },
        }
    },
    ["WARLOCK"] = {
        className = "术士",
        classColor = RAID_CLASS_COLORS["WARLOCK"],
        factions = {
            {
                -- 联盟术士：人类在圣光教会压制下结成的地下结社。
                id = "ShadowCabalist",
                name = "暗影密谋者",
                shortName = "密谋者",
                themeColor = { r = 0.52, g = 0.24, b = 0.38 }, -- 暗酒红
                reqFaction = "Alliance",
                -- 默认种族：人类
                races = { "Human" },
                icon = "Interface\\Icons\\INV_Misc_Note_01",
                description =
                "圣光教会把不该问的问题压进地底，暗影密谋者就在那里点灯。他们出身人类，却从不相信王座上的誓言；比起恶魔，他们更擅长利用人的野心、秘密和恐惧。\n\n地下酒馆的后门、贵族的密室、教会的档案库，都是他们交换筹码的地方。没有契约是免费的，但每一份契约都可以被再转手一次。\n\n王座看不见你，你却看得见王座。",
                -- 暗影密谋者：地下酒馆、秘密结社与权力交易
                tiers = MakeTiers("密谋者", { "暗巷说客", "结社执事", "影子议员", "王座之后" },
                    { "酒馆耳目", "结社学徒", "密约抄写员", "暗巷掮客", "幕后说客", "暗影议员" })
            },
            {
                -- 联盟术士：侏儒把恶魔当高能燃料，邪能与工程学硬拼接。
                id = "FelTechnician",
                name = "邪能技师",
                shortName = "邪能技师",
                themeColor = { r = 0.55, g = 0.85, b = 0.28 }, -- 邪能绿
                reqFaction = "Alliance",
                -- 默认种族：侏儒
                races = { "Gnome" },
                icon = "Interface\\Icons\\INV_Misc_Wrench_01",
                description =
                "侏儒从不把恶魔当神明，只把它当成一块会发脾气的高能燃料。邪能技师把禁忌法阵焊进机器，用阀门控制召唤，用保险丝约束反噬。\n\n他们会在酒馆里兴奋地解释“这次真的只炸了一半”，也会在爆炸后从废墟里爬出来，继续记录数据。\n\n科学需要牺牲，而牺牲最好由别人来。",
                -- 邪能技师：邪能电池、召唤阀门与疯狂工程
                tiers = MakeTiers("技师", { "邪能工程长", "恶魔机械师", "禁忌设计师", "燃烧发明家" },
                    { "工坊学徒", "扳手新手", "邪能焊工", "符文装配匠", "恶魔拆解师", "燃烧工程师" })
            },
            {
                id = "Necromancer",
                name = "死灵法师",
                reqFaction = "Horde",
                -- 默认种族：亡灵
                races = { "Scourge" },
                icon = "Interface\\Icons\\Spell_Shadow_RaiseDead",
                description =
                "亡灵术士在背景上偏向死灵魔法。他们研究的不是如何杀死敌人，而是死亡之后还剩下什么。\n\n在瘟疫与废墟之间，死灵法师把骸骨与灵魂当作最后的工具。\n\n有人说那是亵渎，你却从中看到了答案。",
                -- 死灵法师：墓土、骸骨与亡魂
                tiers = MakeTiers("死灵法师", { "骸骨学者", "亡魂使者", "亡灵导师", "巫妖" },
                    { "墓土学徒", "骸骨拾荒者", "亡魂低语者", "瘟疫研究者", "尸骸编织者", "死灵术士" })
            },
            {
                id = "ShadowCouncil",
                name = "暗影议会",
                reqFaction = "Horde",
                -- 默认种族：兽人、巨魔（1 级共用同一组出身）
                races = { "Orc", "Troll" },
                icon = "Interface\\Icons\\Spell_Shadow_DemonicTactics",
                description =
                "古尔丹创立的暗影议会，是兽人术士最古老也最黑暗的传承。他们用邪能换取力量，也把整个种族一步步推向了深渊。\n\n议会的席位是用鲜血和背叛换来的。有人至今仍把它视为兽人崛起的开端，也有人把它当作永远洗不掉的耻辱。\n\n力量就在眼前，代价由别人来付。你，要不要坐上这个位置？",
                -- 暗影议会：席位、邪能与背叛
                tiers = MakeTiers("议员", { "议会密使", "暗影长老", "邪能先知", "古尔丹的继承者" },
                    { "议会学徒", "邪能侍者", "暗影见习者", "血契术士", "议会暗探", "邪能行者" })
            },
            {
                id = "StandardWarlock",
                name = "契约术士",
                -- 契约术士现在是中立流派：人类/侏儒的 1 级出身改走本职业联盟段的两个流派。
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
                description =
                "没有哪个术士是无缘无故走上这条路的。契约术士以代价换取力量，用恶魔的火焰为自己照路。\n\n他们不属于任何阵营，只和自己的契约有关。力量是借来的，债总有一天要还。\n\n你签下的，是哪一份契约？",
                -- 契约术士：契约、恶魔与暗火
                tiers = MakeTiers("术士", { "深渊契约者", "暗火领主", "恶魔主宰", "虚空领主" },
                    { "契约学徒", "恶魔侍从", "暗火学徒", "召唤者", "契约执行人", "邪焰行者" })
            },
            {
                id = "SuccubusFan",
                name = "魅魔常客",
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                icon = "Interface\\Icons\\Spell_Shadow_SummonSuccubus",
                description =
                "有人和恶魔订立契约是为了力量，有人是为了复仇，而你——是为了她。魅魔的鞭子、低语，还有那句“你又来了”。\n\n常客们对外宣称是在研究恶魔学，实际上研究的永远是同一位魅魔。每次召唤都是一次预约，每次反噬都是一次甜蜜的小惩罚。\n\n别紧张，魅魔不会咬人，只会收账。",
                -- 魅魔常客：预约、熟客与一点点甜蜜的反噬
                tiers = MakeTiers("常客", { "贵宾会员", "私人助理", "鞭下常客", "魅魔宠臣" },
                    { "初次召唤者", "熟客学徒", "预约常客", "鞭痕收藏家", "恶魔学爱好者", "魅魔侍从" })
            },
            {
                id = "LegionCultist",
                name = "军团信徒",
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                -- 不用 Spell_Fire_FelFlameStrike：那是 TBC 图标，Forever 里可能是空白
                icon = "Interface\\Icons\\INV_Misc_Orb_01",
                description =
                "他们不相信艾泽拉斯有未来，只相信燃烧军团终将降临。军团信徒把邪能当作信仰，把毁灭当作救赎。\n\n多数人对他们避之不及，他们却认为自己是少数清醒的人，在为迎接新世界做准备。\n\n军团已经注意到了你。",
                -- 军团信徒：邪能、毁灭与军团降临
                tiers = MakeTiers("信徒", { "邪焰祭司", "军团使者", "深渊先知", "军团代行者" },
                    { "邪能学徒", "军团侍从", "毁灭信徒", "深渊低语者", "邪焰行者", "军团执事" })
            },
        }
    },
    ["MAGE"] = {
        className = "法师",
        classColor = RAID_CLASS_COLORS["MAGE"],
        factions = {
            {
                id = "StandardMage",
                name = "肯瑞托学者",
                -- 六个流派同时显示在 Tab 上，短名避免被压得太小
                shortName = "肯瑞托",
                reqFaction = "Alliance",
                -- 默认种族：人类、侏儒（1 级共用同一组出身）
                races = { "Human", "Gnome" },
                icon = "Interface\\Icons\\INV_Misc_Book_09",
                description =
                "肯瑞托是达拉然的法师议会，联盟奥术传统的正统。他们崇尚规范、学术与克制。\n\n每一位肯瑞托学者都在图书馆里度过了漫长的岁月，才被允许把火焰握在手中。\n\n你学到的每一条法则，都有人为之付出过代价。",
                -- 肯瑞托学者：图书馆、符文与议会
                tiers = MakeTiers("学者", { "达拉然议员", "奥术导师", "六人议会候补", "大法师" },
                    { "图书馆学徒", "奥术学徒", "符文抄写员", "达拉然学者", "法术研究员", "肯瑞托法师" })
            },
            {
                id = "VioletEye",
                name = "紫罗兰之眼",
                -- Tab 上只显示短名，完整名字放在右页大标题
                shortName = "紫罗兰",
                reqFaction = "Alliance",
                -- 紫罗兰之眼是肯瑞托的隐秘监视组织，成员多来自联盟三族
                races = { "Human", "Gnome", "Dwarf" },
                icon = "Interface\\Icons\\Spell_Arcane_Arcane02",
                description =
                "紫罗兰之眼是肯瑞托最隐秘的一只眼睛。他们守在卡拉赞的高塔之外，记录塔里每一次不该出现的灯火。\n\n麦迪文死后，遗产没有消失，只是换了守夜的人。紫罗兰之眼的成员很少提起自己的名字，他们更习惯说「塔还在」。\n\n逆塔而行的人，通常活不长。但你已经在路上了。",
                -- 紫罗兰之眼：守夜、监视、卡拉赞与麦迪文遗产
                tiers = MakeTiers("守夜人", { "麦迪文遗产守护者", "逆塔之刃", "紫罗兰之眼之主", "最后一位守夜人" },
                    { "塔外守夜人", "见习监视者", "紫罗兰密探", "逆塔行者", "卡拉赞守望者", "紫罗兰之眼密使" })
            },
            {
                id = "WildMage",
                name = "流浪奥术士",
                shortName = "野法师",
                reqFaction = "Horde",
                -- 默认种族：亡灵、巨魔、兽人（1 级共用同一组出身）
                races = { "Scourge", "Troll", "Orc" },
                icon = "Interface\\Icons\\Spell_Fire_FireBolt02",
                description =
                "没有导师，没有学院，只有自己摸索出来的危险奥术。流浪奥术士从不被正统认可，却比谁都清楚魔法的边界在哪里。\n\n他们的法术粗糙而有效，有时也会反噬施法者。\n\n规则是别人写的，你有你的办法。",
                -- 流浪奥术士：野路子、禁忌与失控
                tiers = MakeTiers("奥术士", { "奥术游民", "禁忌研究者", "奥术狂人", "奥术宗师" },
                    { "野法师", "自学奥术者", "法术拾荒者", "禁忌学徒", "失控施法者", "流浪奥术师" })
            },
            {
                id = "TirisfalGuardian",
                name = "提里斯法守护者",
                shortName = "提里斯法",
                reqFaction = "Neutral",
                -- 提里斯法议会是跨种族的秘密组织，不绑定具体种族
                races = {},
                icon = "Interface\\Icons\\Spell_Arcane_Arcane01",
                description =
                "提里斯法议会是艾泽拉斯最古老的秘密之一。它不效忠任何王国，只负责在恶魔与暗影越过界线之前把它们按回去。\n\n麦迪文曾是它的一员，卡德加继承了那条断掉的路。守护者不需要被记住，只需要在需要的时候出现。\n\n有些名字不能刻在墓碑上，只能留在别人的记忆里。你的名字，从今天开始也不再重要。",
                -- 提里斯法守护者：封印、守望与麦迪文/卡德加一脉
                tiers = MakeTiers("守护者", { "提里斯法之印", "议会守护者", "卡德加的继承者", "麦迪文之影" },
                    { "守望学徒", "封印学徒", "提里斯法密使", "暗影监视者", "恶魔猎眼", "星界守望者" })
            },
            {
                id = "Magister",
                name = "魔导师",
                shortName = "魔导师",
                reqFaction = "Neutral",
                -- 苏拉玛的奥术社会不按联盟/部落划分
                races = {},
                icon = "Interface\\Icons\\Spell_Arcane_Arcane04",
                description =
                "魔导师是苏拉玛奥术社会的脊梁。他们管理魔网、研究古老法术，也决定谁能触碰夜之子的力量。\n\n在苏拉玛，魔法不是天赋，而是秩序。每一道法术都有归属，每一次施放都要记账。魔导师就是那本账。\n\n你手中的奥术，从今天起不只是力量，也是责任。",
                -- 魔导师：魔网、奥术秩序与苏拉玛
                tiers = MakeTiers("法师", { "魔网编织者", "苏拉玛高阶法师", "夜之子贤者", "永恒魔导师" },
                    { "奥术侍从", "魔网学徒", "苏拉玛法徒", "月影侍者", "奥术贵族", "魔导师" })
            },
            {
                id = "MercenaryMage",
                name = "雇佣兵法师",
                shortName = "雇佣兵",
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                icon = "Interface\\Icons\\INV_Misc_Coin_02",
                description = "只要金币给够，放火、传送、变面包都行。雇佣兵法师把奥术当成手艺，把委托当成生活。\n\n他们没有立场，只有报价单和信誉，而信誉往往比金币更值钱。\n\n下一单，价钱谈好了吗？",
                -- 雇佣兵法师：接单、面包与报价单
                tiers = MakeTiers("法师", { "金牌法师", "首席承包人", "赏金大师", "赏金领主" },
                    { "接单学徒", "打杂法师", "面包供应商", "传送承包商", "赏金法师", "合同执行人" })
            },
        }
    },
    ["WARRIOR"] = {
        className = "战士",
        classColor = RAID_CLASS_COLORS["WARRIOR"],
        factions = {
            {
                id = "StandardWarrior",
                name = "狮盾近卫",
                reqFaction = "Alliance",
                -- 默认种族：联盟四个种族，1 级共用同一组出身
                races = { "Human", "Dwarf", "NightElf", "Gnome" },
                icon = "Interface\\Icons\\INV_Sword_04",
                description = "为联盟而战的正规军士兵。狮盾近卫在号角声中列队，在盾牌之后守住阵线。\n\n他们不追求个人荣耀，而是用纪律把整个联盟的防线连在一起。\n\n你站在哪里，防线就在哪里。",
                -- 狮盾近卫：新兵、盾卫与联盟军阶
                tiers = MakeTiers("近卫", { "军士", "百夫长", "联盟将官", "联盟元帅" },
                    { "新兵", "列兵", "盾卫", "军团队长", "狮盾卫士", "精锐近卫" })
            },
            {
                id = "HordeWarrior",
                name = "血旗战士",
                reqFaction = "Horde",
                -- 默认种族：部落四个种族，1 级共用同一组出身
                races = { "Orc", "Scourge", "Tauren", "Troll" },
                icon = "Interface\\Icons\\INV_Axe_04",
                description = "部落的战士在血与火中长大，他们用战旗记录每一场胜利，也记录每一位倒下的兄弟。\n\n血旗战士不问为何而战，只问谁与自己并肩。\n\n旗帜在你手里，别让它倒下。",
                -- 血旗战士：血誓、斧手与战团
                tiers = MakeTiers("战士", { "旗手", "战团队长", "血旗战将", "战争领袖" },
                    { "血誓新兵", "斧手", "沙场老兵", "旗帜护卫", "血旗勇士", "战团先锋" })
            },
            {
                id = "MercenaryWarrior",
                name = "自由佣兵",
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                icon = "Interface\\Icons\\INV_Misc_Coin_01",
                description = "不问对错，只认合同。自由佣兵走过每一座城市、每一片战场，卖的是剑，也是命。\n\n有人鄙视他们，也有人离不开他们。\n\n报酬收好了，该上路了。",
                -- 自由佣兵：合同、赏金与战场
                tiers = MakeTiers("佣兵", { "老练佣兵", "佣兵队长", "传奇佣兵", "佣兵王" },
                    { "合同新手", "赏金剑士", "老练打手", "雇佣兵", "合同老兵", "战场老手" })
            },
            {
                id = "TavernBrawler",
                name = "酒馆打手",
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                icon = "Interface\\Icons\\INV_Mace_01",
                description =
                "没有军队，没有军功，只有一间酒馆和一群喝多了的客人。酒馆打手的战场是吧台和桌椅，武器是啤酒杯和板凳。\n\n他们的规矩只有一条：砸坏的东西，记在对方账上。老板娘说他们是店里的镇店之宝，也是最贵的损耗。\n\n今晚也有人要被扔出去。希望不是你。",
                -- 酒馆打手：擦桌、看场与板凳
                tiers = MakeTiers("打手", { "吧台霸主", "镇店之宝", "酒馆传说", "拆店之王" },
                    { "擦桌学徒", "搬酒工", "看场小弟", "板凳战士", "醉汉克星", "酒馆护卫" })
            },
        }
    },
    ["ROGUE"] = {
        className = "潜行者",
        classColor = RAID_CLASS_COLORS["ROGUE"],
        factions = {
            {
                id = "SI7",
                name = "军情七处",
                reqFaction = "Alliance",
                -- 默认种族：联盟四个种族；天裔按阵营兜底
                races = { "Human", "Dwarf", "NightElf", "Gnome" },
                icon = "Interface\\Icons\\INV_ThrowingKnife_04",
                description = "暴风城的暗影机构。军情七处的特工没有名字，也没有墓碑，用情报、毒药与匕首守护联盟看不见的另一面。\n\n他们的存在被否认，他们的功绩无人知晓。\n\n从现在起，你的名字到此为止。",
                -- 军情七处：情报、密文与暗巷
                tiers = MakeTiers("特工", { "高级特工", "行动主管", "影子指挥官", "暗影大师" },
                    { "见习特工", "情报员", "密文信使", "潜伏者", "暗巷特工", "七处行动员" })
            },
            {
                id = "Uncrowned",
                name = "无冕者密探",
                reqFaction = "Horde",
                -- 默认种族：兽人、亡灵、巨魔；天裔按阵营兜底
                races = { "Orc", "Scourge", "Troll" },
                icon = "Interface\\Icons\\Ability_Stealth",
                description = "无冕者是部落阴影中的刺客与情报员。他们不穿战袍，不举旗帜，只在需要的时候出现在需要的位置。\n\n没有头衔的人，才最清楚头衔有多脆弱。\n\n黑暗里的路，你比谁都熟。",
                -- 无冕者密探：影巷、匕首与无冕
                tiers = MakeTiers("密探", { "影行者", "暗杀教官", "无冕使者", "无冕之王" },
                    { "影巷学徒", "匕首手", "潜行密探", "暗杀者", "无冕刺客", "阴影行者" })
            },
            {
                id = "Pirate",
                name = "血帆海盗",
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
                description = "血帆海盗以海为家，以劫掠为生。他们不受任何王国约束，也不被任何港口信任。\n\n每一面黑色的帆下，都有一段不愿提起的往事。\n\n风向对了，就起航。",
                -- 血帆海盗：甲板、船舵与劫掠
                tiers = MakeTiers("水手", { "大副", "船长", "海盗领主", "海盗王" },
                    { "甲板学徒", "水手", "舵手", "掠袭者", "船帮头目", "血帆海盗" })
            },
            {
                id = "Scoundrel",
                name = "无耻混蛋",
                reqFaction = "Neutral",
                -- 中立流派，没有默认种族；1 级不出身，5 级可选
                races = {},
                icon = "Interface\\Icons\\Ability_BackStab",
                description =
                "规矩是写给别人看的。无耻混蛋不讲武德，也不讲道义，最擅长的是在你转头的那一秒，出现在你背后。\n\n他们偷东西从不空手而归，打架从不堂堂正正，输了就跑，赢了就拿。有人骂他们下流，他们也不反驳——毕竟你的钱包还在他们口袋里。\n\n恭喜，今天的主角就是你。记得先把对方的口袋翻一遍。",
                -- 无耻混蛋：扒手、捅刀与顺手牵羊
                tiers = MakeTiers("无赖", { "口袋猎手", "背刺专家", "江湖老赖", "无耻之王" },
                    { "小偷", "扒手", "街头无赖", "背后捅刀者", "顺手牵羊者", "无耻之徒" })
            },
        }
    },
    ["HUNTER"] = {
        className = "猎人",
        classColor = RAID_CLASS_COLORS["HUNTER"],
        factions = {
            {
                id = "Rifleman",
                name = "火枪手",
                reqFaction = "Alliance",
                -- 默认种族：矮人
                races = { "Dwarf" },
                icon = "Interface\\Icons\\INV_Weapon_Rifle_01",
                description =
                "矮人与侏儒的火枪，是联盟猎人中最嘈杂、也最准的一种。火枪手相信弓箭已经是过去，现在的世界要用火药来说话。\n\n每一枪都要装填、瞄准，再让整个山谷替它回响。他们有句口头禅：听见枪声的时候，就已经晚了。\n\n铁炉堡的火药库向你敞开，下一个靶子在哪里？",
                -- 火枪手：装填、瞄准与火药
                tiers = MakeTiers("火枪手", { "神枪手", "狙击教官", "枪炮大师", "火枪统领" },
                    { "装填学徒", "火枪兵", "瞄准手", "爆破手", "精准射手", "火枪老兵" })
            },
            {
                -- 哨兵：暗夜精灵的边境编制，属于联盟流派。
                id = "Sentinel",
                name = "哨兵",
                reqFaction = "Alliance",
                -- 默认种族：暗夜精灵
                races = { "NightElf" },
                -- 鹰眼图标最贴合“先看见危险”的哨戒定位。
                icon = "Interface\\Icons\\Ability_Hunter_EagleEye",
                description =
                "哨兵是驻守边境与林地的眼睛。他们不追逐荣耀，只负责在危险越过界线之前先看见它。\n\n他们习惯独处、习惯高处，也习惯在别人入睡时睁着眼睛。一支箭往往不是开始，而是警告。\n\n今夜轮到你守望。",
                -- 哨兵：哨塔、望风与长夜守望
                tiers = MakeTiers("哨兵", { "巡林斥候", "边境哨长", "鹰眼守望", "夜幕哨卫" },
                    { "哨塔学徒", "林间望风人", "边境巡守", "鹰眼斥候", "长夜哨兵", "暮色守望者" })
            },
            {
                id = "ShadowHunter",
                name = "暗影猎手",
                reqFaction = "Horde",
                -- 默认种族：巨魔
                races = { "Troll" },
                icon = "Interface\\Icons\\Ability_Hunter_MarkedForDeath",
                description = "暗影猎手是巨魔猎人中最接近洛阿的一群人，他们借神灵之力追踪猎物，也追踪猎物的恐惧。\n\n在丛林里，他们既是猎手，也是祭司。\n\n洛阿指向的方向，就是你的猎场。",
                -- 暗影猎手：丛林、标枪与洛阿
                tiers = MakeTiers("猎手", { "丛林追踪者", "洛阿猎手", "暗影狩猎者", "神选猎手" },
                    { "丛林学徒", "标枪手", "妖术猎手", "洛阿信徒", "暗影追踪者", "神选侍从" })
            },
            {
                id = "Ranger",
                name = "游侠",
                -- 游侠只追随荒野，不效忠旗帜，因此归为中立流派。
                reqFaction = "Neutral",
                -- 默认种族：人类、天裔（自定义种族）
                races = { "Human", "Tianyi" },
                icon = "Interface\\Icons\\INV_Weapon_Bow_07",
                description = "游侠是穿行于荒野的孤独猎手，追踪猎物，也守护着林间的平衡。\n\n无论在哪片森林，他们都信奉同一条规矩：箭射出去，就不能后悔。\n\n你的目标，就在前方。",
                -- 游侠：林地、弓箭与荒野
                tiers = MakeTiers("游侠", { "林地斥候", "游侠队长", "边境守望者", "游侠领主" },
                    { "林地学徒", "弓手", "追踪者", "荒野游侠", "林地猎手", "游侠老兵" })
            },
            {
                id = "WildHunter",
                name = "独行猎手",
                reqFaction = "Neutral",
                -- 默认种族：兽人、牛头人
                races = { "Orc", "Tauren" },
                icon = "Interface\\Icons\\Ability_Hunter_BeastCall",
                description =
                "没有部族，没有誓言，只有一个伙伴和一片荒野。独行猎手靠着耐心、脚力与野兽的默契活下来。\n\n他们不介入战争，却总能在战争的边缘看见别人看不到的东西。\n\n荒野很大，足够你一直走下去。",
                -- 独行猎手：荒野、兽伴与孤独
                tiers = MakeTiers("猎人", { "荒野追迹者", "孤影弓手", "兽语者", "荒野传说" },
                    { "荒野学徒", "弓猎者", "兽伴", "孤独追踪者", "猎场行者", "荒野兽友" })
            },
        }
    },
    ["SHAMAN"] = {
        className = "萨满祭司",
        classColor = RAID_CLASS_COLORS["SHAMAN"],
        factions = {
            {
                -- 矮人：蛮锤氏族。鹰巢山的风暴与狮鹫。
                id = "Wildhammer",
                name = "蛮锤氏族",
                reqFaction = "Alliance",
                races = { "Dwarf" },
                icon = "Interface\\Icons\\INV_Hammer_04",
                description =
                "蛮锤矮人住在辛特兰的鹰巢山，与狮鹫一起穿过云层。他们不像铁炉堡的同胞那样只向圣光祈祷——风里有声音，雷里有回答。\n\n他们的图腾刻着风暴的纹路，战锤上留着雷击的焦痕。狮鹫认人，风暴也认人。\n\n风从鹰巢山吹下来，你听见了吗？",
                -- 蛮锤氏族：鹰巢山、狮鹫与风暴
                tiers = MakeTiers("蛮锤", { "风暴学徒", "狮鹫骑手", "风暴祭司", "蛮锤领主" },
                    { "鹰巢学徒", "狮鹫照料者", "风锤战士", "雷云行者", "风暴信徒", "蛮锤勇士" })
            },
            {
                id = "StandardShaman",
                name = "先祖萨满",
                reqFaction = "Horde",
                -- 跨种族的古老传统，兽人与牛头人都能走
                races = { "Orc", "Tauren" },
                icon = "Interface\\Icons\\Spell_Nature_AncestralGuardian",
                description = "萨满祭司是兽人与牛头人古老的传统，他们与元素、图腾和先祖对话。\n\n他们的力量不属于自己，而来自大地、风、火与水的约定。\n\n倾听吧，元素正在呼唤你。",
                -- 先祖萨满：图腾、元素与氏族
                tiers = MakeTiers("萨满", { "图腾守护者", "元素行者", "先祖之声", "部族长老" },
                    { "图腾学徒", "元素侍者", "先祖学徒", "氏族萨满", "元素聆听者", "图腾祭司" })
            },
            {
                id = "SpiritWalker",
                name = "灵魂行者",
                reqFaction = "Horde",
                -- 牛头人
                races = { "Tauren" },
                icon = "Interface\\Icons\\Spell_Nature_SpiritWolf",
                description = "灵魂行者是牛头人萨满中最接近先祖之灵的一支。他们行走在现世与灵魂世界之间，把死者的低语带给生者。\n\n对他们来说，元素不是工具，而是需要聆听的亲人。\n\n风里有名字，大地记得每一个脚印。",
                -- 灵魂行者：灵魂、星界与先祖
                tiers = MakeTiers("行者", { "灵魂向导", "荒野行者", "星界行者", "先祖之魂" },
                    { "灵魂学徒", "风语旅人", "星界旅人", "先祖聆听者", "灵魂摆渡人", "幽径守望者" })
            },
            {
                id = "ShamanPriest",
                name = "萨满祭司",
                reqFaction = "Horde",
                -- 兽人
                races = { "Orc" },
                icon = "Interface\\Icons\\Spell_Nature_ChainLightning",
                description = "兽人的萨满祭司是部落最古老的传统守护者。他们以图腾与元素立誓，把力量献给部族，也把部族的命运扛在肩上。\n\n祭祀不是仪式，是每天都要做的事。\n\n元素看着你，部落也看着你。",
                -- 萨满祭司：氏族、祭仪与元素
                tiers = MakeTiers("祭司", { "元素祭司", "图腾祭司", "先祖祭司", "大萨满" },
                    { "氏族学徒", "图腾侍者", "元素信徒", "祭仪主持", "部族萨满", "祭仪萨满" })
            },
            {
                id = "WitchDoctor",
                name = "巫医",
                reqFaction = "Horde",
                -- 巨魔
                races = { "Troll" },
                icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                description = "巫医来自巨魔的古老巫毒传统，草药、面具、妖术与先祖之灵都是他们的工具。\n\n他们不称自己的力量为萨满之道，但元素听得懂他们的鼓声。\n\n别随便碰巫医的药罐。",
                -- 巫医：草药、面具与巫毒
                tiers = MakeTiers("巫医", { "药巫", "妖术师", "暗影巫医", "巫毒大师" },
                    { "草药学徒", "面具侍者", "鼓手", "妖术学徒", "巫毒行者", "巫医" })
            },
            {
                id = "EarthenRing",
                name = "大地之环",
                reqFaction = "Neutral",
                -- 中立团体，任何种族都能加入
                races = {},
                icon = "Interface\\Icons\\Spell_Nature_StrengthOfEarthTotem02",
                description = "大地之环是各族萨满共同的团体，他们不效忠任何阵营，只守护世界本身的平衡。\n\n当元素失衡，大地之环就会出现在每一个需要他们的地方。\n\n无论你从哪里来，元素都不问出身。",
                -- 大地之环：元素、平衡与环之信条
                tiers = MakeTiers("萨满", { "元素使者", "大地使者", "环之长老", "大地之环领袖" },
                    { "环之学徒", "元素见习者", "大地聆听者", "平衡守望者", "元素调停者", "环之使者" })
            },
            {
                -- 天裔：塑风者。自定义种族，中立。
                id = "Windspeaker",
                name = "塑风者",
                reqFaction = "Neutral",
                races = { "Tianyi" },
                icon = "Interface\\Icons\\Spell_Nature_Cyclone",
                description =
                "天裔的萨满不向元素索取，而是与风商量。他们把气流编成绳索、把云层折成台阶，把天空当作一个会呼吸的活物。\n\n塑风者相信风记得每一句话，所以开口之前会先听很久。\n\n风在你耳边停了一下，它在等你。",
                -- 塑风者：风语、气流与天穹
                tiers = MakeTiers("塑风者", { "风语学徒", "气流编织者", "天穹祭司", "塑风之主" },
                    { "听风者", "气流学徒", "云阶行者", "风纹抄写员", "天穹旅人", "塑风学徒" })
            },
        }
    },
}
