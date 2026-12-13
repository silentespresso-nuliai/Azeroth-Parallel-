-- ==========================================
-- Locales/FactionText_enUS.lua: 英文流派介绍
-- ==========================================
-- 小白说明：
--   中文流派名和介绍仍以 Data.lua 为准，本文件只补英文客户端要显示的内容。
--   结构：AP_FactionText.enUS[职业Token][流派id] = { name, description }
--     name        = 英文流派名（会放在右页介绍的第一行）
--     description = 英文正文，段落之间用 \n\n 分隔
--   没有收录的流派会自动回退 Data.lua 的中文原文，不会出现空白页。
--   目前先做德鲁伊 4 个流派作为样板，其余职业确认语气后再补。

AP_FactionText = AP_FactionText or {}
AP_FactionText.enUS = {
    DRUID = {
        Cenarius = {
            name = "Cenarius Druids",
            description = "The druidic path of the Cenarion Circle is inherited from the ancient nights. "
                .. "Night elves sleep beneath the moon in the Emerald Dream and keep watch over the World Tree "
                .. "among the roots of Hyjal. They are priests and beasts at once; they pray to Elune and listen "
                .. "to the voice of every tree.\n\n"
                .. "A Cenarius druid must learn to stay awake through three shapes: the hunger of the cat, "
                .. "the wrath of the bear, the far sight of the moonkin. The hard part is not the shifting, "
                .. "but remembering who you are after you shift back.\n\n"
                .. "But the Emerald Dream is bleeding colors that do not belong to it. The Nightmare creeps "
                .. "along the roots; corrupted seeds sprout in the quietest groves, and even the World Tree's "
                .. "whisper begins to break. The Circle needs someone to walk into corners claimed by nightmares, "
                .. "lend their name to the forest, and bring it back.\n\n"
                .. "Moonlight rests on your claws. The forest is waiting for your return—and for the part of "
                .. "itself you will bring back.",
        },
        Runetotem = {
            name = "Runetotem Druids",
            description = "The Runetotem tribe sees the druidic path as the breath of the Earth Mother. "
                .. "Tauren ride with kodo across the grasslands of Mulgore, speak with their ancestors through "
                .. "totems, and treat every battle as a salute to nature. They do not chase arcane answers; "
                .. "they listen to the pain of the land.\n\n"
                .. "Every Runetotem apprentice must carve a totem with their own hands: the grain must follow "
                .. "the wind, the cuts must avoid worm-eaten wood, and a blank space is left at the base for "
                .. "the Earth Mother to fill herself. They believe a druid's power is not becoming a beast, "
                .. "but giving voice to land that cannot speak.\n\n"
                .. "Yet the grassland's breath grows shallow. Mines gnaw at the ridges, war drives the herds "
                .. "from their old roads, and the elements answer half a beat late. Some totems split open at "
                .. "night, as if the Earth Mother were crying out in her sleep.\n\n"
                .. "The Earth Mother is watching you. Do not let her children bleed in vain.",
        },
        Loa = {
            name = "Loa Priests",
            description = "Troll druids draw their power from the loa, above all Gonk, god of the raptor. "
                .. "Darkspear druids learn the shapes of beasts in the jungle, carrying Gonk's cunning and a "
                .. "hunter's patience into battle. They do not worship the moon or pray to the Earth Mother; "
                .. "they bargain with gods, and then become what the gods want them to be.\n\n"
                .. "Every transformation is a trade: you borrow the loa's teeth and claws, and the loa takes "
                .. "a piece of your memory. Experienced druids write important names on bone before a ritual "
                .. "so they will not forget who they are on the way back. Jungle hunters say the real beast is "
                .. "not in the trees, but in the instant you hesitate.\n\n"
                .. "But the loa grow restless. The jungle is being cut down, prey is thinning, and the offerings "
                .. "grow leaner every year. Gonk's whisper carries impatience, and some druids hear a voice that "
                .. "belongs to no loa at all.\n\n"
                .. "The loa are listening. Are your fangs ready?",
        },
        Nightclaw = {
            name = "Nightclaw Druids",
            description = "Nightclaw is not the name of an organization, but a choice. When the Tianyi people "
                .. "split into elemental and arcane factions, a small group chose to walk into the wilds and "
                .. "listen to the whispers of grass, trees and beasts. They owe no loyalty to either side, and "
                .. "refuse to be bound by any banner. They are the Nightclaw—an echo in the Shen'dralar druidic "
                .. "bloodline that was almost lost.\n\n"
                .. "The Nightclaw have no temples and no elders. They exchange news only when the moon is right: "
                .. "which grove is sick, which river has changed course, which village has reached too far with "
                .. "its claws. The rest of the time, each of them is a moving shadow.\n\n"
                .. "The wilds are giving ground as well. The war between element and arcane tears at the old "
                .. "Tianyi lands; beasts begin to avoid certain valleys, and even the whispers of grass carry "
                .. "unfamiliar words. What the Nightclaw face is not an army, but an age that is turning the "
                .. "wilds into a textbook.\n\n"
                .. "Now the wilds are calling you.",
        },
    },
    PALADIN = {
        SilverHand = {
            name = "Silver Hand Paladins",
            description = "The Silver Hand is the shared tradition of human and dwarven paladins, where oaths weigh more than armor. "
                .. "It was founded by the first paladins after the Second War, tested by betrayal and fall, and never extinguished.\n\n"
                .. "A member of the Silver Hand must learn three things at once: reach for the wounded, put the shield before a "
                .. "companion, and reserve judgment for those who truly deserve it. A seal is not decoration; it is a promise "
                .. "renewed every day. The Church can give you a title, but not the breath of light that meets the dark.\n\n"
                .. "Now that light is being questioned. Some claim it to seize power, some turn judgment into lynching, and some "
                .. "find on the battlefield that their prayers go unanswered. The Silver Hand's most dangerous enemy may not be "
                .. "the undead or the demons, but the growing doubt that oaths are still worth keeping.\n\n"
                .. "Now the Light has chosen you. Prove that these oaths still carry weight on a new battlefield.",
        },
        Sunwalker = {
            name = "Sunwalker Paladins",
            description = "The Sunwalkers are the tauren paladin tradition. They follow An'she, the sun god, and see the Light as "
                .. "the first dawn over the grasslands. They do not rely on heavy plate, but on oaths and the trust of the tribe. "
                .. "The name is both an honor and a promise.\n\n"
                .. "When the first light touches their horns, Sunwalkers face east and swear: we will not strike first today, but "
                .. "we will never retreat while a companion lies fallen. They rarely speak of holy war, preferring the word 'care': "
                .. "escorting caravans through canyons, carrying the wounded back to camp, bringing the dead home to the grass.\n\n"
                .. "But the grasslands are narrowing. Migration routes are cut by war, some of the young turn to louder gods, and "
                .. "others feel that An'she's dawn comes too slowly. The Sunwalkers must answer one question: when the sun cannot "
                .. "reach every corner, does the oath to protect still hold?\n\n"
                .. "Now the sun is rising behind you.",
        },
        UndeadPaladin = {
            name = "Ashen Oath Paladins",
            description = "Death did not release them from their oaths; it only made the oaths heavier. The Ashen Oath is made up "
                .. "of paladins who still keep a last spark of light within an undead body. The living do not fully accept them, "
                .. "and they refuse to be swallowed by the dark. Their pale Light is the only warmth they have left.\n\n"
                .. "Their rites are short: no candles, no hymns. They press a scorched badge to their chest and confirm that they "
                .. "still remember the name. Their Light is not warm; it is like an ember—not enough to light the distance, only "
                .. "enough to see the next step.\n\n"
                .. "Both sides distrust them. The living fear the dead carrying a banner of Light, and the dark sees such "
                .. "persistence as betrayal. Worse, some members begin to hear another whisper: if you are already dead, why keep "
                .. "the rules of the living?\n\n"
                .. "What oath are you keeping?",
        },
        LoneOath = {
            name = "Lone Oath Paladins",
            description = "No church, no legion, no banner. The Lone Oath carves the oath into themselves, answerable to the Light "
                .. "and to their own conscience. They wander the borders of every faction; some call them heretics, while others "
                .. "wait for them on the darkest nights.\n\n"
                .. "Their oath is usually a single sentence, cut into a sword hilt, a bracer, or the inside of a rib. No witnesses, "
                .. "no way back; the first to know of a broken oath is always oneself. They build no organization, recognizing each "
                .. "other only on the road—by whether the other would also take a blow for a stranger.\n\n"
                .. "But the road is narrowing. War makes borderlands unwelcome to the bannerless, the Church sees private oaths as "
                .. "a challenge, and mercenaries treat them as unstable competition. The hardest moment is not being surrounded, "
                .. "but realizing that no one else believes in the oath you keep.\n\n"
                .. "Your oath is yours to define.",
        },
    },
    PRIEST = {
        HolyChurch = {
            name = "Holy Light Priests",
            description = "The Church of the Holy Light is the shared system of human, dwarven and gnome priests; it heals wounds "
                .. "and guards belief. Its bells ring through Stormwind and Ironforge, where the oldest prayers and the most "
                .. "practical duties live side by side.\n\n"
                .. "A Holy Light priest's day usually begins with cleaning the altar, then copying prayers, visiting the sick, and "
                .. "conducting funerals. The real lesson is not in the chapel, but in plague wards, refugee tents, and basements no "
                .. "one wants to enter. The Light will not decide whom to save first; it only lets you keep praying after you choose.\n\n"
                .. "The Church is not at peace. Bishops argue over doctrine and power, the wounded keep coming, and fewer priests "
                .. "are willing to stay. Some use the Light as a political tool; others quietly ask what faith remains when prayers "
                .. "go unanswered.\n\n"
                .. "Now it is your turn to pray for the wounded.",
        },
        MoonPriestess = {
            name = "Moon Priestesses",
            description = "Night elf priests pray to Elune, and their prayers carry moonlight and the whisper of the forest. In "
                .. "moonlit temples, the Moon Priestesses guard not only faith, but the long memory of a people.\n\n"
                .. "Their training begins with listening: to the water in the moonwell, to the night wind through the canopy, to the "
                .. "names the wounded cry out in delirium. Their healing does not erase pain, but gives it a place to rest. On every "
                .. "full moon, the temple lights a lamp for the nameless dead, and it burns until dawn.\n\n"
                .. "But the moonlight is being veiled. The corruption of the Emerald Dream seeps into temple dreams, some moonwells "
                .. "darken, and young priestesses see shadows in their sleep that do not belong to Elune. They must preserve the old "
                .. "rites while finding a way to purify the Dream.\n\n"
                .. "Moonlight watches over you; you watch over your companions.",
        },
        ShadowPriest = {
            name = "Forgotten Shadow Priests",
            description = "The faith of undead priests comes not from the Light, but from the shadows of the Forsaken. They accept "
                .. "death and use it. They listen to countless abandoned whispers and turn them into power against the Scourge and "
                .. "their enemies.\n\n"
                .. "The Forgotten Shadow builds no churches. They light a cold lamp in crypts, ruined chapels, and empty plague "
                .. "houses. New shadow priests must learn to tell the whispers apart: which belong to the dead, which to the Void, "
                .. "and which are merely their own fear. Mistaking one for another usually costs someone their name.\n\n"
                .. "The shadows are growing hungrier. Scourge remnants, Void rifts, and battlefield ghosts are increasing, and the "
                .. "whispers grow clearer every day. The Forgotten Shadow must keep from being swallowed, and stop those who would "
                .. "gladly be swallowed from dragging the Forsaken down with them.\n\n"
                .. "What you see in the shadows is the truth.",
        },
        VoodooPriest = {
            name = "Voodoo Priests",
            description = "Troll priests draw power from the loa, from drums, blood, and ancient bargains. Voodoo is not dark "
                .. "magic; it is a way of breathing alongside the gods.\n\n"
                .. "A voodoo priest's medicine jar rarely holds only one thing: herbs gathered by the tide, bone powder ground by "
                .. "seniority, and mask colors that must match the first ritual exactly. When healing, they ask the name first, then "
                .. "the family, and only then look at the wound—because the loa recognize the person, not the disease.\n\n"
                .. "But the loa are losing patience. Offerings are short, sacred sites are occupied, and young priests turn to gods "
                .. "that seem more reliable, cracking the old bargains. Some spirits that should have been soothed begin walking back "
                .. "to their villages; some loa demand a higher price in dreams.\n\n"
                .. "The loa are listening. What will you say to them?",
        },
        VoidMonastery = {
            name = "Void Monastery Priests",
            description = "The Void Monastery belongs to no church and no faction. It shelters priests of every faith—Light, moon, "
                .. "loa, shadow—so long as they accept one thing: light and shadow are not enemies, but each other's shadow.\n\n"
                .. "Life in the monastery is quieter than outsiders imagine: discern the light at dawn, read the shadow at noon, and "
                .. "recite both prayers at night. Monks are not required to convert, only to place their scriptures on the same "
                .. "table. The real lesson is to keep silent while another prays, and to light a lamp for another even while "
                .. "doubting yourself.\n\n"
                .. "The pressure they face is unprecedented. The Church calls them heretics, shadow cultists call them traitors, and "
                .. "the Burning Legion sees this 'coexistence' as the most inconvenient nail. Worse, some monks begin to believe "
                .. "balance itself is weakness and argue for pushing light or shadow to its extreme first.\n\n"
                .. "Balance is not compromise; it is what lets the world keep breathing.",
        },
    },
    WARLOCK = {
        ShadowCabalist = {
            name = "Shadow Cabalist Warlocks",
            description = "The Church of the Holy Light presses questions it should not ask into the ground, and the Shadow "
                .. "Cabalists light their lamps there. They are human by birth, but never trust oaths made on a throne; more than "
                .. "demons, they exploit human ambition, secrets, and fear.\n\n"
                .. "Cabalists do not wear robes or summon demons on street corners. They are more like the broker in a tavern who "
                .. "always knows 'the right person': they remember every name, and the price of every name. A contract in their hands "
                .. "can be split three ways, traded five times, until even a devil cannot recognize the original terms.\n\n"
                .. "But the underground lamps are flickering. The Church tightens its purges, nobles betray one another, and old "
                .. "debts between warlocks come due. More dangerous still, someone is trying to use one contract to hold both the "
                .. "Alliance and the Horde, dragging the whole city into a war that belongs to no one.\n\n"
                .. "The throne cannot see you, but you can see the throne.",
        },
        FelTechnician = {
            name = "Fel Technician Warlocks",
            description = "Gnomes never treat demons as gods—only as volatile, high-energy fuel. Fel technicians weld forbidden "
                .. "circles into machines, control summons with valves, and restrain backlash with fuses.\n\n"
                .. "Their workshops hold wrenches, rune rulers, and fire sand side by side. Every machine has three safeguards: one "
                .. "against demons, one against explosions, and one against rivals stealing the blueprints. Fel technicians never "
                .. "write 'safe' in their notes—only 'hasn't exploded yet.'\n\n"
                .. "But fuel is getting expensive. Legion rifts are harder to recover, Church investigators follow the explosions to "
                .. "their door, and the most dangerous client is asking for a device that can 'erase a city gate from the map.' The "
                .. "technician must choose between curiosity, conscience, and the bill.\n\n"
                .. "Science requires sacrifice, and sacrifice is best made by someone else.",
        },
        Necromancer = {
            name = "Necromancer Warlocks",
            description = "Undead warlocks lean toward necromancy. They do not study how to kill enemies, but what remains after "
                .. "death. Amid plague and ruins, necromancers treat bone and soul as their last tools.\n\n"
                .. "A necromancer's workbench is usually clean: bones sorted by part, soul stones labeled by origin, even suture "
                .. "thread cut to fixed lengths. They believe death is a state, not an end; the true taboo is not making a corpse "
                .. "move, but making it forget who it used to be.\n\n"
                .. "But order in the graveyards is slipping. Scourge remnants, battlefield ghosts, and failed resurrections churn "
                .. "the 'state of death' into chaos; some things rise on their own, and others refuse to go back. The necromancer "
                .. "must decide whether to keep researching or bury the runaway answer with their own hands.\n\n"
                .. "Some call it desecration; you see an answer in it.",
        },
        ShadowCouncil = {
            name = "Shadow Council Warlocks",
            description = "The Shadow Council founded by Gul'dan is the oldest and darkest tradition of orc warlocks. They traded "
                .. "fel power for strength and pushed their whole race toward the abyss. Seats on the council were bought with blood "
                .. "and betrayal. Some still see it as the beginning of the orcish rise; others see a shame that can never be washed "
                .. "away.\n\n"
                .. "The council never holds open meetings. Seats are linked by couriers, blood pacts, and mutual blackmail; everyone "
                .. "knows they may become the price of someone else's promotion. The first thing a new member learns is not a spell, "
                .. "but how to survive a room full of smiles until the next day.\n\n"
                .. "Old ghosts are returning. Gul'dan's contracts still leave residue, the Legion seeks new agents, and the Horde's "
                .. "reckoning with fel magic leaves the council nowhere to hide. Whether to stay in the shadows or stake the last "
                .. "chip is a question every councilor must answer.\n\n"
                .. "Power is right in front of you, and someone else will pay the price. Will you take the seat?",
        },
        StandardWarlock = {
            name = "Pact Warlocks",
            description = "No warlock walks this road for no reason. Pact warlocks trade cost for power and use demon fire to light "
                .. "their way. They belong to no faction—only to their contracts.\n\n"
                .. "Every contract has invisible fine print: one demands a yearly silence, one forbids lighting any fire on a "
                .. "certain night, and one charges even for 'forgetting.' Pact warlocks copy the clauses into a pocket book—not to "
                .. "obey them, but to know where the loopholes are.\n\n"
                .. "The debt never disappears. Demons are more patient than humans, and terms are reinterpreted at the worst "
                .. "possible moment. Worse, someone is buying up old contracts and stitching them into a net big enough to default "
                .. "an entire city.\n\n"
                .. "Power is borrowed, and debt always comes due. Which contract did you sign?",
        },
        SuccubusFan = {
            name = "Succubus Regular Warlocks",
            description = "Some make pacts with demons for power, some for revenge—and you, for her. The succubus's whip, her "
                .. "whisper, and that line, 'You're back again.' Regulars claim they are studying demonology; in truth, they are "
                .. "always studying the same succubus.\n\n"
                .. "Regulars have their own etiquette: change into clean clothes before summoning, bring the wine she mentioned last "
                .. "time, and sweep the ashes from the room afterward. They remember every detail of every meeting, and every "
                .. "disappointment when she doesn't show. Others find it ridiculous; they call it the only stable relationship they "
                .. "have.\n\n"
                .. "But the relationship is changing. She asks for more expensive things and appears less often. Sometimes it is not "
                .. "her at all, but something wearing her voice. The regular must face a question he does not want to answer: does he "
                .. "love the succubus, or the illusion of being needed?\n\n"
                .. "Don't worry—succubi don't bite. They only collect.",
        },
        LegionCultist = {
            name = "Legion Cultist Warlocks",
            description = "They do not believe Azeroth has a future—only that the Burning Legion will eventually arrive. Legion "
                .. "cultists treat fel as faith and destruction as salvation. Most avoid them; they believe they are the few who are "
                .. "awake, preparing for a new world.\n\n"
                .. "Their gatherings are usually held in abandoned mines or dry wells. They build no idols, only draw a rift on the "
                .. "ground and take turns reaching into it to feel 'the wind of the new world.' Newcomers are asked to burn "
                .. "something they cherish most, as a final farewell to the old world.\n\n"
                .. "But the Legion never answers anyone's loyalty. Rifts sometimes close, preachers turn on each other, and some hear "
                .. "another voice in dreams saying the 'new world' is just a larger lie. Before their faith collapses, cultists must "
                .. "decide whether they are welcoming destruction or running from themselves.\n\n"
                .. "The Legion has noticed you.",
        },
    },
    MAGE = {
        StandardMage = {
            name = "Kirin Tor Mages",
            description = "The Kirin Tor is the mage council of Dalaran and the orthodox tradition of Alliance arcana. It values "
                .. "discipline, scholarship, and restraint. Every Kirin Tor scholar spends long years in the libraries before being "
                .. "allowed to hold fire in their hands.\n\n"
                .. "Kirin Tor training begins with 'do not cast': first history, then case studies of failure, and only then the "
                .. "first staff. Instructors believe knowing why a spell is dangerous matters more than knowing how to use it. A "
                .. "scholar's robe pockets usually carry three things: notes, a measuring rod, and a written will.\n\n"
                .. "But the council is splitting. Some argue for continued neutrality, some demand full support for the Alliance, "
                .. "and some simply vanish into Dalaran's sealed rooms. Worse, the arcane tides are growing unstable, and old "
                .. "formulas fail on new battlefields.\n\n"
                .. "Every law you learn was paid for by someone.",
        },
        VioletEye = {
            name = "Violet Eye Mages",
            description = "The Violet Eye is the Kirin Tor's most secret watch. They keep vigil outside Karazhan's tower and record "
                .. "every light that should not be there. Medivh died, but his legacy did not disappear—it only changed hands. "
                .. "Members rarely speak their names; they prefer to say, 'The tower is still there.'\n\n"
                .. "The work is dull and exact: record the windows' flicker, the tides of mana, the footsteps of everyone who "
                .. "approaches. They do not enter lightly, because some doors cannot be closed once opened. At the change of shift "
                .. "they say one line: 'The tower is still there.' If the other does not answer, something has gone wrong.\n\n"
                .. "Lately, the lights in the tower match no old record. Some hear their own names outside the tower; some find a "
                .. "member on the watch roster who never existed. The Violet Eye must judge whether this is Medivh's last riddle, or "
                .. "something older waking under his name.\n\n"
                .. "Those who walk against the tower rarely live long. But you are already on your way.",
        },
        WildMage = {
            name = "Wandering Arcanist Mages",
            description = "No mentor, no academy—only dangerous arcana learned by trial and error. Wild arcanists are never "
                .. "recognized by the orthodox, yet they know the boundaries of magic better than anyone. Their spells are crude but "
                .. "effective, and sometimes backlash on the caster.\n\n"
                .. "Their 'textbook' is usually a patchwork notebook: half an elven rune page, half a goblin manual, with wanted "
                .. "posters torn out and tucked between. They learn by trial, remember lessons through scars. Every successful cast "
                .. "is worth celebrating, because the next one may not succeed.\n\n"
                .. "Orthodox mages see them as a hazard, mercenaries see cheap firepower, and they know the real danger is not a "
                .. "runaway spell but the shrinking number of chances to try. War tightens control over casters, old testing grounds "
                .. "are requisitioned, and fewer villages will take them in.\n\n"
                .. "The rules were written by others. You have your own way.",
        },
        TirisfalGuardian = {
            name = "Tirisfal Guardian Mages",
            description = "The Tirisfal Council is one of Azeroth's oldest secrets. It swears no loyalty to any kingdom; its only "
                .. "duty is to push demons and shadows back before they cross the line. Medivh was once one of them, and Khadgar "
                .. "inherited the broken road. Guardians need not be remembered—only appear when needed.\n\n"
                .. "Training includes identifying the tracks of seven demons, memorizing the order of three seals, and learning to "
                .. "leave no trace after a mission. They have no headquarters, no roster, and change contact methods regularly. Two "
                .. "colleagues may work together for ten years and know only each other's codenames.\n\n"
                .. "But cracks have appeared. Some begin to believe it is better to use demonic power than merely seal it; others "
                .. "suspect something inhuman has long been inside the council. Guardians must keep the invisible line while trusting "
                .. "no one.\n\n"
                .. "Some names cannot be carved on gravestones, only kept in memory. As of today, your name no longer matters.",
        },
        Magister = {
            name = "Magister Mages",
            description = "Magisters are the backbone of Suramar's arcane society. They manage the ley lines, study ancient spells, "
                .. "and decide who may touch the power of the nightborne. In Suramar, magic is not a gift but an order. Every spell "
                .. "has an owner, every cast is recorded. The magister is the ledger.\n\n"
                .. "Their days are made of rosters: ley-line quotas, casting permits, family debts, forbidden-spell lists. They speak "
                .. "with little emotion, because a casual promise can be entered into the accounts. In Suramar, the heaviest "
                .. "punishment is not imprisonment—it is being struck from the roster.\n\n"
                .. "But the city's order is being consumed. Ley energy grows unstable, old nightborne nobles undermine one another, "
                .. "and outside powers keep testing Suramar's limits. Magisters must choose between preserving order and preserving "
                .. "the city, and the two are increasingly hard to do at once.\n\n"
                .. "From today, the arcane in your hands is not only power, but responsibility.",
        },
        MercenaryMage = {
            name = "Mercenary Mages",
            description = "If the gold is good enough, they will burn, teleport, or conjure bread. Mercenary mages treat arcana as "
                .. "a craft and contracts as a living. They have no position, only a price sheet and a reputation—and reputation is "
                .. "often worth more than gold.\n\n"
                .. "Their contracts are detailed: teleports priced by distance, combat by the hour, collateral damage not covered, "
                .. "public property billed separately. They refuse obvious suicide jobs and make exceptions for old clients. In this "
                .. "trade, staying alive is harder than earning; keeping a reputation is harder still.\n\n"
                .. "But the market is worsening. War brings more contracts and more unpaid bills; some employers offer 'patriotism' "
                .. "instead of pay, while rivals undercut entire regions. Mercenary mages must balance taking work, collecting debts, "
                .. "and staying alive.\n\n"
                .. "Have you agreed on the price for the next job?",
        },
    },
    WARRIOR = {
        StandardWarrior = {
            name = "Lion Shield Warriors",
            description = "Regular soldiers who fight for the Alliance. The Lion Shield Guards form ranks at the sound of the horn "
                .. "and hold the line behind their shields. They do not seek personal glory; they use discipline to bind the "
                .. "Alliance's defense together.\n\n"
                .. "Their training is dull to the point of cruelty: one shield bash a thousand times, one retreat route a hundred "
                .. "times, until the body reacts before the mind. Officers say the battlefield leaves no time to think—only time to "
                .. "carry out your training.\n\n"
                .. "But the Alliance's line is being consumed by politics. Pay is late, orders change, nobles push their children to "
                .. "the rear, and veterans grow scarce. Worse, the villages they defend do not always welcome them. The Lion Shield "
                .. "must answer: when the banner and the people no longer stand on the same side, where should the shield face?\n\n"
                .. "Where you stand is where the line holds.",
        },
        HordeWarrior = {
            name = "Blood Banner Warriors",
            description = "Horde warriors grow up in blood and fire. They record every victory on their war banners, and every "
                .. "fallen brother as well. Blood Banner warriors do not ask why they fight—only who stands beside them.\n\n"
                .. "The blood banner is not cloth; it is a roster. After every battle, the standard-bearer sews a thread for someone "
                .. "who did not return. The older the banner, the more names it holds; the more often the bearer changes, the heavier "
                .. "the story.\n\n"
                .. "But the Horde is being torn by old debts. Orcs, undead, tauren, and trolls each carry their own pain, and honor "
                .. "and hatred often point in different directions. Blood Banner warriors stand in the middle, protecting the warband "
                .. "while keeping it from becoming a blade in someone else's politics.\n\n"
                .. "The banner is in your hands. Do not let it fall.",
        },
        MercenaryWarrior = {
            name = "Free Mercenary Warriors",
            description = "No right or wrong—only the contract. Free mercenaries have walked every city and every battlefield, "
                .. "selling their swords and their lives. Some despise them; others cannot do without them.\n\n"
                .. "Their rules are written on the back of the contract: never hunt deserters, never take a village-massacre job, "
                .. "never fight both sides for the same employer. They know these rules cannot stop every dirty job, but at least "
                .. "they let them sleep at night.\n\n"
                .. "But the trade is getting harder. War raises fees and makes employers less trustworthy; some companies swallow "
                .. "smaller bands, and some turn to raiding outright. Free mercenaries must find a road between being absorbed, "
                .. "betrayed, and forgotten.\n\n"
                .. "Payment received. Time to move.",
        },
        TavernBrawler = {
            name = "Tavern Brawler Warriors",
            description = "No army, no medals—only a tavern and a crowd of drunk customers. Tavern brawlers fight at the bar and "
                .. "among the tables, armed with beer mugs and stools. Their only rule: whatever gets broken goes on the other "
                .. "person's tab. The owner calls them the tavern's treasure and its most expensive wear and tear.\n\n"
                .. "Their most important skill is not fighting, but knowing when to step in. Someone shouting can have another "
                .. "drink; someone flipping a table must be shown out; someone drawing a knife depends on the owner's mood. A true "
                .. "expert ends a fight before the beer spills.\n\n"
                .. "But business is getting worse. War raises grain prices, deserters and refugees crowd the city, and more drunks "
                .. "cause trouble while fewer pay. The brawlers must decide whether to keep guarding one table or follow whoever "
                .. "offers more.\n\n"
                .. "Someone is getting thrown out tonight. Hopefully not you.",
        },
    },
    ROGUE = {
        SI7 = {
            name = "SI:7 Rogues",
            description = "Stormwind's shadow agency. SI:7 agents have no names and no gravestones; they guard the unseen side of "
                .. "the Alliance with intelligence, poison, and daggers.\n\n"
                .. "SI:7 training teaches disappearance first: lose your accent, change your walk, leave your real name in a "
                .. "basement at headquarters. Their missions rarely appear in battle reports; more often they make a piece of "
                .. "intelligence arrive three days late, or put the right person in the wrong place at the right time.\n\n"
                .. "But SI:7 is being bitten by the order it protects. Nobles demand operational details, the military blames "
                .. "'invisible people' for failures, and moles sell intelligence to both sides. Agents must choose among loyalty, "
                .. "mission, and survival.\n\n"
                .. "From now on, your name ends here.",
        },
        Uncrowned = {
            name = "Uncrowned Rogues",
            description = "The Uncrowned are the Horde's assassins and spies in the shadows. They wear no tabards and raise no "
                .. "banners; they appear where they are needed. Those without titles know best how fragile titles are.\n\n"
                .. "The Uncrowned recognize no leader, only 'the rules that keep you alive': leave no name, leave no witness, leave "
                .. "no evidence pointing to the Horde. They identify one another by codes and old scars. After each mission, a blank "
                .. "bone tile is thrown into the fire—a sign that this life still counts for now.\n\n"
                .. "But the Horde's power games are dragging shadows into the light. Some want to absorb the Uncrowned, some want "
                .. "to purge them, and some use their name to stir up trouble. Spies must decide whom they truly serve in a war that "
                .. "was never theirs.\n\n"
                .. "You know the dark roads better than anyone.",
        },
        Pirate = {
            name = "Bloodsail Buccaneer Rogues",
            description = "Bloodsail pirates make the sea their home and raiding their trade. They answer to no kingdom and are "
                .. "trusted by no port. Under every black sail lies a past no one wants to mention.\n\n"
                .. "On a Bloodsail ship there is no word for 'criminal record'—only 'can you work.' The gunner may be a deserter, "
                .. "the cook a wanted man, the helmsman a former naval officer. The captain does not ask where you came from, only "
                .. "whether you can settle your accounts before going ashore.\n\n"
                .. "The sea is narrowing. Naval patrols are denser, port bounties higher, and rivals fire on each other over a "
                .. "single route. Worse, someone is using the Bloodsail as a political tool, committing crimes under their flag. The "
                .. "pirates must decide whether to remain free outlaws or become someone else's blade.\n\n"
                .. "The wind is right. Set sail.",
        },
        Scoundrel = {
            name = "Shameless Rogues",
            description = "Rules are for other people. Scoundrels have no code of honor and no sense of fair play; their specialty "
                .. "is appearing behind you the second you turn your head. They never steal empty-handed, never fight fair, run when "
                .. "they lose, and take what they want when they win.\n\n"
                .. "Their survival code has three lines: check the escape route before choosing a target; trick rather than rob, run "
                .. "rather than fight; if caught, call it tuition. They treat the city's alleys as their backyard and can chat with "
                .. "beggars, guards, and black-market dealers alike.\n\n"
                .. "But the city is tightening. The patrol has a new captain, the black market has been swallowed by a larger gang, "
                .. "and even beggars charge 'information fees.' The scoundrel must find a thicker tree to lean on or pack up for the "
                .. "next city.\n\n"
                .. "Congratulations—tonight's protagonist is you. Remember to go through their pockets first.",
        },
    },
    HUNTER = {
        Rifleman = {
            name = "Rifleman Hunters",
            description = "Dwarven and gnomish firearms are the loudest and most accurate branch of Alliance hunting. Riflemen "
                .. "believe the bow is the past; the modern world speaks with gunpowder.\n\n"
                .. "Every shot must be loaded, aimed, and then made to echo through the valley. Their saying: by the time you hear "
                .. "the shot, it is already too late. A rifleman's kit always holds spare parts, dry powder, and a small bottle of "
                .. "strong liquor. They believe a gun, like a person, needs maintenance and a cool head at the critical moment. The "
                .. "best shot is not the fastest, but the one who knows when not to fire.\n\n"
                .. "But powder is running short. Mines are requisitioned by the war, rushed workshop production causes more burst "
                .. "barrels, and the front demands more riflemen than ever. Worse, some enemies are learning their gunfire and using "
                .. "echoes to locate them.\n\n"
                .. "The Ironforge powder magazine is open to you. Where is the next target?",
        },
        Sentinel = {
            name = "Sentinel Hunters",
            description = "The Sentinels are the night elves' border force and the Alliance's eyes in the woodlands and frontier. "
                .. "They do not chase glory; their duty is to see danger before it crosses the line.\n\n"
                .. "Their patrol routes are rarely on maps, only in memory: which tree makes a good watch post, which stream hides "
                .. "footprints, which grove must not be entered on a full moon. They are used to solitude, to heights, and to "
                .. "keeping their eyes open while others sleep. An arrow is often not the beginning, but a warning.\n\n"
                .. "But the border is being squeezed from both sides. The Alliance demands more patrols, Horde hunters push deeper, "
                .. "and the old night elf woodlands are eroded by war and corruption. The Sentinels must decide which lines are worth "
                .. "dying for, and which are only lines on a map.\n\n"
                .. "Tonight it is your watch.",
        },
        ShadowHunter = {
            name = "Shadow Hunters",
            description = "Shadow hunters are the troll hunters closest to the loa. They borrow the power of gods to track prey—and "
                .. "to track its fear. In the jungle they are both hunters and priests.\n\n"
                .. "Their spears usually bear two names: their own and the loa's. Before a hunt, they leave part of the prey for the "
                .. "god; after, they leave the rest for the tribe. They believe the hunting ground is not a place to conquer, but a "
                .. "trade that must be repaid.\n\n"
                .. "But the jungle is losing balance. Prey is scarce, the loa's guidance comes and goes, and outside hunters treat "
                .. "the whole forest as an inexhaustible warehouse. Shadow hunters must choose between preserving tradition and "
                .. "protecting the hunting ground.\n\n"
                .. "Where the loa point is your hunting ground.",
        },
        Ranger = {
            name = "Ranger Hunters",
            description = "Rangers are solitary hunters who travel the wilds, tracking prey and guarding the balance of the forest. "
                .. "In every forest they follow the same rule: once the arrow leaves the bow, you cannot regret it.\n\n"
                .. "They have no fixed camp, only one trail after another. They leave marks on bark that only fellow rangers "
                .. "understand, and sometimes stay a night in a strange village, leaving a few rabbits as payment the next morning.\n\n"
                .. "But the wilds are being swallowed by war. Armies cut forests for roads, refugees flood the border, and prey is "
                .. "overhunted. The ranger must decide whether to remain a hunter who takes no side, or set aside the rule of 'no "
                .. "regrets' in some conflict.\n\n"
                .. "Your target is ahead.",
        },
        WildHunter = {
            name = "Lone Hunters",
            description = "No tribe, no oath—only a companion and a wilderness. Lone hunters survive on patience, endurance, and "
                .. "the trust between beast and master.\n\n"
                .. "They do not train beasts; they choose each other. A good companion must endure long marches, stay quiet in "
                .. "strange places, and warn the master when he is being foolish. Many lone hunters remember not the number of kills, "
                .. "but the day their companion grew old.\n\n"
                .. "But the wilds are shrinking. Migration routes are cut, herds are scattered by war, and undisturbed places are "
                .. "harder to find. Worse, some hunters now hunt humanoids for bounties, turning 'lone' into another kind of "
                .. "employment.\n\n"
                .. "The wilds are vast enough to keep walking.",
        },
    },
    SHAMAN = {
        Wildhammer = {
            name = "Wildhammer Shamans",
            description = "Wildhammer dwarves live in Aerie Peak in the Hinterlands and ride gryphons through the clouds. Unlike "
                .. "their kin in Ironforge, they do not pray only to the Light—the wind has a voice, and thunder has an answer.\n\n"
                .. "Their coming-of-age rite usually includes a solo flight: carry a young gryphon through a storm cloud and land "
                .. "back at Aerie Peak alive. Storm priests say the wind will not trouble those who respect it, but it will not spare "
                .. "those who pretend to be brave.\n\n"
                .. "But the skies over Aerie Peak are growing strange. Alliance summons come more often, gryphon roosts are pushed "
                .. "back by war, and the storms are wilder than before. The Wildhammer must decide whether to stay in the mountains or "
                .. "carry the storm to distant battlefields.\n\n"
                .. "The wind blows down from Aerie Peak. Can you hear it?",
        },
        StandardShaman = {
            name = "Ancestral Shamans",
            description = "Shamanism is an ancient tradition of orcs and tauren, a conversation with elements, totems, and "
                .. "ancestors. Their power is not their own; it comes from bargains with earth, wind, fire, and water.\n\n"
                .. "The first thing an ancestral shaman does each day is listen: which way the wind blows, whether the water is "
                .. "clouded, what the ancestors left in dreams. They do not treat elements as tools, but as relationships to maintain. "
                .. "A wrong demand may take a whole season of ritual to repay.\n\n"
                .. "But the elements are uneasy. War has drained the earth's patience, mines and forges make fire irritable, and "
                .. "water falls silent under pollution. Ancestral shamans must renegotiate the old agreements, and this time the "
                .. "elements may not concede.\n\n"
                .. "Listen. The elements are calling you.",
        },
        SpiritWalker = {
            name = "Spirit Walker Shamans",
            description = "Spirit walkers are the tauren shamans closest to the ancestral spirits. They walk between the living "
                .. "world and the spirit world, carrying the whispers of the dead to the living. To them, the elements are not tools, "
                .. "but family who must be heard.\n\n"
                .. "Their rites usually begin at dusk: light a lamp without a shadow, speak the dead person's name three times, then "
                .. "wait in silence. Not every call is answered; sometimes only the wind returns, and sometimes what returns borrows "
                .. "a dead voice to say something else.\n\n"
                .. "But the boundary between worlds is thinning. Too many ghosts linger on battlefields; some cannot find their way "
                .. "back, and some refuse to go. Spirit walkers must balance soothing the dead and protecting the living, or they may "
                .. "be the next ones dragged across.\n\n"
                .. "Names live in the wind; the earth remembers every footprint.",
        },
        ShamanPriest = {
            name = "Shaman Priests",
            description = "Orc shaman priests are the oldest guardians of Horde tradition. They swear by totems and elements, give "
                .. "their strength to the tribe, and carry the tribe's fate on their shoulders.\n\n"
                .. "Their authority comes from responsibility, not rank. They lead rituals, settle disputes, bless warriors before "
                .. "battle, and gather the souls of the dead afterward. The elements watch them, and so does the tribe; any favoritism "
                .. "will be remembered.\n\n"
                .. "But the tribe's trust is being consumed. War makes the young believe in blades more than totems, the elements "
                .. "grow impatient with endless demands, and voices sympathetic to the Legion appear among the shaman priests. Those "
                .. "who guard tradition are now the ones being questioned.\n\n"
                .. "The elements watch you, and the Horde watches you.",
        },
        WitchDoctor = {
            name = "Witch Doctor Shamans",
            description = "Witch doctors come from the ancient voodoo tradition of the trolls. Herbs, masks, hexes, and ancestral "
                .. "spirits are their tools. They do not call their power shamanism, but the elements understand their drums.\n\n"
                .. "Their belts are hung with small jars: healing, hallucinogenic, insect-repelling, truth-telling—each with its own "
                .. "smell and taboo. They rarely ask 'where does it hurt?' but 'what have you dreamed lately?' To a witch doctor, "
                .. "illness is never only a matter of the body.\n\n"
                .. "But voodoo tradition is being misunderstood and exploited. Outsiders take witch doctors for poisoners, some in "
                .. "the tribe use voodoo to seize power, and young people want to learn only the cruelest hexes without learning how "
                .. "to end them. Witch doctors must decide what can be taught and what must go into the grave with them.\n\n"
                .. "Do not touch a witch doctor's jars without permission.",
        },
        EarthenRing = {
            name = "Earthen Ring Shamans",
            description = "The Earthen Ring is a shared order of shamans from many races. They swear no loyalty to any faction; "
                .. "their only duty is the balance of the world itself. When the elements fall out of balance, the Ring appears "
                .. "wherever it is needed.\n\n"
                .. "Its members come from different races and factions. Meetings often begin with an argument and end with work. "
                .. "Their creed is short: the elements do not divide into Alliance and Horde, and imbalance will not destroy only one "
                .. "side. Elders often say mediation is not about satisfying both sides, but keeping the world turning.\n\n"
                .. "But the Ring is being torn by reality. War makes neutrality suspicious, shamans on both sides are pressed into "
                .. "service, and elemental imbalance outpaces the Ring's ability to mediate. Younger members begin to ask: does "
                .. "refusing to take a side mean permitting the worst?\n\n"
                .. "Wherever you come from, the elements do not ask your origin.",
        },
        Windspeaker = {
            name = "Windspeaker Shamans",
            description = "Tianyi shamans do not demand from the elements; they negotiate with the wind. They braid air currents "
                .. "into ropes, fold clouds into stairs, and treat the sky as a living thing that breathes.\n\n"
                .. "Their training begins with 'listening to the wind': sit at one mountain pass for a whole day and distinguish the "
                .. "different voices—distant thunder, nearby banners, and the words someone has not said aloud. They believe the wind "
                .. "remembers every sentence, so they listen long before speaking.\n\n"
                .. "But the wind is growing chaotic. The elemental-arcane conflict in the old Tianyi lands has disturbed the currents, "
                .. "and foreign flying machines and crystal towers cut through the sky. Windspeakers find that some winds no longer "
                .. "answer their call, but charge ahead with unfamiliar power.\n\n"
                .. "The wind paused beside your ear. It is waiting for you.",
        },
    },
}
