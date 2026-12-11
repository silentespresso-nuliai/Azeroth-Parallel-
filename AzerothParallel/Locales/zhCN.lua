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
    SETTINGS_TAB_DANMAKU = "聊天弹幕",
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
    DANMAKU_SPEED_FAST = "快(5s)",
    DANMAKU_SPEED_SLOW = "慢(30s)",
    DANMAKU_SPEED_LABEL = "飞行时间 (秒)",
    DANMAKU_SIZE_SMALL = "小",
    DANMAKU_SIZE_LARGE = "大",
    DANMAKU_SIZE_LABEL = "字体大小",
    DANMAKU_TIP = "提示：调节滑块立即生效。",
    DANMAKU_UNKNOWN_AUTHOR = "未知",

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
    EMOTE_THEME_FLAME = "烈焰",
    EMOTE_THEME_MOONLIGHT = "月光",
    EMOTE_THEME_FOREST = "森林",
    EMOTE_THEME_SHADOW = "幽暗",
    EMOTE_THEME_QUEST = "任务",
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
}
