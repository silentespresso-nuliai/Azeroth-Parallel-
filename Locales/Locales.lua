-- ==========================================
-- Locales/Locales.lua: 多语言公共基础表
-- ==========================================
-- 小白说明：
--   魔兽客户端本身不能“临时加载一个 Lua 文件”，
--   所有语言文件都要写进 AzerothParallel.toc，由客户端按顺序读进来。
--   所以这里把“读文件”和“选语言”拆开：
--     1. 本文件先准备一个空书架 AP_Locales；
--     2. zhCN.lua / enUS.lua 往书架上放各自的语言表；
--     3. Core.lua 再用 GetLocale() 决定最终拿哪一本。
--   这样 Core 在任何时候都能读到正确的文本，不会出现 nil。

-- 语言书架：key 是语言代码（"zhCN" / "enUS"），value 是那张语言的文本表。
AP_Locales = AP_Locales or {}

-- 最终给所有模块使用的文本表。Core.lua 会把它换成带“自动回退”的查表对象。
-- 先占一个空表，保证在 Core 执行之前引用 AP_L 也不会报 nil。
AP_L = AP_L or {}

-- 当前客户端语言代码，方便以后在界面里显示，或者在调试时快速确认。
AP_LocaleCode = AP_LocaleCode or "enUS"
