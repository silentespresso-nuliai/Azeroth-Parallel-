-- ==========================================
-- Aura.lua: 核心 40 级 · 流派施放特效（方案 A：固定屏幕位置）
-- ==========================================
-- 规则：
--   1. 释放核心技能并成功触发高光时，同时开启本流派特效；
--   2. 特效一直存在，直到脱战（PLAYER_REGEN_ENABLED）才消失；
--   3. 触发间隔沿用高光的「释放间隔」，不单独计时；
--   4. 右页「40 级 · 施放特效」开关控制是否允许出现；
--   5. 试放时强制预览 6 秒，方便低等级查看。
-- 注意：这是 2D UI 覆盖层，不是 3D 粒子，也不会修改游戏法术特效。

AP_DB = AP_DB or {}

local function EnsureDB()
    AP_DB.spotlight = AP_DB.spotlight or {}
    if AP_DB.spotlight.auraEnabled == nil then
        AP_DB.spotlight.auraEnabled = true
    end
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
    return AP_Spotlight and AP_Spotlight.GetCoreLevel and AP_Spotlight.GetCoreLevel() >= 40
end

local function CurrentClass()
    local ok, _, token = pcall(UnitClass, "player")
    if ok and token then return token end
    return AP_DB.flavor and AP_DB.flavor.currentClass
end

local function Trigger(classToken, factionID, preview, previewDuration, respectLock, skipHeadAura, headSpec)
    -- 50 级头顶特效独立叠加，不覆盖 40 级环绕
    -- respectLock：试放时只展示当前等级已解锁的特效
    -- skipHeadAura：流派特效预览不带头顶特效（头顶特效只属于核心培养）
    -- headSpec：预览时指定专精序号（流派页右键切换专精用）
    if not skipHeadAura and AP_HeadAura and AP_HeadAura.Trigger then
        AP_HeadAura.Trigger(classToken, factionID, preview, previewDuration, respectLock, headSpec)
    end
    EnsureDB()
    if not preview then
        if not AP_DB.spotlight.auraEnabled then return end
        if not IsUnlocked() then return end
    end

    classToken = classToken or CurrentClass()
    factionID = factionID or (AP_DB.flavor and AP_DB.flavor.currentFaction)
    local theme = (THEMES[classToken] and THEMES[classToken][factionID]) or DEFAULT_THEME
    local shapeName = THEME_SHAPES[classToken] and THEME_SHAPES[classToken][factionID]
    ApplyTheme(theme, shapeName)

    triggerToken = triggerToken + 1
    local token = triggerToken
    frame:Show()

    -- 预览固定 6 秒；实战中一直留到脱战；脱战状态下释放则 6 秒后收起
    if preview then
        if C_Timer and C_Timer.After then
            C_Timer.After(previewDuration or 6, function()
                if triggerToken == token then frame:Hide() end
            end)
        end
    else
        local inCombat = (type(UnitAffectingCombat) == "function" and UnitAffectingCombat("player")) and true or false
        if not inCombat and C_Timer and C_Timer.After then
            C_Timer.After(6, function()
                if triggerToken == token
                    and not (type(UnitAffectingCombat) == "function" and UnitAffectingCombat("player")) then
                    frame:Hide()
                end
            end)
        end
    end
end

local combatFrame = CreateFrame("Frame")
combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
combatFrame:SetScript("OnEvent", function()
    triggerToken = triggerToken + 1
    frame:Hide()
end)

AP_Aura = {
    Trigger = Trigger,
    GetTheme = function(classToken, factionID)
        return (THEMES[classToken] and THEMES[classToken][factionID]) or DEFAULT_THEME
    end,
    IsUnlocked = IsUnlocked,
    IsEnabled = function()
        EnsureDB()
        return AP_DB.spotlight.auraEnabled
    end,
    SetEnabled = function(value)
        EnsureDB()
        AP_DB.spotlight.auraEnabled = value and true or false
        if not AP_DB.spotlight.auraEnabled then
            triggerToken = triggerToken + 1
            frame:Hide()
        end
    end,
    Toggle = function()
        EnsureDB()
        AP_DB.spotlight.auraEnabled = not AP_DB.spotlight.auraEnabled
        if not AP_DB.spotlight.auraEnabled then
            triggerToken = triggerToken + 1
            frame:Hide()
        end
        if AP_DB.spotlight.auraEnabled and not IsUnlocked() then
            print("|cffffd700[AP]|r 施放特效需要核心 Lv.40。")
        else
            print("|cffffd700[AP]|r 施放特效：" .. (AP_DB.spotlight.auraEnabled and "已开启" or "已关闭"))
        end
        if AP_Spotlight and AP_Spotlight.RefreshCoreUI then AP_Spotlight.RefreshCoreUI() end
    end,
    Preview = function(classToken, factionID, duration, headSpec)
        -- 流派预览同时展示 40 级施放特效与 50 级头顶特效（不再跳过头顶特效）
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
