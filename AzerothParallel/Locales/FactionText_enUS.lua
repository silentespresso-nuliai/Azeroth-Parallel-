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
            name = "Loa Druids",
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
}
