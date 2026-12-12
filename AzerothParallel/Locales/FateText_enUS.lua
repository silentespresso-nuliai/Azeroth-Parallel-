-- ==========================================
-- Locales/FateText_enUS.lua: 命运抉择 / 出生资质的英文悬停文本
-- ==========================================
-- 小白说明：
--   天命界面保持中文，不改任何选项或存档。
--   本文件只提供鼠标悬停时追加的英文「标题 + 一句摘要」。
--   结构：
--     AP_FateText.enUS.traits[资质id] = { "英文名", "一句摘要" }
--     AP_FateText.enUS.DRUID.levels[年份][中文选项标题] = { "英文标题", "一句摘要" }
--     AP_FateText.enUS.common[中文通用标题] = { "英文标题", "一句摘要" }
--   不翻译奖励数值；查不到条目时静默跳过，界面保持原样。
--   目前先做德鲁伊 + 全部出生资质，其他职业以后按同一结构补。

AP_FateText = AP_FateText or {}
AP_FateText.enUS = {
    -- --------------------------------------
    -- 出生资质：只翻名字和风味摘要，不翻效果数值
    -- --------------------------------------
    traits = {
        allrounder = { "Jack of All Trades", "You know a little of everything, and that versatility keeps you alive." },
        favored = { "Fate's Favorite", "Fortune seems to follow you; even shadows treat you kindly." },
        charmer = { "Silver Tongue", "You may not win a fight, but one look can make an enemy listen." },
        warmachine = { "War Machine", "If something blocks your path, you cut it down and keep walking." },
        oldfox = { "Old Fox", "You have survived this land long enough to prefer cunning over a fair fight." },
        grindking = { "Grind King", "While others sleep, you train; every skill must be mastered." },
        officehunter = { "Office Climber", "You know how to please the elders and rise faster than anyone." },
        mastercraft = { "Master Artisan", "You spent a fortune keeping your weapon in perfect condition." },
        latebloom = { "Late Bloomer", "You started slowly, but by your fortieth year you catch up on what others ignored." },
        crippled = { "Crippled", "Every orthodox order rejected you; all you have is a broken body and a stubborn will." },
        naturefriend = { "Friend of Nature", "You hear the whispers of the woods, and beasts are calm around you." },
        wildblood = { "Wild Blood", "Primal rage runs in your veins; even you fear what you become when you shift." },
        chosenlight = { "Chosen of the Light", "Your faith burns brighter than most, and the Light gathers around you." },
        ascetic = { "Ascetic", "You learned in the dark that fighting evil sometimes requires suffering." },
        merciful = { "Merciful Heart", "You cannot bear the world's suffering; your healing gives the hopeless another breath." },
        voidscholar = { "Void Scholar", "You have glimpsed the abyss and learned to feed your faith on fear." },
        demonpact = { "Demon Pactbound", "You signed a dangerous, profitable contract; demonic whispers guide you at the worst moments." },
        cursemaster = { "Curse Master", "You prefer enemies to die quietly, never knowing what struck them." },
        prodigy = { "Arcane Prodigy", "To you, a tome that takes others ten years is a single night's reading." },
        arcaneflow = { "Arcane Torrent", "Your mana channels run wide, and your spells strike with brilliant force." },
        ironwill = { "Iron Will", "You refuse to fall, and your presence steadies everyone beside you." },
        tactician = { "Tactician", "You win fights with your mind, spotting the flaw before the first blow." },
        shadowpet = { "Shadow's Darling", "Hidden in shadow, even fate loses track of you, and you find what others cannot." },
        deadlypoison = { "Deadly Poison", "You kill with blade and venom; no prey has survived to see a second dawn." },
        sharpshooter = { "Sharpshooter", "Your arrows seem to have eyes, finding the weak point even in the dark." },
        beastguard = { "Beast Guardian", "The bond between you and your companion goes beyond words; none can divide you." },
        elementalfriend = { "Elemental Friend", "Storms cheer for you, the earth trembles, and the elements treat you as their child." },
        ancestorblessing = { "Ancestral Blessing", "Your ancestors never left; in the dark, their old voices guide you." },
    },

    -- --------------------------------------
    -- 各等级通用选项：高年份动态生成时复用
    -- --------------------------------------
    -- 第二窗口：危机 / 奇遇事件的英文悬停与正文
    encounters = {
        dice = { "Encounter · Tavern Dice", "You play dice with a goblin in the tavern and guess odd or even.",
            "You play dice with a goblin in the tavern. Guess odd or even?" },
        panda = { "Encounter · Pandaren Nuliai", "A plump pandaren traveler offers you tea and remarks on one of your traits.",
            "A plump pandaren traveler appears: 'One of your traits is promising. Shall we have tea?'" },
        weapon = { "Encounter · Weapon Wear", "Overuse has cracked your weapon; you can spend time repairing it.",
            "Overuse has cracked your weapon, and it whimpers. You can spend some time repairing it." },
        ambush = { "Encounter · Enemy Ambush", "A shadow stalks you, temporarily suppressing your specialization.",
            "A shadow has marked you. Your specialization is temporarily suppressed." },
        crisis = { "Encounter · Path Crisis", "The tribe sends urgent word; an elder needs one of your traits to avert disaster.",
            "The tribe sends urgent word. An elder needs one of your traits to avert disaster." },
    },
    crises = {
        ogre = { "Crisis · Ogre", "An ogre blocks the mountain road, ready to crush you with its hammer.",
            "An ogre blocks your mountain road. It points a grease-stained hammer at you, ready to crush you into paste." },
        vampire = { "Crisis · Vampire", "Red eyes watch from the dark woods; a vampire bares its fangs and lunges.",
            "In the dark woods, a pair of crimson eyes fixes on you. A vampire bares its fangs and lunges with a sickly sweet scent." },
        werewolf = { "Crisis · Werewolf", "Under the full moon, a mad werewolf bursts from the brush.",
            "Under the full moon, a mad werewolf bursts from the brush. Its claws still carry the last victim's blood." },
        rival = { "Crisis · Path Rival", "A rival from another path blocks your way and mocks your unorthodox training.",
            "On the road you meet a rival from a completely different path. They glare and sneer: 'Your unorthodox training is a disgrace to that power.'" },
    },

    encounterResults = {
        dice = {
            win = "You guessed right, and luck returned to your side.",
            lose = "You guessed wrong, and the goblin laughed at your charm for a while.",
        },
        panda = {
            win = "He nodded, and you felt a little lighter all over.",
            lose = "He shook his head and said the time was not right.",
        },
        weapon = { done = "You spent some time repairing it, and its durability recovered a little." },
        ambush = { done = "Your specialization was suppressed, and your people's trust slowed for a while." },
        crisis = {
            win = "You hurried back and helped; an elder looked at you longer by the fire.",
            lose = "You arrived too late, but no one blamed you.",
        },
    },

    weaponStories = {
        [10] = { "Soul Weapon", "You obtain an old weapon suited to your path; its true power will awaken later." },
        [15] = { "Core Spell", "You hear the core spell answer for the first time." },
        [20] = { "Weapon Encounter", "Your old weapon absorbed the will you left in it; main and secondary attributes feel smoother." },
        [25] = { "Weapon Encounter", "Green light rises from the blade, and all attributes improve." },
        [35] = { "Weapon Encounter", "The green light sinks into deep blue, and the weapon remembers more than you do." },
    },

    crisisResults = {
        win = {
            rival = "You shattered their arrogance in your own way.",
            bravery = "You met its attack head-on and drove it back into the dark.",
            cunning = "You feigned an opening; when it lunged, you finished it from the side.",
            luck = "It slipped, and you put your weapon through its weak point.",
            charm = "A few words unsettled it; that instant of doubt was enough.",
        },
        lose = {
            rival = "They struck you down and mocked your path with the cruelest words.",
            other = "It struck you down, and you lay there for a long while.",
        },
    },

    -- 第五行：主属性（框里仍显示中文称号）
    attributes = {
        ["幸运"] = { "Luck", "Favored by Fortune", "You are remarkably lucky; even misfortune steers around you." },
        ["魅力"] = { "Charm", "Heartbreaker", "People listen when you speak; even tavern owners waive your tab." },
        ["勇猛"] = { "Bravery", "Overlord", "You face hardship head-on; mountains step aside." },
        ["狡诈"] = { "Cunning", "Schemer", "You always keep a trick in reserve; others are still counting when you win." },
    },

    -- 第六行：D&D 九宫格阵营
    alignments = {
        LG = { "Lawful Good", "The Light of the Righteous", "You believe honor, oaths and order can make the world better. Protecting the weak is a duty, not an option." },
        NG = { "Neutral Good", "Peacemaker", "You help people without being bound by rules or factions; do what you can, within your limits." },
        CG = { "Chaotic Good", "Robin Hood", "You help others but never play by the book. The only rule you keep is your own." },
        LN = { "Lawful Neutral", "Rule Machine", "You care about contracts, military law and procedure. Right and wrong come second; the process must be completed." },
        NN = { "True Neutral", "Mercenary Stoic", "The more balanced your stats, the less you care to take sides. Not your business, not your problem." },
        CN = { "Chaotic Neutral", "Pirate", "Luck and cunning are your charts. The more chaotic the world, the better your chances." },
        LE = { "Lawful Evil", "Disciplined Villain", "You are evil with structure: a payroll, a charter, your own rules. For power, even your soul can be invoiced." },
        NE = { "Neutral Evil", "Self-Serving", "You have no position, only a price. Pay enough and you will do anything." },
        CE = { "Chaotic Evil", "Pure Madman", "Rules, promises and lives mean nothing to you. You do not ignore consequences; you do not wait for them." },
    },

    common = {
        ["奇遇"] = { "Mysterious Encounter", "You do not know what waits ahead; you can only step in." },
        ["替部族跑一趟"] = { "Run an Errand", "You take a long road for your people and return to an elder's approval." },
        ["闭门修炼"] = { "Train in Seclusion", "You shut yourself away and train until your core spell answers more readily." },
        ["路边的东西"] = { "Something by the Road", "You pick up an odd little thing and keep it." },
        crisis = { "Crisis Encounter", "A dangerous fight; your stats and durability decide the outcome." },
    },

    -- --------------------------------------
    -- 德鲁伊：按年份与中文选项标题索引
    -- --------------------------------------
    DRUID = {
        levels = {
            [1] = {
                ["海加尔哨兵"] = { "Hyjal Sentinel", "You once guarded the roots of the World Tree with your family." },
                ["灰谷遗孤"] = { "Ashenvale Orphan", "War took your parents; the wilds took you in." },
                ["翡翠学者"] = { "Emerald Scholar", "You studied the Emerald Dream, trying to read the language of trees." },
                ["莫高雷之子"] = { "Child of Mulgore", "You grew up with kodo on the open grasslands, feeling the earth move." },
                ["雷霆崖学徒"] = { "Thunder Bluff Apprentice", "You learned the migration stories from the ancestral spirits of Thunder Bluff." },
                ["石爪寻路者"] = { "Stonetalon Wayfarer", "The dust of Stonetalon taught you endurance." },
                ["暗矛斥候"] = { "Darkspear Scout", "You tracked prey through Stranglethorn with patience and sharp senses." },
                ["贡克巫医"] = { "Gonk's Witch Doctor", "You were chosen by Gonk, until a sacrifice showed you the true shape of the beast." },
                ["流浪猎手"] = { "Wandering Hunter", "You lost your tribe; the loa's guidance kept you alive." },
                ["泽风隐士"] = { "Zefeng Hermit", "Exiled on Zefeng Isle, you refused to take a side in your people's split." },
                ["奥术逃徒"] = { "Arcane Runaway", "You fled the high council's lessons and sought a truer echo in the wilds." },
                ["申多雷看护者"] = { "Shen'dralar Keeper", "You guard a nearly lost bloodline, trying to wake its ancient instinct." },
            },
            [2] = {
                ["月光林地的低语"] = { "Whispers of Moonglade", "Moonglade's quiet voices shaped your second home." },
                ["大地母亲的青睐"] = { "The Earth Mother's Favor", "The Earth Mother's blessing followed you into a new land." },
                ["洛阿神谕的丛林"] = { "Jungle of Loa Omens", "The loa spoke through the jungle, and you learned to listen." },
                ["影风森林的夜色"] = { "Night in Shadowwind", "The dark of Shadowwind Forest became the place you belonged." },
            },
            [3] = {
                ["回去看看"] = { "Go Back and Look", "You folded the letter and walked home; the door remained, the people did not." },
                ["把信收好"] = { "Keep the Letter", "You kept the letter close, knowing some people can be carried without meeting." },
                ["烧掉信"] = { "Burn the Letter", "You watched the letter burn, refusing to let the past pull you back." },
            },
            [4] = {
                ["先带他们回家"] = { "Bring Them Home First", "You carried the wounded and the dead back before thinking of revenge." },
                ["继续完成任务"] = { "Finish the Mission", "You pressed on with those still standing; victory could not bring back the dead, but it could hold what they defended." },
                ["各走各路"] = { "Go Separate Ways", "You split the supplies and disbanded the team; some roads are walked alone." },
            },
            [5] = {
                ["塞纳里奥"] = { "Cenarius", "You swore to the Circle, and the Emerald Dream's breeze touched your brow." },
                ["符文图腾"] = { "Runetotem", "You passed the totem trial, and the Earth Mother accepted your loyalty." },
                ["洛阿德鲁伊"] = { "Loa Druid", "You signed a true-name pact with the loa; your fangs now fight for them." },
                ["夜爪德鲁伊"] = { "Nightclaw Druid", "You walked deep into Shadowwind, and shadow and claw accepted your soul." },
            },
            [6] = {
                ["找个人打一架"] = { "Pick a Fight", "You sparred in the streets, buying drinks when you lost and starting again when you won." },
                ["去没去过的地方"] = { "Go Somewhere New", "You followed the map's edge down a nameless road; the people mattered more than the road." },
                ["翻烂一本旧书"] = { "Wear Out an Old Book", "You spent a season in a camp corner until the book fell apart; the answer was always on the next page." },
            },
            [7] = {
                ["放了他们"] = { "Let Them Go", "You cut the ropes, not out of mercy, but to keep your hands from becoming theirs." },
                ["杀了他们"] = { "Kill Them", "You gave each one a clean death; it was clean, but not easy." },
                ["折磨他们"] = { "Make Them Pay", "You made them confess every deed and repay it in kind; by dawn the camp was silent." },
            },
            [8] = {
                ["止血草"] = { "Healing Herb", "You found a bloodstaunch herb in the grass and saved the wounded beast by chance." },
                ["轻声安抚"] = { "Soothe It", "You spoke softly until the ancient beast lowered its head." },
                ["正面相持"] = { "Stand Your Ground", "You drew your blade and drove it back with raw strength." },
                ["可疑血迹"] = { "Follow the Blood", "You saw the trap and followed the blood to the hand behind it." },
            },
            [9] = {
                ["发光宝石"] = { "Glowing Gem", "You emerged unhurt, a glowing gem in your hand." },
                ["土元素"] = { "Earth Elemental", "An earth elemental felt your goodwill and moved the boulder aside." },
                ["徒手开路"] = { "Dig Through", "You dug the passage open with your bare hands." },
                ["绕过正门"] = { "Take the Back Way", "You slipped through the enemy's back door instead of digging." },
            },
            [11] = {
                ["没油的机器"] = { "Out of Fuel", "The shredder happened to run dry." },
                ["地精司机"] = { "Goblin Driver", "You talked the goblin driver into moving his machine elsewhere." },
                ["手撕铁壳"] = { "Tear the Hull", "You tore the shredder apart with your hands." },
                ["卡住齿轮"] = { "Jam the Gears", "You wrecked the gears and sent the machine crashing into its masters." },
            },
            [12] = {
                ["大炼金师"] = { "The Alchemist", "The lost traveler was a famous alchemist, and he gave you a precious elixir." },
                ["篝火营地"] = { "Campfire", "You brought him safely to camp, and a deep friendship began." },
                ["泥石流"] = { "Mudslide", "You carried him through the mudslide on your back." },
                ["稀有矿石"] = { "Rare Ore", "You waited until he slept, then took a rare ore from his pack." },
            },
            [16] = {
                ["坍塌的入口"] = { "Collapsed Entrance", "As you arrived, the rubble above the entrance shifted open." },
                ["守旧石像"] = { "Guardian Statue", "You greeted the statue softly, and it slowly stepped aside." },
                ["封死石门"] = { "Sealed Stone Door", "You forced the sealed door open, dust falling over your shoulders." },
                ["侧面裂缝"] = { "Side Crack", "You slipped through a crack in the wall instead of the front gate." },
            },
            [17] = {
                ["受惊的马"] = { "Startled Horse", "The scout's horse bolted and gave away his position." },
                ["隔空喊话"] = { "Call Out", "You called across the distance and talked him into lowering his weapon." },
                ["正面迎击"] = { "Meet Him Head-On", "You pushed him back against the cliff wall." },
                ["背后的地图"] = { "The Map Behind Him", "You circled behind and pinned his map before he could move." },
            },
            [18] = {
                ["碰对的机关"] = { "The Right Mechanism", "Your hand happened to hit the correct mechanism." },
                ["守灵的低语"] = { "Warden's Whisper", "The guardian spirit answered your call." },
                ["锁死的门"] = { "Break the Lock", "You smashed the locked door open." },
                ["另一条暗路"] = { "Another Dark Path", "You followed the marks and found a hidden route." },
            },
            [19] = {
                ["遗迹的选择"] = { "The Ruin Chooses", "At the last moment, the ruin stood with you." },
                ["意志的和解"] = { "Reconcile", "You made peace with the will of the ruin." },
                ["挡路的守卫"] = { "Break the Guardian", "You shattered the guardian blocking your path." },
                ["暗处的一击"] = { "Strike from Shadow", "You hit its weakest point from the dark." },
            },
            [21] = {
                ["没烧透的种子"] = { "Unburned Seed", "You found a seed in the ash that the fire had not taken." },
                ["幸存的树灵"] = { "Surviving Treant", "The surviving treant calmed in your palm and pointed the way." },
                ["冲进火里"] = { "Into the Fire", "You ran into the flames and carried out the last litter of cubs." },
                ["火线暗道"] = { "Beast Path", "You followed an animal trail under the fire line." },
            },
            [22] = {
                ["上游的雨"] = { "Rain Upstream", "Rain fell upstream just in time, and the river slowly returned." },
                ["河灵"] = { "River Spirit", "The river spirit told you where the water had gone." },
                ["徒手掘河"] = { "Dig the River", "You dug the blocked channel open with your hands." },
                ["泥里的脚印"] = { "Footprints in Mud", "You followed the prints to the one who poisoned the water." },
            },
            [23] = {
                ["散开的云"] = { "Parting Clouds", "The clouds broke at the perfect moment." },
                ["影子的条件"] = { "The Shadow's Terms", "You struck a bargain with the old will inside the shadow." },
                ["正面击散"] = { "Scatter It", "You broke the thickest shadow head-on." },
                ["等它破绽"] = { "Wait for an Opening", "You pretended not to see it and waited for its first mistake." },
            },
            [24] = {
                ["认得的毒"] = { "Known Poison", "You recognized the poison on the old enemy's wound." },
                ["听完故事"] = { "Hear Him Out", "You listened to his story and let him go." },
                ["捆起来"] = { "Bind Him", "You tied him up and handed him to those who should judge him." },
                ["问出秘密"] = { "Learn the Secret", "You got a larger secret out of him before he left." },
            },
            [26] = {
                ["替部族守夜"] = { "Keep Vigil", "You gave the nameless funeral dignity, and your people began trusting you with harder tasks." },
                ["独自练到天亮"] = { "Train Until Dawn", "After the funeral you trained as if trying to hold something in place." },
                ["遗物里的信"] = { "Unsent Letter", "You found an unsent letter in the belongings; something settled after you read it." },
            },
            [27] = {
                ["带回潮水的东西"] = { "What the Tide Left", "What you brought back gave your people an easy winter." },
                ["浪声里的练习"] = { "Train in the Waves", "You trained until the surf was the only thing you could hear." },
                ["退潮的收获"] = { "Low-Tide Harvest", "You took everything the low tide would give." },
            },
            [28] = {
                ["守住营地"] = { "Hold the Camp", "The camp survived, and everyone looked at you differently." },
                ["病床边"] = { "At the Sickbed", "You practiced beside the sickbed until your skill could steady a breath." },
                ["营地的药草"] = { "Camp Herbs", "You found a few useful things in the plague's wake." },
            },
            [29] = {
                ["火塘边的名字"] = { "Name by the Fire", "Your people carved your name beside the fire pit." },
                ["旧武器的教诲"] = { "The Old Weapon's Lesson", "You finally understood what the old weapon was trying to teach." },
                ["遗迹的遗物"] = { "The Ruin's Relic", "You took the thing it cared for most." },
            },
            [30] = {
                ["替部族跑一趟"] = { "Run an Errand", "You made a long journey for your people, and an elder clapped your shoulder on return." },
                ["闭门修炼"] = { "Train in Seclusion", "You shut yourself away and trained until your core spell obeyed you." },
                ["捡来的东西"] = { "Found Thing", "You picked up something nameless by the road; it never felt quite ordinary." },
            },
            [31] = {
                ["替部族跑腿"] = { "Run the Ridge", "You crossed the snow line for your people, and an elder nodded when you returned." },
                ["雪地修炼"] = { "Train in Snow", "You trained late in the snow until your core spell came easier." },
                ["雪里的东西"] = { "Something in the Snow", "You found a few useful little things in the snow." },
            },
            [32] = {
                ["守住村子"] = { "Defend the Village", "You guarded the village through the night; they walked you far the next day." },
                ["借着警钟修炼"] = { "Train to the Bell", "You trained through the alarm bells, and your mind grew quiet." },
                ["钟声的来源"] = { "Source of the Bell", "You followed the bell and found interesting clues." },
            },
            [33] = {
                ["替部族出面"] = { "Speak for Your People", "You smoothed the matter over, and an elder owed you a favor." },
                ["闭门不出"] = { "Stay Inside", "You shut the door and trained until the outside rumors faded." },
                ["交易里的东西"] = { "Things in the Trade", "You came away from the trade with something of unclear use." },
            },
            [34] = {
                ["疏通山道"] = { "Clear the Pass", "You cleared the mountain road, and the merchant caravans remembered you." },
                ["雨声里修炼"] = { "Train in the Rain", "You trained until dawn in the rain, and your skills seemed to flow with it." },
                ["塌方里的东西"] = { "What the Slide Left", "You dug something still usable out of the landslide." },
            },
            [36] = {
                ["替部族守哨"] = { "Keep the Watch", "You relit the abandoned post, and passing companions remembered the light." },
                ["哨站里修炼"] = { "Train at the Post", "You trained past midnight in the empty post; the echoes sounded like company." },
                ["哨站的旧物"] = { "Old Things", "You found old things in the corners of the post." },
            },
            [37] = {
                ["替部族接待"] = { "Receive the Guest", "You received the unexpected guest for your people and handled it well." },
                ["关上门修炼"] = { "Train Behind the Door", "You left the door shut and trained until dawn." },
                ["门外的包裹"] = { "Parcel at the Door", "A parcel was left outside; what it held was hard to judge." },
            },
            [38] = {
                ["替部族探路"] = { "Scout the Wood", "You brought back word of the silent wood, and no one took the wrong path again." },
                ["林子里修炼"] = { "Train in the Wood", "You trained in the dead silence until your skills grew clearer." },
                ["林中的遗物"] = { "Relic in the Wood", "You found strange things in the wood." },
            },
            [39] = {
                ["替部族立碑"] = { "Raise a Stone", "You raised a stone where you first set out, and your people carved your name on it." },
                ["原地修炼"] = { "Train Where It Began", "You trained until sunset, as if walking the thirty years again." },
                ["旧地方的东西"] = { "What the Old Place Kept", "You found things in the old place you had long forgotten." },
            },
            [40] = {
                ["人比路重要"] = { "People Matter More", "You remembered those you met and lost along the way; the road goes on, but you have learned to stop for the people beside you." },
                ["路还长"] = { "The Road Is Long", "You did not stop; every swing of your weapon is another step for the self you used to be." },
                ["命里有时"] = { "Some Things Are Fated", "You finally accepted that effort cannot change everything; what comes will come, what leaves cannot be held." },
                ["人总得留一手"] = { "Keep Something in Reserve", "You stopped showing every card; not out of cruelty, but because you finally learned to keep a way out." },
            },
        },
    },
    PALADIN = {
        levels = {
            [1] = {
                ["洛丹伦的侍从"] = { "Squire of Lordaeron", "You grew up in Lordaeron's Church of the Light, polishing armor and hearing stories of Uther." },
                ["提尔之手的守军"] = { "Defender of Tyr's Hand", "You served at Tyr's Hand and saw the Silver Hand at its height, then its sudden fall." },
                ["战争中的遗孤"] = { "Orphan of War", "Orcish war took your family; an old paladin pulled you from the ruins and planted your oath." },
                ["铁炉堡的铸锤匠"] = { "Ironforge Hammerwright", "You grew up at Ironforge's forge, making warhammers for paladins until you took one up yourself." },
                ["泰坦遗迹的学徒"] = { "Titan Ruin Apprentice", "You entered Titan ruins with a survey team and saw runes like the Light on cold stone." },
                ["丹莫罗的巡逻兵"] = { "Dun Morogh Patrol", "You patrolled Dun Morogh's passes and held a snowbound gap with a heavy hammer." },
                ["洛丹伦的旧骑士"] = { "Old Knight of Lordaeron", "You were a Silver Hand knight; after Stratholme you woke changed, but still remembered your oath." },
                ["守墓人"] = { "Gravekeeper", "You died in the plague and woke still gripping the hammer meant for a comrade's gravestone." },
                ["不肯熄灭的人"] = { "The One Who Would Not Fade", "A dark ranger dragged you from the battlefield to watch you fade; you refused." },
                ["没有来处的人"] = { "The One From Nowhere", "You remember neither race nor homeland; you grew up on the road, shielding whoever gave you hot soup." },
                ["被通缉的异端"] = { "Wanted Heretic", "The Church wants you for disobedience; you only refused to kneel to a banner you never saw." },
                ["拾到誓言的人"] = { "The Oathfinder", "You found a broken libram badge on a battlefield, cleaned it, and swore yourself to it." },
            },
            [2] = {
                ["圣光初照的故土"] = { "Land of First Light", "You were raised beneath the bells of the Holy Light; it was never a choice." },
                ["烈日下的金黄沙丘"] = { "Golden Dunes Under the Sun", "You grew up chasing the grassland dawn, and An'she's gaze found you." },
                ["灰烬墓园的收留"] = { "Shelter of the Ashen Graveyard", "You were born carrying an unfinished oath, and the light in the ashes found you." },
                ["孤灯照亮的荒原"] = { "Wasteland Lit by a Lone Lamp", "You never belonged to any banner, and the lone lamp found you." },
            },
            [5] = {
                ["白银之手"] = { "Silver Hand", "You knelt before the Church, and the Silver Hand's oath settled on your shoulders again." },
                ["烈日行者"] = { "Sunwalker", "You climbed the highland at dawn, and An'she accepted you." },
                ["灰烬誓约"] = { "Ashen Oath", "You pressed your last warmth into the oath, and the Ashen Oath took you in." },
                ["独行誓者"] = { "Lone Oath", "You knelt to no banner; you carved the oath into yourself." },
            },
        },
    },
    PRIEST = {
        levels = {
            [1] = {
                ["洛丹伦的初信徒"] = { "First Believer of Lordaeron", "You grew up in Lordaeron's church and learned to kneel at the first bell." },
                ["暴风城的抄经人"] = { "Stormwind Scribe", "You copied prayers for the Church half your life, your script neater than any blade." },
                ["战地看护"] = { "Field Medic", "You learned to stop bleeding and pray in the orc war's sick tents, and when to stay silent." },
                ["铁炉堡的晨祷者"] = { "Ironforge Dawn Prayer", "You grew up in Ironforge's Church of the Light, where forge heat mixed with prayers." },
                ["山道随军牧师"] = { "Mountain Chaplain", "You followed dwarven troops over the snow line, bandaging the wounded and speaking for the dead." },
                ["圣徽匠"] = { "Libram Smith", "You could pray and repair librams and armor; the Church could not do without your hands." },
                ["诺莫瑞根的幸存者"] = { "Gnomeregan Survivor", "Radiation and exile did not kill your faith; they made you want to understand the Light." },
                ["教会的抄写员"] = { "Church Copyist", "You organized the Church's texts and wrote your questions in the margins." },
                ["旅行医者"] = { "Traveling Healer", "You carried a medicine box across Alliance camps, using prayer and bandages together." },
                ["月神殿的见习者"] = { "Moon Temple Novice", "You grew up in Teldrassil's moon temple, your prayers full of moonlight." },
                ["哨兵的随行祭司"] = { "Sentinel's Priest", "You patrolled Ashenvale with the Sentinels, stopping bleeding and closing the eyes of the fallen." },
                ["艾露恩的梦者"] = { "Elune's Dreamer", "You kept dreaming of the moon lingering over the forest, as if waiting for you." },
                ["被遗忘者的听者"] = { "Listener of the Forsaken", "After death you heard many voices, and finally chose one to keep." },
                ["瘟疫中的诵经人"] = { "Plague Chanter", "You finished the last prayer for the dead in the plague, then died yourself." },
                ["暗影中的抄写者"] = { "Shadow Copyist", "You copied the whispers onto yellowed paper until they sounded like your own words." },
                ["暗矛的鼓手"] = { "Darkspear Drummer", "You grew up with drums and knew which rhythm would make the loa turn." },
                ["巫毒学徒"] = { "Voodoo Apprentice", "You followed a witch doctor and first saw a god's shadow fall across your hand." },
                ["流亡的祭司"] = { "Exiled Priest", "Your people are gone, but the loa never left you." },
            },
            [2] = {
                ["圣光教堂的钟声"] = { "Bells of the Holy Light", "You were raised beneath the Church's bells; it was never a choice." },
                ["月光圣殿的静谧"] = { "Silence of the Moon Temple", "You were bathed in moonlight from birth, and Elune's light found you." },
                ["暗影低语的栖身"] = { "Shelter of Shadow Whispers", "You could always hear the whispers in the dark, and they called your name." },
                ["巫毒鼓声的召唤"] = { "Call of the Voodoo Drums", "You grew up with the loa's drums, and they sounded once for you." },
                ["虚空静修堂的灯"] = { "Lamp of the Void Retreat", "You believed light and shadow were one, and the undying lamp was left for you." },
            },
            [5] = {
                ["圣光牧师"] = { "Holy Light Priest", "You knelt at the altar, and the Church's prayers flowed from you." },
                ["月之女祭司"] = { "Moon Priestess", "You finished the rite under the moon, and Elune's silver gaze rested on your shoulder." },
                ["遗忘之影"] = { "Forgotten Shadow", "You gave your name to the shadow, and the whispers finally fell silent." },
                ["巫毒祭司"] = { "Voodoo Priest", "You signed your name with the loa amid the drums, and they laughed." },
                ["虚空隐修会"] = { "Void Monastery", "You sat at the border of light and shadow, and both whispers went quiet." },
            },
        },
    },
    WARLOCK = {
        levels = {
            [1] = {
                ["街头的小骗子"] = { "Street Swindler", "You grew up in Stormwind's alleys; your first fake contract bought a meal, and a demon laughed behind you." },
                ["教会的叛逆抄写员"] = { "Rebel Copyist", "You copied Church prayers for years and filled the margins with questions you were forbidden to ask." },
                ["地下酒馆的掮客"] = { "Underground Broker", "You brokered deals at the tavern's back door, knowing whose secrets were worth what, and when to shut up." },
                ["侏儒实验室的助手"] = { "Gnome Lab Assistant", "You assisted in Gnomeregan's labs and saw a failed summon turn a room blue." },
                ["废料场的发明家"] = { "Scrapyard Inventor", "You built a machine that chanted on its own from scrap; it only exploded seven times." },
                ["走投无路的学者"] = { "Cornered Scholar", "You read too many forbidden books and knew too much, until you had to step into that circle yourself." },
                ["术士学徒"] = { "Warlock Apprentice", "You grew up in the Shadow Council's shadow, carrying soul-lamps for the elders." },
                ["喝下邪能的战士"] = { "Fel-Drinker", "You drank fel and survived; now everything looks like something that can be burned." },
                ["巨魔的巫毒学徒"] = { "Troll Voodoo Apprentice", "You learned poison from a witch doctor, then found demonic contracts more direct than the loa." },
                ["瘟疫中的抄尸人"] = { "Plague Corpse-Handler", "You handled bodies for the Scourge, became one, and crawled back up." },
                ["被遗忘者的骨匠"] = { "Forsaken Bonesmith", "You made tools from your comrades' bones, because they promised to help you to the end." },
                ["不肯安息的灵魂"] = { "Restless Soul", "You died with one sentence unsaid, so you never left." },
            },
            [2] = {
                ["旧书页上的契约"] = { "Contract on an Old Page", "You could always hear contracts turning pages, and one bore your name." },
                ["墓园深处的低语"] = { "Whispers in the Graveyard", "You were always curious about what comes after death, and the bones whispered to you." },
                ["暗影集会的邀请"] = { "Shadow Council Invitation", "You grew up in fel shadow, and the Council's envoy brought you into a windowless room." },
                ["玫瑰色的诱惑"] = { "Rose-Colored Temptation", "You could never forget a certain succubus, and her 'You're back again' found your ear." },
                ["邪能裂隙的呼唤"] = { "Call of the Fel Rift", "You believed the world would eventually burn, and a Legion sermon named your darkest thought." },
                ["地下酒馆的暗门"] = { "Back Door of the Tavern", "You always traded secrets behind crowds, and a hidden door opened for you." },
                ["爆炸实验室的火花"] = { "Spark in the Lab", "You wanted to take every taboo apart, and a runaway summon pulled you into a gnome workshop." },
            },
            [5] = {
                ["契约术士"] = { "Pact Warlock", "You pressed your thumb to a contract of fine print, and the ink tightened like something alive." },
                ["死灵法师"] = { "Necromancer", "You buried the first bone and called it back up." },
                ["暗影议会"] = { "Shadow Council", "You entered the windowless room, and a council seat was left empty for you." },
                ["魅魔常客"] = { "Succubus Regular", "She smiled and said she could stay a little longer this time." },
                ["军团信徒"] = { "Legion Cultist", "You knelt before the fire, and the flame bent to touch your brow." },
                ["暗影密谋者"] = { "Shadow Cabalist", "You signed your name at the tavern's back door, and the city's secrets bowed once." },
                ["邪能技师"] = { "Fel Technician", "You tightened the last valve, and the demon in the cage stopped struggling." },
            },
        },
    },
    MAGE = {
        levels = {
            [1] = {
                ["达拉然的旁听生"] = { "Dalaran Auditor", "You sat in Dalaran's libraries for ten years; no one threw you out, and no one remembered your name." },
                ["老师最喜欢的学生"] = { "Teacher's Favorite", "You were your teacher's favorite until you asked a question you should not have." },
                ["跑腿的学徒"] = { "Errand Apprentice", "You ran too many errands for archmages and learned more spells than the textbooks held." },
                ["落难的学徒"] = { "Fallen Apprentice", "You were expelled and left Dalaran with half an un-copied book." },
                ["部落的流亡者"] = { "Horde Exile", "You escaped a Horde camp with no teacher, so you learned by trial." },
                ["营地里的野法师"] = { "Camp Wild Mage", "You grew up in a Horde camp; your first spell set the tent on fire." },
                ["卡拉赞的守夜人"] = { "Karazhan Watchman", "You kept watch outside Medivh's tower, where no one rang the bells." },
                ["紫罗兰之眼的密探"] = { "Violet Eye Agent", "You were sent to watch a tower that should not exist and learned to record everything from the dark." },
                ["逆塔而行的学徒"] = { "Apprentice Against the Tower", "Everyone else walked away from Karazhan; you walked toward it." },
            },
            [2] = {
                ["紫罗兰书库的灯火"] = { "Lights of the Violet Library", "You grew up in Dalaran's corridors, and the Kirin Tor library opened its doors." },
                ["荒野法阵的余辉"] = { "Afterglow of a Wild Circle", "You learned magic in the cracks of the rules, and one forbidden spell never let you go." },
                ["佣兵营地的篝火"] = { "Mercenary Campfire", "You learned magic could be sold, and a bounty needed someone who could burn things." },
                ["卡拉赞的阴影"] = { "Shadow of Karazhan", "You grew up in Karazhan's shadow, and a letter brought you to its tower." },
                ["提里斯法的封印"] = { "Tirisfal Seal", "The Tirisfal oath chose you, and an old seal cracked open before you." },
                ["苏拉玛的魔网"] = { "Ley Lines of Suramar", "You grew up beneath Suramar's ley lines, and an arcane spring recognized you." },
            },
            [5] = {
                ["肯瑞托学者"] = { "Kirin Tor Scholar", "You signed the Kirin Tor's register, and the violet sigil was pinned to your collar." },
                ["流浪奥术士"] = { "Wandering Arcanist", "You built your first circle in an abandoned tower, with no mentor and no audience." },
                ["雇佣兵法师"] = { "Mercenary Mage", "You pressed your thumb to the contract; the sound of gold was clearer than any spell." },
                ["紫罗兰之眼"] = { "Violet Eye", "You pressed your thumb in the Violet Eye's chamber, and your name now exists only in burned files." },
                ["提里斯法守护者"] = { "Tirisfal Guardian", "You added your name to the old Tirisfal oath, and the council's brazier did not go out." },
                ["魔导师"] = { "Magister", "You signed Suramar's ley-line ledger; from now on every spell is accounted for." },
            },
        },
    },
    WARRIOR = {
        levels = {
            [1] = {
                ["暴风城的列兵"] = { "Stormwind Private", "You stood on Stormwind's parade ground for a year and wore out two pairs of boots." },
                ["铁炉堡的盾手"] = { "Ironforge Shieldhand", "You held a shield at Ironforge's gate against avalanches and orc axes." },
                ["哨兵的替补"] = { "Sentinel Reserve", "You were only a reserve until the one in front did not come back." },
                ["血旗营的新兵"] = { "Blood Banner Recruit", "In the Blood Banner camp you first learned to raise the flag for a fallen comrade." },
                ["雷霆崖的守卫"] = { "Thunder Bluff Guard", "You stood watch by Thunder Bluff's lift and saw too many people leave." },
                ["亡灵的掘墓人"] = { "Undead Gravedigger", "You were drafted into the battle line after death and learned the axe before your bones healed." },
                ["无旗的守卫"] = { "Bannerless Guard", "You swore to no banner and guarded a nameless watchtower." },
                ["边境的老兵"] = { "Frontier Veteran", "You fought on the border so long you no longer know what you are defending." },
                ["被放逐的队长"] = { "Exiled Captain", "You brought your squad out alive, and your own people drove you away." },
            },
            [2] = {
                ["狮旗飘扬的故乡"] = { "Homeland of the Lion Banner", "You grew up with Alliance horns, and the banner rose before you." },
                ["战鼓与血旗的回响"] = { "Echo of Drums and Blood Banner", "You grew up under the Horde's blood banner, and it did not fall." },
                ["佣兵营地的号角"] = { "Horn of the Mercenary Camp", "You learned blades could be sold, and a contract needed someone who could fight." },
                ["酒馆后巷的喧闹"] = { "Noise in the Tavern Alley", "You learned fists solve most problems, and a tavern needed someone to throw people out." },
            },
            [5] = {
                ["狮盾近卫"] = { "Lion Shield Guard", "You swore beneath the Alliance banner, shield and companions standing at attention." },
                ["血旗战士"] = { "Blood Banner Warrior", "You took up the blood banner, old blood and new mixed on the cloth." },
                ["自由佣兵"] = { "Free Mercenary", "You pressed your thumb to the contract, and the first bag of gold slid across." },
                ["酒馆打手"] = { "Tavern Brawler", "The owner tossed you an apron and said the floor was yours tonight." },
            },
        },
    },
    ROGUE = {
        levels = {
            [1] = {
                ["暴风城的扒手"] = { "Stormwind Pickpocket", "You learned your first trade in Stormwind's market, and how to smile when caught." },
                ["铁炉堡的撬锁匠"] = { "Ironforge Locksmith", "You could open most locks in Ironforge, except the one on your own room." },
                ["哨兵队的斥候"] = { "Sentinel Scout", "You ran the Sentinels' most dangerous routes, and no one asked where you had been." },
                ["幽暗城的听墙者"] = { "Undercity Wall-Listener", "You heard too much in Undercity's taverns and were invited into a room with no nameplate." },
                ["兽人的侦察兵"] = { "Orcish Scout", "You grew up in an orc scout unit and learned to spend a whole night in an enemy camp." },
                ["巨魔的暗影追踪者"] = { "Troll Shadow Tracker", "You walked with troll hunters in the jungle and learned to let shadows walk for you." },
            },
            [2] = {
                ["雨巷里的暗号"] = { "Signals in the Rain Alley", "You grew up in Stormwind's shadows, and SI:7 opened its unmarked door." },
                ["无冕者的耳语"] = { "Whispers of the Uncrowned", "You belonged to the Horde's shadows, and the Uncrowned never asked your name." },
                ["血帆甲板的咸风"] = { "Salt Wind on the Bloodsail Deck", "You could smell freedom in the sea wind, and a black-sailed ship came ashore when you had nowhere left." },
                ["下城区的小巷"] = { "Alleys of the Under City", "You never played by the rules, and a pickpocket job introduced you to the city's most shameless crowd." },
            },
            [5] = {
                ["军情七处"] = { "SI:7", "You pressed your thumb to SI:7's file, then watched your name being crossed out." },
                ["无冕者密探"] = { "Uncrowned Spy", "You entered the Uncrowned's dark room; no names, only a crestless token." },
                ["血帆海盗"] = { "Bloodsail Pirate", "You cut your palm beneath the black sail and smeared blood on the rail." },
                ["无耻混蛋"] = { "Shameless Scoundrel", "You reached into the fattest pocket in the tavern, and no one noticed." },
            },
        },
    },
    HUNTER = {
        levels = {
            [1] = {
                ["林地的学徒"] = { "Woodland Apprentice", "You followed an old ranger for three years and learned to read tracks and keep quiet." },
                ["边境的送信人"] = { "Frontier Courier", "You carried messages for border posts and met more wolves than people." },
                ["猎场的看守"] = { "Game Warden", "You guarded a noble's hunting ground until he made you the prey." },
                ["铁炉堡的试枪员"] = { "Ironforge Test Shooter", "You grew up on Ironforge's firing range, and your ears are still ringing." },
                ["火药库的学徒"] = { "Powder Magazine Apprentice", "You hauled crates for the powder magazine and secretly opened one." },
                ["山地狙击手"] = { "Mountain Sniper", "On Dun Morogh's snow line you shot a bear with one bullet and saved a person with another." },
                ["暗矛的猎手"] = { "Darkspear Hunter", "You tracked a man-eating beast through Stranglethorn with Darkspear hunters." },
                ["洛阿的侍从"] = { "Loa's Attendant", "You grew up by the altar and know which name can quiet the jungle." },
                ["流亡的追踪者"] = { "Exiled Tracker", "Your people are gone, but you still hunt the beast that is to blame." },
                ["荒原的流浪者"] = { "Wasteland Wanderer", "You crossed the waste alone, with only an old wolf that refused to leave." },
                ["部族的放牧人"] = { "Tribe Herder", "You herded for your people and saw things longer than war." },
                ["失去伙伴的猎人"] = { "Hunter Without a Companion", "Your companion died in winter; you buried it at the crossroads you always pass." },
                ["林地的守望者"] = { "Woodland Watcher", "You kept watch on Ashenvale's treeline all night, eyes brighter than the moon." },
                ["哨塔的接班者"] = { "Watchtower Successor", "Your predecessor said nothing when handing over the post, only pointed at distant smoke." },
                ["月下的巡林人"] = { "Moonlit Ranger", "You are used to leaving while others sleep and keeping your bowstring quiet." },
            },
            [2] = {
                ["林间游侠的足迹"] = { "Tracks of the Forest Ranger", "You grew up on forest paths, and an old ranger found you when you were lost." },
                ["硝烟中的山谷"] = { "Valley of Gun Smoke", "You grew up with gunfire, and Ironforge's range needed someone unafraid of noise." },
                ["暗影丛林的猎场"] = { "Hunting Grounds of the Shadow Jungle", "You could hear the loa's guidance, and the jungle called your name." },
                ["荒野猎手的篝火"] = { "Campfire of the Wild Hunter", "You belonged to the wilds, and they took in someone with nowhere else to go." },
                ["哨塔上的月光"] = { "Moonlight on the Watchtower", "You were used to keeping your eyes open at night, and the border tower needed a watcher." },
            },
            [5] = {
                ["游侠"] = { "Ranger", "You set an arrow on an old tree's bowstring, and the ranger's code has followed you since." },
                ["火枪手"] = { "Rifleman", "You fired the first bullet you loaded yourself, and the shot rolled through the valley." },
                ["暗影猎手"] = { "Shadow Hunter", "You cut your finger at the loa's altar and let blood fall into the fire." },
                ["独行猎手"] = { "Lone Hunter", "You stopped in the wilds and felt, for the first time, that the place beside you was meant for someone." },
                ["哨兵"] = { "Sentinel", "You lit the first lamp on the watchtower and knew you would stay a long time." },
            },
        },
    },
    SHAMAN = {
        levels = {
            [1] = {
                ["火刃氏的学徒"] = { "Burning Blade Apprentice", "You grew up in the Burning Blade camp and first thought the element's whisper was the wind." },
                ["战鼓旁的孩子"] = { "Child of the War Drums", "You slept to war drums, and your dreams were full of ancestral names." },
                ["流放的祭司"] = { "Exiled Priest", "You made one decision for your people that you should not have, then left on your own." },
                ["先祖之魂的学徒"] = { "Ancestral Spirit Apprentice", "You grew up beside Thunder Bluff's elders and learned the names in the wind." },
                ["灵魂世界的向导"] = { "Spirit World Guide", "You walked the spirit world once and brought back something you should not have." },
                ["荒野的守灵人"] = { "Wilds Vigil Keeper", "You kept vigil for travelers who died in the wilds, and their stories stayed with you." },
                ["暗矛的药巫"] = { "Darkspear Medicine Witch", "You grew up in the Darkspear camp and held a medicine jar before a milk jar." },
                ["面具下的学徒"] = { "Apprentice Behind the Mask", "When you put on the mask, you heard the ancestors." },
                ["被放逐的巫医"] = { "Exiled Witch Doctor", "Your hex saved the wrong person, and your people sent you out of the jungle." },
                ["鹰巢山的学徒"] = { "Aerie Peak Apprentice", "You grew up in Aerie Peak's wind; your first gryphon ride made you sick, the second made you laugh." },
                ["风暴中的铁匠"] = { "Storm Forge Smith", "You forged hammers for Wildhammer warriors, storm patterns carved into the hafts." },
                ["狮鹫骑手"] = { "Gryphon Rider", "You flew through the thickest clouds of the Hinterlands and saw what hid inside." },
                ["高空的风语者"] = { "High-Altitude Wind Speaker", "You understood the wind's mood from childhood and knew when it was angry." },
                ["气流编织者"] = { "Air Current Weaver", "You braided wind into rope, then released a storm from the rope." },
                ["被天空选中的人"] = { "Chosen by the Sky", "A storm stopped above you for a long time, then followed you." },
            },
            [2] = {
                ["先祖之魂的低语"] = { "Whispers of the Ancestors", "You grew up with ancestral whispers, and an old shaman's fire carried their names." },
                ["大地之环的召唤"] = { "Call of the Earthen Ring", "You could hear the earth breathe, and an Earthen Ring envoy asked you a question." },
                ["灵魂之雾的指引"] = { "Guidance of the Spirit Mist", "You walked between worlds from birth, and a near-death experience brought the ancestors' call." },
                ["黑风中的祷词"] = { "Prayer in the Black Wind", "You grew up beside the war drums, and the tribe's shaman needed someone to carry the totem." },
                ["巫毒鼓点的召唤"] = { "Call of the Voodoo Drums", "You knew the smell of medicine jars and incense, and a witch doctor needed an apprentice unafraid of masks." },
                ["风暴之锤的故乡"] = { "Homeland of the Storm Hammer", "You grew up in Aerie Peak's wind, and a gryphon landed above you." },
                ["风中传来的名字"] = { "A Name on the Wind", "You understood the wind's mood from birth, and a storm stopped before you." },
            },
            [5] = {
                ["先祖萨满"] = { "Ancestral Shaman", "You spoke the ancestors' names beside the fire, and the flame remembered you." },
                ["大地之环"] = { "Earthen Ring", "You pressed your hand into the soil beneath the World Tree, and the earth accepted you." },
                ["灵魂行者"] = { "Spirit Walker", "You crossed the spirit bridge, and the ancestors waited on the other side." },
                ["萨满祭司"] = { "Shaman Priest", "You swore before the tribe's totem, and the war drums struck the last beat for you." },
                ["巫医"] = { "Witch Doctor", "You put on the mask, and the loa laughed behind it." },
                ["蛮锤氏族"] = { "Wildhammer Clan", "You raised the hammer in Aerie Peak's wind, and thunder answered." },
                ["塑风者"] = { "Windspeaker", "You braided the first wind into rope, and the sky did not refuse." },
            },
        },
    },
}
