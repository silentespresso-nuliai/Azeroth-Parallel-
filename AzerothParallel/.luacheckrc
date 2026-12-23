-- luacheck 检查配置：
-- 目标是让检查只暴露真正的语法问题和写错的全局变量，
-- 而不是把 WoW 客户端自带的 API 全当成“未定义”。
std = "lua51"
max_line_length = false

-- OnEvent 等回调的签名是客户端定的，用不上的 self / castGUID 不当作问题
unused_args = false

-- 插件自己定义的全局（可读写）：
-- AP_* 是各模块互相引用的全局表/函数，SLASH_* 是斜杠命令。
-- 以后新增 AP_XXX 全局时，记得在下面补一行，否则会被当成拼写错误报出来。
globals = {
    "SlashCmdList", "StaticPopupDialogs",
    "AP_AboutXhsLink", "AP_Alerts", "AP_Aura", "AP_BirthTraitByClass",
    "AP_BirthTraits", "AP_BirthTraitUniversal", "AP_CastBar",
    "AP_CloseDanmakuSettings", "AP_CombatEntry", "AP_CORE_UNLOCK_LEVEL", "AP_DB", "AP_DanmakuLowerBox",
    "AP_EmoteCard", "AP_EmoteSettingsPage", "AP_EmoteUI",
    "AP_EnsureBirthTrait", "AP_EnsureSecondBirthTrait", "AP_Fate",
    "AP_FateSettingsPage", "AP_FlavorData", "AP_FlavorManager",
    "AP_FlavorUI", "AP_GetBirthTrait", "AP_GetBirthTraitDurabilityBonus",
    "AP_GetBirthTraitRepBonus", "AP_GetBirthTraitSkillBonus",
    "AP_GetFateAttributeTotals", "AP_GetFateBoost", "AP_GetFateBoostDetail", "AP_GetFateIdentityTags",
    "AP_GetRaceBaseAttributes", "AP_GetSecondBirthTrait",
    "AP_GetSettingsTab", "AP_HasNeutralFaction", "AP_HeadAura",
    "AP_HideWeaponQuestCards", "AP_IsCoreUnlocked", "AP_IsCrippledTrait", "AP_IsNeutralFactionID",
    "AP_L", "AP_LocaleCode", "AP_Locales", "AP_UseEnglish", "AP_FactionText", "AP_FateText",
    "AP_MainFrame", "AP_Nameplate", "AP_Network", "AP_OptionsMinimapCheck",
    "AP_Panels", "AP_PeersSettingsPage", "AP_PeersUI",
    "AP_RefreshBirthTraitBox", "AP_RefreshCoreEffectChoice",
    "AP_RefreshCoreLock", "AP_RefreshFlavorTabLock", "AP_RefreshThemeButton",
    "AP_RefreshSecondTraitBox", "AP_RefreshWeaponQuestPanel",
    "AP_RegisterSettingsEntry", "AP_SelectSettingsTab", "AP_SelectTab",
    "AP_SetDanmakuEnabled", "AP_SetHideChatFrame", "AP_SetFatePortraitPending", "AP_SyncAlignmentTheme",
    "AP_SettingsEntryFrames", "AP_ShowBirthTraitCard",
    "AP_ShowSecondTraitCard", "AP_ShowWeaponAwakenCard",
    "AP_ShowWeaponQuestCard", "AP_Spotlight",
    "AP_SuppressSpotlightAt", "AP_SuppressSpotlightSpell",
    "AP_Tabs", "AP_Terms", "AP_Theme", "AP_ThemeButton", "AP_Themes", "AP_ApplyTheme", "AP_ApplyPortraitOffset", "AP_FateCoreLockBg", "AP_TooltipAlias",
    "AP_UpdateFatePortrait",
    "SLASH_APEMOTE1", "SLASH_AZEROTHPARALLEL1", "SLASH_AZEROTHPARALLEL2",
}

-- 魔兽世界客户端提供的全局（只读）：
-- 这里只列插件里真正用到的，以后新用到的 API 再补进来即可
read_globals = {
    -- 框架与事件
    "CreateFrame", "UIParent", "C_Timer", "hooksecurefunc",
    "GetTime", "InCombatLockdown", "LibStub",
    "GameTooltip", "InterfaceOptions_AddCategory", "Settings",
    "StaticPopup_Show", "UIErrorsFrame", "UISpecialFrames",
    "Minimap", "SetPortraitTexture",
    -- 插件/命令/聊天
    "C_AddOns", "GetAddOnMetadata", "IsAddOnLoaded",
    "RegisterAddonMessagePrefix", "SendAddonMessage",
    "SendChatMessage", "ChatTypeInfo", "DEFAULT_CHAT_FRAME",
    "DoEmote", "ACCEPT", "CANCEL",
    -- 单位与战斗
    "UnitAffectingCombat", "UnitExists", "UnitCanAttack", "UnitIsEnemy",
    "UnitIsDead", "UnitIsDeadOrGhost", "UnitIsPlayer", "UnitClass",
    "UnitRace", "UnitLevel", "UnitName", "UnitGUID", "UnitFactionGroup",
    "UnitArmor", "UnitStat", "UnitAttackPower", "UnitSpellPower", "UnitSpellHaste",
    "GetSpellBonusDamage", "GetSpellCritChance", "GetSpellBonusHealing", "GetDodgeChance",
    "UnitBuff", "C_UnitAuras",
    "IsUsableSpell", "GetShapeshiftForm", "GetManaRegen",
    "IsInGroup", "IsInRaid", "IsInGuild",
    "GetNumPartyMembers", "GetNumRaidMembers", "GetGuildInfo",
    -- 法术与技能
    "C_Spell", "C_SpellBook", "GetSpellInfo", "GetSpellTexture",
    "GetSpellCooldown", "GetSpellBookItemInfo", "IsPlayerSpell", "IsSpellKnown", "UnitAura",
    "GetProfessions", "GetProfessionInfo",
    "GetLootRollItemLink", "GetLootRollItemInfo",
    "GetMoney", "GetMoneyString",
    "UnitCastingInfo", "UnitChannelInfo",
    "GetActionInfo", "IsShiftKeyDown",
    "GetTalentInfo", "GetTalentTabInfo", "GetNumTalentTabs",
    "GetActiveTalentGroup", "GetSpecialization",
    -- 任务与地图
    "C_QuestLog", "GetQuestLogTitle",
    "GetZoneText", "GetRealZoneText", "GetRealmName",
    -- 界面与声音
    "GetScreenWidth", "GetScreenHeight", "GetCursorPosition",
    "GetCVar", "GetBuildInfo", "GetInventoryItemDurability", "GetLocale",
    "PlaySound", "PlaySoundFile", "StopSound", "SOUNDKIT",
    "RAID_CLASS_COLORS",
    -- WoW 暴露的 Lua 便捷函数
    "date", "time", "tinsert", "issecretvalue",
}
