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
    -- 第二窗口：危机 / 奇遇事件的英文悬停
    encounters = {
        dice = { "Encounter · Tavern Dice", "You play dice with a goblin in the tavern and guess odd or even." },
        panda = { "Encounter · Pandaren Nuliai", "A plump pandaren traveler offers you tea and remarks on one of your traits." },
        weapon = { "Encounter · Weapon Wear", "Overuse has cracked your weapon; you can spend time repairing it." },
        ambush = { "Encounter · Enemy Ambush", "A shadow stalks you, temporarily suppressing your specialization." },
        crisis = { "Encounter · Path Crisis", "The tribe sends urgent word; an elder needs one of your traits to avert disaster." },
    },
    crises = {
        ogre = { "Crisis · Ogre", "An ogre blocks the mountain road, ready to crush you with its hammer." },
        vampire = { "Crisis · Vampire", "Red eyes watch from the dark woods; a vampire bares its fangs and lunges." },
        werewolf = { "Crisis · Werewolf", "Under the full moon, a mad werewolf bursts from the brush." },
        rival = { "Crisis · Path Rival", "A rival from another path blocks your way and mocks your unorthodox training." },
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
}
