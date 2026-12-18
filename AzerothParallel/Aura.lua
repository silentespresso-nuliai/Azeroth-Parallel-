-- ==========================================
-- Aura.lua: 核心 30 级 · 流派施放特效（方案 A：固定屏幕位置）
-- ==========================================
-- 规则：
--   1. 实战中由状态同步驱动（约 0.4 秒检查一次），脱战统一隐藏：
--      · 核心奥义模式：战斗中核心技能可用就持续显示，进入冷却/不可用就隐藏；
--      · 光环ID模式：战斗中该增益光环存在就持续显示，光环结束立即隐藏（同场战斗可无限次重新出现）；
--      · 已关闭 / 未解锁 / 核心特效来源为「已关闭」：不显示。
--   2. 试放 / 流派预览 / 核心试放通过 Trigger(..., preview = true) 强制展示指定时长。
--   3. 注意：这是 2D UI 覆盖层，不是 3D 粒子，也不会修改游戏法术特效。

AP_DB = AP_DB or {}

-- 施放特效监视模式：
--   core   = 核心奥义（默认，只响应选定的核心技能）
--   off    = 已关闭
--   custom = 光环ID（监视玩家指定的增益性被动光环）
local MODE_CORE, MODE_OFF, MODE_CUSTOM = "core", "off", "custom"

local function EnsureDB()
    AP_DB.spotlight = AP_DB.spotlight or {}
    local db = AP_DB.spotlight
    if db.auraMonitorMode ~= MODE_CORE and db.auraMonitorMode ~= MODE_OFF and db.auraMonitorMode ~= MODE_CUSTOM then
        -- 老存档兼容：原先只有 auraEnabled 开关
        db.auraMonitorMode = (db.auraEnabled == false) and MODE_OFF or MODE_CORE
    end
    db.auraEnabled = (db.auraMonitorMode ~= MODE_OFF)
    db.auraMonitorID = tonumber(db.auraMonitorID) or 0
    if db.auraMonitorID < 0 then db.auraMonitorID = 0 end
    -- 每个光环ID各自保存的施法推算规则
    if type(db.auraInferRules) ~= "table" then db.auraInferRules = {} end
end
EnsureDB()

-- ==========================================
-- 流派 → 主题表
-- ==========================================
-- color: 主色；styles: 用哪几组粒子（orbit / rise / fall / pulse）
-- 主色统一跟随 Data.lua 里各流派的 themeColor（也就是流派 Tab 的选中色），
-- 只按粒子需要的亮度做了提亮：c * 1.25 + 0.08，色相一致、特效不会太暗。
local DEFAULT_THEME = { name = "冰霜", color = { 0.55, 0.82, 1 }, styles = { "orbit", "rise" } }

local THEMES = {
    DRUID = {
        Cenarius = { name = "自然之息", color = { 0.50, 0.98, 0.66 }, styles = { "fall", "orbit" } },
        Runetotem = { name = "图腾符文", color = { 0.98, 0.66, 0.36 }, styles = { "orbit", "pulse" } },
        Loa = { name = "洛阿巫毒", color = { 0.86, 0.53, 1 }, styles = { "rise", "orbit" } },
        Nightclaw = { name = "月影", color = { 0.43, 0.56, 1 }, styles = { "fall", "orbit" } },
    },
    PALADIN = {
        SilverHand = { name = "圣光", color = { 0.83, 0.91, 1 }, styles = { "rise", "pulse" } },
        Sunwalker = { name = "烈日", color = { 1, 0.81, 0.33 }, styles = { "rise", "orbit" } },
        UndeadPaladin = { name = "灰烬", color = { 0.78, 0.48, 0.43 }, styles = { "fall", "pulse" } },
        LoneOath = { name = "孤灯", color = { 0.56, 0.71, 0.63 }, styles = { "orbit", "pulse" } },
    },
    PRIEST = {
        HolyChurch = { name = "圣辉", color = { 1, 0.91, 0.38 }, styles = { "rise", "pulse" } },
        MoonPriestess = { name = "月华", color = { 0.66, 0.78, 1 }, styles = { "fall", "orbit" } },
        ShadowPriest = { name = "暗影", color = { 0.56, 0.48, 0.81 }, styles = { "orbit", "fall" } },
        VoodooPriest = { name = "巫毒", color = { 0.33, 0.86, 0.71 }, styles = { "rise", "orbit" } },
        VoidMonastery = { name = "光影共生", color = { 0.86, 0.81, 1 }, styles = { "orbit", "fall" } },
    },
    WARLOCK = {
        ShadowCabalist = { name = "密谋", color = { 0.73, 0.38, 0.56 }, styles = { "orbit", "pulse" } },
        FelTechnician = { name = "邪能机械", color = { 0.77, 1, 0.43 }, styles = { "rise", "pulse" } },
        StandardWarlock = { name = "邪能", color = { 0.86, 0.68, 0.33 }, styles = { "rise", "orbit" } },
        Necromancer = { name = "亡骨", color = { 0.61, 0.71, 0.51 }, styles = { "fall", "rise" } },
        ShadowCouncil = { name = "暗影", color = { 0.46, 0.46, 0.76 }, styles = { "orbit", "pulse" } },
        SuccubusFan = { name = "魅惑", color = { 1, 0.53, 0.71 }, styles = { "fall", "orbit" } },
        LegionCultist = { name = "军团邪火", color = { 1, 0.48, 0.28 }, styles = { "rise", "pulse" } },
    },
    MAGE = {
        StandardMage = { name = "奥术", color = { 0.58, 0.66, 1 }, styles = { "orbit", "pulse" } },
        VioletEye = { name = "紫罗兰", color = { 0.86, 0.56, 1 }, styles = { "orbit", "pulse" } },
        TirisfalGuardian = { name = "守护", color = { 0.63, 0.48, 0.81 }, styles = { "fall", "orbit" } },
        Magister = { name = "魔网", color = { 1, 0.48, 0.41 }, styles = { "orbit", "rise" } },
        WildMage = { name = "野火", color = { 0.41, 0.83, 0.91 }, styles = { "rise", "orbit" } },
        MercenaryMage = { name = "铁火", color = { 0.88, 0.71, 0.43 }, styles = { "rise", "pulse" } },
    },
    WARRIOR = {
        StandardWarrior = { name = "怒气", color = { 0.43, 0.61, 0.96 }, styles = { "rise", "pulse" } },
        HordeWarrior = { name = "血怒", color = { 0.98, 0.36, 0.33 }, styles = { "rise", "orbit" } },
        MercenaryWarrior = { name = "铁血", color = { 0.68, 0.73, 0.81 }, styles = { "rise", "pulse" } },
        TavernBrawler = { name = "酒气", color = { 0.86, 0.63, 0.38 }, styles = { "rise", "orbit" } },
    },
    ROGUE = {
        SI7 = { name = "暗影", color = { 0.46, 0.61, 0.88 }, styles = { "orbit", "pulse" } },
        Uncrowned = { name = "暗紫", color = { 0.61, 0.48, 0.73 }, styles = { "fall", "orbit" } },
        Pirate = { name = "海火药", color = { 1, 0.43, 0.38 }, styles = { "rise", "fall" } },
        Scoundrel = { name = "毒药", color = { 0.91, 0.76, 0.36 }, styles = { "rise", "orbit" } },
    },
    HUNTER = {
        Ranger = { name = "自然", color = { 0.51, 0.81, 0.46 }, styles = { "fall", "orbit" } },
        Rifleman = { name = "火药", color = { 0.71, 0.63, 0.53 }, styles = { "rise", "pulse" } },
        ShadowHunter = { name = "巫毒", color = { 0.66, 0.46, 0.86 }, styles = { "orbit", "rise" } },
        WildHunter = { name = "荒野", color = { 0.83, 0.58, 0.33 }, styles = { "fall", "orbit" } },
        -- 哨兵：月光银蓝色，粒子缓慢下落并脉冲，像夜里巡哨时明灭的灯火。
        Sentinel = { name = "月哨", color = { 0.46, 0.71, 0.98 }, styles = { "fall", "pulse" } },
    },
    SHAMAN = {
        StandardShaman = { name = "元素火", color = { 1, 0.83, 0.36 }, styles = { "rise", "orbit" } },
        EarthenRing = { name = "大地", color = { 0.58, 0.63, 0.38 }, styles = { "orbit", "rise" } },
        SpiritWalker = { name = "灵魂之雾", color = { 0.38, 0.86, 0.86 }, styles = { "rise", "fall", "orbit" }, blend = "BLEND" },
        ShamanPriest = { name = "黑风", color = { 0.41, 0.63, 1 }, styles = { "orbit", "rise" }, blend = "BLEND" },
        WitchDoctor = {
            name = "巫毒",
            color = { 0.51, 0.88, 0.46 },
            styles = { "pulse", "fall" },
            pulseTexture = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
            pulseAlpha = 1.8,
        },
        Wildhammer = { name = "风暴", color = { 0.98, 0.66, 0.33 }, styles = { "rise", "orbit" } },
        Windspeaker = {
            name = "气流",
            color = { 0.73, 0.96, 1 },
            styles = { "orbit", "rise", "fall" },
            blend = "BLEND",
        },
    },
}

-- ==========================================
-- 粒子层
-- ==========================================
local frame = CreateFrame("Frame", "AP_AuraFrame", UIParent)
frame:SetSize(420, 300)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, -80)
frame:SetFrameStrata("BACKGROUND")
frame:EnableMouse(false)
frame:Hide()

local groups = { orbit = {}, rise = {}, fall = {}, pulse = {} }

-- 客户端纹理自动回退链：指定纹理 → 施法条柔光 → 通用光晕 → 星芒 → 纯白块兜底
local TEX_STAR  = "Interface\\Cooldown\\star4"
local TEX_SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
local TEX_GLOW  = "Interface\\GLUES\\Models\\UI_Draenei\\GenericGlow64"
local TEX_FLAT  = "Interface\\Buttons\\WHITE8x8"

local function TrySetTexture(tex, path)
    local ok, success = pcall(tex.SetTexture, tex, path)
    if not ok or success == false then return false end
    if type(tex.GetTexture) == "function" then
        local okG, current = pcall(tex.GetTexture, tex)
        if not okG or current == nil or current == false then return false end
    end
    return true
end

local function NewTexture(texture, width, height)
    local tex = frame:CreateTexture(nil, "ARTWORK")
    for _, path in ipairs({ texture, TEX_SPARK, TEX_GLOW, TEX_STAR, TEX_FLAT }) do
        if TrySetTexture(tex, path) then break end
    end
    tex:SetBlendMode("ADD")
    tex:SetSize(width, height or width)
    tex:SetVertexColor(0.55, 0.82, 1, 1)
    tex:SetAlpha(0)
    tex:Hide()
    return tex
end

for i = 1, 12 do
    local baseSize = 10 + math.random(0, 14)
    groups.orbit[i] = {
        tex = NewTexture(TEX_STAR, baseSize),
        baseSize = baseSize,
        angle = (i / 12) * math.pi * 2,
        speed = 0.35 + math.random() * 0.35,
        rx = 100 + math.random(0, 45),
        ry = 34 + math.random(0, 18),
        alpha = 0.45 + math.random() * 0.35,
    }
end

-- 上升/下坠星尘：彻底移除 WHITE8x8，改用柔光点 + 星芒并做生命周期缩放
for i = 1, 8 do
    local riseSize = 6 + math.random(0, 8)
    groups.rise[i] = {
        tex = NewTexture((i % 2 == 0) and TEX_STAR or TEX_GLOW, riseSize),
        baseSize = riseSize,
        x = -80 + math.random(0, 160),
        speed = 20 + math.random() * 24,
        phase = math.random(),
        spin = (math.random() - 0.5) * 2,
    }
    local fallSize = 6 + math.random(0, 10)
    groups.fall[i] = {
        tex = NewTexture((i % 2 == 0) and TEX_STAR or TEX_GLOW, fallSize),
        baseSize = fallSize,
        x = -90 + math.random(0, 180),
        speed = 20 + math.random() * 24,
        phase = math.random(),
        spin = (math.random() - 0.5) * 2,
    }
end

for i = 1, 3 do
    groups.pulse[i] = {
        tex = NewTexture("Interface\\Cooldown\\star4", 90 + math.random(0, 40)),
        phase = (i - 1) / 3,
        speed = 0.35 + math.random() * 0.15,
    }
end

-- ==========================================
-- 脚下透视地面图腾（流派专属抽象形状）
-- ==========================================
-- 透视原则：角色双脚在 (0, -16) 附近，地面图腾统一以该点为中心；
-- 椭圆 Y 半径 = X 半径 × ~0.34（3D 俯视地面透视），中心留空，亮度集中在外圈。
-- 每个图腾提供 Clear / Activate / Update 接口，OnUpdate 里不新建纹理或表。
local shapes = {}

do
    -- ringRune：地面法阵（外圈星点 + 6 个切向符文刻度）
    local CY, RX, RY = -16, 116, 40
    local s = { stars = {}, ticks = {} }
    for i = 1, 14 do
        local baseSize = 10 + (i % 3) * 2
        s.stars[i] = {
            tex = NewTexture(TEX_STAR, baseSize),
            baseSize = baseSize,
            angle = (i / 14) * math.pi * 2,
            phase = i * 0.5,
        }
    end
    for i = 1, 6 do
        s.ticks[i] = {
            tex = NewTexture(TEX_SPARK, 16, 5),
            angle = (i / 6) * math.pi * 2 + 0.35,
            phase = i * 0.9,
        }
    end
    s.Clear = function()
        for _, p in ipairs(s.stars) do p.tex:Hide(); p.tex:SetAlpha(0) end
        for _, p in ipairs(s.ticks) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    s.Activate = function(color, blend)
        for _, p in ipairs(s.stars) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
        for _, p in ipairs(s.ticks) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
    end
    s.Update = function(t)
        local spin = t * 0.22
        for _, p in ipairs(s.stars) do
            local a = p.angle + spin
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * RX, CY + math.sin(a) * RY)
            p.tex:SetSize(p.baseSize, p.baseSize)
            p.tex:SetAlpha(0.38 + 0.28 * (0.5 + 0.5 * math.sin(t * 2 + p.phase)))
        end
        for _, p in ipairs(s.ticks) do
            local a = p.angle + spin
            local tx, ty = -math.sin(a) * RX, math.cos(a) * RY
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * RX, CY + math.sin(a) * RY)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, -math.atan2(ty, tx)) end
            p.tex:SetAlpha(0.42 + 0.20 * math.sin(t * 1.8 + p.phase))
        end
    end
    shapes.ringRune = s
end

do
    -- ripple：水波/气流涟漪（3 组同心扁椭圆，由内向外扩散渐隐）
    local CY, RX, RY = -16, 120, 41
    local s = { rings = {} }
    for r = 1, 3 do
        local ring = { items = {}, offset = (r - 1) / 3 }
        for j = 1, 8 do
            ring.items[j] = {
                tex = NewTexture(TEX_STAR, 10),
                angle = (j / 8) * math.pi * 2,
            }
        end
        s.rings[r] = ring
    end
    s.Clear = function()
        for _, ring in ipairs(s.rings) do
            for _, p in ipairs(ring.items) do p.tex:Hide(); p.tex:SetAlpha(0) end
        end
    end
    s.Activate = function(color, blend)
        for _, ring in ipairs(s.rings) do
            for _, p in ipairs(ring.items) do
                p.tex:SetBlendMode(blend or "ADD")
                p.tex:SetVertexColor(color[1], color[2], color[3], 1)
                p.tex:Show()
            end
        end
    end
    s.Update = function(t)
        for _, ring in ipairs(s.rings) do
            local prog = (t * 0.36 + ring.offset) % 1
            local k = 0.45 + 0.60 * prog
            local alpha = math.sin(prog * math.pi) * 0.60
            local size = 9 + 4 * (1 - prog)
            for _, p in ipairs(ring.items) do
                p.tex:SetPoint("CENTER", frame, "CENTER",
                    math.cos(p.angle) * RX * k, CY + math.sin(p.angle) * RY * k)
                p.tex:SetSize(size, size)
                p.tex:SetAlpha(alpha)
            end
        end
    end
    shapes.ripple = s
end

do
    -- flameRing：烈焰/邪能火环（外圈星点 + 贴着外环向上升腾的火舌）
    local CY, RX, RY = -16, 118, 40
    local s = { flames = {}, stars = {} }
    for i = 1, 10 do
        s.flames[i] = {
            tex = NewTexture(TEX_SPARK, 8, 26),
            angle = (i / 10) * math.pi * 2,
            phase = i * 0.8,
        }
    end
    for i = 1, 8 do
        local baseSize = 10 + (i % 2) * 4
        s.stars[i] = {
            tex = NewTexture(TEX_STAR, baseSize),
            baseSize = baseSize,
            angle = (i / 8) * math.pi * 2,
            phase = i * 0.6,
        }
    end
    s.Clear = function()
        for _, p in ipairs(s.flames) do p.tex:Hide(); p.tex:SetAlpha(0) end
        for _, p in ipairs(s.stars) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    s.Activate = function(color, blend)
        for _, p in ipairs(s.flames) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
        for _, p in ipairs(s.stars) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
    end
    s.Update = function(t)
        local spin = t * 0.18
        for _, p in ipairs(s.stars) do
            local a = p.angle + spin
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * RX, CY + math.sin(a) * RY)
            p.tex:SetSize(p.baseSize, p.baseSize)
            p.tex:SetAlpha(0.32 + 0.24 * (0.5 + 0.5 * math.sin(t * 2.2 + p.phase)))
        end
        for _, p in ipairs(s.flames) do
            local a = p.angle + spin
            local flicker = 0.5 + 0.5 * math.sin(t * 4.2 + p.phase)
            p.tex:SetPoint("CENTER", frame, "CENTER",
                math.cos(a) * RX, CY + math.sin(a) * RY + 10 + 4 * flicker)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, math.sin(t * 2 + p.phase) * 0.10) end
            p.tex:SetSize(8, 18 + 12 * flicker)
            p.tex:SetAlpha(0.34 + 0.34 * flicker)
        end
    end
    shapes.flameRing = s
end

do
    -- holySeal：圣光八角/十字阵（8 颗外圈星点 + 4 条中心镂空的十字光臂）
    local CY, RX, RY = -16, 118, 40
    local s = { stars = {}, bars = {} }
    for i = 1, 8 do
        local baseSize = 11 + (i % 2) * 3
        s.stars[i] = {
            tex = NewTexture(TEX_STAR, baseSize),
            baseSize = baseSize,
            angle = (i / 8) * math.pi * 2,
            phase = i * 0.6,
        }
    end
    local function AddBar(w, h, x, y, phase)
        local tex = NewTexture(TEX_SPARK, w, h)
        tex:SetPoint("CENTER", frame, "CENTER", x, y)
        s.bars[#s.bars + 1] = { tex = tex, phase = phase }
    end
    AddBar(60, 6, -86, CY, 0)
    AddBar(60, 6, 86, CY, 1.2)
    AddBar(6, 24, 0, CY + 31, 2.1)
    AddBar(6, 24, 0, CY - 31, 3.0)
    s.Clear = function()
        for _, p in ipairs(s.stars) do p.tex:Hide(); p.tex:SetAlpha(0) end
        for _, p in ipairs(s.bars) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    s.Activate = function(color, blend)
        for _, p in ipairs(s.stars) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
        for _, p in ipairs(s.bars) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
    end
    s.Update = function(t)
        local spin = t * 0.15
        for _, p in ipairs(s.stars) do
            local a = p.angle + spin
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * RX, CY + math.sin(a) * RY)
            p.tex:SetSize(p.baseSize, p.baseSize)
            p.tex:SetAlpha(0.40 + 0.28 * (0.5 + 0.5 * math.sin(t * 2.0 + p.phase)))
        end
        for _, p in ipairs(s.bars) do
            p.tex:SetAlpha(0.34 + 0.22 * (0.5 + 0.5 * math.sin(t * 1.8 + p.phase)))
        end
    end
    shapes.holySeal = s
end

do
    -- voidVortex：暗影/虚空旋涡（3 条螺旋臂向外旋开，越靠外越亮）
    local CY, RX, RY = -16, 118, 40
    local s = { items = {} }
    for arm = 1, 3 do
        for k = 1, 5 do
            local baseSize = 9 + (k % 2) * 4
            s.items[#s.items + 1] = {
                tex = NewTexture(TEX_STAR, baseSize),
                baseSize = baseSize,
                arm = arm,
                k = k,
                phase = (arm - 1) * (math.pi * 2 / 3),
                radiusK = 0.48 + 0.11 * (k - 1),
            }
        end
    end
    s.Clear = function()
        for _, p in ipairs(s.items) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    s.Activate = function(color, blend)
        for _, p in ipairs(s.items) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
    end
    s.Update = function(t)
        local spin = -t * 0.55
        for _, p in ipairs(s.items) do
            local a = p.phase + spin + p.radiusK * 1.8
            local k = p.radiusK
            p.tex:SetPoint("CENTER", frame, "CENTER",
                math.cos(a) * RX * k, CY + math.sin(a) * RY * k)
            p.tex:SetSize(p.baseSize * (0.8 + 0.4 * k), p.baseSize * (0.8 + 0.4 * k))
            local outer = (k - 0.48) / 0.44
            p.tex:SetAlpha((0.16 + 0.46 * outer) * (0.72 + 0.28 * math.sin(t * 2 + p.phase)))
        end
    end
    shapes.voidVortex = s
end

do
    -- clawTrail：兽爪/刃影掠地（三道贴着外环掠过的弧形爪痕 + 外圈星尘）
    local CY, RX, RY = -16, 118, 40
    local s = { strokes = {}, stars = {} }
    for i = 1, 3 do
        s.strokes[i] = {
            tex = NewTexture(TEX_SPARK, 94, 9),
            angle = math.rad(-35 + (i - 1) * 35),
            phase = (i - 1) * 0.18,
        }
    end
    for i = 1, 5 do
        s.stars[i] = {
            tex = NewTexture(TEX_STAR, 10),
            angle = (i / 5) * math.pi * 2,
            phase = i * 0.7,
        }
    end
    s.Clear = function()
        for _, p in ipairs(s.strokes) do p.tex:Hide(); p.tex:SetAlpha(0) end
        for _, p in ipairs(s.stars) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    s.Activate = function(color, blend)
        for _, p in ipairs(s.strokes) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
        for _, p in ipairs(s.stars) do
            p.tex:SetBlendMode(blend or "ADD")
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
    end
    s.Update = function(t)
        for _, p in ipairs(s.strokes) do
            local prog = (t * 0.55 + p.phase) % 1
            local a = p.angle + (prog - 0.5) * 0.55
            local tx, ty = -math.sin(a) * RX, math.cos(a) * RY
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * RX, CY + math.sin(a) * RY)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, -math.atan2(ty, tx)) end
            p.tex:SetSize(94 * (0.75 + 0.35 * prog), 9)
            p.tex:SetAlpha(math.sin(prog * math.pi) * 0.62)
        end
        local spin = t * 0.25
        for _, p in ipairs(s.stars) do
            local a = p.angle + spin
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * RX, CY + math.sin(a) * RY)
            p.tex:SetAlpha(0.20 + 0.20 * (0.5 + 0.5 * math.sin(t * 2.4 + p.phase)))
        end
    end
    shapes.clawTrail = s
end

-- 职业+流派 → 脚下图腾映射（未列出的流派回退不显示额外图腾）
local THEME_SHAPES = {
    DRUID = {
        Cenarius = "ringRune", Runetotem = "ringRune", Loa = "voidVortex", Nightclaw = "clawTrail",
    },
    PALADIN = {
        SilverHand = "holySeal", Sunwalker = "flameRing", UndeadPaladin = "voidVortex", LoneOath = "holySeal",
    },
    PRIEST = {
        HolyChurch = "holySeal", MoonPriestess = "ripple", ShadowPriest = "voidVortex",
        VoodooPriest = "voidVortex", VoidMonastery = "voidVortex",
    },
    WARLOCK = {
        ShadowCabalist = "voidVortex", FelTechnician = "flameRing", StandardWarlock = "ringRune",
        Necromancer = "ripple", ShadowCouncil = "voidVortex", SuccubusFan = "flameRing",
        LegionCultist = "flameRing",
    },
    MAGE = {
        StandardMage = "ringRune", VioletEye = "ringRune", TirisfalGuardian = "holySeal",
        Magister = "flameRing", WildMage = "ripple", MercenaryMage = "ringRune",
    },
    WARRIOR = {
        StandardWarrior = "clawTrail", HordeWarrior = "flameRing",
        MercenaryWarrior = "clawTrail", TavernBrawler = "ripple",
    },
    ROGUE = {
        SI7 = "clawTrail", Uncrowned = "voidVortex", Pirate = "ripple", Scoundrel = "clawTrail",
    },
    HUNTER = {
        Ranger = "ringRune", Rifleman = "flameRing", ShadowHunter = "voidVortex",
        WildHunter = "clawTrail", Sentinel = "ripple",
    },
    SHAMAN = {
        StandardShaman = "ringRune", EarthenRing = "ripple", SpiritWalker = "ripple",
        ShamanPriest = "holySeal", WitchDoctor = "voidVortex", Wildhammer = "flameRing",
        Windspeaker = "voidVortex",
    },
}

local themeColor = { 0.55, 0.82, 1 }
local themePulseAlpha = 1
local activeStyles = { orbit = false, rise = false, fall = false, pulse = false }
local activeShape = nil

local function ApplyTheme(theme, shapeName)
    theme = theme or DEFAULT_THEME
    themeColor = theme.color or DEFAULT_THEME.color
    themePulseAlpha = theme.pulseAlpha or 1

    -- 主题可选普通混合（烟雾 / 黑风）或 ADD（发光）；没写就统一恢复默认 ADD
    local blendMode = theme.blend or "ADD"
    -- 脉冲组的纹理也能换：巫医用客户端自带的骷髅图标；缺失时回退 star4
    local pulseTexture = theme.pulseTexture or TEX_STAR

    activeShape = nil
    for _, shape in pairs(shapes) do shape.Clear() end

    for style, list in pairs(groups) do
        activeStyles[style] = false
        for _, p in ipairs(list) do
            p.tex:Hide()
            p.tex:SetAlpha(0)
            p.tex:SetBlendMode(blendMode)
        end
    end
    for _, p in ipairs(groups.pulse) do
        if not TrySetTexture(p.tex, pulseTexture) then
            TrySetTexture(p.tex, TEX_STAR)
        end
    end
    for _, style in ipairs(theme.styles or DEFAULT_THEME.styles) do
        if groups[style] then
            activeStyles[style] = true
            for _, p in ipairs(groups[style]) do
                p.tex:SetVertexColor(themeColor[1], themeColor[2], themeColor[3], 1)
                p.tex:Show()
            end
        end
    end

    -- 脚下地面图腾：按 职业+流派 映射激活，使用同一主题色与混合模式
    if shapeName and shapes[shapeName] then
        activeShape = shapes[shapeName]
        activeShape.Activate(themeColor, blendMode)
    end
end

local elapsedTotal = 0
local updateAcc = 0

frame:SetScript("OnUpdate", function(_, elapsed)
    updateAcc = updateAcc + elapsed
    if updateAcc < 0.03 then return end
    local dt = updateAcc
    updateAcc = 0
    elapsedTotal = elapsedTotal + dt

    if activeStyles.orbit then
        for i, p in ipairs(groups.orbit) do
            local a = p.angle + elapsedTotal * p.speed
            local x = math.cos(a) * p.rx
            local y = math.sin(a) * p.ry + math.sin(elapsedTotal * 1.3 + i) * 4
            -- 远近纵深感：后半圈（sin(a) > 0）变小变暗，前半圈变大变亮
            local back = math.sin(a) > 0
            local scale = back and 0.72 or 1.18
            local depthMul = back and 0.45 or 1
            p.tex:SetPoint("CENTER", frame, "CENTER", x, y)
            p.tex:SetSize(p.baseSize * scale, p.baseSize * scale)
            local baseAlpha = p.alpha + 0.12 * math.sin(elapsedTotal * 2 + i)
            p.tex:SetAlpha(math.min(0.95, baseAlpha * depthMul))
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, a) end
        end
    end

    if activeStyles.rise then
        for i, p in ipairs(groups.rise) do
            local prog = (p.phase + elapsedTotal * p.speed / 220) % 1
            local y = -110 + prog * 220
            local x = p.x + math.sin(elapsedTotal * 1.6 + i) * 10
            -- 生命周期尺寸：0.4 → 1.0 → 0.3 渐隐
            local scale
            if prog < 0.5 then
                scale = 0.4 + 1.2 * prog
            else
                scale = 1.0 - 1.4 * (prog - 0.5)
            end
            p.tex:SetPoint("CENTER", frame, "CENTER", x, y)
            p.tex:SetSize(p.baseSize * scale, p.baseSize * scale)
            p.tex:SetAlpha(math.sin(prog * math.pi) * 0.75)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, elapsedTotal * p.spin) end
        end
    end

    if activeStyles.fall then
        for i, p in ipairs(groups.fall) do
            local prog = (p.phase + elapsedTotal * p.speed / 240) % 1
            local y = 110 - prog * 220
            local x = p.x + math.sin(elapsedTotal * 1.4 + i) * 14
            local scale
            if prog < 0.5 then
                scale = 0.4 + 1.2 * prog
            else
                scale = 1.0 - 1.4 * (prog - 0.5)
            end
            p.tex:SetPoint("CENTER", frame, "CENTER", x, y)
            p.tex:SetSize(p.baseSize * scale, p.baseSize * scale)
            p.tex:SetAlpha(math.sin(prog * math.pi) * 0.7)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, elapsedTotal * p.spin) end
        end
    end

    if activeStyles.pulse then
        for i, p in ipairs(groups.pulse) do
            local prog = (p.phase + elapsedTotal * p.speed) % 1
            local scale = 0.65 + prog * 1.2
            p.tex:SetPoint("CENTER", frame, "CENTER", 0, -16)
            p.tex:SetScale(scale)
            p.tex:SetAlpha((1 - prog) * 0.22 * themePulseAlpha)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, elapsedTotal * 0.4 + i) end
        end
    end

    if activeShape then
        activeShape.Update(elapsedTotal)
    end
end)

-- ==========================================
-- 触发 / 开关 / 脱战收起
-- ==========================================
local triggerToken = 0

local function IsUnlocked()
    -- 30 级解锁施放特效（与 40 级本地音效对调）
    return AP_Spotlight and AP_Spotlight.GetCoreLevel and AP_Spotlight.GetCoreLevel() >= 30
end

local function CurrentClass()
    local ok, _, token = pcall(UnitClass, "player")
    if ok and token then return token end
    return AP_DB.flavor and AP_DB.flavor.currentClass
end

local function GetMonitorMode()
    EnsureDB()
    return AP_DB.spotlight.auraMonitorMode
end

local function GetMonitorID()
    EnsureDB()
    return AP_DB.spotlight.auraMonitorID
end

-- 实战显示状态：由 SyncAuraState 每 0.4 秒按“当前模式是否满足条件”持续同步
local previewActive = false
local inCombat = false
local combatCheckAcc = 0
local inferCharges, inferExpiry = 0, 0
local SyncAuraState
local EvaluateCustomAura

local function ScheduleCustomAuraCheck()
    if C_Timer and C_Timer.After then
        C_Timer.After(0.25, function()
            if SyncAuraState then SyncAuraState() end
        end)
    elseif SyncAuraState then
        SyncAuraState()
    end
end

local function SetMonitorMode(mode)
    EnsureDB()
    if mode ~= MODE_CORE and mode ~= MODE_OFF and mode ~= MODE_CUSTOM then return end
    AP_DB.spotlight.auraMonitorMode = mode
    AP_DB.spotlight.auraEnabled = (mode ~= MODE_OFF)
    inferCharges, inferExpiry = 0, 0
    if mode == MODE_OFF then
        previewActive = false
        triggerToken = triggerToken + 1
        frame:Hide()
    else
        ScheduleCustomAuraCheck()
    end
end

local function SetMonitorID(value)
    EnsureDB()
    local id = tonumber(value) or 0
    if id < 0 then id = 0 end
    AP_DB.spotlight.auraMonitorID = math.floor(id)
    inferCharges, inferExpiry = 0, 0
    ScheduleCustomAuraCheck()
end

local function CycleMonitorMode()
    EnsureDB()
    local mode = AP_DB.spotlight.auraMonitorMode
    if mode == MODE_CORE then
        SetMonitorMode(MODE_OFF)
    elseif mode == MODE_OFF then
        SetMonitorMode(MODE_CUSTOM)
    else
        SetMonitorMode(MODE_CORE)
    end
end

local function GetEffectFaction()
    local selected = AP_DB.spotlight and AP_DB.spotlight.coreEffectFaction
    if selected == "OFF" then return nil end
    local flavor = AP_DB.flavor or {}
    if type(selected) == "string" and selected ~= "" then return selected end
    return flavor.currentFaction
end

local function Trigger(classToken, factionID, preview, previewDuration, respectLock, skipHeadAura, headSpec, fromMonitor)
    -- 实战显示不再由单次施法事件弹出，改由 SyncAuraState 按状态持续同步；
    -- Trigger 现在只负责预览 / 试放的强制展示（preview = true）。
    if not preview then
        if SyncAuraState then SyncAuraState() end
        return
    end
    if not skipHeadAura and AP_HeadAura and AP_HeadAura.Trigger then
        AP_HeadAura.Trigger(classToken, factionID, preview, previewDuration, respectLock, headSpec)
    end
    EnsureDB()

    classToken = classToken or CurrentClass()
    factionID = factionID or (AP_DB.flavor and AP_DB.flavor.currentFaction)
    local theme = (THEMES[classToken] and THEMES[classToken][factionID]) or DEFAULT_THEME
    local shapeName = THEME_SHAPES[classToken] and THEME_SHAPES[classToken][factionID]
    ApplyTheme(theme, shapeName)

    triggerToken = triggerToken + 1
    local token = triggerToken
    previewActive = true
    frame:Show()

    -- 预览固定 previewDuration 秒后收起，期间不让实战状态同步抢占
    if C_Timer and C_Timer.After then
        C_Timer.After(previewDuration or 6, function()
            if triggerToken == token then
                previewActive = false
                frame:Hide()
            end
        end)
    else
        previewActive = false
    end
end

-- ==========================================
-- 自定义光环 ID 监视器（光环ID 模式，只监视增益性被动 / 光环）
-- ==========================================
local function IsSecretValue(value)
    if type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret
end

local function GetSpellNameByID(spellID)
    if type(spellID) ~= "number" then return nil end
    local name
    if C_Spell and type(C_Spell.GetSpellName) == "function" then
        local ok, result = pcall(C_Spell.GetSpellName, spellID)
        if ok and type(result) == "string" then name = result end
    end
    if not name and C_Spell and type(C_Spell.GetSpellInfo) == "function" then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and type(info) == "table" then name = info.name end
    end
    if not name and type(GetSpellInfo) == "function" then
        local ok, result = pcall(GetSpellInfo, spellID)
        if ok then name = result end
    end
    if type(name) ~= "string" or name == "" or IsSecretValue(name) then return nil end
    return name
end

local function ValueMatchesSpell(value, spellID, spellName)
    -- secret 值不能读、不能比较，直接当作不匹配（战斗中常见）
    if IsSecretValue(value) then return false end
    if type(value) == "number" then return value == spellID end
    if spellName and type(value) == "string" then
        return value == spellName or value:find(spellName, 1, true) ~= nil
    end
    return false
end

-- 判断玩家身上是否有指定 spellID 的“增益性”光环（只认 buff / 被动，不认主动技能）
local function HasPlayerAura(spellID)
    if type(spellID) ~= "number" or spellID <= 0 then return false end
    local spellName = GetSpellNameByID(spellID)
    if type(C_UnitAuras) == "table" then
        if C_UnitAuras.GetPlayerAuraBySpellID then
            local okAura, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spellID)
            if okAura and type(aura) == "table" then
                local helpful = aura.isHelpful
                if IsSecretValue(helpful) or helpful ~= false then
                    return true
                end
            end
        end
        if C_UnitAuras.GetAuraDataByIndex then
            for i = 1, 40 do
                local okAura, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
                if not okAura or type(aura) ~= "table" then break end
                local helpful = aura.isHelpful
                if IsSecretValue(helpful) or helpful ~= false then
                    local id = aura.spellId or aura.spellID
                    if ValueMatchesSpell(id, spellID, nil) then return true end
                    if ValueMatchesSpell(aura.name, spellID, spellName) then return true end
                end
            end
        end
    end
    -- 旧客户端回退：UnitBuff 本身只会列增益光环；逐项检查所有返回值（兼容各版本参数位置不同）
    local function ScanOldAura(fn, filter)
        if type(fn) ~= "function" then return false end
        for i = 1, 40 do
            local r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12
            local ok
            if filter then
                ok, r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12 = pcall(fn, "player", i, filter)
            else
                ok, r1, r2, r3, r4, r5, r6, r7, r8, r9, r10, r11, r12 = pcall(fn, "player", i)
            end
            if not ok or IsSecretValue(r1) or type(r1) ~= "string" or r1 == "" then break end
            if ValueMatchesSpell(r1, spellID, spellName)
                or ValueMatchesSpell(r2, spellID, spellName)
                or ValueMatchesSpell(r3, spellID, spellName)
                or ValueMatchesSpell(r4, spellID, spellName)
                or ValueMatchesSpell(r5, spellID, spellName)
                or ValueMatchesSpell(r6, spellID, spellName)
                or ValueMatchesSpell(r7, spellID, spellName)
                or ValueMatchesSpell(r8, spellID, spellName)
                or ValueMatchesSpell(r9, spellID, spellName)
                or ValueMatchesSpell(r10, spellID, spellName)
                or ValueMatchesSpell(r11, spellID, spellName)
                or ValueMatchesSpell(r12, spellID, spellName) then
                return true
            end
        end
        return false
    end
    if ScanOldAura(UnitBuff) then return true end
    if ScanOldAura(UnitAura, "HELPFUL") then return true end
    return false
end

local function SafeHasPlayerAura(spellID)
    local ok, result = pcall(HasPlayerAura, spellID)
    return ok and result and true or false
end

-- ==========================================
-- 战斗内 secret 光环兜底：施法推算
-- ==========================================
-- 12.0+ 战斗中玩家光环数据会被客户端标成 secret，C_UnitAuras 查不到 408255；
-- 这里用施法事件按机制推算 buff 是否仍在：
--   愤怒（多等级 ID / 名字）→ 叠 2 层（最高 4 层）并刷新持续 15 秒；
--   星火术 → 消耗 1 层，层数归零立即结束；15 秒倒计时结束也结束。
-- 内置预设（ID 集合用 { [id] = true } 形式；多个等级用名字兜底匹配）
local SECRET_BUFF_INFER = {
    -- 德鲁伊：日月之蚀
    [408255] = {
        duration = 15,
        chargesPerTrigger = 2,
        maxCharges = 4,
        triggerIDs = {
            [5176] = true, [5177] = true, [5178] = true, [5179] = true,
            [5180] = true, [6780] = true, [8905] = true, [9912] = true,
        },
        triggerNames = { "愤怒" },
        consumeIDs = {
            [2912] = true, [8949] = true, [8950] = true, [8951] = true,
            [9875] = true, [9876] = true, [25298] = true,
        },
        consumeNames = { "星火术" },
        refreshOnRetrigger = true,
        consumeClearsAll = false,
    },
    -- 德鲁伊：野蛮咆哮（纯计时）
    [407988] = {
        duration = 34,
        chargesPerTrigger = 1,
        maxCharges = 1,
        triggerIDs = { [407988] = true },
        triggerNames = { "野蛮咆哮" },
        refreshOnRetrigger = true,
        consumeClearsAll = false,
    },
    -- 萨满：漩涡武器（瞬发/读条消耗技能一次清空全部层数）
    [408505] = {
        duration = 30,
        chargesPerTrigger = 1,
        maxCharges = 5,
        triggerIDs = { [17364] = true, [408507] = true },
        triggerNames = { "风暴打击", "熔岩猛击" },
        consumeIDs = {
            [403] = true, [10392] = true, [421] = true, [10605] = true,
            [331] = true, [10396] = true,
        },
        consumeNames = { "闪电箭", "闪电链", "治疗波" },
        refreshOnRetrigger = true,
        consumeClearsAll = true,
    },
    -- 法师：奥术冲击叠层
    [400573] = {
        duration = 8,
        chargesPerTrigger = 1,
        maxCharges = 4,
        triggerIDs = { [400573] = true },
        triggerNames = { "奥术冲击" },
        consumeIDs = { [5143] = true, [25345] = true, [400589] = true },
        consumeNames = { "奥术飞弹", "奥术弹幕" },
        refreshOnRetrigger = true,
        consumeClearsAll = true,
    },
}

-- 把 "6780, 9912, 愤怒" 这类输入拆成数字 ID 列表 + 技能名列表（支持中英文逗号、分号、空格）
local function ParseTokens(text)
    local ids, names = {}, {}
    if type(text) == "number" then
        if text > 0 then ids[1] = math.floor(text) end
        return ids, names
    end
    if type(text) ~= "string" then return ids, names end
    for token in text:gmatch("[^,，;；%s]+") do
        local num = tonumber(token)
        if num and num > 0 then
            ids[#ids + 1] = math.floor(num)
        elseif #token > 0 then
            names[#names + 1] = token
        end
    end
    return ids, names
end

local function IDListMatches(ids, spellID)
    if not spellID or type(ids) ~= "table" then return false end
    if ids[spellID] == true then return true end -- 内置表：{ [id] = true }
    for _, v in ipairs(ids) do
        if v == spellID then return true end
    end
    return false
end

-- 取某个光环ID的推算规则：玩家在设置面板保存的自定义规则优先，其次内置规则
local function GetInferRule(id)
    EnsureDB()
    local custom = AP_DB.spotlight.auraInferRules[id]
    if type(custom) == "table" then
        local tIDs, tNames = ParseTokens(custom.trigger)
        if type(custom.triggerIDs) == "table" then tIDs = custom.triggerIDs end
        if type(custom.triggerNames) == "table" then tNames = custom.triggerNames end
        local cIDs, cNames = ParseTokens(custom.consume)
        if type(custom.consumeIDs) == "table" then cIDs = custom.consumeIDs end
        if type(custom.consumeNames) == "table" then cNames = custom.consumeNames end
        local duration = tonumber(custom.duration) or 0
        local rule = {
            triggerIDs = tIDs,
            triggerNames = tNames,
            consumeIDs = cIDs,
            consumeNames = cNames,
            duration = duration,
            chargesPerTrigger = math.max(1, math.floor(tonumber(custom.chargesPerTrigger) or 1)),
            maxCharges = math.max(1, math.floor(tonumber(custom.maxCharges) or 1)),
            refreshOnRetrigger = custom.refreshOnRetrigger ~= false,
            consumeClearsAll = custom.consumeClearsAll == true,
        }
        if (#tIDs > 0 or #tNames > 0) and rule.duration > 0 then return rule end
    end
    return SECRET_BUFF_INFER[id]
end

-- 给设置面板用：把规则整理成可显示/可编辑的文本字段
local function FormatInferField(ids, names)
    local parts = {}
    if type(ids) == "table" then
        if ids[1] ~= nil then
            for _, v in ipairs(ids) do parts[#parts + 1] = tostring(v) end
        else
            local nums = {}
            for k, v in pairs(ids) do
                if v == true and type(k) == "number" then nums[#nums + 1] = k end
            end
            table.sort(nums)
            for _, v in ipairs(nums) do parts[#parts + 1] = tostring(v) end
        end
    end
    if type(names) == "table" then
        for _, n in ipairs(names) do parts[#parts + 1] = tostring(n) end
    end
    return table.concat(parts, ", ")
end

local function GetInferRuleForUI(id)
    local rule = GetInferRule(id)
    if not rule then return nil end
    return {
        trigger = FormatInferField(rule.triggerIDs, rule.triggerNames),
        consume = FormatInferField(rule.consumeIDs, rule.consumeNames),
        duration = rule.duration or 15,
        chargesPerTrigger = rule.chargesPerTrigger or 1,
        maxCharges = rule.maxCharges or 1,
        refreshOnRetrigger = rule.refreshOnRetrigger ~= false,
        consumeClearsAll = rule.consumeClearsAll == true,
    }
end

local function SetInferRule(id, data)
    EnsureDB()
    id = tonumber(id)
    if not id or id <= 0 then return false, "id" end
    data = data or {}
    local tIDs, tNames = ParseTokens(data.trigger)
    if #tIDs == 0 and #tNames == 0 then return false, "trigger" end
    local rawDur = tonumber(data.duration)
    local duration
    if not rawDur or rawDur <= 0 then
        duration = 15
    elseif rawDur < 0.5 then
        duration = 0.5
    elseif rawDur > 3600 then
        duration = 3600
    else
        duration = rawDur
    end
    local gain = tonumber(data.chargesPerTrigger)
    if not gain or gain <= 0 then gain = 1 else gain = math.floor(gain) end
    local maxC = tonumber(data.maxCharges)
    if not maxC or maxC <= 0 then maxC = 1 else maxC = math.floor(maxC) end
    if maxC < gain then maxC = gain end
    local cIDs, cNames = ParseTokens(data.consume)
    AP_DB.spotlight.auraInferRules[id] = {
        triggerIDs = tIDs,
        triggerNames = tNames,
        consumeIDs = cIDs,
        consumeNames = cNames,
        duration = duration,
        chargesPerTrigger = gain,
        maxCharges = maxC,
        refreshOnRetrigger = data.refreshOnRetrigger ~= false,
        consumeClearsAll = data.consumeClearsAll == true,
    }
    inferCharges, inferExpiry = 0, 0
    ScheduleCustomAuraCheck()
    return true
end

local function MatchesInferList(ids, names, spellID, eventName)
    if IDListMatches(ids, spellID) then return true end
    local name = eventName or GetSpellNameByID(spellID)
    if not name then return false end
    if names then
        for _, n in ipairs(names) do
            if name == n or name:find(n, 1, true) ~= nil then return true end
        end
    end
    return false
end

local function IsInferBuffActive(id)
    local cfg = GetInferRule(id)
    if not cfg then return false end
    local now = GetTime and GetTime() or 0
    if inferCharges <= 0 or now >= inferExpiry then
        inferCharges, inferExpiry = 0, 0
        return false
    end
    return true
end

local function HandleInferCast(spellID, eventName)
    EnsureDB()
    if AP_DB.spotlight.auraMonitorMode ~= MODE_CUSTOM then return end
    local id = AP_DB.spotlight.auraMonitorID
    local cfg = GetInferRule(id)
    if not cfg then return end
    local now = GetTime and GetTime() or 0
    if now >= inferExpiry then inferCharges = 0 end
    local gain = tonumber(cfg.chargesPerTrigger) or 1
    local maxC = tonumber(cfg.maxCharges) or 1
    if MatchesInferList(cfg.triggerIDs, cfg.triggerNames, spellID, eventName) then
        local wasActive = inferCharges > 0 and now < inferExpiry
        if cfg.refreshOnRetrigger ~= false or not wasActive then
            inferExpiry = now + (cfg.duration or 15)
        end
        local base = wasActive and inferCharges or 0
        inferCharges = math.min(maxC, base + gain)
        if EvaluateCustomAura then EvaluateCustomAura() end
    elseif MatchesInferList(cfg.consumeIDs, cfg.consumeNames, spellID, eventName) then
        if inferCharges > 0 and now < inferExpiry then
            if cfg.consumeClearsAll then
                inferCharges, inferExpiry = 0, 0
            else
                inferCharges = inferCharges - 1
                if inferCharges <= 0 then
                    inferCharges, inferExpiry = 0, 0
                end
            end
            if EvaluateCustomAura then EvaluateCustomAura() end
        end
    end
end

-- 核心技能当前是否可用（冷却好了）——核心奥义模式的状态监视
local function IsCoreSkillReady()
    EnsureDB()
    local db = AP_DB.spotlight
    local spellID = type(db.coreSpellID) == "number" and db.coreSpellID or nil
    local spellName = db.coreSpell
    if not spellName or spellName == "" then spellName = db.customSpell end
    local target = spellID or spellName
    if not target or target == "" then return false end
    if type(IsUsableSpell) == "function" then
        local ok, usable = pcall(IsUsableSpell, target)
        if ok and usable ~= nil and not IsSecretValue(usable) then
            return usable and true or false
        end
    end
    if C_Spell and C_Spell.IsSpellUsable then
        local ok, usable = pcall(C_Spell.IsSpellUsable, target)
        if ok and usable ~= nil and not IsSecretValue(usable) then
            return usable and true or false
        end
    end
    if type(GetSpellCooldown) == "function" then
        local ok, start, duration = pcall(GetSpellCooldown, target)
        if ok and start ~= nil and not IsSecretValue(start) and not IsSecretValue(duration) then
            return start == 0 or (duration or 0) == 0
        end
    end
    return true
end

local function ShouldShowAura()
    EnsureDB()
    local db = AP_DB.spotlight
    local mode = db.auraMonitorMode
    if mode == MODE_OFF then return false end
    if not IsUnlocked() then return false end
    if db.coreEffectFaction == "OFF" then return false end
    if mode == MODE_CORE then
        return IsCoreSkillReady()
    elseif mode == MODE_CUSTOM then
        local id = db.auraMonitorID
        if id <= 0 then return false end
        if SafeHasPlayerAura(id) then return true end
        -- 战斗中光环数据被客户端标成 secret 时，用施法推算兜底
        if inCombat then return IsInferBuffActive(id) end
        return false
    end
    return false
end

local shownClassToken, shownFactionID

-- 实战状态同步：
--   核心奥义模式 = 战斗中核心技能可用就持续显示，冷却/不可用就隐藏；
--   光环ID模式   = 战斗中该增益光环存在就持续显示，光环结束立即隐藏，可无限次重新出现；
--   脱战、关闭、未解锁统一隐藏。
SyncAuraState = function()
    if previewActive then return end
    EnsureDB()
    local mode = AP_DB.spotlight.auraMonitorMode
    -- 核心奥义模式只在战斗中生效；光环ID模式在战斗外也跟随光环是否存在
    if not inCombat and mode ~= MODE_CUSTOM then
        if frame:IsShown() then
            triggerToken = triggerToken + 1
            frame:Hide()
        end
        return
    end
    if ShouldShowAura() then
        local classToken = CurrentClass()
        local factionID = GetEffectFaction()
        if not frame:IsShown() or shownClassToken ~= classToken or shownFactionID ~= factionID then
            local theme = (THEMES[classToken] and THEMES[classToken][factionID]) or DEFAULT_THEME
            local shapeName = THEME_SHAPES[classToken] and THEME_SHAPES[classToken][factionID]
            ApplyTheme(theme, shapeName)
            shownClassToken, shownFactionID = classToken, factionID
            triggerToken = triggerToken + 1
            frame:Show()
        end
    elseif frame:IsShown() then
        triggerToken = triggerToken + 1
        frame:Hide()
    end
end

local auraDebugLog = false
local function ToggleAuraDebugLog()
    auraDebugLog = not auraDebugLog
    print("|cffffd700[AP]|r 光环监视调试日志：" .. (auraDebugLog and "已开启" or "已关闭"))
end

local function DebugAuraStateLine(tag)
    local id = GetMonitorID()
    local okHas, has = pcall(HasPlayerAura, id)
    local okShow, should = pcall(ShouldShowAura)
    local direct
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local okD, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
        if okD and type(aura) == "table" then
            local sid, nm = aura.spellId, aura.name
            direct = "id=" .. tostring(IsSecretValue(sid) and "secret" or sid)
                .. " name=" .. tostring(IsSecretValue(nm) and "secret" or nm)
                .. " helpful=" .. tostring(IsSecretValue(aura.isHelpful) and "secret" or aura.isHelpful)
        else
            direct = "ok=" .. tostring(okD) .. " " .. tostring(aura)
        end
    end
    local idxInfo = "n/a"
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local okI, auraI = pcall(C_UnitAuras.GetAuraDataByIndex, "player", 1, "HELPFUL")
        idxInfo = tostring(okI) .. ":" .. type(auraI)
        if okI and type(auraI) == "table" then
            local sid = auraI.spellId or auraI.spellID
            idxInfo = idxInfo .. " sidSecret=" .. tostring(IsSecretValue(sid))
                .. " sid=" .. tostring(IsSecretValue(sid) and "secret" or sid)
        end
    end
    if C_UnitAuras and C_UnitAuras.GetAuraSlots then
        local okS, slots = pcall(C_UnitAuras.GetAuraSlots, "player", "HELPFUL", 40)
        local slotCount = "?"
        if okS and not IsSecretValue(slots) and type(slots) == "table" then
            local okL, len = pcall(function() return #slots end)
            slotCount = okL and tostring(len) or "err"
        end
        idxInfo = idxInfo .. " slots=" .. tostring(okS) .. ":" .. type(slots)
            .. (IsSecretValue(slots) and ":secret" or (":#" .. slotCount))
    end
    print("[AP aura] " .. tag .. " mode=" .. tostring(GetMonitorMode())
        .. " id=" .. tostring(id)
        .. " inCombat=" .. tostring(inCombat)
        .. " preview=" .. tostring(previewActive)
        .. " has=" .. tostring(okHas and tostring(has) or ("ERR:" .. tostring(has)))
        .. " safe=" .. tostring(SafeHasPlayerAura(id))
        .. " should=" .. tostring(okShow and tostring(should) or ("ERR:" .. tostring(should)))
        .. " direct=" .. direct
        .. " idx1=" .. idxInfo
        .. " shown=" .. tostring(frame:IsShown()))
end

EvaluateCustomAura = function()
    if SyncAuraState then SyncAuraState() end
end

local monitorFrame = CreateFrame("Frame")
-- 直接注册普通事件再自行过滤 player，兼容性比 RegisterUnitEvent 更稳
monitorFrame:RegisterEvent("UNIT_AURA")
monitorFrame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
monitorFrame:SetScript("OnEvent", function(_, event, unit, a2, a3, a4)
    if unit ~= "player" then return end
    if event == "UNIT_AURA" then
        local updateInfo = a2
        if auraDebugLog then
            local okDbg, errDbg = pcall(function()
                if type(updateInfo) == "table" and not IsSecretValue(updateInfo) then
                    local added = updateInfo.addedAuras
                    if IsSecretValue(added) then
                        print("[AP aura] UNIT_AURA addedAuras=secret")
                    elseif type(added) == "table" then
                        print("[AP aura] UNIT_AURA added=" .. tostring(#added))
                        for i = 1, math.min(#added, 4) do
                            local a = added[i]
                            if type(a) == "table" and not IsSecretValue(a) then
                                local sid = a.spellId or a.spellID
                                local nm = a.name
                                print("  added[" .. i .. "] sidSecret=" .. tostring(IsSecretValue(sid))
                                    .. " sid=" .. tostring(IsSecretValue(sid) and "secret" or sid)
                                    .. " name=" .. tostring(IsSecretValue(nm) and "secret" or nm))
                            end
                        end
                    else
                        print("[AP aura] UNIT_AURA addedAuras type=" .. type(added))
                    end
                end
                DebugAuraStateLine("UNIT_AURA")
            end)
            if not okDbg then
                print("[AP aura] debug error=" .. tostring(errDbg))
            end
        end
        if EvaluateCustomAura then EvaluateCustomAura() end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        -- 参数位置各版本不同：unit, castGUID/spellName, spellID / spellRank, spellID
        local spellID
        if type(a2) == "number" then
            spellID = a2
        elseif type(a3) == "number" then
            spellID = a3
        elseif type(a4) == "number" then
            spellID = a4
        end
        if spellID and IsSecretValue(spellID) then spellID = nil end
        local eventName
        if type(a2) == "string" and not IsSecretValue(a2) and a2:sub(1, 5) ~= "Cast-" then
            eventName = a2
        end
        if auraDebugLog then
            print("[AP aura] CAST id=" .. tostring(spellID)
                .. " name=" .. tostring(eventName or GetSpellNameByID(spellID))
                .. " inCombat=" .. tostring(inCombat))
        end
        HandleInferCast(spellID, eventName)
    end
end)

local combatFrame = CreateFrame("Frame")
combatFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
combatFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
        combatCheckAcc = 0
        if SyncAuraState then SyncAuraState() end
    else
        inCombat = false
        if SyncAuraState then SyncAuraState() end
    end
end)
local lastDebugShownState = nil
combatFrame:SetScript("OnUpdate", function(_, elapsed)
    if previewActive then return end
    -- 战斗外只有光环ID模式需要继续跟随 buff 状态，其他模式不必轮询
    if not inCombat and GetMonitorMode() ~= MODE_CUSTOM then return end
    combatCheckAcc = combatCheckAcc + elapsed
    if combatCheckAcc < 0.4 then return end
    combatCheckAcc = 0
    if SyncAuraState then SyncAuraState() end
    if auraDebugLog then
        local state = tostring(inCombat) .. ":" .. tostring(frame:IsShown())
        if state ~= lastDebugShownState then
            lastDebugShownState = state
            DebugAuraStateLine("STATE")
        end
    end
end)

-- 调试用：/AP aura 打印当前监视状态与玩家身上的增益光环
local function PrintAuraDebug()
    EnsureDB()
    local db = AP_DB.spotlight
    local id = GetMonitorID()
    print("[AP aura] mode=" .. tostring(db.auraMonitorMode)
        .. " id=" .. tostring(id)
        .. " unlocked=" .. tostring(IsUnlocked())
        .. " coreLevel=" .. tostring(AP_Spotlight and AP_Spotlight.GetCoreLevel and AP_Spotlight.GetCoreLevel())
        .. " faction=" .. tostring(db.coreEffectFaction)
        .. " inCombat=" .. tostring(inCombat)
        .. " preview=" .. tostring(previewActive)
        .. " shown=" .. tostring(frame:IsShown())
        .. " should=" .. tostring(ShouldShowAura()))
    print("[AP aura] spellName=" .. tostring(GetSpellNameByID(id))
        .. " C_UnitAuras=" .. tostring(type(C_UnitAuras))
        .. " GetPlayerAuraBySpellID=" .. tostring(C_UnitAuras and type(C_UnitAuras.GetPlayerAuraBySpellID))
        .. " GetAuraDataByIndex=" .. tostring(C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex))
        .. " UnitBuff=" .. tostring(type(UnitBuff))
        .. " UnitAura=" .. tostring(type(UnitAura)))
    if type(C_UnitAuras) == "table" then
        local funcs = {}
        for k, v in pairs(C_UnitAuras) do
            if type(v) == "function" then funcs[#funcs + 1] = tostring(k) end
        end
        table.sort(funcs)
        print("[AP aura] C_UnitAuras funcs=" .. table.concat(funcs, ","))
        if C_UnitAuras.GetPlayerAuraBySpellID then
            local okA, auraA = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
            print("[AP aura] direct GetPlayerAuraBySpellID(" .. tostring(id) .. ") ok="
                .. tostring(okA) .. " type=" .. type(auraA))
            if okA and type(auraA) == "table" then
                print("[AP aura] direct aura spellId=" .. tostring(auraA.spellId)
                    .. " spellID=" .. tostring(auraA.spellID)
                    .. " name=" .. tostring(auraA.name)
                    .. " isHelpful=" .. tostring(auraA.isHelpful))
            end
        end
    end
    local count = 0
    local function Dump(fn, label, filter)
        if type(fn) ~= "function" then return end
        for i = 1, 40 do
            local r1, r2, r3, r4
            local ok
            if filter then
                ok, r1, r2, r3, r4 = pcall(fn, "player", i, filter)
            else
                ok, r1, r2, r3, r4 = pcall(fn, "player", i)
            end
            if i == 1 then
                print(string.format("[AP aura] %s raw1 ok=%s type(r1)=%s r1=%s r2=%s r3=%s r4=%s",
                    label, tostring(ok), type(r1), tostring(r1), tostring(r2), tostring(r3), tostring(r4)))
            end
            if not ok or type(r1) ~= "string" or r1 == "" then break end
            count = count + 1
            if count <= 15 then
                print(string.format("[AP aura] %s[%d] r1=%s r2=%s r3=%s r4=%s",
                    label, i, tostring(r1), tostring(r2), tostring(r3), tostring(r4)))
            end
        end
    end
    Dump(UnitBuff, "UnitBuff")
    Dump(UnitAura, "UnitAura", "HELPFUL")
    if type(C_UnitAuras) == "table" and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 8 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if i == 1 then
                print("[AP aura] GetAuraDataByIndex[1] ok=" .. tostring(ok)
                    .. " type=" .. type(aura))
            end
            if not ok or type(aura) ~= "table" then break end
            print(string.format("[AP aura] C_UnitAuras[%d] spellId=%s spellID=%s name=%s",
                i, tostring(aura.spellId), tostring(aura.spellID), tostring(aura.name)))
        end
    end
    print("[AP aura] detected buffs=" .. tostring(count))
end

AP_Aura = {
    Trigger = Trigger,
    PrintDebug = PrintAuraDebug,
    ToggleDebugLog = ToggleAuraDebugLog,
    GetTheme = function(classToken, factionID)
        return (THEMES[classToken] and THEMES[classToken][factionID]) or DEFAULT_THEME
    end,
    IsUnlocked = IsUnlocked,
    GetMode = GetMonitorMode,
    SetMode = SetMonitorMode,
    CycleMode = CycleMonitorMode,
    GetMonitorID = GetMonitorID,
    SetMonitorID = SetMonitorID,
    GetInferRule = GetInferRuleForUI,
    SetInferRule = SetInferRule,
    IsEnabled = function()
        EnsureDB()
        return AP_DB.spotlight.auraMonitorMode ~= MODE_OFF
    end,
    SetEnabled = function(value)
        SetMonitorMode(value and MODE_CORE or MODE_OFF)
    end,
    Toggle = function()
        EnsureDB()
        if AP_DB.spotlight.auraMonitorMode == MODE_OFF then
            SetMonitorMode(MODE_CORE)
        else
            SetMonitorMode(MODE_OFF)
        end
        if AP_DB.spotlight.auraMonitorMode ~= MODE_OFF and not IsUnlocked() then
            print("|cffffd700[AP]|r 施放特效需要核心 Lv.30。")
        else
            print("|cffffd700[AP]|r 施放特效：" .. (AP_DB.spotlight.auraMonitorMode ~= MODE_OFF and "已开启" or "已关闭"))
        end
        if AP_Spotlight and AP_Spotlight.RefreshCoreUI then AP_Spotlight.RefreshCoreUI() end
    end,
    Preview = function(classToken, factionID, duration, headSpec)
        -- 流派预览同时展示 30 级施放特效与 50 级头顶特效（不再跳过头顶特效）
        -- headSpec 可选：指定头顶特效的专精序号
        Trigger(
            classToken or CurrentClass(),
            factionID or (AP_DB.flavor and AP_DB.flavor.currentFaction),
            true,
            duration,
            nil,
            nil,
            headSpec
        )
    end,
}

-- 本文件在 Spotlight 之后加载，补刷一次右页「施放特效」开关状态
if AP_Spotlight and AP_Spotlight.RefreshCoreUI then
    AP_Spotlight.RefreshCoreUI()
end
