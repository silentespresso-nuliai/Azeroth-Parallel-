-- ==========================================
-- Locales/enUS.lua: English (US) text table
-- ==========================================
-- 只放“给玩家看的文字”，不要放数值、颜色或逻辑判断。
-- 键名必须和 zhCN.lua 完全一致；缺少的键会回退到本表，再找不到就显示键名。

AP_Locales = AP_Locales or {}
AP_Locales.enUS = {
    -- --------------------------------------
    -- Main window title and tabs
    -- --------------------------------------
    ADDON_NAME = "Azeroth Parallel",
    ADDON_TITLE = "Azeroth Parallel",
    TAB_SETTINGS = "Menu",
    TAB_SETTINGS_LABEL = "Menu",
    TAB_FLAVOR = "Class",
    TAB_FLAVOR_LABEL = "Class",
    TAB_CORE = "Core",
    TAB_CORE_LABEL = "Core",
    TAB_WEAPON = "Weapon",
    TAB_WEAPON_LABEL = "Weapon",

    -- --------------------------------------
    -- Book theme (debug button on the Settings page)
    -- --------------------------------------
    THEME_NEUTRAL = "Neutral",
    THEME_GOOD = "Kind",
    THEME_EVIL = "Dark",
    THEME_BUTTON = "Book theme: %s",

    -- --------------------------------------
    -- Chat hints for locked tabs
    -- --------------------------------------
    HINT_FLAVOR_LOCKED = "You can choose a class path from Year 5 (level 5).",
    HINT_CORE_LOCKED = "Core training unlocks in Year 15 (level 15).",

    -- --------------------------------------
    -- Settings page, left page: introduction
    -- --------------------------------------
    ABOUT_TITLE = "Azeroth Parallel",
    ABOUT_SUB = "Azeroth Parallel",
    ABOUT_INTRO = "Roleplay-first UI expansion: renames classes, talents and spells to fit your character's race and class path, plus chat danmaku, a terminology codex, emote cards, a social directory and spotlight scenes.\n\nEverything stays local and never touches server data. RP names are shared only by addon messages with party, raid or guild members who also run this addon; turn it off on the Settings page.",
    TOGGLE_EMOTE_CARD = "Show the character mini-card",
    TOGGLE_MODEL = "Show the 3D portrait when casting",
    TOGGLE_DANMAKU = "Enable chat danmaku",
    VERSION = "Version: %s",
    AUTHOR = "Author: %s",

    -- --------------------------------------
    -- Copy-link popup
    -- --------------------------------------
    COPY_TITLE = "Copy Link",
    COPY_HINT = "Ctrl+C to copy, Esc to close",
    CLOSE = "Close",
    TOOLTIP_CLICK_COPY = "Click to copy the link",

    -- --------------------------------------
    -- Soft warning when the author block is modified
    -- --------------------------------------
    BRAND_WARNING = "The author/contact details in this copy were modified; this is not the original release. Original author: 怒里哀 (Nuliai).",
    BRAND_WARNING_PRINT = "Author/contact details were modified. Original author: 怒里哀 (Nuliai).",

    -- --------------------------------------
    -- Login welcome banner
    -- --------------------------------------
    WELCOME_HINT = "Click the character card or the minimap icon to open",

    -- --------------------------------------
    -- Minimap button tooltip
    -- --------------------------------------
    MINIMAP_LEFT = "Left-click: open the main window",
    MINIMAP_RIGHT = "Right-click: hide the minimap icon",
    MINIMAP_REOPEN = "You can re-enable it in AddOn Settings",

    -- --------------------------------------
    -- "Interface → AddOns" options panel
    -- --------------------------------------
    OPTIONS_TITLE = "Azeroth Parallel",
    OPTIONS_INTRO = "Click the character card or the minimap icon to open the main window.",
    OPTIONS_CMD_OPEN = "Open the main window",
    OPTIONS_CMD_CN = "Chinese alias command",
    OPTIONS_CMD_EMOTE = "Toggle the emote card",
    OPTIONS_CMD_DIAG = "Run after an error and send the output to the author",
    OPTIONS_HELP = "If you see an error or a UI problem, run /AP diag and send the full output to the author. Contact details are on the Settings page.",
    OPTIONS_MINIMAP = "Show the minimap button",

    -- --------------------------------------
    -- Slash command chat messages
    -- --------------------------------------
    ERR_EMOTE_MODULE = "Emote module not loaded.",
    ERR_CASTBAR_MODULE = "Cast bar module not loaded.",
    ERR_NETWORK_MODULE = "Network module not loaded.",
    ERR_SPOTLIGHT_MODULE = "Spotlight module not loaded.",
    ERR_AURA_MODULE = "Spell effect module not loaded.",
    ERR_FATE_MODULE = "Fate module not loaded.",
    MSG_RESET_DONE = "Cleared this character's fate choices, birth trait, class path and core training data.",
    MSG_BRAND_CURRENT = "Current author block signature: ",
    MSG_BRAND_EXPECTED = "Expected signature: ",

    -- --------------------------------------
    -- Settings page, right-edge sub-tabs
    -- --------------------------------------
    SETTINGS_TAB_FATE = "Fate",
    SETTINGS_TAB_DANMAKU = "Danmaku",
    SETTINGS_TAB_EMOTE = "Emotes",
    SETTINGS_TAB_PEERS = "Social",

    -- --------------------------------------
    -- Chat danmaku page
    -- --------------------------------------
    DANMAKU_TITLE = "Chat Danmaku",
    DANMAKU_CHANNELS_TITLE = "Channels",
    DANMAKU_CHANNEL_SAY = "Say",
    DANMAKU_CHANNEL_YELL = "Yell",
    DANMAKU_CHANNEL_PARTY = "Party",
    DANMAKU_CHANNEL_RAID = "Raid",
    DANMAKU_CHANNEL_CHANNEL = "Channel",
    DANMAKU_CHANNEL_WHISPER = "Whisper",
    DANMAKU_CHANNEL_GUILD = "Guild",
    DANMAKU_PARAMS_TITLE = "Parameters",
    DANMAKU_SPEED_FAST = "Fast (5s)",
    DANMAKU_SPEED_SLOW = "Slow (30s)",
    DANMAKU_SPEED_LABEL = "Flight time (sec)",
    DANMAKU_SIZE_SMALL = "Small",
    DANMAKU_SIZE_LARGE = "Large",
    DANMAKU_SIZE_LABEL = "Font size",
    DANMAKU_TIP = "Tip: changes take effect immediately.",
    DANMAKU_UNKNOWN_AUTHOR = "Unknown",

    -- --------------------------------------
    -- Fellow adventurers (social) page
    -- --------------------------------------
    PEERS_TITLE = "Fellow Adventurers",
    PEERS_DESC = "Players who run this addon and have appeared in your party, raid or guild are listed here.",
    PEERS_DESC_NOTE = "Names and class paths come from their addon broadcast; stored locally, never uploaded.",
    PEERS_RECEIVE = "Receive fellow-adventurer list",
    PEERS_HINT = "Use the switch above to toggle fellow broadcasts.",
    PEERS_EMPTY_TITLE = "No fellow-adventurer data yet.",
    PEERS_EMPTY_HINT = "Party up or join the same guild as friends who run this addon; names are exchanged automatically on login or group changes.",
    PEERS_STATUS = "%d fellow adventurers recorded.",

    -- --------------------------------------
    -- Emote settings page / custom slots
    -- --------------------------------------
    EMOTE_THEME_LABEL = "Card style",
    EMOTE_THEME_CLASSIC = "Basic",
    EMOTE_THEME_FLAME = "Flame",
    EMOTE_THEME_MOONLIGHT = "Moon",
    EMOTE_THEME_FOREST = "Forest",
    EMOTE_THEME_SHADOW = "Shade",
    EMOTE_THEME_QUEST = "Quest",
    EMOTE_CUSTOM_EMOTE = "Custom emote %d",
    EMOTE_CUSTOM_SAY = "Custom say %d",
    EMOTE_SAVE = "Save",
    EMOTE_DESC_RUN = "Run: %s",
    EMOTE_DESC_EMOTE = "Emote: %s",
    EMOTE_DESC_SAY = "Say: %s",
    EMOTE_CUSTOM_EMPTY = "Nothing set yet. Fill it in under Settings → Emotes.",
    EMOTE_CUSTOM_EMPTY_PRINT = "\"%s\" has no content yet. Open /AP → Settings → Emotes to fill it in.",
}
