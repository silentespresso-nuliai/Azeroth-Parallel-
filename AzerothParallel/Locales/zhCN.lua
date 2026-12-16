-- ==========================================
-- Locales/zhCN.lua: 简体中文文本表
-- ==========================================
-- 只放“给玩家看的文字”，不要放数值、颜色或逻辑判断。
-- 键名统一用大写英文，注释写清楚它出现在哪个界面，方便以后补翻译。
-- 如果这里漏了某个键，Core 会先去找 enUS，再找不到就把键名原样显示。

AP_Locales = AP_Locales or {}
AP_Locales.zhCN = {
    -- --------------------------------------
    -- 主窗口标题与四个书签
    -- --------------------------------------
    ADDON_NAME = "艾泽拉斯平行宇宙",
    ADDON_TITLE = "艾泽拉斯平行宇宙 (Azeroth Parallel)",
    TAB_SETTINGS = "设定",
    TAB_SETTINGS_LABEL = "设定",
    TAB_FLAVOR = "职业流派",
    TAB_FLAVOR_LABEL = "职业\n流派",
    TAB_CORE = "核心培养",
    TAB_CORE_LABEL = "核心\n培养",
    TAB_WEAPON = "灵魂武器",
    TAB_WEAPON_LABEL = "灵魂\n武器",

    -- --------------------------------------
    -- 书页主题（设定页调试按钮）
    -- --------------------------------------
    THEME_NEUTRAL = "中立",
    THEME_GOOD = "善良",
    THEME_EVIL = "邪恶",
    THEME_BUTTON = "书页主题：%s",

    -- --------------------------------------
    -- 未解锁书签的聊天提示
    -- --------------------------------------
    HINT_FLAVOR_LOCKED = "第五年（5 级）才能选择职业流派。",
    HINT_CORE_LOCKED = "第十五年（15 级）才能开启核心培养。",

    -- --------------------------------------
    -- 设定页左页：插件介绍
    -- --------------------------------------
    ABOUT_TITLE = "艾泽拉斯平行宇宙",
    ABOUT_SUB = "Azeroth Parallel",
    ABOUT_INTRO = "一套面向角色扮演的界面扩展：把职业、天赋与技能的官方称呼，换成符合角色种族与流派背景的说法；并提供聊天弹幕、称谓典籍、表情动作、同好名录与高光特写。\n\n所有改动只发生在本地界面，不修改服务器数据。RP 名称与流派简称只通过插件消息，在同队/同团/同会且双方都安装插件的人之间共享；可在设定页的「奇遇社交」分页关闭。",
    TOGGLE_EMOTE_CARD = "开启人物微型卡片",
    TOGGLE_MODEL = "开启正面形象（施法时显示）",
    TOGGLE_DANMAKU = "开启聊天弹幕",
    TOGGLE_HIDE_CHAT = "开启关键信息提醒（隐藏聊天框）",
    VERSION = "版本：%s",
    AUTHOR = "作者：%s",

    -- --------------------------------------
    -- 复制链接小窗
    -- --------------------------------------
    COPY_TITLE = "复制链接",
    COPY_HINT = "按 Ctrl+C 复制，Esc 关闭",
    CLOSE = "关闭",
    TOOLTIP_CLICK_COPY = "点击复制链接",

    -- --------------------------------------
    -- 作者区块被改动时的软警告
    -- --------------------------------------
    BRAND_WARNING = "此副本的作者/联系方式已被修改，非原作者发布版本。原作者：怒里哀",
    BRAND_WARNING_PRINT = "检测到作者/联系方式被修改。原作者：怒里哀。",

    -- --------------------------------------
    -- 登录欢迎横幅
    -- --------------------------------------
    WELCOME_HINT = "点击人物卡或小地图上的插件图标开启",

    -- --------------------------------------
    -- 小地图按钮提示
    -- --------------------------------------
    MINIMAP_LEFT = "左键：打开主界面",
    MINIMAP_RIGHT = "右键：关闭小地图图标",
    MINIMAP_REOPEN = "可以在 插件设置 里重新开启",

    -- --------------------------------------
    -- 「界面 → 插件」设置面板
    -- --------------------------------------
    OPTIONS_TITLE = "Azeroth Parallel · 艾泽拉斯平行宇宙",
    OPTIONS_INTRO = "点击人物卡或小地图上的插件图标，即可打开插件主界面。",
    OPTIONS_CMD_OPEN = "打开主界面",
    OPTIONS_CMD_CN = "中文备用命令",
    OPTIONS_CMD_EMOTE = "开关表情动作卡片",
    OPTIONS_CMD_DIAG = "遇到报错时执行，把输出发给作者",
    OPTIONS_HELP = "如果遇到报错或界面异常，请执行 /AP diag，把整段输出复制后发给作者。联系方式见设定页。",
    OPTIONS_MINIMAP = "在小地图显示悬浮图标",

    -- --------------------------------------
    -- 斜杠命令的聊天提示
    -- --------------------------------------
    ERR_EMOTE_MODULE = "表情模块未加载。",
    ERR_CASTBAR_MODULE = "施法条模块未加载。",
    ERR_NETWORK_MODULE = "网络模块未加载。",
    ERR_SPOTLIGHT_MODULE = "高光模块未加载。",
    ERR_AURA_MODULE = "冰霜特效模块未加载。",
    ERR_FATE_MODULE = "命运模块未加载。",
    MSG_RESET_DONE = "已清空当前角色的命运抉择、出生资质、职业流派和核心培养数据。",
    MSG_BRAND_CURRENT = "当前作者区块签名：",
    MSG_BRAND_EXPECTED = "期望签名：",

    -- --------------------------------------
    -- 设定页右缘子书签
    -- --------------------------------------
    SETTINGS_TAB_FATE = "命运抉择",
    SETTINGS_TAB_DANMAKU = "聊天设定",
    SETTINGS_TAB_EMOTE = "表情动作",
    SETTINGS_TAB_PEERS = "奇遇社交",

    -- --------------------------------------
    -- 聊天弹幕分页
    -- --------------------------------------
    DANMAKU_TITLE = "聊天弹幕",
    DANMAKU_CHANNELS_TITLE = "频道过滤",
    DANMAKU_CHANNEL_SAY = "说 (/s)",
    DANMAKU_CHANNEL_YELL = "喊 (/y)",
    DANMAKU_CHANNEL_PARTY = "小队 (/p)",
    DANMAKU_CHANNEL_RAID = "团队 (/ra)",
    DANMAKU_CHANNEL_CHANNEL = "频道 (/1, /2)",
    DANMAKU_CHANNEL_WHISPER = "密语",
    DANMAKU_CHANNEL_GUILD = "公会 (/g)",
    DANMAKU_PARAMS_TITLE = "参数",
    DANMAKU_SPEED_FAST = "快(10s)",
    DANMAKU_SPEED_SLOW = "慢(35s)",
    DANMAKU_SPEED_LABEL = "飞行时间 (秒)",
    DANMAKU_SIZE_SMALL = "小",
    DANMAKU_SIZE_LARGE = "大",
    DANMAKU_SIZE_LABEL = "字体大小",
    DANMAKU_TIP = "提示：调节滑块立即生效。",
    DANMAKU_UNKNOWN_AUTHOR = "未知",

    -- --------------------------------------
    -- 关键信息悬浮窗
    -- --------------------------------------
    ALERT_TITLE = "关键信息提醒",
    ALERT_SUBTITLE = "仅隐藏聊天框时生效",
    ALERT_LOOT = "物品拾取",
    ALERT_MONEY_GAIN = "获得金币：%s",
    ALERT_MONEY_SPEND = "花费金币：%s",
    ALERT_XP = "经验",
    ALERT_HONOR = "荣誉",
    ALERT_SKILL = "技能提升",
    ALERT_PROFESSION = "商业技能",
    ALERT_ACHIEVEMENT = "成就",
    ALERT_REPUTATION = "声望",
    ALERT_APPEARANCE = "外观收藏",
    ALERT_ROLL_STARTED = "%s 开始掷骰（%d 秒）",
    ALERT_LEVEL_UP = "等级提升到 %d 级",
    ALERT_FADE_LABEL = "消失速度 (秒)",
    ALERT_FADE_FAST = "快(5.5s)",
    ALERT_FADE_SLOW = "慢(9s)",
    ALERT_PREVIEW = "预览",
    ALERT_PREVIEW_SAMPLE = "测试消息",
    ALERT_PREVIEW_LONG = "这是一条较长的测试消息，用来检查大字号时的截断效果。",

    -- --------------------------------------
    -- 奇遇社交（同好名录）分页
    -- --------------------------------------
    PEERS_TITLE = "同好名录",
    PEERS_DESC = "装了本插件、并且和你在同一个小队 / 团队 / 公会里出现过的玩家会列在这里。",
    PEERS_DESC_NOTE = "名字和流派来自对方插件的广播；仅保存在本机，不会上传。",
    PEERS_RECEIVE = "接收同好名录",
    PEERS_HINT = "可在上面的开关里快速切换同好广播。",
    PEERS_EMPTY_TITLE = "还没有同好数据。",
    PEERS_EMPTY_HINT = "和装了本插件的朋友组队、进同一个公会，登录或队伍变化后就会自动交换名字。",
    PEERS_STATUS = "已记录 %d 位同好。",

    -- --------------------------------------
    -- 表情动作设定页 / 自定义槽
    -- --------------------------------------
    EMOTE_THEME_LABEL = "卡片风格",
    EMOTE_THEME_CLASSIC = "经典",
    EMOTE_THEME_FACTION = "流派",
    EMOTE_THEME_FLAME = "烈焰",
    EMOTE_THEME_MOONLIGHT = "月光",
    EMOTE_THEME_FOREST = "森林",
    EMOTE_THEME_SHADOW = "幽暗",
    EMOTE_THEME_QUEST = "任务",
    EMOTE_THEME_TRANSPARENT = "透明",
    EMOTE_CUSTOM_EMOTE = "自定义表情 %d",
    EMOTE_CUSTOM_SAY = "自定义说话 %d",
    EMOTE_SAVE = "保存",
    EMOTE_DESC_RUN = "执行：%s",
    EMOTE_DESC_EMOTE = "表情：%s",
    EMOTE_DESC_SAY = "说：%s",
    EMOTE_CUSTOM_EMPTY = "还没有设置内容，请到「设定 → 表情动作」里填写。",
    EMOTE_CUSTOM_EMPTY_PRINT = "「%s」还没有内容，请打开 /AP →「设定」→「表情动作」填写。",

    -- --------------------------------------
    -- 表情动作卡片 / 名牌 / 属性条 / 小图标
    -- --------------------------------------
    EMOTE_BTN_PHRASES = "要说的话",
    EMOTE_BTN_PHRASES_DESC = "点开话术列表，挑一句在说话频道说出来。",
    EMOTE_BTN_RECENT = "最近常用",
    EMOTE_BTN_RECENT_DESC = "从最近用过的 10 个表情里挑一个。",
    EMOTE_BTN_HELLO = "打招呼",
    EMOTE_BTN_HELLO_DESC = "向周围的人打个招呼；右键挥手告别。",
    EMOTE_BTN_BYE = "再见",
    EMOTE_BTN_HELP = "呼救",
    EMOTE_BTN_HELP_DESC = "大声呼救；右键向周围的人道谢。",
    EMOTE_BTN_THANKS = "感谢",
    EMOTE_BTN_OOM = "魔法耗尽",
    EMOTE_BTN_OOM_DESC = "表示魔法值耗尽；右键呼叫治疗。",
    EMOTE_BTN_HEALME = "需要治疗",
    EMOTE_TOOLTIP_CLICK = "左键：%s　右键：%s",
    EMOTE_CHAT_TOGGLE = "聊天框开关",
    EMOTE_CHAT_TOGGLE_DESC = "点击切换聊天框的显示与隐藏，和设定页的开关效果相同。",
    EMOTE_CHAT_HIDDEN = "当前：聊天框已隐藏",
    EMOTE_CHAT_SHOWN = "当前：聊天框显示中",
    EMOTE_CHAT_MSG_HIDDEN = "聊天框已隐藏，输入框仍然可用。",
    EMOTE_CHAT_MSG_SHOWN = "聊天框已恢复显示。",
    EMOTE_ADVENTURER = "冒险者",
    EMOTE_DRAG_HINT = "Shift + 拖动这里",
    EMOTE_STAT_STR = "力量",
    EMOTE_STAT_AGI = "敏捷",
    EMOTE_STAT_INT = "智力",
    EMOTE_STAT_SPI = "精神",
    EMOTE_STAT_MANA = "回蓝",
    EMOTE_STAT_ARMOR = "护甲",
    EMOTE_STAT_DURA = "耐久",
    EMOTE_STAT_MANA_DESC = "每秒自动回复的法力。",
    EMOTE_STAT_ARMOR_DESC = "当前有效护甲。",
    EMOTE_STAT_DURA_DESC = "已装备物品的平均剩余耐久度。",
    EMOTE_MINI_CORE = "核心奥义：打开核心页",
    EMOTE_MINI_CORE_LOCKED = "核心奥义：打开核心页（第十五年后）",
    EMOTE_MINI_WEAPON = "灵魂武器：打开武器页",
    EMOTE_MINI_WEAPON_LOCKED = "灵魂武器：打开武器页（第十年后）",
    EMOTE_MINI_FACTION = "流派：打开职业流派页",
    EMOTE_MINI_FACTION_LOCKED = "流派：选择流派后开放",
    EMOTE_MINI_STATS = "属性：显示 / 隐藏属性条",
    EMOTE_MINI_EMOTES = "表情动作：打开 / 关闭下面的表情动作卡",
    EMOTE_MINI_MAIN = "主界面：打开 / 关闭 /AP 面板（默认设定页）",
    EMOTE_PRINT_WEAPON_LOCKED = "第十年得到旧武器后才能打开这一页。",
    EMOTE_PRINT_CORE_LOCKED = "第十五年解锁核心技能后才能打开这一页。",
    EMOTE_SLASH_INVALID = "无法执行：%s。自定义栏只支持 /表情 类命令，例如 /moon、/dance。",

    -- --------------------------------------
    -- 内置表情的显示名（最近常用 / 手动表情）
    -- --------------------------------------
    EMOTE_NAME_JOKE = "讲笑话",
    EMOTE_NAME_LAUGH = "大笑",
    EMOTE_NAME_DANCE = "跳舞",
    EMOTE_NAME_CHEER = "欢呼",
    EMOTE_NAME_FLEX = "秀肌肉",
    EMOTE_NAME_ROAR = "咆哮",
    EMOTE_NAME_TRAIN = "火车",
    EMOTE_NAME_BOW = "鞠躬",
    EMOTE_NAME_SALUTE = "敬礼",
    EMOTE_NAME_KISS = "飞吻",
    EMOTE_NAME_CRY = "哭泣",
    EMOTE_NAME_FLIRT = "调情",
    EMOTE_NAME_PITY = "同情",
    EMOTE_NAME_SLEEP = "睡觉",
    EMOTE_NAME_SIT = "坐下",
    EMOTE_NAME_STAND = "站起",
    EMOTE_NAME_WAVE = "挥手",
    EMOTE_NAME_HI = "嗨",
    EMOTE_NAME_GREET = "问候",
    EMOTE_NAME_SMILE = "微笑",
    EMOTE_NAME_SHY = "害羞",
    EMOTE_NAME_TIRED = "疲惫",
    EMOTE_NAME_YAWN = "打哈欠",
    EMOTE_NAME_SIGH = "叹气",
    EMOTE_NAME_LOL = "大笑",
    EMOTE_NAME_GRIN = "咧嘴笑",
    EMOTE_NAME_ROFL = "笑翻",
    EMOTE_NAME_SILLY = "傻笑",
    EMOTE_NAME_MOON = "月亮",
    EMOTE_NAME_POINT = "指",
    EMOTE_NAME_TALK = "交谈",
    EMOTE_NAME_CHICKEN = "小鸡",
    EMOTE_NAME_RUDE = "粗鲁",
    EMOTE_NAME_SPIT = "吐口水",
    EMOTE_NAME_CONGRATULATE = "祝贺",
    EMOTE_NAME_HUG = "拥抱",
    EMOTE_NAME_WELCOME = "欢迎",
    EMOTE_NAME_FAREWELL = "告别",
    EMOTE_NAME_NO = "不",
    EMOTE_NAME_YES = "是",
    EMOTE_NAME_WAIT = "等待",
    EMOTE_NAME_BECKON = "招手",
    EMOTE_NAME_CALM = "冷静",
    EMOTE_NAME_INSULT = "辱骂",
    EMOTE_NAME_MERCY = "求饶",
    EMOTE_NAME_SHOO = "驱赶",
    EMOTE_NAME_SLAP = "耳光",
    EMOTE_NAME_STARE = "凝视",
    EMOTE_NAME_THREATEN = "威胁",
    EMOTE_NAME_VETO = "否决",
    EMOTE_NAME_VIOLIN = "拉小提琴",
    EMOTE_NAME_BOAST = "吹嘘",
    EMOTE_NAME_BORED = "无聊",
    EMOTE_NAME_COMFORT = "安慰",
    EMOTE_NAME_CONFUSED = "困惑",
    EMOTE_NAME_COUGH = "咳嗽",
    EMOTE_NAME_CURTSEY = "屈膝礼",
    EMOTE_NAME_DROOL = "流口水",
    EMOTE_NAME_FLEE = "逃跑",
    EMOTE_NAME_GLOAT = "幸灾乐祸",
    EMOTE_NAME_GROAN = "呻吟",
    EMOTE_NAME_GROVEL = "卑躬屈膝",
    EMOTE_NAME_HUNGRY = "饥饿",
    EMOTE_NAME_MOAN = "哀叹",
    EMOTE_NAME_MOURN = "哀悼",
    EMOTE_NAME_PLEAD = "恳求",
    EMOTE_NAME_SHOUT = "喊叫",
    EMOTE_NAME_SHRUG = "耸肩",
    EMOTE_NAME_SMACK = "咂嘴",
    EMOTE_NAME_SURPRISED = "惊讶",
    EMOTE_NAME_TAP = "轻敲",
    EMOTE_NAME_TEASE = "逗弄",
    EMOTE_NAME_TOAST = "干杯",
    EMOTE_NAME_THIRSTY = "口渴",
    EMOTE_NAME_VICTORY = "胜利",
    EMOTE_NAME_APOLOGIZE = "道歉",
    EMOTE_NAME_EXCUSE = "借口",
    EMOTE_NAME_OFFER = "提供",

    -- --------------------------------------
    -- 职业流派：聊天提示与履历
    -- --------------------------------------
    FLAVOR_MSG_CRIPPLED = "天残只能选择中立流派。",
    FLAVOR_MSG_LEARN_START = "你开始兼修 %s：称谓、核心、专武保持原流派；%s 的声望不会清零，成长加倍。",
    FLAVOR_MSG_LEARN_SHORT = "你开始兼修 %s",
    FLAVOR_HISTORY_LEARN = "兼修了 %s",
    FLAVOR_MSG_CONVERT = "你已转投 %s，目标流派声望已清零。",
    FLAVOR_MSG_CONVERT_SHORT = "你已转投 %s",
    FLAVOR_HISTORY_CONVERT = "转投了 %s",
    FLAVOR_MSG_ARTIFACT_BROKEN = "神器已破碎，做任务修复前无法获得声望。",
    FLAVOR_MSG_REP_GAIN = "你获得了 %d 点 [%s] 声望。",
    FLAVOR_MSG_REP_GAIN_NOTIFY = "你获得了 %d 点 [%s] 声望",
    FLAVOR_MSG_TITLE_UP = "你的 [%s] 头衔已变更为：",
    FLAVOR_MSG_TITLE_UP_SHORT = "[%s] 头衔提升：%s",
    FLAVOR_HISTORY_TITLE_CHANGE = "头衔变更为 %s",
    FLAVOR_MSG_PROF_UP = "熟练度提升：%s  %d/%d",
    FLAVOR_HISTORY_QUEST = "完成任务：%s",
    FLAVOR_HISTORY_ZONE = "抵达了 %s",
    FLAVOR_UNKNOWN_QUEST = "未知任务",
    FLAVOR_UNKNOWN = "未知",

    -- --------------------------------------
    -- 职业流派：转投 / 兼修确认框
    -- --------------------------------------
    FLAVOR_CONFIRM_CONVERT = "确定要转投 |cffffd700%s|r 吗？\n\n目标流派的声望将会清零（你当前流派的声望不受影响）。\n|cff888888提示：本职业任意一个流派达到崇拜后，转投会变成「兼修」：称谓、核心、专武和命运抉择都不变，只提升目标流派声望且不清零。|r\n第五年之后的命运抉择会全部返还，需要重新选择；灵魂武器会保留。",
    FLAVOR_CONFIRM_LEARN = "确定要兼修 |cffffd700%s|r 吗？\n\n你仍属于原来的满级流派：称谓、核心技能、专武和命运抉择都保持不变。\n本次只会开启该流派的声望培养：目标流派声望不会清零，成长加倍。\n之后可在「核心奥义」页选择该流派的特效来源。",
    FLAVOR_CONFIRM_HERETIC = "|cffff2020异类！|r\n\n你做出了一个非同常人的选择。\n你在该流派的熟练度以及声望成长将会更加困难，确定吗？\n\n|cff888888（转投后，目标流派声望会清零；第五年之后的命运抉择会全部返还，灵魂武器会保留）\n提示：本职业任意一个流派达到崇拜后，转投会变成「兼修」：称谓/核心/专武不变，只提升目标流派声望且不清零。|r\n\n|cffffd700%s|r",
    FLAVOR_CONFIRM_HERETIC_LEARN = "|cffff2020异类！|r\n\n你做出了一个非同常人的选择。\n你在该流派的熟练度以及声望成长将会更加困难，确定吗？\n\n|cff888888（你仍属于原来的满级流派：称谓、核心、专武、命运不变；只开启目标流派声望，不清零。异类成长减半，但兼修加倍，正好抵消。之后可在「核心奥义」页选择该流派的特效来源。）|r\n\n|cffffd700%s|r",
    FLAVOR_CONFIRM_OK = "我确定",

    -- --------------------------------------
    -- 职业流派：按钮、称谓典籍与标题
    -- --------------------------------------
    FLAVOR_HISTORY_LABEL = "最近履历：",
    FLAVOR_BTN_CONVERT_OLD = "转化流派 (声望清零)",
    FLAVOR_SPELLBOOK = "称谓典籍",
    FLAVOR_INTRO = "流派介绍",
    FLAVOR_APPLY_ALIAS = "应用到技能名",
    FLAVOR_FORMULA = "= 角色等级 × 5",
    FLAVOR_EMPTY_TERMS = "该流派暂时没有词条。",
    FLAVOR_EMPTY_TERMS_LONG = "该流派暂时没有词条。\n词条库按“职业 → 流派”整理，其他职业会陆续补上。",
    FLAVOR_RANK_NOVICE = "见习",
    FLAVOR_RANK_ADEPT = "熟手",
    FLAVOR_RANK_EXPERT = "精通",
    FLAVOR_RANK_MASTER = "大师",
    FLAVOR_RANK_GRANDMASTER = "宗师",
    FLAVOR_HIDE_LEARNED_ON = "隐藏未学：开",
    FLAVOR_HIDE_LEARNED_OFF = "隐藏未学：关",
    FLAVOR_COL_ALIAS = "称谓",
    FLAVOR_COL_OFFICIAL = "官方",
    FLAVOR_COL_PROF = "熟练度",
    FLAVOR_COL_TIER = "阶位",
    FLAVOR_NO_NOTE = "尚未留下称谓之语。",
    FLAVOR_OFFICIAL_PREFIX = "官方：",
    FLAVOR_RANK_MAX = "已达宗师",
    FLAVOR_RANK_NEXT = "再积累 %d 点升到「%s」",
    FLAVOR_GO_CORE = "前往核心培养",
    FLAVOR_GO_CORE_WITH = "核心培养：%s →",
    FLAVOR_AURA_PREVIEW = "特效预览",
    FLAVOR_CURRENT_TIER = "当前阶位",
    FLAVOR_HIDE_RANK_FRAME = "隐藏头衔框边",
    FLAVOR_TALENT_FALLBACK = "天赋",
    FLAVOR_TOOLTIP_BOOST_TITLE = "命运加速",
    FLAVOR_REP_LABEL = "流派声望 ",
    FLAVOR_CORE_LABEL = "核心修炼 ",
    FLAVOR_TALENT_PREFIX = "天赋·",
    FLAVOR_FATE_BOOST = "抉择与奇遇 ",
    FLAVOR_STATE_LEARNING = "（兼修中）",
    FLAVOR_STATE_BETRAYED = "（叛逃中）",
    FLAVOR_STATE_PREVIEW = "（预览中）",
    FLAVOR_TIER_TITLE = "第 %s 阶 · %s",
    FLAVOR_EXALTED = "崇拜",
    FLAVOR_CLASS_NOTICE = "|cff8c261a你的职业「%s」的流派设定仍在撰写中|r\n|cff6b5a45当前展示德鲁伊示例，后续版本会补齐。|r",
    FLAVOR_NO_DATA = "暂无数据。",
    FLAVOR_SPELLBOOK_TITLE = "%s · 称谓典籍",
    FLAVOR_LEARNED_COUNT = "已修习 %d / %d",
    FLAVOR_EMPTY_LEARNED = "还没有修习任何称谓。\n在战斗中使用技能可以积累熟练度。",
    FLAVOR_EMPTY_HISTORY = "暂无履历，去冒险吧。",
    FLAVOR_BTN_LEARN_SHORT = "兼修流派",
    FLAVOR_BTN_CONVERT_SHORT = "转投流派",
    FLAVOR_BTN_LEARN_CONTINUE = "继续兼修 (切换目标)",
    FLAVOR_BTN_LEARN = "兼修流派 (声望保留)",
    FLAVOR_IDENTITY_CURRENT = "当前身份：",
    FLAVOR_IDENTITY_LEARNING = "兼修中：",
    FLAVOR_IDENTITY_LEARNED = "已兼修：",
    FLAVOR_IDENTITY_NOT_ACTIVE = "（未在当前培养）",
    FLAVOR_IDENTITY_PREVIEW = "预览：",
    FLAVOR_NEXT_TIER = "下一阶级：%s (还需 %d)",
    FLAVOR_NEXT_TIER_PREVIEW = "预览下一阶级：%s (还需 %d)",
    FLAVOR_MAX_TIER = "已到达最高阶级。",
    FLAVOR_MAX_TIER_PREVIEW = "该流派已达最高阶级。",

    -- --------------------------------------
    -- 核心培养页（Spotlight）
    -- --------------------------------------
    SPOT_CORE_CHOOSE_INTRO = "|cff8c261a选择一个核心技能长期培养|r\n|cff6b5a45熟练度越高，高光解锁的功能越多；数据与「称谓典籍」共用。|r",
    SPOT_CORE_CHOOSE_EMPTY = "当前流派的词条里没有可培养的技能。",
    SPOT_CORE_NAME = "核心技能",
    SPOT_CORE_LEVEL = "核心 Lv.%d / 60    熟练度 %d/%d",
    SPOT_CORE_DESC_EMPTY = "还没有对当前核心技能进行描述。",
    SPOT_CORE_EDIT = "改",
    SPOT_CORE_UNLOCK_TITLE = "等级解锁",
    SPOT_CORE_UNLOCK_LINES = "15 级 · 修改核心技能名字    %s\n20 级 · 高光时刻    %s\n30 级 · 本地音效    %s\n40 级 · 施放特效    %s\n50 级 · 头顶特效    %s\n60 级 · 奥义动画    %s",
    SPOT_CORE_LEVEL_UNLOCKED = "|cff3f6b2e已解锁|r",
    SPOT_CORE_LEVEL_REMAIN = "|cff8c261a还需 %d 级|r",
    SPOT_CORE_ALIAS_LABEL = "15 级 · 修改核心技能名字",
    SPOT_CORE_ALIAS_SAVED = "已保存",
    SPOT_CORE_ALIAS_PRINT = "核心技能名字已保存：%s",
    SPOT_CORE_ALIAS_CLEARED = "（已清除）",
    SPOT_CORE_RESET_CONFIRM = "确定重练「%s」吗？\n\n该技能的熟练度会全部清零，核心技能选择也会解除。",
    SPOT_CORE_RESET = "重练",
    SPOT_CORE_CANCEL = "取消",
    SPOT_CORE_ENABLED = "已开启",
    SPOT_CORE_DISABLED = "已关闭",
    SPOT_CORE_UNLOCKED = "未解锁",
    SPOT_CORE_SCOPE_GROUP = "仅组队 / 团队",
    SPOT_CORE_SCOPE_ALL = "所有人",
    SPOT_CORE_SOUND_RANDOM = "随机",
    SPOT_CORE_SOUND_ROW = "30 级 · 本地音效",
    SPOT_CORE_SOUND_TOOLTIP_TITLE = "本地高光音效",
    SPOT_CORE_SOUND_TOOLTIP_PATH = "文件放在 AzerothParallel\\Media\\sounds\\ 下",
    SPOT_CORE_SOUND_TOOLTIP_CLICK = "点击切换；30 级解锁",
    SPOT_CORE_HIGHLIGHT_ROW = "20 级 · 高光时刻",
    SPOT_CORE_AURA_ROW = "40 级 · 施放特效",
    SPOT_CORE_HEADAURA_ROW = "50 级 · 头顶特效",
    SPOT_CORE_ART_ROW = "60 级 · 奥义动画",
    SPOT_CORE_EFFECT_ROW = "核心特效",
    SPOT_CORE_SCOPE_ROW = "触发范围",
    SPOT_CORE_COOLDOWN_ROW = "释放间隔",
    SPOT_CORE_COOLDOWN_LIMITED = "%d 分钟",
    SPOT_CORE_COOLDOWN_UNLIMITED = "无限制",
    SPOT_CORE_PREVIEW = "试放我的高光",
    SPOT_CORE_PREVIEW_LOCKED = "核心技能到 20 级才能试放高光。",
    SPOT_CORE_FALLBACK_LABEL = "爆发",
    SPOT_CORE_POS_LEFT = "位置：左上",
    SPOT_CORE_POS_RIGHT = "位置：右上",
    SPOT_CORE_RIGHT_TITLE = "核心技能与触发",
    SPOT_CORE_RIGHT_HINT = "|cff6b5a45左页选定核心技能后，只会响应那一个技能|r",
    SPOT_CORE_LIST_CUSTOM = "|cff8c261a核心技能培养中|r\n\n只会响应这一个技能：\n|cff3a2414%s|r\n\n|cff6b5a45想换技能，请在左页点「×」重练。|r",
    SPOT_CORE_LIST_EMPTY = "|cff6b5a45当前职业还没有配置高光技能。|r",
    SPOT_CORE_NEED_SELECT = "请先在「核心奥义」左页选择一个核心技能。",
    SPOT_CORE_PROF_VALUE = "「%s」熟练度：%d",
    SPOT_CORE_DEBUG_TOGGLED = "高光调试日志：%s",
    SPOT_CORE_ENGLISH_WIP = "英文版仍在开发中，部分技能名暂为中文。",

    -- --------------------------------------
    -- 高光覆盖层与试放
    -- --------------------------------------
    SPOT_OVERLAY_HEADER = "—— 高 光 时 刻 ——",
    SPOT_OVERLAY_UNKNOWN_NAME = "无名冒险者",
    SPOT_OVERLAY_MAIN = "【%s】开启了\n%s！",
    SPOT_OVERLAY_SLOT = "【%s】\n开启了 %s！",
    SPOT_OVERLAY_PREVIEW_TEAMMATE = "试放队友 %d",
    SPOT_OVERLAY_EGG_NAME = "阿尔萨斯",
    SPOT_OVERLAY_EGG_LABEL = "去死吧，父亲",

    -- --------------------------------------
    -- 网络互通
    -- --------------------------------------
    NETWORK_ENABLED = "姓名版互通已开启（小队/团队/公会）。",
    NETWORK_DISABLED = "姓名版互通已关闭，不再发送或接收数据。",

    -- --------------------------------------
    -- 命运抉择：头像提示与命中注定卡片
    -- --------------------------------------
    FATE_PORTRAIT_TITLE = "命运抉择",
    FATE_PORTRAIT_PENDING = "左键：你有尚未抉择的命运点数",
    FATE_PORTRAIT_NONE = "当前没有待选的命运点数",
    FATE_PORTRAIT_HISTORY = "右键：显示你的命运抉择履历",
    FATE_TRAIT_TITLE = "命中注定",
    FATE_TRAIT_INTRO1 = "你降生在艾泽拉斯，有些东西自你出生起便已注定。",
    FATE_TRAIT_INTRO2 = "命运的骰子已经掷下，不可撤销，无法重来。",
    FATE_TRAIT_CLICK = "点击后按「算命」掀开命运。",
    FATE_BIRTH_TITLE_SECOND = "逆天改命",
    FATE_BIRTH_INTRO_SECOND = "第四十年，命运又写下了一行字。\n这一次，它会把你带向哪里？",
    FATE_BIRTH_ROLLING = "命运正在掷下……",
    FATE_BIRTH_RESULT = "你获得了【%s】",
    FATE_BIRTH_EFFECT_PREFIX = "效果：",
    FATE_BIRTH_FORTUNE = "算命",
    FATE_BIRTH_DEFY = "逆天改命",
    FATE_BIRTH_GOOD_START = "好的开始",
    FATE_BIRTH_CRIPPLED = "我命由我不由天！",
    FATE_HISTORY_EMPTY = "尚未做出抉择。",
    FATE_HISTORY_SELECTED = "已选择",
    FATE_ATTR_PREFIX = "主属性 · ",
    FATE_ATTR_MAIN = "主属性",
    FATE_ATTR_EMPTY = "第八年还没有做出属性抉择。",
    FATE_ALIGN_PREFIX = "D&D阵营：",
    FATE_ALIGN_TITLE = "阵营",
    FATE_ALIGN_EMPTY = "30 级后才会在命运雷达上显现。",
    FATE_BACK_TO_PANEL = "回到人物面板",
    FATE_HISTORY_EMPTY_PAGE = "命运尚未留下痕迹。\n\n当你在旅途中做出第一次抉择，它会被记在这里。",
    FATE_HISTORY_YEAR = "第 %d 年",
    FATE_HISTORY_CONVERSION_TITLE = "转投",
    FATE_HISTORY_CONVERSION_BODY = "你从「%s」转投「%s」。",
    FATE_CRISIS_FIGHT = "战斗",
    FATE_CRISIS_FIGHTING = "战斗中…",
    FATE_CRISIS_LEAVE = "离开",
    FATE_CRISIS_WIN = "你赢了。",
    FATE_CRISIS_LOSE = "你输了。",

    -- --------------------------------------
    -- /AP diag 诊断输出
    -- --------------------------------------
    DIAG_COPY_START = "===== 以下内容可整段复制 =====",
    DIAG_COPY_END = "===== 结束，可复制以上内容 =====",
    DIAG_VERSION = "插件版本：%s",
    DIAG_CLIENT = "客户端：%s (%s) / Interface %s",
    DIAG_CLIENT_UNREADABLE = "客户端：无法读取",
    DIAG_CHARACTER = "角色：%s / %s(%s) / %s 级",
    DIAG_PET_UNREADABLE = "宠物：无法读取",
    DIAG_PET_HAS = "宠物：有（%s）",
    DIAG_PET_NONE = "宠物：无",
    DIAG_STATE = "当前状态：%s / 进战判定：%s",
    DIAG_IN_COMBAT = "战斗中",
    DIAG_OUT_COMBAT = "脱战",
    DIAG_ENTRY_NONE = "无",
    DIAG_ENTRY_ACTIVE = "主动",
    DIAG_ENTRY_PASSIVE = "被动",
    DIAG_UNREADABLE = "无法读取",
    DIAG_UNKNOWN = "未知",
    DIAG_SCREEN = "屏幕：%sx%s / UI 缩放：%s",
    DIAG_ACTIONBARS = "动作条插件：%s",
    DIAG_ACTIONBARS_NONE = "未检测到（原生）",
    DIAG_ALIAS = "称谓覆盖：%s",
    DIAG_FLOW = "流派数据：职业=%s / 当前=%s / 预览职业=%s / 预览=%s",
    DIAG_FATE5 = "命运第五年：%s / 已确定流派=%s",
    DIAG_EMOTE_CARD = "表情卡：%s / 3D 正面形象：%s",
    DIAG_OPEN = "打开",
    DIAG_CLOSED = "关闭",
    DIAG_SPOT = "高光总开关：%s / 40 级施放特效：%s / 50 级头顶特效：%s",
    DIAG_NETWORK = "网络互通：%s",
    DIAG_SCRIPT_ERRORS = "错误显示 scriptErrors：%s",
    DIAG_SCRIPT_HINT = "（复现前建议 /console scriptErrors 1）",
    DIAG_ON = "开启",
    DIAG_OFF = "关闭",
    DIAG_SELECTED = "已选择",
    DIAG_NONE = "无",

    -- --------------------------------------
    -- Spotlight 调试输出
    -- --------------------------------------
    DEBUG_SPOT_TAG = "高光调试",
    DEBUG_SPOT_ARGS = "事件参数类型：unit=%s arg2=%s arg3=%s arg4=%s secret3=%s",
    DEBUG_SPOT_RECEIVED = "收到施法：spellID=%s，事件名=%s，查询名=%s",
    DEBUG_SPOT_SOLO = "触发范围是“仅组队/团队”，当前是单人，整次触发跳过",
    DEBUG_SPOT_CORE = "核心技能=%s，核心等级=%s",
    DEBUG_SPOT_MODE_CUSTOM = "自定义大招=%s",
    DEBUG_SPOT_MODE_DEFAULT = "默认职业表",
    DEBUG_SPOT_MODE = "当前模式：%s，职业=%s",
    DEBUG_SPOT_CUSTOM_MISS = "自定义大招未命中：设置=%s，实际技能名=%s",
    DEBUG_SPOT_DEFAULT_MISS = "未命中默认表：职业=%s，spellID=%s",
    DEBUG_SPOT_ALREADY = "本场战斗已经触发过高光，本次跳过",
    DEBUG_SPOT_COOLDOWN = "触发间隔中，剩余约 %d 秒",
    DEBUG_SPOT_YIELD = "本次高光让位给正面形象，特效继续",
    DEBUG_SPOT_LOW = "核心技能 Lv.%d，未到 20 级，本次不弹高光",
    DEBUG_SPOT_DISABLED = "高光总开关已关闭，本次只走特效，不弹高光",

    -- --------------------------------------
    -- 灵魂武器 / 核心培养未解锁页
    -- --------------------------------------
    FATE_WEAPON_TITLE = "灵魂武器",
    FATE_WEAPON_EMPTY = "尚未获得。\n\n当你走过第十年，它会在这里显现。",
    FATE_CORE_LOCK_TITLE = "尚未解锁",
    FATE_CORE_LOCK_DESC = "第十五年，听见核心技能的回应后，这里才会开启。",
    FATE_WEAPON_ACCEPT = "收下",
    FATE_WEAPON_HOVER_TITLE = "灵魂武器",
    FATE_WEAPON_HOVER_DESC = "你得到了一件顺手的旧武器。它在第十五年会第一次回应你。",
    FATE_CORE_ACCEPT = "我明白了",
    FATE_CORE_HOVER_TITLE = "核心技能",
    FATE_CORE_HOVER_DESC = "旧武器第一次回应你，一个核心技能在你心中浮现。",
    FATE_RADAR_TITLE = "属性雷达",
    FATE_RADAR_LINE = "%s：%s",

}
