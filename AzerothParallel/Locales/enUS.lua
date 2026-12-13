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
    TOGGLE_HIDE_CHAT = "Enable critical alerts (hide chat frame)",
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
    SETTINGS_TAB_DANMAKU = "Chat Settings",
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
    DANMAKU_SPEED_FAST = "Fast (10s)",
    DANMAKU_SPEED_SLOW = "Slow (35s)",
    DANMAKU_SPEED_LABEL = "Flight time (sec)",
    DANMAKU_SIZE_SMALL = "Small",
    DANMAKU_SIZE_LARGE = "Large",
    DANMAKU_SIZE_LABEL = "Font size",
    DANMAKU_TIP = "Tip: changes take effect immediately.",
    DANMAKU_UNKNOWN_AUTHOR = "Unknown",

    -- --------------------------------------
    -- Critical alerts
    -- --------------------------------------
    ALERT_TITLE = "Critical Alerts",
    ALERT_SUBTITLE = "Chat hidden only",
    ALERT_LOOT = "Loot",
    ALERT_MONEY = "Gold",
    ALERT_MONEY_GAIN = "Gold gained: %s",
    ALERT_MONEY_SPEND = "Gold spent: %s",
    ALERT_ROLL_START = "Roll start",
    ALERT_ROLL_RESULT = "Roll result",
    ALERT_LEADER = "Leader msg",
    ALERT_XP = "Experience",
    ALERT_HONOR = "Honor",
    ALERT_SKILL = "Skill up",
    ALERT_PROFESSION = "Professions",
    ALERT_ACHIEVEMENT = "Achievement",
    ALERT_REPUTATION = "Reputation",
    ALERT_APPEARANCE = "Appearance",
    ALERT_ROLL_STARTED = "%s: roll started (%d sec)",
    ALERT_LEVEL_UP = "Reached level %d",
    ALERT_FADE_LABEL = "Fade speed (sec)",
    ALERT_FADE_FAST = "Fast (5.5s)",
    ALERT_FADE_SLOW = "Slow (9s)",
    ALERT_PREVIEW = "Preview",
    ALERT_PREVIEW_SAMPLE = "Test message",
    ALERT_PREVIEW_LONG = "A longer test line to check truncation at larger font sizes.",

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
    EMOTE_THEME_FACTION = "Path",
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

    -- --------------------------------------
    -- Emote card / nameplate / stat bar / mini icons
    -- --------------------------------------
    EMOTE_BTN_PHRASES = "Phrases",
    EMOTE_BTN_PHRASES_DESC = "Open the phrase list and say one line in the Say channel.",
    EMOTE_BTN_RECENT = "Recent",
    EMOTE_BTN_RECENT_DESC = "Pick one of your 10 most recent emotes.",
    EMOTE_BTN_HELLO = "Hello",
    EMOTE_BTN_HELLO_DESC = "Greet those around you; right-click to wave goodbye.",
    EMOTE_BTN_BYE = "Bye",
    EMOTE_BTN_HELP = "Help",
    EMOTE_BTN_HELP_DESC = "Call for help; right-click to thank those around you.",
    EMOTE_BTN_THANKS = "Thanks",
    EMOTE_BTN_OOM = "Out of mana",
    EMOTE_BTN_OOM_DESC = "Signal that you are out of mana; right-click to call for a healer.",
    EMOTE_BTN_HEALME = "Need heal",
    EMOTE_TOOLTIP_CLICK = "Left-click: %s  Right-click: %s",
    EMOTE_ADVENTURER = "Adventurer",
    EMOTE_DRAG_HINT = "Shift + drag here",
    EMOTE_STAT_STR = "Str",
    EMOTE_STAT_AGI = "Agi",
    EMOTE_STAT_INT = "Int",
    EMOTE_STAT_SPI = "Spi",
    EMOTE_STAT_MANA = "Reg",
    EMOTE_STAT_ARMOR = "Arm",
    EMOTE_STAT_DURA = "Dur",
    EMOTE_STAT_MANA_DESC = "Mana regenerated per second.",
    EMOTE_STAT_ARMOR_DESC = "Current effective armor.",
    EMOTE_STAT_DURA_DESC = "Average remaining durability of equipped items.",
    EMOTE_MINI_CORE = "Core: open the core page",
    EMOTE_MINI_CORE_LOCKED = "Core: open the core page (Year 15)",
    EMOTE_MINI_WEAPON = "Soul weapon: open the weapon page",
    EMOTE_MINI_WEAPON_LOCKED = "Soul weapon: open the weapon page (Year 10)",
    EMOTE_MINI_FACTION = "Path: open the class paths page",
    EMOTE_MINI_FACTION_LOCKED = "Path: unlock after choosing a path",
    EMOTE_MINI_STATS = "Stats: show/hide the stat bar",
    EMOTE_MINI_EMOTES = "Emotes: show/hide the emote card below",
    EMOTE_MINI_MAIN = "Main window: open/close the /AP panel (Settings)",
    EMOTE_PRINT_WEAPON_LOCKED = "You can open this page after receiving the old weapon in Year 10.",
    EMOTE_PRINT_CORE_LOCKED = "You can open this page after core training unlocks in Year 15.",
    EMOTE_SLASH_INVALID = "Cannot run: %s. Custom slots only support emote commands such as /moon or /dance.",

    -- --------------------------------------
    -- Built-in emote display names (recent list / manual emotes)
    -- --------------------------------------
    EMOTE_NAME_JOKE = "Joke",
    EMOTE_NAME_LAUGH = "Laugh",
    EMOTE_NAME_DANCE = "Dance",
    EMOTE_NAME_CHEER = "Cheer",
    EMOTE_NAME_FLEX = "Flex",
    EMOTE_NAME_ROAR = "Roar",
    EMOTE_NAME_TRAIN = "Train",
    EMOTE_NAME_BOW = "Bow",
    EMOTE_NAME_SALUTE = "Salute",
    EMOTE_NAME_KISS = "Kiss",
    EMOTE_NAME_CRY = "Cry",
    EMOTE_NAME_FLIRT = "Flirt",
    EMOTE_NAME_PITY = "Pity",
    EMOTE_NAME_SLEEP = "Sleep",
    EMOTE_NAME_SIT = "Sit",
    EMOTE_NAME_STAND = "Stand",
    EMOTE_NAME_WAVE = "Wave",
    EMOTE_NAME_HI = "Hi",
    EMOTE_NAME_GREET = "Greet",
    EMOTE_NAME_SMILE = "Smile",
    EMOTE_NAME_SHY = "Shy",
    EMOTE_NAME_TIRED = "Tired",
    EMOTE_NAME_YAWN = "Yawn",
    EMOTE_NAME_SIGH = "Sigh",
    EMOTE_NAME_LOL = "LOL",
    EMOTE_NAME_GRIN = "Grin",
    EMOTE_NAME_ROFL = "ROFL",
    EMOTE_NAME_SILLY = "Silly",
    EMOTE_NAME_MOON = "Moon",
    EMOTE_NAME_POINT = "Point",
    EMOTE_NAME_TALK = "Talk",
    EMOTE_NAME_CHICKEN = "Chicken",
    EMOTE_NAME_RUDE = "Rude",
    EMOTE_NAME_SPIT = "Spit",
    EMOTE_NAME_CONGRATULATE = "Congrats",
    EMOTE_NAME_HUG = "Hug",
    EMOTE_NAME_WELCOME = "Welcome",
    EMOTE_NAME_FAREWELL = "Farewell",
    EMOTE_NAME_NO = "No",
    EMOTE_NAME_YES = "Yes",
    EMOTE_NAME_WAIT = "Wait",
    EMOTE_NAME_BECKON = "Beckon",
    EMOTE_NAME_CALM = "Calm",
    EMOTE_NAME_INSULT = "Insult",
    EMOTE_NAME_MERCY = "Mercy",
    EMOTE_NAME_SHOO = "Shoo",
    EMOTE_NAME_SLAP = "Slap",
    EMOTE_NAME_STARE = "Stare",
    EMOTE_NAME_THREATEN = "Threaten",
    EMOTE_NAME_VETO = "Veto",
    EMOTE_NAME_VIOLIN = "Violin",
    EMOTE_NAME_BOAST = "Boast",
    EMOTE_NAME_BORED = "Bored",
    EMOTE_NAME_COMFORT = "Comfort",
    EMOTE_NAME_CONFUSED = "Confused",
    EMOTE_NAME_COUGH = "Cough",
    EMOTE_NAME_CURTSEY = "Curtsey",
    EMOTE_NAME_DROOL = "Drool",
    EMOTE_NAME_FLEE = "Flee",
    EMOTE_NAME_GLOAT = "Gloat",
    EMOTE_NAME_GROAN = "Groan",
    EMOTE_NAME_GROVEL = "Grovel",
    EMOTE_NAME_HUNGRY = "Hungry",
    EMOTE_NAME_MOAN = "Moan",
    EMOTE_NAME_MOURN = "Mourn",
    EMOTE_NAME_PLEAD = "Plead",
    EMOTE_NAME_SHOUT = "Shout",
    EMOTE_NAME_SHRUG = "Shrug",
    EMOTE_NAME_SMACK = "Smack",
    EMOTE_NAME_SURPRISED = "Surprised",
    EMOTE_NAME_TAP = "Tap",
    EMOTE_NAME_TEASE = "Tease",
    EMOTE_NAME_TOAST = "Toast",
    EMOTE_NAME_THIRSTY = "Thirsty",
    EMOTE_NAME_VICTORY = "Victory",
    EMOTE_NAME_APOLOGIZE = "Apologize",
    EMOTE_NAME_EXCUSE = "Excuse",
    EMOTE_NAME_OFFER = "Offer",

    -- --------------------------------------
    -- Class paths: chat messages and history
    -- --------------------------------------
    FLAVOR_MSG_CRIPPLED = "The Crippled trait can only choose neutral paths.",
    FLAVOR_MSG_LEARN_START = "You begin learning %s: terminology, core and weapon stay with your main path; %s reputation is not reset and grows twice as fast.",
    FLAVOR_MSG_LEARN_SHORT = "You begin learning %s",
    FLAVOR_HISTORY_LEARN = "Began learning %s",
    FLAVOR_MSG_CONVERT = "You have converted to %s; its reputation has been reset.",
    FLAVOR_MSG_CONVERT_SHORT = "Converted to %s",
    FLAVOR_HISTORY_CONVERT = "Converted to %s",
    FLAVOR_MSG_ARTIFACT_BROKEN = "The artifact is broken; reputation is paused until repaired by quest.",
    FLAVOR_MSG_REP_GAIN = "You gained %d reputation with [%s].",
    FLAVOR_MSG_REP_GAIN_NOTIFY = "You gained %d reputation with [%s]",
    FLAVOR_MSG_TITLE_UP = "Your [%s] title changed to: ",
    FLAVOR_MSG_TITLE_UP_SHORT = "[%s] title up: %s",
    FLAVOR_HISTORY_TITLE_CHANGE = "Title changed to %s",
    FLAVOR_MSG_PROF_UP = "Proficiency up: %s  %d/%d",
    FLAVOR_HISTORY_QUEST = "Quest completed: %s",
    FLAVOR_HISTORY_ZONE = "Arrived at %s",
    FLAVOR_UNKNOWN_QUEST = "Unknown quest",
    FLAVOR_UNKNOWN = "Unknown",

    -- --------------------------------------
    -- Class paths: convert / learn confirm dialogs
    -- --------------------------------------
    FLAVOR_CONFIRM_CONVERT = "Convert to |cffffd700%s|r?\n\nThe target path's reputation will be reset (your current path's reputation is unaffected).\n|cff888888Tip: once any path of your class reaches Exalted, conversion becomes \"Learning\": terminology, core, weapon and fate choices stay unchanged; only the target path's reputation is raised without reset.|r\nFate choices after Year 5 are refunded and must be chosen again; the soul weapon is kept.",
    FLAVOR_CONFIRM_LEARN = "Learn |cffffd700%s|r?\n\nYou remain in your current Exalted path: terminology, core spell, weapon and fate choices all stay unchanged.\nThis only starts reputation training for that path: its reputation is not reset, and grows twice as fast.\nYou can later choose its effect source on the Core page.",
    FLAVOR_CONFIRM_HERETIC = "|cffff2020Heretic!|r\n\nYou have made an unusual choice.\nProficiency and reputation growth for this path will be harder. Continue?\n\n|cff888888(After conversion, the target path's reputation is reset; fate choices after Year 5 are refunded and must be chosen again; the soul weapon is kept.)\nTip: once any path of your class reaches Exalted, conversion becomes \"Learning\": terminology/core/weapon stay unchanged; only the target path's reputation is raised without reset.|r\n\n|cffffd700%s|r",
    FLAVOR_CONFIRM_HERETIC_LEARN = "|cffff2020Heretic!|r\n\nYou have made an unusual choice.\nProficiency and reputation growth for this path will be harder. Continue?\n\n|cff888888(You remain in your current Exalted path: terminology, core, weapon and fate stay unchanged; only the target path's reputation is opened, without reset. Heretic growth is halved, but learning doubles it, so they cancel out. You can later choose its effect source on the Core page.)|r\n\n|cffffd700%s|r",
    FLAVOR_CONFIRM_OK = "I'm sure",

    -- --------------------------------------
    -- Class paths: buttons, codex and titles
    -- --------------------------------------
    FLAVOR_HISTORY_LABEL = "Recent history:",
    FLAVOR_BTN_CONVERT_OLD = "Convert (rep reset)",
    FLAVOR_SPELLBOOK = "Codex",
    FLAVOR_INTRO = "Intro",
    FLAVOR_APPLY_ALIAS = "Apply to spell names",
    FLAVOR_FORMULA = "= character level × 5",
    FLAVOR_EMPTY_TERMS = "This path has no terms yet.",
    FLAVOR_EMPTY_TERMS_LONG = "This path has no terms yet.\nThe term library is organized by class → path; other classes will be added later.",
    FLAVOR_RANK_NOVICE = "Nov",
    FLAVOR_RANK_ADEPT = "Adept",
    FLAVOR_RANK_EXPERT = "Expert",
    FLAVOR_RANK_MASTER = "Master",
    FLAVOR_RANK_GRANDMASTER = "Grand",
    FLAVOR_HIDE_LEARNED_ON = "Hide unlearned: on",
    FLAVOR_HIDE_LEARNED_OFF = "Hide unlearned: off",
    FLAVOR_COL_ALIAS = "Alias",
    FLAVOR_COL_OFFICIAL = "Official",
    FLAVOR_COL_PROF = "Prof.",
    FLAVOR_COL_TIER = "Tier",
    FLAVOR_NO_NOTE = "No note yet.",
    FLAVOR_OFFICIAL_PREFIX = "Official: ",
    FLAVOR_RANK_MAX = "Grandmaster reached",
    FLAVOR_RANK_NEXT = "%d more for \"%s\"",
    FLAVOR_GO_CORE = "Go to Core",
    FLAVOR_GO_CORE_WITH = "Core: %s →",
    FLAVOR_AURA_PREVIEW = "Preview",
    FLAVOR_CURRENT_TIER = "Current tier",
    FLAVOR_HIDE_RANK_FRAME = "Hide rank frame",
    FLAVOR_TALENT_FALLBACK = "Talent",
    FLAVOR_TOOLTIP_BOOST_TITLE = "Fate boosts",
    FLAVOR_REP_LABEL = "Path reputation ",
    FLAVOR_CORE_LABEL = "Core training ",
    FLAVOR_TALENT_PREFIX = "Talent: ",
    FLAVOR_FATE_BOOST = "Fate & encounters ",
    FLAVOR_STATE_LEARNING = "(Learning)",
    FLAVOR_STATE_BETRAYED = "(Betrayed)",
    FLAVOR_STATE_PREVIEW = "(Preview)",
    FLAVOR_TIER_TITLE = "Tier %s · %s",
    FLAVOR_EXALTED = "Exalted",
    FLAVOR_CLASS_NOTICE = "|cff8c261aClass paths for \"%s\" are still being written.|r\n|cff6b5a45A druid example is shown for now; more will be added.|r",
    FLAVOR_NO_DATA = "No data yet.",
    FLAVOR_SPELLBOOK_TITLE = "%s · Codex",
    FLAVOR_LEARNED_COUNT = "Learned %d / %d",
    FLAVOR_EMPTY_LEARNED = "No terminology learned yet.\nUse spells in combat to build proficiency.",
    FLAVOR_EMPTY_HISTORY = "No history yet. Go adventuring.",
    FLAVOR_BTN_LEARN_SHORT = "Learn",
    FLAVOR_BTN_CONVERT_SHORT = "Convert",
    FLAVOR_BTN_LEARN_CONTINUE = "Keep learning (switch target)",
    FLAVOR_BTN_LEARN = "Learn (rep kept)",
    FLAVOR_IDENTITY_CURRENT = "Current: ",
    FLAVOR_IDENTITY_LEARNING = "Learning: ",
    FLAVOR_IDENTITY_LEARNED = "Learned: ",
    FLAVOR_IDENTITY_NOT_ACTIVE = " (not active)",
    FLAVOR_IDENTITY_PREVIEW = "Preview: ",
    FLAVOR_NEXT_TIER = "Next tier: %s (%d more)",
    FLAVOR_NEXT_TIER_PREVIEW = "Next tier preview: %s (%d more)",
    FLAVOR_MAX_TIER = "Highest tier reached.",
    FLAVOR_MAX_TIER_PREVIEW = "This path is already at its highest tier.",

    -- --------------------------------------
    -- Core training page (Spotlight)
    -- --------------------------------------
    SPOT_CORE_CHOOSE_INTRO = "|cff8c261aChoose one core spell to train|r\n|cff6b5a45The more proficiency you earn, the more effects unlock; data is shared with the Codex.|r",
    SPOT_CORE_CHOOSE_EMPTY = "No trainable spells in this path's term list.",
    SPOT_CORE_NAME = "Core Spell",
    SPOT_CORE_LEVEL = "Core Lv.%d / 50    Proficiency %d/%d",
    SPOT_CORE_DESC_EMPTY = "No description for the current core spell yet.",
    SPOT_CORE_EDIT = "Edit",
    SPOT_CORE_UNLOCK_TITLE = "Level unlocks",
    SPOT_CORE_UNLOCK_LINES = "Lv.15 · Rename core spell    %s\nLv.20 · Spotlight    %s\nLv.30 · Local sound    %s\nLv.40 · Cast effect    %s\nLv.50 · Overhead effect    %s",
    SPOT_CORE_LEVEL_UNLOCKED = "|cff3f6b2eUnlocked|r",
    SPOT_CORE_LEVEL_REMAIN = "|cff8c261a%d more levels|r",
    SPOT_CORE_ALIAS_LABEL = "Lv.15 · Rename core spell",
    SPOT_CORE_ALIAS_SAVED = "Saved",
    SPOT_CORE_ALIAS_PRINT = "Core spell name saved: %s",
    SPOT_CORE_ALIAS_CLEARED = "(cleared)",
    SPOT_CORE_RESET_CONFIRM = "Reset \"%s\"?\n\nAll proficiency for this spell will be cleared, and the core spell selection will be removed.",
    SPOT_CORE_RESET = "Reset",
    SPOT_CORE_CANCEL = "Cancel",
    SPOT_CORE_ENABLED = "On",
    SPOT_CORE_DISABLED = "Off",
    SPOT_CORE_UNLOCKED = "Locked",
    SPOT_CORE_SCOPE_GROUP = "Party / raid only",
    SPOT_CORE_SCOPE_ALL = "Everyone",
    SPOT_CORE_SOUND_RANDOM = "Random",
    SPOT_CORE_SOUND_ROW = "Lv.30 · Local sound",
    SPOT_CORE_SOUND_TOOLTIP_TITLE = "Local spotlight sound",
    SPOT_CORE_SOUND_TOOLTIP_PATH = "Place files under AzerothParallel\\Media\\sounds\\",
    SPOT_CORE_SOUND_TOOLTIP_CLICK = "Click to switch; unlocks at Lv.30",
    SPOT_CORE_HIGHLIGHT_ROW = "Lv.20 · Spotlight",
    SPOT_CORE_AURA_ROW = "Lv.40 · Cast effect",
    SPOT_CORE_HEADAURA_ROW = "Lv.50 · Overhead effect",
    SPOT_CORE_EFFECT_ROW = "Core effect",
    SPOT_CORE_SCOPE_ROW = "Trigger scope",
    SPOT_CORE_COOLDOWN_ROW = "Cooldown",
    SPOT_CORE_COOLDOWN_LIMITED = "%d min",
    SPOT_CORE_COOLDOWN_UNLIMITED = "Unlimited",
    SPOT_CORE_PREVIEW = "Preview my spotlight",
    SPOT_CORE_PREVIEW_LOCKED = "The core spell must reach Lv.20 to preview the spotlight.",
    SPOT_CORE_FALLBACK_LABEL = "Burst",
    SPOT_CORE_POS_LEFT = "Position: Top-left",
    SPOT_CORE_POS_RIGHT = "Position: Top-right",
    SPOT_CORE_RIGHT_TITLE = "Core spell & trigger",
    SPOT_CORE_RIGHT_HINT = "|cff6b5a45Once a core spell is chosen on the left page, only that spell triggers|r",
    SPOT_CORE_LIST_CUSTOM = "|cff8c261aCore spell in training|r\n\nOnly this spell will trigger:\n|cff3a2414%s|r\n\n|cff6b5a45To change it, click \"×\" on the left page to reset.|r",
    SPOT_CORE_LIST_EMPTY = "|cff6b5a45No spotlight spells configured for this class yet.|r",
    SPOT_CORE_NEED_SELECT = "Choose a core spell on the Core page first.",
    SPOT_CORE_PROF_VALUE = "\"%s\" proficiency: %d",
    SPOT_CORE_DEBUG_TOGGLED = "Spotlight debug log: %s",
    SPOT_CORE_ENGLISH_WIP = "English localization is still in development; some skill names remain in Chinese for now.",

    -- --------------------------------------
    -- Spotlight overlay and preview
    -- --------------------------------------
    SPOT_OVERLAY_HEADER = "— SPOTLIGHT —",
    SPOT_OVERLAY_UNKNOWN_NAME = "Nameless Adventurer",
    SPOT_OVERLAY_MAIN = "[%s] unleashes\n%s!",
    SPOT_OVERLAY_SLOT = "[%s]\nunleashes %s!",
    SPOT_OVERLAY_PREVIEW_TEAMMATE = "Preview ally %d",
    SPOT_OVERLAY_EGG_NAME = "Arthas",
    SPOT_OVERLAY_EGG_LABEL = "Die, father",

    -- --------------------------------------
    -- Network sharing
    -- --------------------------------------
    NETWORK_ENABLED = "RP name sharing enabled (party/raid/guild).",
    NETWORK_DISABLED = "RP name sharing disabled; no data will be sent or received.",

    -- --------------------------------------
    -- Fate: portrait tooltip and birth-trait card
    -- --------------------------------------
    FATE_PORTRAIT_TITLE = "Fate Choices",
    FATE_PORTRAIT_PENDING = "Left-click: you have unspent fate points",
    FATE_PORTRAIT_NONE = "No fate points available",
    FATE_PORTRAIT_HISTORY = "Right-click: show your fate choice history",
    FATE_TRAIT_TITLE = "Fated at Birth",
    FATE_TRAIT_INTRO1 = "You were born in Azeroth, and some things were decided before your first breath.",
    FATE_TRAIT_INTRO2 = "The dice of fate have been cast; they cannot be taken back or rolled again.",
    FATE_TRAIT_CLICK = "Click, then choose Fortune to reveal your fate.",
    FATE_BIRTH_TITLE_SECOND = "Defy Fate",
    FATE_BIRTH_INTRO_SECOND = "In the fortieth year, fate wrote another line.\nWhere will it take you this time?",
    FATE_BIRTH_ROLLING = "The dice of fate are rolling...",
    FATE_BIRTH_RESULT = "You received [%s]",
    FATE_BIRTH_EFFECT_PREFIX = "Effect: ",
    FATE_BIRTH_FORTUNE = "Fortune",
    FATE_BIRTH_DEFY = "Defy Fate",
    FATE_BIRTH_GOOD_START = "A Good Start",
    FATE_BIRTH_CRIPPLED = "I Make My Own Fate!",
    FATE_HISTORY_EMPTY = "No choice made yet.",
    FATE_HISTORY_SELECTED = "Chosen",
    FATE_ATTR_PREFIX = "Main Attribute · ",
    FATE_ATTR_MAIN = "Main Attribute",
    FATE_ATTR_EMPTY = "No attribute choice has been made in Year 8 yet.",
    FATE_ALIGN_PREFIX = "D&D Alignment: ",
    FATE_ALIGN_TITLE = "Alignment",
    FATE_ALIGN_EMPTY = "It appears on the fate radar after level 30.",
    FATE_BACK_TO_PANEL = "Back",
    FATE_HISTORY_EMPTY_PAGE = "Fate has left no trace yet.\n\nYour first choice on the road will be recorded here.",
    FATE_HISTORY_YEAR = "Year %d",
    FATE_HISTORY_CONVERSION_TITLE = "Conversion",
    FATE_HISTORY_CONVERSION_BODY = "You converted from \"%s\" to \"%s\".",
    FATE_CRISIS_FIGHT = "Fight",
    FATE_CRISIS_FIGHTING = "Fighting...",
    FATE_CRISIS_LEAVE = "Leave",
    FATE_CRISIS_WIN = "You won.",
    FATE_CRISIS_LOSE = "You lost.",

    -- --------------------------------------
    -- /AP diag output
    -- --------------------------------------
    DIAG_COPY_START = "===== Copy everything below =====",
    DIAG_COPY_END = "===== End; copy the text above =====",
    DIAG_VERSION = "AddOn version: %s",
    DIAG_CLIENT = "Client: %s (%s) / Interface %s",
    DIAG_CLIENT_UNREADABLE = "Client: unreadable",
    DIAG_CHARACTER = "Character: %s / %s(%s) / level %s",
    DIAG_PET_UNREADABLE = "Pet: unreadable",
    DIAG_PET_HAS = "Pet: yes (%s)",
    DIAG_PET_NONE = "Pet: none",
    DIAG_STATE = "State: %s / combat entry: %s",
    DIAG_IN_COMBAT = "in combat",
    DIAG_OUT_COMBAT = "out of combat",
    DIAG_ENTRY_NONE = "none",
    DIAG_ENTRY_ACTIVE = "active",
    DIAG_ENTRY_PASSIVE = "passive",
    DIAG_UNREADABLE = "unreadable",
    DIAG_UNKNOWN = "unknown",
    DIAG_SCREEN = "Screen: %sx%s / UI scale: %s",
    DIAG_ACTIONBARS = "Action bar addons: %s",
    DIAG_ACTIONBARS_NONE = "none detected (default)",
    DIAG_ALIAS = "Terminology overlay: %s",
    DIAG_FLOW = "Path data: class=%s / current=%s / preview class=%s / preview=%s",
    DIAG_FATE5 = "Fate Year 5: %s / chosen path=%s",
    DIAG_EMOTE_CARD = "Emote card: %s / 3D portrait: %s",
    DIAG_OPEN = "open",
    DIAG_CLOSED = "closed",
    DIAG_SPOT = "Spotlight: %s / Lv.40 cast effect: %s / Lv.50 overhead effect: %s",
    DIAG_NETWORK = "Network sharing: %s",
    DIAG_SCRIPT_ERRORS = "scriptErrors: %s",
    DIAG_SCRIPT_HINT = " (turn on /console scriptErrors 1 before reproducing)",
    DIAG_ON = "on",
    DIAG_OFF = "off",
    DIAG_SELECTED = "chosen",
    DIAG_NONE = "none",

    -- --------------------------------------
    -- Spotlight debug output
    -- --------------------------------------
    DEBUG_SPOT_TAG = "Spotlight Debug",
    DEBUG_SPOT_ARGS = "Event args: unit=%s arg2=%s arg3=%s arg4=%s secret3=%s",
    DEBUG_SPOT_RECEIVED = "Cast received: spellID=%s, eventName=%s, queriedName=%s",
    DEBUG_SPOT_SOLO = "Trigger scope is party/raid only; currently solo, skipping.",
    DEBUG_SPOT_CORE = "Core spell=%s, core level=%s",
    DEBUG_SPOT_MODE_CUSTOM = "custom spell=%s",
    DEBUG_SPOT_MODE_DEFAULT = "default class table",
    DEBUG_SPOT_MODE = "Mode: %s, class=%s",
    DEBUG_SPOT_CUSTOM_MISS = "Custom spell missed: set=%s, actual spell=%s",
    DEBUG_SPOT_DEFAULT_MISS = "Not in default table: class=%s, spellID=%s",
    DEBUG_SPOT_ALREADY = "Spotlight already triggered this combat; skipping.",
    DEBUG_SPOT_COOLDOWN = "On cooldown, about %d seconds left.",
    DEBUG_SPOT_YIELD = "Spotlight yielded to the 3D portrait; effects continue.",
    DEBUG_SPOT_LOW = "Core spell Lv.%d; below 20, no spotlight.",
    DEBUG_SPOT_DISABLED = "Spotlight disabled; only effects run.",

    -- --------------------------------------
    -- Soul weapon / core training locked pages
    -- --------------------------------------
    FATE_WEAPON_TITLE = "Soul Weapon",
    FATE_WEAPON_EMPTY = "Not obtained yet.\n\nWalk through Year 10, and it will appear here.",
    FATE_CORE_LOCK_TITLE = "Not Unlocked",
    FATE_CORE_LOCK_DESC = "It opens in Year 15, after you hear the core spell answer.",
    FATE_WEAPON_ACCEPT = "Accept",
    FATE_WEAPON_HOVER_TITLE = "Soul Weapon",
    FATE_WEAPON_HOVER_DESC = "You receive an old weapon suited to your path. It will answer you for the first time in Year 15.",
    FATE_CORE_ACCEPT = "I Understand",
    FATE_CORE_HOVER_TITLE = "Core Spell",
    FATE_CORE_HOVER_DESC = "Your old weapon answers, and a core spell rises in your mind.",
    FATE_RADAR_TITLE = "Attribute Radar",
    FATE_RADAR_LINE = "%s: %s",

}
