## 1.0.0-beta.20.1

### 身份通报 🪪

- 表情卡第一行第二个图标改为「身份通报」：点一下向周围的人介绍自己，自动报出设定页右侧展示的资质（命中注定、抉择、主属性称号、阵营称号、逆天改命）和你的 RP 名字。
- 第一次点击发送身份介绍，5 秒内再点一次只报四维（幸运、魅力、勇猛、狡诈）。
- 原来的「最近常用」记录功能已移除。

### 属性卡可自选 🎛️

- 力量、敏捷、智力、精神、耐久固定显示。
- 在 设定 → 表情动作 下方的「属性卡显示」里，可从 回蓝、护甲、攻强、法强、法爆、急速、治疗、闪避 中勾选两项，显示在属性卡倒数第三、倒数第二格；最多勾选两项，默认回蓝 + 护甲。

### 更多便利 🖱️

- 姓名卡片下方的小图标首位新增聊天框开关：睁眼表示聊天框显示中，暗眼表示已隐藏；在透明主题以外的主题显示（透明主题仍使用左侧悬浮眼睛按钮）。
- 关键信息提醒与聊天弹幕的字体大小现在分开设置：在 聊天设定 下方的「关键信息提醒」区域新增字体大小滑条。
- 表情动作的自定义说话槽不再预填内容，默认为空白，由你自己填写。

---

### Identity Report 🪪

- The second icon on the first row of the emote card is now "Identity Report": click to introduce yourself to those around you, automatically reporting the traits listed on the right side of the Settings page (Birth Trait, choices, main attribute title, alignment title, Second Birth Trait) and your RP name.
- The first click sends your identity introduction; clicking again within 5 seconds reports only your four attributes (Luck, Charm, Bravery, Cunning).
- The former "Recent" feature has been removed.

### Customizable Stat Bar 🎛️

- Str, Agi, Int, Spi and Dur are always shown.
- Under Settings → Emotes → "Stat bar display", pick up to two from Regen, Armor, Attack Power, Spell Power, Spell Crit, Haste, Healing and Dodge; they appear in the 3rd- and 2nd-to-last cells of the stat bar. Default is Regen + Armor.

### More Convenience 🖱️

- A chat frame toggle is added as the first mini icon below the name card: an open eye means the chat frame is shown, a dim eye means hidden. It appears in every theme except the Clear theme (which keeps its floating eye button on the left).
- Critical Alerts and Chat Danmaku font sizes are now set separately: a Font size slider is added in the "Critical Alerts" area under Chat Settings.
- Custom Say slots on the emote card no longer come pre-filled; they start blank for you to fill in.

---

## 1.0.0-beta.20

### 解锁顺序调整 🔄

- 30 / 40 级解锁对调：30 级解锁「施放特效」，40 级解锁「本地音效」，核心页的等级解锁列表已同步更新。
- 兼修过其他流派时，30 级起即可切换施放特效的来源流派。

### 头顶特效重做与扩展 ✨

- 头顶特效改为在战斗中只要核心技能可用就持续显示，核心技能进入冷却或脱战时自动隐藏。
- 全职业各专精的头顶特效重新设计并明显区分：德鲁伊平衡的月牙与月光光束、野性的抓痕、守护的护盾、恢复的花环全部重做；其余职业新增烈日、闪电、旋风、潮汐、圣光十字、奥术符文、瞄准镜、巨熊掌印等图案。
- 光效粒子改为柔和星尘并带有呼吸缩放；客户端缺少光效纹理时自动回退，不再出现硬边方块。

### 施放特效与光环监视 🎇

- 施放特效的光点改为柔光星尘，环绕轨道加入前后远近纵深；新增 6 种脚下透视地面图腾，全部 46 个流派各有对应图案。
- 施放特效的监视对象可切换为「核心奥义」「已关闭」或「光环ID」。
- 选择「光环ID」后，点击「设置」或右键打开「光环监视推算规则」面板，可填写光环 ID、触发技能、持续秒数、每次触发层数、最大层数、消耗技能，以及是否刷新时间、是否一次清空全部层数。
- 内置日月之蚀、野蛮咆哮、漩涡武器、奥术冲击预设；技能可填 ID 或名称，同时识别简体与繁体技能名。
- 光环 ID 模式的施放特效会在战斗中跟随增益光环状态显示与隐藏，同一场战斗可多次出现。

### 预览与体验优化 🖱️

- 职业流派页的「特效预览」按钮显示当前专精简称，左键预览、右键切换专精；预览会同时展示施放特效、头顶特效与奥义动画。
- 核心试放时，队友与阿尔萨斯会先依次播放各自槽位的出场特写，再显示高光槽位。
- 修复重新登录后高光窗口位置回到右上角的问题，现在会保留上次的位置。
- 30 级前，职业流派页原本显示的「核心修炼」加成改为以「技能熟练度」显示，并提示它会汇入核心球池、影响以后的核心技能等级。
- 修复连续点击待选核心卡后，第三十年的四选一后续卡不出现的问题。

### 繁体客户端适配 🌍

- 台服繁体客户端（zhTW）默认使用英文界面，避免简体文字在繁体字库下显示成方块；中文客户端（zhCN 及其他非英文客户端）仍默认简体中文。
- 光环监视的施法推算规则补齐繁体技能名，繁体客户端也能正确识别日月之蚀、野蛮咆哮、漩涡武器与奥术冲击。
- 后续如制作繁体中文文本表会单独更新。

---

### Swapped Level Unlocks 🔄

- Level 30 / 40 unlocks are swapped: Cast Effect now unlocks at level 30 and Local Sound at level 40; the level unlock list on the Core page is updated to match.
- If you have dual paths, you can switch the Cast Effect source path from level 30.

### Overhead Effect Rework & Expansion ✨

- Overhead Effect now stays visible in combat while your core spell is usable, and hides automatically when the core spell goes on cooldown or you leave combat.
- Overhead effects are redesigned and clearly differentiated for every class specialization: Druid Balance's crescent and moonbeam, Feral's claw marks, Guardian's shield and Restoration's wreath are all reworked; other classes gain new motifs such as sunburst, lightning, vortex, tide, holy cross, arcane rune, scope and bear paw.
- Light particles now use soft starlight with breathing scale; missing client textures fall back automatically, so hard-edged squares no longer appear.

### Cast Effect & Aura Monitoring 🎇

- Cast Effect particles now use soft starlight, and orbits have front-to-back depth; six perspective ground totems are added, with a matching pattern for each of the 46 class paths.
- Cast Effect can now monitor "Core Spell", "Off" or "Aura ID".
- After choosing "Aura ID", click "Set" or right-click to open the "Aura Monitor Inference Rules" panel, where you can set the aura ID, trigger spells, duration, stacks per trigger, max stacks, consume spells, and whether a retrigger refreshes the duration or a consume spell clears all stacks.
- Built-in presets include Eclipse, Savage Roar, Maelstrom Weapon and Arcane Blast; spells can be entered by ID or name, and both Simplified and Traditional Chinese names are supported.
- In Aura ID mode, Cast Effect follows the buff's state in combat and can appear multiple times in the same fight.

### Preview & Quality of Life 🖱️

- The "Preview" button on the Class page shows the current specialization's short name; left-click previews and right-click switches specialization. The preview now shows Cast Effect, Overhead Effect and Core Animation together.
- During the Core test, party members and Arthas first play their own slot cut-ins, then the highlight slot appears.
- Fixed the highlight window returning to the top-right corner after relogging; it now keeps its last position.
- Below level 30, the "Core training" bonus on the Class page is shown as "Skill proficiency", with a note that it feeds the Core Pool and affects your future core spell level.
- Fixed the Year 30 four-choice card not continuing to appear after repeatedly clicking the pending Core spell card.

### Traditional Chinese Client Support 🌍

- Traditional Chinese clients (zhTW) now default to the English UI, avoiding missing-glyph boxes caused by Simplified Chinese text in the Traditional client font; zhCN and other non-English clients still default to Simplified Chinese.
- Aura inference rules now include Traditional Chinese spell names, so zhTW clients correctly track Eclipse, Savage Roar, Maelstrom Weapon and Arcane Blast.
- A dedicated Traditional Chinese text table may be added in a future update.

---

## 1.0.0-beta.19

### 核心技能新规则 🎯

- 核心技能改为角色 30 级并完成第三十年的「核心技能」解锁卡后开启；原第十五年解锁卡移到第三十年，第三十年的其他抉择仍会正常出现。
- 灵魂武器相关年份（10、20、25、35 级）和核心解锁卡在升级时会直接弹出。
- 30 级前，当前流派所有技能的熟练度会汇入「核心球池」，最多蓄满一半；第一次选定核心技能时，球池进度会转化为核心等级。
- 核心技能候选改为每个职业三个专精共九个技能，九选一；尚未学会的技能会显示但需要学会后才能选择。
- 核心等级改为独立熟练度：选定核心技能后，使用该技能可提升核心熟练度；点击「重修」可重新选择，重修后从核心 1 级重新练。选定核心后核心页移除球池并重新排版。
- 命运抉择面板的「清空全部抉择」会同时让核心技能回到尚未选择的状态。

### 英文客户端适配（测试中）🌍

- 核心技能选择、核心球池说明、核心培养页与相关提示新增英文文本。
- 核心技能支持按技能 ID 与英文名识别；欢迎英文客户端玩家反馈技能识别与显示问题。

### 注意

- 为配合新规则，首次进入新版本时，旧的核心技能选择、核心熟练度、称谓典籍熟练度以及第 15 / 30 年的旧记录会重置，需要重新积累；其他命运抉择与流派进度保留。

---

### New Core Spell Rules 🎯

- Core training now unlocks at level 30 after completing the Year 30 "Core Spell" unlock card; the old Year 15 card has moved to Year 30, and the other Year 30 choices still appear as usual.
- Soul weapon milestone years (levels 10, 20, 25, 35) and the core unlock card now pop up immediately on level-up.
- Before level 30, proficiency from all skills in your current path feeds the "Core Pool", up to half full; your first core spell choice converts the pool progress into core level.
- Core spell candidates are now nine per class (three specializations × three spells), pick one of nine; unlearned spells are shown but can only be selected after learning them.
- Core level now uses its own proficiency: casting your chosen core spell raises core proficiency; click "Retrain" to choose again, restarting from core level 1. After choosing a core spell, the pool is removed and the Core page is re-laid out.
- Clearing all fate choices now also returns your core spell to the not-yet-chosen state.

### English Client Support (Testing) 🌍

- Added English text for core spell selection, core pool explanations, the Core page and related prompts.
- Core spells can now be recognized by spell ID and English name; feedback from English clients on spell detection and display is welcome.

### Note

- To match the new rules, the first launch after updating resets your old core spell choice, core proficiency, Codex proficiency and old Year 15 / 30 records; you will need to build them up again. Other fate choices and path progress are kept.

---

## 1.0.0-beta.18

### 新增：60 级「奥义动画」✨

核心技能满熟练度（300 点）解锁 60 级「奥义动画」，九大职业各有专属序列帧动画：

- 触发核心技能时，先在自己的高光窗口固定位置播放职业奥义动画（约 1.8 秒），随后在同一位置衔接高光面板。
- 动画只显示本职业自己的图，不会串到其他职业；未到 60 级或关闭开关时直接显示原来的高光面板。
- 核心培养页右页新增「60 级 · 奥义动画」开关，可单独关闭。
- `/AP admin` 调试身份下所有流派视为满级，并可预览对应职业动画。

### 优化：试放全部效果与音效归属

- 「试放我的高光」不再检查核心等级，不管是否解锁都会完整演示高光面板、音效、40 级施放特效、50 级头顶特效与 60 级奥义动画，方便提前看到目标效果。
- 30 级本地音效只属于自己：试放中的队友槽位和彩蛋不再重复播放，队友施放大招也只看到自己的画面。
- 奥义动画播放时，本地音效随动画一起响；没有动画时才跟高光面板一起响。
- 高光面板的速度线更粗、更长、停留更久，试放与位置按钮略微下移。

### 体积与素材

- 九职业奥义动画全部使用 BLP2（DXT5 + mipmap）压缩：图集目录从 88MB 降到约 14MB，插件整体体积明显减小（术士保留 2048×1024 高清，其余 1024²）。
- 所有动画都裁掉了左上角 AI 小标和底部 Dreamina 水印。

---

### New: Level 60 "Core Animation" ✨

Reaching full proficiency (300 points) on your core spell unlocks the level 60 Core Animation, with a unique sprite-sheet animation for all nine classes:

- When your core skill triggers, its class animation plays in your fixed spotlight position (~1.8s), then transitions into the spotlight panel at the same spot.
- Only your own class animation is shown; below level 60 or with the switch off, the original spotlight panel appears directly.
- A new "Lv.60 · Core animation" toggle on the Core page can turn it off separately.
- With `/AP admin`, every path counts as level 60 and can preview its class animation.

### Improved: Full spotlight preview & local sound ownership

- "Preview my spotlight" no longer checks core level: it demonstrates the spotlight panel, sound, level 40 cast effect, level 50 overhead effect and level 60 Core Animation together.
- The level 30 local sound belongs to you alone: teammate slots and the easter egg in preview no longer replay it, and party members' triggers never play your local sound.
- The local sound now plays together with the animation when one is shown, and with the spotlight panel only when no animation is available.
- Spotlight speed lines are thicker, longer and linger a little longer; preview and position buttons sit slightly lower.

### Size & assets

- All nine class animations are compressed as BLP2 (DXT5 + mipmaps): the spotlight folder shrinks from 88MB to about 14MB, greatly reducing the addon size (Warlock keeps 2048×1024 for sharpness; the others use 1024²).
- Top-left AI badges and bottom Dreamina watermarks are cropped from every animation.

---

## 1.0.0-beta.17

### 新增：透明主题专属聊天框开关 👁️

透明主题下，表情卡左侧多了一枚悬浮图标，位置就在「要说的话」左边、间距与其他图标一致。

- 睁眼 = 聊天框显示中，暗眼 = 聊天框已隐藏；点击即可切换。
- 效果与「设定 → 隐藏聊天框」开关完全相同，切换后会在屏幕上方给一句提示。
- 只有透明主题会显示，切换回其他配色时自动收起。

### 优化：自定义说话槽的默认文案

新装插件时，「自定义说话 1 / 2」会预填两条插件介绍与下载指引，方便向同好推荐；内容可以随时删除或改成自己的话，删掉后不会再自动填回来。

### 修复

- 核心技能的高光与音效在同一场战斗中重复出现：开怪瞬间的判定与战斗中的短暂脱战，不会再让同一场战斗出现第二次。

---

### New: Chat frame toggle for the Clear theme 👁️

With the Clear theme, a floating icon now sits to the left of "Phrases" on the emote card, using the same spacing as the other icons.

- Open eye = chat frame visible, dark eye = chat frame hidden; click to toggle.
- Works exactly like the "Hide chat frame" toggle in Settings and shows a short on-screen message after switching.
- Only appears in the Clear theme and hides automatically when you switch to another style.

### Improved: Default text in the custom say slots

On a fresh install, "Custom say 1 / 2" now come pre-filled with a short addon intro and download hint, handy for recommending the addon to others. You can delete or replace the text at any time; deleted text will not be restored automatically.

### Fixed

- The core spell highlight and sound no longer play twice in the same fight. The combat-start check and brief mid-fight combat drops no longer grant a second chance.

---

## 1.0.0-beta.16

### 新增：全英文界面支持 🌍

英文版终于来啦！插件会自动跟随游戏客户端语言：英文客户端显示英文界面，其他客户端（包括台湾客户端）默认简体中文。

**英文化范围**：主窗口、书签、设定页及四个子页的框架文字、职业流派页、核心培养页、命运抉择界面与英文悬停、履历、雷达图、灵魂武器页、未解锁页、危机/奇遇第二窗口，以及 `/AP diag` 与 `/AP spotlog`。

**内容补齐**：46 个流派介绍全部补齐英文；命运抉择 9 职业的 1/2/5 级选项、3~45 级通用年份、28 个出生资质、危机/奇遇事件，以及 24 条表情动作预设话术均支持中英双语。

> 注：英文界面下，部分底层技能名、流派名和称谓仍可能显示中文，这是内容映射仍在完善中的限制，不是界面漏翻。

### 优化与调整

- **语言跟随客户端**：暂不提供游戏内一键切换，跟随客户端语言即可。
- **排版修复**：修复英文说明与技能列表重叠、属性标签截断等问题。
- **表情动作**：「最近常用」只收录 5 个自定义槽实际发出的内容；打招呼、呼救、魔法耗尽支持右键快捷动作。
- **界面精简**：「隐藏头衔框边」只在自己主流派时显示。

### 说明

- 称谓典籍、施法条、鼠标提示、Fate 剧情正文与奖励数值仍保持中文。

---

### New: Full English UI Support 🌍

The addon now follows your game client language automatically. English clients get the English UI; all other clients (including zhTW) default to Simplified Chinese.

**Coverage**: main window, tabs, Settings and its four sub-pages, class paths, core training, fate UI and English hover, history, radar, soul weapon page, locked pages, crisis/encounter windows, `/AP diag` and `/AP spotlog`.

**Content**: all 46 faction descriptions are translated; fate choices for all 9 classes (levels 1/2/5), common years 3–45, 28 birth traits, crisis/encounter events, and the 24 emote presets are bilingual.

> Note: Some base spell names, faction names and terminology may still appear in Chinese while content mapping is being refined. This is not a missing UI translation.

### Improvements & Adjustments

- **Language auto-detection**: the UI follows the game client; no in-game language toggle yet.
- **Layout fixes**: fixed overlapping English intro text and truncated stat labels in the Core page.
- **Emote enhancements**: "Recently Used" only records content actually sent from the 5 custom slots; Hello, Help and Out of Mana support right-click actions.
- **UI decluttering**: "Hide rank frame" only appears for your primary path.

### Notes

- Terminology codex, cast bar, tooltips, fate narrative and reward values remain Chinese.

---

## 1.0.0-beta.15.1

### 补丁

- 修复 1.0.0-beta.15 压缩流派插画与阶级框时丢失透明通道的问题：人物卡阶级框不再出现黑边，职业流派页插画不再带黑底。
- 64 张插画与阶级框改用 DXT5 重新压缩，保留透明边缘；插件体积约 33 MB。

### 同时包含 1.0.0-beta.15 的全部内容

- 九个职业、46 个流派专属插画；三套书页外观；灵魂武器任务卡片；「最近常用」记录开关等。

---

## 1.0.0-beta.15

### 新增

- 九个职业、46 个流派的专属插画全部补齐，显示在职业流派页左页。
- 书页新增三套外观：中立、善良、邪恶；善良阵营自动使用善良书页，邪恶阵营使用邪恶书页，其余保持中立。
- 武器觉醒任务改为「灵魂武器」右页的任务卡片：显示任务进度、查看进度 / 交付按钮，完成后盖「完成」印章。
- 「最近常用」新增「记录手动输入的话」开关（默认关闭）。

### 调整

- 大器晚成：40 级时，非主属性的另外两项各 +5。
- 第五年选完流派后，职业流派书签立即点亮。
- 高光特写每场战斗最多触发一次。
- 主界面换用新书页底图，重新排布设定页、职业流派页、核心培养页和灵魂武器页。
- 主书签改为右侧彩色书签，悬停伸出显示页名；设定分页也换成同样的燕尾样式。
- 新客户端下不再改写姓名板，只保留兼容入口。
- 书页主题切换只对作者调试身份开放，普通玩家看不到；主题由九宫格阵营自动决定。

### 修复

- 清空全部抉择后，人物卡不再残留旧流派，流派页不再显示旧技能，技能名开关也会禁用。
- 修复 secret 法术 ID 参与比较导致鼠标提示报错。
- 修复天裔（Skyborne）种族基础属性识别。
- 删除登录时「/AP 已被占用」的无用提示。

### 优化

- 流派插画与阶级框改用 BLP2 压缩，插件体积从约 117 MB 降到约 33 MB。

---

## 1.0.0-beta.14

### 新增流派

- 术士新增「暗影密谋者」与「邪能技师」，牧师新增中立流派「虚空隐修会」。
- 哨兵改为联盟流派，游侠改为中立流派；所有职业流派按联盟 → 部落 → 中立排列。

### 流派介绍

- 全部流派介绍重新扩写，加入各流派当前面临的挑战与危机。
- 介绍页支持滚动；流派标签改为两行全名显示，不再省略。
- 设定页右页显示联盟、部落、中立或共击徽记。

### 命运抉择

- 新增第 3、4、6、7 年抉择：家庭、战友、爱好与一次关于邪恶的选择。
- 第 40 年可选择人生感悟，并开启武器觉醒任务。
- 武器觉醒：击杀绿色难度以上敌人后，以灵魂之躯交付，四选一为武器改名并获得词条。
- 第 40 年抉择完成后获得第二个命运天赋「逆天改命」。
- 第 40 年抉择完成后，武器核心行下显示空心星。

### 调整与修复

- 进入职业流派页时，主流派默认显示技能熟练度，其他流派默认流派介绍。
- 灵魂武器耐久改为角色升级时恢复；命运抉择履历改为右键头像查看，并支持 ESC 关闭。
- 修复奇遇属性计算错误；移除易冲突的长斜杠命令，改用人物卡或小地图图标打开。

---

## 1.0.0-beta.13.2

### 命运抉择 · D&D 九宫格阵营

- 30 级起，命运雷达右侧新增阵营条目，显示守序善良 / 中立善良 / 混乱善良 / 守序中立 / 绝对中立 / 混乱中立 / 守序邪恶 / 中立邪恶 / 混乱邪恶之一。
- 框内显示阵营短称号（如「正道的光」「规则机器」「纯粹的疯子」），鼠标悬停查看阵营解释。
- 阵营不是固定的：后天做出的命运抉择、转投或更换流派都会改变四项属性，阵营也会随之改变。
- 兼修不叠加，仍以当前主流派为准。
- 九个职业、43 个流派补充了符合背景的属性倾向，只作用于命运雷达，不影响战斗、灵魂武器与危机判定。

---

## 1.0.0-beta.13.1

### 修复与调整

- 更新默认高光音效文件（sound1.ogg）。
- 发布包不再包含设计文档等非插件文件。
- 同时包含 1.0.0-beta.13 的全部内容。

---

## 1.0.0-beta.13

### 职业流派页改版

- 职业流派页换成新布局：左页阶位时间线，右页流派图标、大标题与介绍。
- 所有职业的流派书签按联盟 → 部落 → 中立排序；重新进入流派页会回到自己的主流派。
- 每个流派都有独立的 1~10 阶头衔，不再统一显示「见习 / 初级 / 游历」。
- 称谓典籍模式精简头部，隐藏未学 / 已修习合并到同一行。

### 法师新增三个流派

- 紫罗兰之眼、提里斯法守护者、魔导师，包含专属称谓、命运抉择、神器武器与 40 级施放特效。

### 命运抉择与武器

- 命运抉择右侧五个条目改为米白底，天赋框宽度按字数调整。
- 流派页分割线下方显示流派声望与核心修炼加速，包含命中注定的天赋加成，鼠标悬停可查看拆解。
- 灵魂武器属性只统计武器解锁后通过命运抉择获得的加点。

### 小地图与设置

- 新增小地图图标：左键开关主界面，右键隐藏，按住 Shift 可绕小地图拖动。
- 插件设置页可重新开启小地图图标，并列出玩家可用命令。
- `/AP` 与其他插件冲突时，可使用 `/azerothparallel` 或 `/平行宇宙`。

### 反馈

- 遇到报错或界面异常，可执行 `/AP diag`，把输出整段复制后发给作者。

---

## 1.0.0-beta.12

### 设定页改版

- 右侧新增「命运抉择 / 聊天弹幕 / 表情动作 / 奇遇社交」分类书签，默认停在命运抉择。
- 切换只换右页，左页不动。
- 正面形象并入左页开关，并新增聊天弹幕总开关（关闭后对应书签不可用）。

### 命运抉择页重做

- 角色名移到顶部，新增圆形属性雷达和第一年 / 第二年 / 第五年 / 主属性条目。
- 第二年选项改成更有故事感的「第二故乡」名字，抉择记录整体下移。

### 头像与提示

- 顶部金边红底徽章在命运抉择页显示角色头像，有待选抉择时发光，点击头像可直接开启抉择。
- 人物卡最后的书本图标也会在有待选时闪金光。

### 新增「命中注定」出生资质

- 点击「算命」随机获得资质，翻开后按通用 / 职业 / 特殊三种颜色显示，并提供属性、熟练度、声望或耐久等加成。

### 其他修复

- 角色名显示、灵魂武器核心技能称呼、人物卡开关重登失效、清空抉择后职业流派仍显示「当前身份」等问题。
