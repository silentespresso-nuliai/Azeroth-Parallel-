-- ==========================================
-- HeadAura.lua: 核心 50 级 · 专精头顶特效
-- ==========================================
-- 与 Aura.lua 的 40 级环绕特效独立：两个可以同时开着。
-- 颜色默认沿用当前流派主题色，形状按当前专精区分；平衡德固定为银白月光。

AP_DB = AP_DB or {}

local function EnsureDB()
    AP_DB.spotlight = AP_DB.spotlight or {}
    if AP_DB.spotlight.headAuraEnabled == nil then
        AP_DB.spotlight.headAuraEnabled = true
    end
end
EnsureDB()

-- ==========================================
-- 专精 → 头顶特效
-- 索引对应游戏里的专精顺序；德鲁伊有 4 个。
-- ==========================================
local DEFAULT_HEAD = { name = "光环", styles = { "ring", "pulse" } }

local HEAD_STYLES = {
    DRUID = {
        -- 平衡德：月牙 + 上升星点 + 从底部/两侧洒下的月光
        [1] = { name = "月穹星环", styles = { "beam", "rise" }, color = { 0.82, 0.9, 1 }, moon = true },
        -- 野性德：三道斜向抓痕挥砍渐隐 + 少量上升星尘
        [2] = { name = "兽爪血痕", styles = { "claw", "rise" }, color = { 0.9, 0.3, 0.2 } },
        -- 守护德：巨熊掌印（掌心柔光 + 四趾短爪，低频心跳脉冲）
        [3] = { name = "巨熊壁垒", styles = { "ring", "pulse" }, color = { 0.82, 0.58, 0.25 }, shape = "bear" },
        -- 恢复德：星星与激活光斑围成 3D 椭圆花冠缓慢公转
        [4] = { name = "生命花环", shape = "bloom", color = { 0.4, 0.9, 0.5 } },
    },
    PALADIN = {
        -- 神圣：圣光花冠 + 柔和暖金光束
        [1] = { name = "圣光冠冕", styles = { "beam" }, shape = "bloom", color = { 1, 0.88, 0.55 } },
        -- 防护：烈日尖芒 + 炽热金橙脉冲
        [2] = { name = "壁垒光环", styles = { "pulse" }, shape = "sun", color = { 1, 0.65, 0.25 } },
        -- 惩戒：十字圣光 + 圣洁金红
        [3] = { name = "审判之刃", styles = { "rise" }, shape = "cross", color = { 1, 0.65, 0.35 } },
    },
    PRIEST = {
        -- 戒律：真言圣盾 + 圣洁白金脉冲
        [1] = { name = "圣盾光环", styles = { "shield", "pulse" }, shield = true, color = { 0.98, 0.95, 0.85 } },
        -- 神圣：神圣花冠 + 亮金圣光
        [2] = { name = "圣辉冠", styles = { "beam" }, shape = "bloom", color = { 1, 0.88, 0.5 } },
        -- 暗影：暗蚀黑月 + 深邃虚空紫（不带光束，与平衡德月光形成光暗对比）
        [3] = { name = "暗蚀虚空", styles = { "fall", "pulse" }, moon = true, color = { 0.52, 0.15, 0.88 } },
    },
    WARLOCK = {
        -- 痛苦：邪能诅咒阵 + 暗绿腐蚀
        [1] = { name = "痛苦之环", styles = { "fall", "pulse" }, shape = "rune", color = { 0.48, 0.85, 0.20 } },
        -- 恶魔：恶魔利爪 + 邪能紫红
        [2] = { name = "邪能之角", styles = { "claw", "rise" }, color = { 0.75, 0.25, 0.7 } },
        -- 毁灭：混沌狱火烈阳 + 暗红狱火
        [3] = { name = "混沌火冠", styles = { "rise", "pulse" }, shape = "sun", color = { 1.00, 0.28, 0.12 } },
    },
    MAGE = {
        -- 奥术：奥术三角阵 + 秘法紫蓝
        [1] = { name = "奥术符文环", styles = { "ring" }, shape = "rune", color = { 0.5, 0.5, 1 } },
        -- 火焰：炎爆烈阳 + 赤红火光
        [2] = { name = "烈焰王冠", styles = { "rise" }, shape = "sun", color = { 1, 0.4, 0.15 } },
        -- 冰霜：寒冰六棱晶 + 冰晶坠落
        [3] = { name = "冰晶光环", styles = { "shield", "fall" }, shield = true, color = { 0.6, 0.85, 1 } },
    },
    WARRIOR = {
        -- 武器：兵刃重劈三道刃痕 + 炽红战意
        [1] = { name = "刃光冠", styles = { "claw", "pulse" }, color = { 0.90, 0.35, 0.20 } },
        -- 狂怒：血色旋风斩 + 猩红狂暴
        [2] = { name = "血怒之冠", styles = { "rise" }, shape = "vortex", color = { 0.9, 0.2, 0.15 } },
        -- 防护：六角壁垒 + 冷钢灰蓝
        [3] = { name = "铁壁光环", styles = { "shield", "ring" }, shield = true, color = { 0.6, 0.65, 0.8 } },
    },
    ROGUE = {
        -- 刺杀：三道刃痕 + 血腥红
        [1] = { name = "鲜血割喉", styles = { "claw", "rise", "fall" }, color = { 0.88, 0.12, 0.15 } },
        -- 战斗：剑刃乱舞旋风 + 明黄刀光
        [2] = { name = "火药光环", styles = { "ring" }, shape = "vortex", color = { 0.95, 0.85, 0.3 } },
        -- 敏锐：剧毒翡翠涟漪 + 毒液升腾与脉动
        [3] = { name = "淬毒诡影", styles = { "fall", "pulse" }, shape = "ripple", color = { 0.35, 0.92, 0.22 } },
    },
    HUNTER = {
        -- 兽王：野性三爪痕 + 琥珀兽魂
        [1] = { name = "兽魂之环", styles = { "claw", "rise" }, color = { 0.85, 0.65, 0.25 } },
        -- 射击：鹰眼狙击准星 + 翠绿微光
        [2] = { name = "鹰眼狙击", styles = { "beam", "pulse" }, shape = "scope", color = { 0.35, 0.95, 0.55 } },
        -- 生存：游侠追踪罗盘 + 丛林绿
        [3] = { name = "荒野之息", styles = { "ring", "fall" }, shape = "scope", color = { 0.45, 0.82, 0.30 } },
    },
    SHAMAN = {
        -- 元素：锯齿闪电 + 电光蓝
        [1] = { name = "元素之冠", styles = { "beam" }, shape = "bolt", color = { 0.45, 0.72, 1 } },
        -- 增强：风怒黑旋风 + 深青暗蓝
        [2] = { name = "风暴之环", styles = { "rise" }, shape = "vortex", color = { 0.22, 0.48, 0.55 } },
        -- 恢复：潮汐水波 + 碧水青蓝
        [3] = { name = "生命之泉", styles = { "rise" }, shape = "ripple", color = { 0.35, 0.85, 0.8 } },
    },
}

-- ==========================================
-- 头顶粒子层
-- ==========================================
local frame = CreateFrame("Frame", "AP_HeadAuraFrame", UIParent)
frame:SetSize(340, 240)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 110)
frame:SetFrameStrata("BACKGROUND")
frame:EnableMouse(false)
frame:Hide()

local groups = { ring = {}, rise = {}, fall = {}, pulse = {}, beam = {}, claw = {}, shield = {} }

-- 客户端自带柔和光效纹理：优先用无硬边的柔光，缺失时自动回退到已确认存在的 star4 / WHITE8x8
local TEX_STAR  = "Interface\\Cooldown\\star4"
local TEX_SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
local TEX_GLOW  = "Interface\\GLUES\\Models\\UI_Draenei\\GenericGlow64"
local TEX_ALERT = "Interface\\SpellActivationOverlay\\IconAlert"
local TEX_FLAT  = "Interface\\Buttons\\WHITE8x8"

local function ApplyTextureSafe(tex, path)
    local ok, success = pcall(tex.SetTexture, tex, path)
    if not ok or success == false then return false end
    -- 旧客户端不一定有 GetTexture；有的话再确认纹理真的生效
    if type(tex.GetTexture) == "function" then
        local okG, current = pcall(tex.GetTexture, tex)
        if not okG or current == nil or current == false then return false end
    end
    return true
end

local function NewTexture(texture, width, height)
    local tex = frame:CreateTexture(nil, "ARTWORK")
    -- 按顺序尝试：指定纹理 → 施法条柔光 → 德拉尼通用光晕 → 星星 → 纯白块兜底
    for _, path in ipairs({ texture, TEX_SPARK, TEX_GLOW, TEX_STAR, TEX_FLAT }) do
        if ApplyTextureSafe(tex, path) then break end
    end
    tex:SetBlendMode("ADD")
    tex:SetSize(width, height)
    tex:SetVertexColor(0.55, 0.82, 1, 1)
    tex:SetAlpha(0)
    tex:Hide()
    return tex
end

for i = 1, 8 do
    groups.ring[i] = {
        tex = NewTexture("Interface\\Cooldown\\star4", 8 + math.random(0, 10), 8 + math.random(0, 10)),
        angle = (i / 8) * math.pi * 2,
        speed = 0.4 + math.random() * 0.3,
        rx = 70 + math.random(0, 25),
        ry = 12 + math.random(0, 8),
        alpha = 0.5 + math.random() * 0.3,
    }
end

-- 上升星尘：柔和光点 + 星芒，带缩放呼吸（替代原来的小方块）
for i = 1, 10 do
    local baseSize = 8 + math.random(0, 10)
    groups.rise[i] = {
        tex = NewTexture((i % 3 == 0) and TEX_STAR or TEX_GLOW, baseSize, baseSize),
        baseSize = baseSize,
        x = -55 + math.random(0, 110),
        speed = 14 + math.random() * 18,
        phase = math.random(),
        spin = (math.random() - 0.5) * 1.8,
        sway = 5 + math.random() * 6,
    }
end

-- 下坠星尘：同样换成柔和光点，不再用 WHITE8x8 硬方块
for i = 1, 6 do
    local baseSize = 7 + math.random(0, 9)
    groups.fall[i] = {
        tex = NewTexture((i % 2 == 0) and TEX_STAR or TEX_GLOW, baseSize, baseSize),
        baseSize = baseSize,
        x = -55 + math.random(0, 110),
        speed = 18 + math.random() * 20,
        phase = math.random(),
        spin = (math.random() - 0.5) * 2,
    }
end

for i = 1, 3 do
    groups.pulse[i] = {
        tex = NewTexture("Interface\\Cooldown\\star4", 70 + math.random(0, 30), 70 + math.random(0, 30)),
        phase = (i - 1) / 3,
        speed = 0.4 + math.random() * 0.15,
    }
end

-- 月光光束：用 CastingBar-Spark 代替 WHITE8x8，两端自然羽化无硬边
local BEAM_X = { -54, -38, -20, 20, 38, 54 }
for i = 1, 6 do
    groups.beam[i] = {
        tex = NewTexture(TEX_SPARK, 16 + math.random(0, 12), 110 + math.random(0, 40)),
        x = BEAM_X[i] + (math.random() - 0.5) * 6,
        phase = math.random(),
        speed = 0.08 + math.random() * 0.10,
    }
end

-- 野性德专属：三道斜向抓痕（3 根 CastingBar-Spark 压扁拉长后倾斜并行）
for i = 1, 3 do
    local tex = NewTexture(TEX_SPARK, 14, 95)
    local x = -26 + (i - 1) * 26
    local y = 4
    tex:SetPoint("CENTER", frame, "CENTER", x, y)
    if tex.SetRotation then pcall(tex.SetRotation, tex, math.rad(-25)) end
    groups.claw[i] = {
        tex = tex,
        baseX = x,
        baseY = y,
        delay = (i - 1) * 0.12,
    }
end

-- 守护德专属：6 根 CastingBar-Spark 拼成六边形护盾框 + 中心 GenericGlow64 呼吸光晕
local HEX_R = 50
local HEX_CENTER_Y = 10
local shieldGlow = NewTexture(TEX_GLOW, 140, 140)
shieldGlow:SetPoint("CENTER", frame, "CENTER", 0, HEX_CENTER_Y)
for i = 1, 6 do
    local midAngle = math.rad((i - 1) * 60 + 30)
    local ex = math.cos(midAngle) * HEX_R * 0.8660254
    local ey = math.sin(midAngle) * HEX_R * 0.8660254 + HEX_CENTER_Y
    local tex = NewTexture(TEX_SPARK, 60, 12)
    tex:SetPoint("CENTER", frame, "CENTER", ex, ey)
    -- WoW 的 SetRotation 正值为顺时针，这里取负值让横条沿六边形边的方向倾斜
    if tex.SetRotation then pcall(tex.SetRotation, tex, -(midAngle + math.pi / 2)) end
    groups.shield[i] = {
        tex = tex,
        baseX = ex,
        baseY = ey,
    }
end

-- 平衡德专属：一个外圆盘中间扣掉一个偏心小圆，横条填充出真正的月牙
-- 这是“大圆减小圆”，不是半圆弧带；只填充两个圆的交点之间，避免多出圆盖。
-- 横条用柔光纹理 + 1px 步长轻微重叠，消除原来的百叶窗硬边。
local moon = { segments = {}, edgeStars = {}, glowBig = nil, glowSmall = nil }
local MOON_R = 42            -- 外圆半径
local MOON_HOLE_R = 40       -- 被扣掉的小圆半径
local MOON_HOLE_X = 8        -- 小圆向右偏
local MOON_HOLE_Y = 0
local MOON_CENTER_Y = 72
local moonXInt = (MOON_R * MOON_R - MOON_HOLE_R * MOON_HOLE_R + MOON_HOLE_X * MOON_HOLE_X)
    / (2 * MOON_HOLE_X)
local moonYInt = math.sqrt(math.max(0, MOON_R * MOON_R - moonXInt * moonXInt))

local function AddMoonBar(x1, x2, y)
    local w = x2 - x1
    if w < 0.8 then return end
    local tex = NewTexture(TEX_SPARK, w * 1.35, 2.2)
    tex:SetPoint("CENTER", frame, "CENTER", (x1 + x2) / 2, y + MOON_CENTER_Y)
    -- 月牙上下尖端自然变淡（cos 衰减），中间最亮
    local tipFade = math.cos((y / moonYInt) * (math.pi * 0.45))
    local baseAlpha = 0.28 + 0.25 * tipFade
    tex:SetAlpha(baseAlpha)
    moon.segments[#moon.segments + 1] = { tex = tex, base = baseAlpha }
end

for y = -moonYInt, moonYInt, 1 do
    local outerHalf = math.sqrt(math.max(0, MOON_R * MOON_R - y * y))
    local dy = y - MOON_HOLE_Y
    local holeHalf = math.sqrt(math.max(0, MOON_HOLE_R * MOON_HOLE_R - dy * dy))
    local hLeft = MOON_HOLE_X - holeHalf
    local hRight = MOON_HOLE_X + holeHalf
    -- 大圆这一行减去小圆这一行，剩下的就是月牙
    if hLeft > -outerHalf then
        AddMoonBar(-outerHalf, math.min(hLeft, outerHalf), y)
    end
    if hRight < outerHalf then
        AddMoonBar(math.max(hRight, -outerHalf), outerHalf, y)
    end
end

-- 沿月牙外弧线点缀 5 颗微光星尘，柔化几何边缘
local starAngles = { 135, 160, 180, 200, 225 }
for i, deg in ipairs(starAngles) do
    local rad = math.rad(deg)
    local sx = math.cos(rad) * (MOON_R - 1)
    local sy = math.sin(rad) * (MOON_R - 1) + MOON_CENTER_Y
    local st = NewTexture(TEX_STAR, 14 + (i % 2) * 6, 14 + (i % 2) * 6)
    st:SetPoint("CENTER", frame, "CENTER", sx, sy)
    moon.edgeStars[i] = { tex = st, phase = i * 1.2 }
end

-- 月牙背后的两层柔和光晕
moon.glowBig = NewTexture(TEX_GLOW, 130, 130)
moon.glowBig:SetPoint("CENTER", frame, "CENTER", -6, 72)
moon.glowSmall = NewTexture(TEX_STAR, 55, 55)
moon.glowSmall:SetPoint("CENTER", frame, "CENTER", -16, 72)

-- ==========================================
-- 通用抽象图腾（跨职业复用，靠主题色区分）
-- ==========================================
-- 每个图腾都自包含 Clear / Activate / Update，OnUpdate 里不再新建纹理或表。
-- 统一放进 local shapes 字典，避免在文件顶层平铺大量独立 local。
local shapes = {}

do
    -- bloom：3D 椭圆花冠（近处大而亮、远处小而暗，缓慢公转）
    local bloom = { items = {} }
    for i = 1, 12 do
        local isAlert = (i % 2 == 0)
        local size = isAlert and 16 or 10
        bloom.items[i] = {
            tex = NewTexture(isAlert and TEX_ALERT or TEX_STAR, size, size),
            angle = (i / 12) * math.pi * 2,
            speed = 0.32 + math.random() * 0.10,
            baseSize = size,
            phase = i * 0.7,
        }
    end
    bloom.Clear = function()
        for _, p in ipairs(bloom.items) do
            p.tex:Hide()
            p.tex:SetAlpha(0)
        end
    end
    bloom.Activate = function(color)
        for _, p in ipairs(bloom.items) do
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
    end
    bloom.Update = function(t)
        local RX, RY, CY = 58, 24, 26
        for _, p in ipairs(bloom.items) do
            local a = p.angle + t * p.speed
            local depth = 0.5 + 0.5 * math.sin(a)
            local scale = 0.72 + 0.42 * depth
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * RX, CY + math.sin(a) * RY)
            p.tex:SetSize(p.baseSize * scale, p.baseSize * scale)
            p.tex:SetAlpha(0.35 + 0.45 * depth + 0.10 * math.sin(t * 2 + p.phase))
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, a + math.pi / 2) end
        end
    end
    shapes.bloom = bloom
end

do
    -- cross：十字圣光（两根柔光条 + 中心光晕 + 四角星芒）
    local cross = { bars = {}, tips = {} }
    local vbar = NewTexture(TEX_SPARK, 16, 92)
    vbar:SetPoint("CENTER", frame, "CENTER", 0, 18)
    local hbar = NewTexture(TEX_SPARK, 92, 16)
    hbar:SetPoint("CENTER", frame, "CENTER", 0, 18)
    cross.bars[1], cross.bars[2] = vbar, hbar
    local glow = NewTexture(TEX_GLOW, 96, 96)
    glow:SetPoint("CENTER", frame, "CENTER", 0, 18)
    cross.glow = glow
    local tipPos = { { 0, 66 }, { 0, -30 }, { -48, 18 }, { 48, 18 } }
    for i, pos in ipairs(tipPos) do
        local st = NewTexture(TEX_STAR, 14, 14)
        st:SetPoint("CENTER", frame, "CENTER", pos[1], pos[2])
        cross.tips[i] = { tex = st, phase = i * 0.9 }
    end
    cross.Clear = function()
        for _, tex in ipairs(cross.bars) do tex:Hide(); tex:SetAlpha(0) end
        cross.glow:Hide()
        cross.glow:SetAlpha(0)
        for _, p in ipairs(cross.tips) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    cross.Activate = function(color)
        for _, tex in ipairs(cross.bars) do
            tex:SetVertexColor(color[1], color[2], color[3], 1)
            tex:Show()
        end
        cross.glow:SetVertexColor(color[1], color[2], color[3], 1)
        cross.glow:Show()
        local r = math.min(1, color[1] + 0.2)
        local g = math.min(1, color[2] + 0.2)
        local b = math.min(1, color[3] + 0.2)
        for _, p in ipairs(cross.tips) do
            p.tex:SetVertexColor(r, g, b, 1)
            p.tex:Show()
        end
    end
    cross.Update = function(t)
        local breathe = 0.5 + 0.5 * math.sin(t * 1.6)
        local barAlpha = 0.42 + 0.22 * breathe
        for _, tex in ipairs(cross.bars) do tex:SetAlpha(barAlpha) end
        cross.glow:SetAlpha(0.16 + 0.14 * breathe)
        cross.glow:SetScale(0.92 + 0.14 * breathe)
        for _, p in ipairs(cross.tips) do
            p.tex:SetAlpha(0.35 + 0.45 * (0.5 + 0.5 * math.sin(t * 2.6 + p.phase)))
        end
    end
    shapes.cross = cross
end

do
    -- rune：奥术三角阵（三条柔光边 + 三颗顶点星尘 + 中心光晕，缓慢旋转）
    local rune = { edges = {}, stars = {}, glow = nil }
    for i = 1, 3 do
        local tex = NewTexture(TEX_SPARK, 86, 12)
        tex:SetPoint("CENTER", frame, "CENTER", 0, 16)
        rune.edges[i] = tex
    end
    for i = 1, 3 do
        local st = NewTexture(TEX_STAR, 14, 14)
        st:SetPoint("CENTER", frame, "CENTER", 0, 16)
        rune.stars[i] = { tex = st, phase = i * 1.1 }
    end
    local glow = NewTexture(TEX_GLOW, 86, 86)
    glow:SetPoint("CENTER", frame, "CENTER", 0, 16)
    rune.glow = glow
    rune.Clear = function()
        for _, tex in ipairs(rune.edges) do tex:Hide(); tex:SetAlpha(0) end
        for _, p in ipairs(rune.stars) do p.tex:Hide(); p.tex:SetAlpha(0) end
        rune.glow:Hide()
        rune.glow:SetAlpha(0)
    end
    rune.Activate = function(color)
        for _, tex in ipairs(rune.edges) do
            tex:SetVertexColor(color[1], color[2], color[3], 1)
            tex:Show()
        end
        for _, p in ipairs(rune.stars) do
            p.tex:SetVertexColor(1, 1, 1, 1)
            p.tex:Show()
        end
        rune.glow:SetVertexColor(color[1], color[2], color[3], 1)
        rune.glow:Show()
    end
    rune.Update = function(t)
        local R, CY = 48, 16
        local spin = t * 0.35
        for i = 1, 3 do
            local a1 = spin + math.rad(90 + (i - 1) * 120)
            local a2 = spin + math.rad(90 + i * 120)
            local x1, y1 = math.cos(a1) * R, math.sin(a1) * R + CY
            local x2, y2 = math.cos(a2) * R, math.sin(a2) * R + CY
            local edge = rune.edges[i]
            edge:SetPoint("CENTER", frame, "CENTER", (x1 + x2) / 2, (y1 + y2) / 2)
            if edge.SetRotation then
                pcall(edge.SetRotation, edge, -math.atan2(y2 - y1, x2 - x1))
            end
            edge:SetAlpha(0.42 + 0.18 * math.sin(t * 1.8 + i))
            local star = rune.stars[i]
            star.tex:SetPoint("CENTER", frame, "CENTER", x1, y1)
            star.tex:SetAlpha(0.45 + 0.40 * (0.5 + 0.5 * math.sin(t * 2.4 + star.phase)))
        end
        local glowPulse = 0.5 + 0.5 * math.sin(t * 1.5)
        rune.glow:SetScale(0.92 + 0.12 * glowPulse)
        rune.glow:SetAlpha(0.12 + 0.10 * glowPulse)
    end
    shapes.rune = rune
end

do
    -- sun：烈日尖芒（中心亮核 + 4 长 4 短放射尖芒，带正弦微摆）
    local sun = { rays = {}, core = nil }
    sun.core = NewTexture(TEX_STAR, 44, 44)
    sun.core:SetPoint("CENTER", frame, "CENTER", 0, 18)
    for i = 1, 8 do
        local isLong = (i % 2 == 1)
        local ang = math.rad((i - 1) * 45)
        local dist = isLong and 36 or 26
        local tex = NewTexture(TEX_SPARK, isLong and 10 or 7, isLong and 64 or 40)
        tex:SetPoint("CENTER", frame, "CENTER", math.sin(ang) * dist, 18 + math.cos(ang) * dist)
        -- 纹理竖放（高度 > 宽度）：从竖直朝上顺时针旋转 ang 即指向对应方向
        if tex.SetRotation then pcall(tex.SetRotation, tex, ang) end
        sun.rays[i] = { tex = tex, angle = ang, dist = dist, isLong = isLong, phase = i * 0.7 }
    end
    sun.Clear = function()
        sun.core:Hide()
        sun.core:SetAlpha(0)
        for _, p in ipairs(sun.rays) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    sun.Activate = function(color)
        sun.core:SetVertexColor(color[1], color[2], color[3], 1)
        sun.core:Show()
        for _, p in ipairs(sun.rays) do
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
    end
    sun.Update = function(t)
        local breathe = 0.5 + 0.5 * math.sin(t * 2.0)
        local coreSize = 38 + 14 * breathe
        sun.core:SetSize(coreSize, coreSize)
        sun.core:SetAlpha(0.45 + 0.35 * breathe)
        for _, p in ipairs(sun.rays) do
            local sway = math.sin(t * 1.5 + p.phase) * (p.isLong and math.rad(5) or math.rad(3))
            local a = p.angle + sway
            local d = p.dist + (p.isLong and 2 or 1) * breathe
            p.tex:SetPoint("CENTER", frame, "CENTER", math.sin(a) * d, 18 + math.cos(a) * d)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, a) end
            p.tex:SetAlpha((p.isLong and 0.55 or 0.40) + 0.22 * breathe)
        end
    end
    shapes.sun = sun
end

do
    -- bolt：锯齿闪电（3 段折线 + 2 颗折角电弧点，高频闪烁）
    local bolt = { segs = {}, nodes = {} }
    local pts = {
        { -36, 2 }, { 10, 16 }, { -12, 28 }, { 26, 42 },
    }
    for i = 1, 3 do
        local x1, y1 = pts[i][1], pts[i][2]
        local x2, y2 = pts[i + 1][1], pts[i + 1][2]
        local dx, dy = x2 - x1, y2 - y1
        local len = math.sqrt(dx * dx + dy * dy)
        local tex = NewTexture(TEX_SPARK, len + 10, 7)
        tex:SetPoint("CENTER", frame, "CENTER", (x1 + x2) / 2, (y1 + y2) / 2)
        if tex.SetRotation then pcall(tex.SetRotation, tex, -math.atan2(dy, dx)) end
        bolt.segs[i] = tex
    end
    for i = 2, 3 do
        local st = NewTexture(TEX_STAR, 12, 12)
        st:SetPoint("CENTER", frame, "CENTER", pts[i][1], pts[i][2])
        bolt.nodes[i - 1] = { tex = st, phase = i * 1.7 }
    end
    bolt.Clear = function()
        for _, tex in ipairs(bolt.segs) do tex:Hide(); tex:SetAlpha(0) end
        for _, p in ipairs(bolt.nodes) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    bolt.Activate = function(color)
        for _, tex in ipairs(bolt.segs) do
            tex:SetVertexColor(color[1], color[2], color[3], 1)
            tex:Show()
        end
        for _, p in ipairs(bolt.nodes) do
            p.tex:SetVertexColor(math.min(1, color[1] + 0.25), math.min(1, color[2] + 0.25), math.min(1, color[3] + 0.25), 1)
            p.tex:Show()
        end
    end
    bolt.Update = function(t)
        for i, tex in ipairs(bolt.segs) do
            -- 高频不规则闪烁：多个不同频率的绝对值正弦叠加
            local a = math.abs(math.sin(t * 21 + i * 1.9)) * math.abs(math.sin(t * 7.3 + i))
            local alpha = 0.35 + 0.65 * a
            if math.sin(t * 15 + i * 2.4) > 0.86 then alpha = 1 end
            tex:SetAlpha(alpha)
        end
        for _, p in ipairs(bolt.nodes) do
            local flick = math.abs(math.sin(t * 19 + p.phase))
            p.tex:SetAlpha(0.35 + 0.60 * flick)
        end
    end
    shapes.bolt = bolt
end

do
    -- vortex：风怒旋风（4 层下窄上宽的横向椭圆光弧 + 2 颗高速公转星芒）
    local vortex = { layers = {}, orbit = {} }
    local baseY = { -22, -4, 14, 32 }
    local widths = { 42, 62, 82, 102 }
    for i = 1, 4 do
        local tex = NewTexture(TEX_SPARK, widths[i], 10)
        tex:SetPoint("CENTER", frame, "CENTER", 0, baseY[i])
        vortex.layers[i] = {
            tex = tex, baseY = baseY[i], width = widths[i],
            phase = (i - 1) * 1.4, amp = 8 + i * 4,
        }
    end
    for i = 1, 2 do
        local st = NewTexture(TEX_STAR, 14, 14)
        st:SetPoint("CENTER", frame, "CENTER", 0, 6)
        vortex.orbit[i] = { tex = st, phase = (i - 1) * math.pi, speed = 3.2 + i * 0.5 }
    end
    vortex.Clear = function()
        for _, p in ipairs(vortex.layers) do p.tex:Hide(); p.tex:SetAlpha(0) end
        for _, p in ipairs(vortex.orbit) do p.tex:Hide(); p.tex:SetAlpha(0) end
    end
    vortex.Activate = function(color)
        for _, p in ipairs(vortex.layers) do
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
        for _, p in ipairs(vortex.orbit) do
            p.tex:SetVertexColor(math.min(1, color[1] + 0.25), math.min(1, color[2] + 0.25), math.min(1, color[3] + 0.25), 1)
            p.tex:Show()
        end
    end
    vortex.Update = function(t)
        for _, p in ipairs(vortex.layers) do
            local wob = math.sin(t * 3.0 + p.phase)
            local x = wob * p.amp
            local y = p.baseY + math.sin(t * 2.2 + p.phase) * 3
            p.tex:SetPoint("CENTER", frame, "CENTER", x, y)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, wob * 0.14) end
            local w = p.width * (0.92 + 0.10 * math.abs(wob))
            p.tex:SetSize(w, 10)
            p.tex:SetAlpha(0.42 + 0.20 * (0.5 + 0.5 * wob))
        end
        for _, p in ipairs(vortex.orbit) do
            local a = t * p.speed + p.phase
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * 26, 6 + math.sin(a) * 11)
            p.tex:SetAlpha(0.45 + 0.35 * (0.5 + 0.5 * math.sin(t * 6 + p.phase)))
        end
    end
    shapes.vortex = vortex
end

do
    -- ripple：潮汐水波（3 组同心扁椭圆波纹，每组 8 颗星点，由内向外扩散渐隐）
    local ripple = { rings = {} }
    for r = 1, 3 do
        local ring = { items = {}, offset = (r - 1) / 3 }
        for j = 1, 8 do
            local st = NewTexture(TEX_STAR, 12, 12)
            st:SetPoint("CENTER", frame, "CENTER", 0, 10)
            ring.items[j] = { tex = st, angle = (j / 8) * math.pi * 2 }
        end
        ripple.rings[r] = ring
    end
    ripple.Clear = function()
        for _, ring in ipairs(ripple.rings) do
            for _, p in ipairs(ring.items) do p.tex:Hide(); p.tex:SetAlpha(0) end
        end
    end
    ripple.Activate = function(color)
        for _, ring in ipairs(ripple.rings) do
            for _, p in ipairs(ring.items) do
                p.tex:SetVertexColor(color[1], color[2], color[3], 1)
                p.tex:Show()
            end
        end
    end
    ripple.Update = function(t)
        for _, ring in ipairs(ripple.rings) do
            local prog = (t * 0.45 + ring.offset) % 1
            local radius = 12 + prog * 44
            local alpha = (1 - prog) * 0.62
            local size = 8 + (1 - prog) * 6
            for _, p in ipairs(ring.items) do
                local a = p.angle + t * 0.30
                p.tex:SetPoint("CENTER", frame, "CENTER",
                    math.cos(a) * radius, 10 + math.sin(a) * radius * 0.42)
                p.tex:SetSize(size, size)
                p.tex:SetAlpha(alpha)
            end
        end
    end
    shapes.ripple = ripple
end

do
    -- scope：鹰眼狙击准星（8 星圆环 + 四向细针 + 中心锁定星点）
    local scope = { ring = {}, needles = {}, center = nil }
    for i = 1, 8 do
        local st = NewTexture(TEX_STAR, 8, 8)
        st:SetPoint("CENTER", frame, "CENTER", 0, 16)
        scope.ring[i] = { tex = st, angle = (i / 8) * math.pi * 2, phase = i * 0.6 }
    end
    local topNeedle = NewTexture(TEX_SPARK, 5, 18)
    topNeedle:SetPoint("CENTER", frame, "CENTER", 0, 16 + 24)
    local bottomNeedle = NewTexture(TEX_SPARK, 5, 18)
    bottomNeedle:SetPoint("CENTER", frame, "CENTER", 0, 16 - 24)
    local leftNeedle = NewTexture(TEX_SPARK, 18, 5)
    leftNeedle:SetPoint("CENTER", frame, "CENTER", -24, 16)
    local rightNeedle = NewTexture(TEX_SPARK, 18, 5)
    rightNeedle:SetPoint("CENTER", frame, "CENTER", 24, 16)
    scope.needles[1], scope.needles[2] = topNeedle, bottomNeedle
    scope.needles[3], scope.needles[4] = leftNeedle, rightNeedle
    scope.center = NewTexture(TEX_STAR, 16, 16)
    scope.center:SetPoint("CENTER", frame, "CENTER", 0, 16)
    scope.Clear = function()
        for _, p in ipairs(scope.ring) do p.tex:Hide(); p.tex:SetAlpha(0) end
        for _, tex in ipairs(scope.needles) do tex:Hide(); tex:SetAlpha(0) end
        scope.center:Hide()
        scope.center:SetAlpha(0)
    end
    scope.Activate = function(color)
        for _, p in ipairs(scope.ring) do
            p.tex:SetVertexColor(color[1], color[2], color[3], 1)
            p.tex:Show()
        end
        for _, tex in ipairs(scope.needles) do
            tex:SetVertexColor(color[1], color[2], color[3], 1)
            tex:Show()
        end
        scope.center:SetVertexColor(math.min(1, color[1] + 0.2), math.min(1, color[2] + 0.2), math.min(1, color[3] + 0.2), 1)
        scope.center:Show()
    end
    scope.Update = function(t)
        local spin = t * 0.5
        for _, p in ipairs(scope.ring) do
            local a = p.angle + spin
            p.tex:SetPoint("CENTER", frame, "CENTER", math.cos(a) * 34, 16 + math.sin(a) * 34)
            p.tex:SetAlpha(0.45 + 0.30 * (0.5 + 0.5 * math.sin(t * 2.6 + p.phase)))
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, a + math.pi / 2) end
        end
        local breathe = 0.5 + 0.5 * math.sin(t * 2.3)
        local needleAlpha = 0.40 + 0.25 * breathe
        for _, tex in ipairs(scope.needles) do tex:SetAlpha(needleAlpha) end
        local size = 14 + 6 * breathe
        scope.center:SetSize(size, size)
        scope.center:SetAlpha(0.45 + 0.40 * breathe)
    end
    shapes.scope = scope
end

do
    -- bear：巨熊掌印（下方扁椭圆掌心柔光 + 上方扇形 4 趾短粗光爪）
    local bear = { claws = {}, palm = nil }
    local PALM_Y = 8
    bear.palm = NewTexture(TEX_GLOW, 56, 38)
    bear.palm:SetPoint("CENTER", frame, "CENTER", 0, PALM_Y)
    local clawAngles = { -30, -10, 10, 30 }
    for i, deg in ipairs(clawAngles) do
        local angle = math.rad(deg)
        local tex = NewTexture(TEX_SPARK, 11, 34)
        tex:SetPoint("CENTER", frame, "CENTER", math.sin(angle) * 26, PALM_Y + 8 + math.cos(angle) * 24)
        if tex.SetRotation then pcall(tex.SetRotation, tex, angle) end
        bear.claws[i] = { tex = tex, angle = angle }
    end
    bear.Clear = function()
        bear.palm:Hide()
        bear.palm:SetAlpha(0)
        for _, c in ipairs(bear.claws) do c.tex:Hide(); c.tex:SetAlpha(0) end
    end
    bear.Activate = function(color)
        bear.palm:SetVertexColor(color[1], color[2], color[3], 1)
        bear.palm:Show()
        for _, c in ipairs(bear.claws) do
            c.tex:SetVertexColor(color[1], color[2], color[3], 1)
            c.tex:Show()
        end
    end
    bear.Update = function(t)
        local pulse = 0.5 + 0.5 * math.sin(t * 1.5)
        local palmScale = 1.0 + 0.10 * pulse
        bear.palm:SetSize(56 * palmScale, 38 * palmScale)
        bear.palm:SetAlpha(0.16 + 0.20 * pulse)
        local dist = 22 + 3 * pulse
        for _, c in ipairs(bear.claws) do
            c.tex:SetPoint("CENTER", frame, "CENTER", math.sin(c.angle) * 26, PALM_Y + 8 + math.cos(c.angle) * dist)
            c.tex:SetAlpha(0.42 + 0.30 * pulse)
        end
    end
    shapes.bear = bear
end

local elapsedTotal = 0
local updateAcc = 0
local themeColor = { 0.55, 0.82, 1 }
local activeStyles = {
    ring = false, rise = false, fall = false, pulse = false, beam = false,
    claw = false, shield = false,
}
local moonActive = false
local activeShape = nil
local styleStart = 0

local function ApplyHeadTheme(style, color)
    themeColor = color or DEFAULT_HEAD.color or { 0.55, 0.82, 1 }
    styleStart = elapsedTotal

    moonActive = false
    for _, item in ipairs(moon.segments) do
        item.tex:Hide()
        item.tex:SetAlpha(0)
    end
    for _, st in ipairs(moon.edgeStars) do
        st.tex:Hide()
    end
    moon.glowBig:Hide()
    moon.glowSmall:Hide()
    shieldGlow:Hide()
    shieldGlow:SetAlpha(0)

    -- 清理所有通用几何图腾，防止残留到下一个专精
    activeShape = nil
    for _, shape in pairs(shapes) do shape.Clear() end

    for name, list in pairs(groups) do
        activeStyles[name] = false
        for _, p in ipairs(list) do
            p.tex:Hide()
            p.tex:SetAlpha(0)
        end
    end
    for _, name in ipairs(style.styles or DEFAULT_HEAD.styles) do
        if groups[name] then
            activeStyles[name] = true
            for _, p in ipairs(groups[name]) do
                p.tex:SetVertexColor(themeColor[1], themeColor[2], themeColor[3], 1)
                p.tex:Show()
            end
        end
    end

    if style.moon then
        moonActive = true
        for _, item in ipairs(moon.segments) do
            item.tex:SetVertexColor(themeColor[1], themeColor[2], themeColor[3], 1)
            item.tex:Show()
        end
        for _, st in ipairs(moon.edgeStars) do
            st.tex:SetVertexColor(1, 1, 1, 1)
            st.tex:Show()
        end
        moon.glowBig:SetVertexColor(themeColor[1], themeColor[2], themeColor[3], 1)
        moon.glowSmall:SetVertexColor(1, 1, 1, 1)
        moon.glowBig:Show()
        moon.glowSmall:Show()
    end

    -- 守护德专属：中心柔光跟着护盾一起做低频呼吸
    if style.shield then
        shieldGlow:SetVertexColor(themeColor[1], themeColor[2], themeColor[3], 1)
        shieldGlow:SetAlpha(0.18)
        shieldGlow:Show()
    end

    -- 通用几何图腾（bloom / cross / rune）：按主题色染色并激活
    if style.shape then
        local shape = shapes[style.shape]
        if shape then
            activeShape = shape
            shape.Activate(themeColor)
        end
    end
end

frame:SetScript("OnUpdate", function(_, elapsed)
    updateAcc = updateAcc + elapsed
    if updateAcc < 0.025 then return end -- 约 40fps，动画更顺滑
    local dt = updateAcc
    updateAcc = 0
    elapsedTotal = elapsedTotal + dt

    if activeStyles.ring then
        for i, p in ipairs(groups.ring) do
            local a = p.angle + elapsedTotal * p.speed
            local x = math.cos(a) * p.rx
            local y = math.sin(a) * p.ry
            p.tex:SetPoint("CENTER", frame, "CENTER", x, y)
            p.tex:SetAlpha(p.alpha + 0.15 * math.sin(elapsedTotal * 1.8 + i))
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, a) end
        end
    end

    -- 上升星尘：sin 生命周期缩放，避免突然出现/消失
    if activeStyles.rise then
        for i, p in ipairs(groups.rise) do
            local prog = (p.phase + elapsedTotal * p.speed / 160) % 1
            local life = math.sin(prog * math.pi)
            local y = -60 + prog * 145
            local x = p.x + math.sin(elapsedTotal * 1.4 + i) * p.sway
            p.tex:SetPoint("CENTER", frame, "CENTER", x, y)
            p.tex:SetAlpha(life * 0.70)
            local scale = 0.5 + 0.6 * life
            p.tex:SetSize(p.baseSize * scale, p.baseSize * scale)
            if p.tex.SetRotation then
                pcall(p.tex.SetRotation, p.tex, elapsedTotal * p.spin)
            end
        end
    end

    -- 下坠星尘：保持原轨迹，纹理换成柔光点后补上缩放呼吸
    if activeStyles.fall then
        for i, p in ipairs(groups.fall) do
            local prog = (p.phase + elapsedTotal * p.speed / 180) % 1
            local life = math.sin(prog * math.pi)
            local y = 80 - prog * 150
            local x = p.x + math.sin(elapsedTotal * 1.2 + i) * 10
            p.tex:SetPoint("CENTER", frame, "CENTER", x, y)
            p.tex:SetAlpha(life * 0.65)
            local scale = 0.5 + 0.5 * life
            p.tex:SetSize(p.baseSize * scale, p.baseSize * scale)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, elapsedTotal * p.spin) end
        end
    end

    if activeStyles.pulse then
        for i, p in ipairs(groups.pulse) do
            local prog = (p.phase + elapsedTotal * p.speed) % 1
            p.tex:SetPoint("CENTER", frame, "CENTER", 0, 4)
            p.tex:SetScale(0.7 + prog * 1.1)
            p.tex:SetAlpha((1 - prog) * 0.2)
            if p.tex.SetRotation then pcall(p.tex.SetRotation, p.tex, elapsedTotal * 0.3 + i) end
        end
    end

    -- 月光光束：柔和光柱下洒，带轻微呼吸明暗
    if activeStyles.beam then
        for i, p in ipairs(groups.beam) do
            local prog = (p.phase + elapsedTotal * p.speed) % 1
            local life = math.sin(prog * math.pi)
            local y = 40 - prog * 95
            local x = p.x + math.sin(elapsedTotal * 0.7 + i) * 3
            p.tex:SetPoint("CENTER", frame, "CENTER", x, y)
            p.tex:SetAlpha(life * 0.22)
        end
    end

    -- 兽爪血痕：三道抓痕依次挥砍渐隐，每 1.6 秒一轮
    if activeStyles.claw then
        local period = 1.6
        local localT = elapsedTotal - styleStart
        for i, p in ipairs(groups.claw) do
            local t = (localT % period) - p.delay
            local alpha = 0
            local slide = 0
            if t >= 0 and t <= 0.9 then
                local u = t / 0.9
                alpha = math.sin(u * math.pi) * 0.90
                slide = (u - 0.5) * 14
            end
            p.tex:SetPoint("CENTER", frame, "CENTER", p.baseX + slide, p.baseY)
            p.tex:SetAlpha(alpha)
        end
    end

    -- 厚土壁垒：六边形护盾框 + 中心柔光低频厚重呼吸
    if activeStyles.shield then
        local breathe = 0.5 + 0.5 * math.sin(elapsedTotal * 1.2)
        local scale = 1.0 + 0.06 * breathe
        for _, p in ipairs(groups.shield) do
            p.tex:SetPoint("CENTER", frame, "CENTER",
                p.baseX * scale, (p.baseY - HEX_CENTER_Y) * scale + HEX_CENTER_Y)
            p.tex:SetAlpha(0.50 + 0.30 * breathe)
        end
        shieldGlow:SetScale(0.92 + 0.18 * breathe)
        shieldGlow:SetAlpha(0.16 + 0.16 * breathe)
    end

    -- 月牙本体与边缘星尘呼吸
    if moonActive then
        local pulse = 0.85 + 0.15 * math.sin(elapsedTotal * 2.0)
        for _, item in ipairs(moon.segments) do
            item.tex:SetAlpha(item.base * pulse)
        end
        for _, st in ipairs(moon.edgeStars) do
            local twinkle = 0.35 + 0.45 * (0.5 + 0.5 * math.sin(elapsedTotal * 2.8 + st.phase))
            st.tex:SetAlpha(twinkle)
        end
        moon.glowBig:SetAlpha(0.16 + 0.06 * math.sin(elapsedTotal * 1.3))
        moon.glowSmall:SetAlpha(0.30 + 0.12 * math.sin(elapsedTotal * 1.7))
    end

    -- 通用几何图腾动画
    if activeShape then
        activeShape.Update(elapsedTotal)
    end
end)

-- ==========================================
-- 触发 / 开关 / 脱战收起
-- ==========================================
local triggerToken = 0

local function CurrentClass()
    local ok, _, token = pcall(UnitClass, "player")
    if ok and token then return token end
    return AP_DB.flavor and AP_DB.flavor.currentClass
end

-- 旧版天赋树 + 双天赋：读取当前激活天赋组里点数最多的一页。
-- 如果客户端没有旧版天赋树接口，再退回现代专精。
local function GetSpecIndex(classToken)
    if type(GetNumTalentTabs) == "function" and type(GetTalentTabInfo) == "function" then
        local okNum, count = pcall(GetNumTalentTabs)
        if okNum and type(count) == "number" and count > 0 then
            local group = 1
            if type(GetActiveTalentGroup) == "function" then
                local okG, g = pcall(GetActiveTalentGroup)
                if okG and type(g) == "number" and g >= 1 then group = g end
            end

            local bestTab, bestPoints = 1, -1
            for tab = 1, count do
                -- 第三/第四参数是旧版双天赋的“当前天赋组”
                local ok, _, _, points = pcall(GetTalentTabInfo, tab, false, false, group)
                if not ok or type(points) ~= "number" then
                    ok, _, _, points = pcall(GetTalentTabInfo, tab)
                end
                if ok and type(points) == "number" and points > bestPoints then
                    bestPoints = points
                    bestTab = tab
                end
            end

            -- 旧版德鲁伊只有 3 页：第三页是恢复（4）；第二页同时包含猫德与熊德，
            -- 按当前形态区分（Forever/60 级：1 = 熊形态/巨熊形态，3 = 猎豹形态）
            if classToken == "DRUID" and count == 3 then
                if bestTab == 3 then return 4 end
                if bestTab == 2 then
                    local form
                    if type(GetShapeshiftForm) == "function" then
                        local okF, f = pcall(GetShapeshiftForm)
                        if okF then form = f end
                    end
                    if form == 1 then return 3 end
                    return 2
                end
            end
            return bestTab
        end
    end

    if type(GetSpecialization) == "function" then
        local ok, spec = pcall(GetSpecialization)
        if ok and type(spec) == "number" and spec >= 1 then return spec end
    end

    return 1
end

-- 专精数量与两字简称（供流派页「特效预览」按钮显示与右键切换用）
local function GetSpecCount(classToken)
    if classToken == "DRUID" then return 4 end
    return 3
end

local function GetSpecName(classToken, spec)
    if classToken and spec then
        local key = "FLAVOR_SPEC_" .. tostring(classToken) .. "_" .. tostring(spec)
        local name = AP_L and AP_L[key]
        if name and name ~= key then return name end
    end
    return (AP_L and AP_L["FLAVOR_SPEC_UNKNOWN"]) or "专精"
end

local function IsHeadUnlocked()
    return AP_Spotlight and AP_Spotlight.GetCoreLevel and AP_Spotlight.GetCoreLevel() >= 50
end

-- 记住当前正在显示的特效参数：变身时只刷新样式，不改 triggerToken（避免打断隐藏倒计时）
local activeHeadClass, activeHeadFaction, activeHeadSpecOverride

local function ApplyHeadFor(classToken, factionID, specOverride)
    classToken = classToken or CurrentClass()
    factionID = factionID or (AP_DB.flavor and AP_DB.flavor.currentFaction)
    activeHeadClass, activeHeadFaction, activeHeadSpecOverride = classToken, factionID, specOverride
    local spec = specOverride or GetSpecIndex(classToken)
    local style = (HEAD_STYLES[classToken] and HEAD_STYLES[classToken][spec]) or DEFAULT_HEAD

    local bodyTheme = AP_Aura and AP_Aura.GetTheme and AP_Aura.GetTheme(classToken, factionID)
    local color = style.color or (bodyTheme and bodyTheme.color) or { 0.55, 0.82, 1 }

    ApplyHeadTheme(style, color)
end

local function ShowHead(classToken, factionID, specOverride)
    ApplyHeadFor(classToken, factionID, specOverride)
    triggerToken = triggerToken + 1
    frame:Show()
end

local function Trigger(classToken, factionID, preview, previewDuration, respectLock, specOverride)
    EnsureDB()
    -- 实战不再由施放核心技能触发：战斗里核心技能冷却好了就会自动显示
    if not preview then return end
    if respectLock and not IsHeadUnlocked() then
        -- 试放时只展示当前等级已经解锁的特效
        return
    end

    ShowHead(classToken, factionID, specOverride)
    if C_Timer and C_Timer.After then
        local token = triggerToken
        C_Timer.After(previewDuration or 6, function()
            if triggerToken == token then frame:Hide() end
        end)
    end
end

-- ==========================================
-- 实战触发：战斗中核心技能冷却好了就显示，冷却中 / 脱战收起
-- ==========================================
local inCombat = false
local combatCheckAcc = 0

-- 新客户端会把战斗中的冷却/可用性数值标记成 secret，插件不能直接比较；
-- 这里先检测，secret 值就换一种不读数值的判断方式。
local function IsSecretValue(value)
    if type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, value)
    return ok and secret
end

local function IsCoreReady()
    EnsureDB()
    local db = AP_DB.spotlight
    local spellID = type(db.coreSpellID) == "number" and db.coreSpellID or nil
    local spellName = db.coreSpell
    if not spellName or spellName == "" then spellName = db.customSpell end
    local target = spellID or spellName
    if not target or target == "" then return false end

    -- 1) 旧接口：直接问“这个技能现在能不能用”
    if type(IsUsableSpell) == "function" then
        local ok, usable = pcall(IsUsableSpell, target)
        if ok and usable ~= nil and not IsSecretValue(usable) then
            return usable and true or false
        end
    end

    -- 2) 新接口：C_Spell.IsSpellUsable
    if C_Spell and C_Spell.IsSpellUsable then
        local ok, usable = pcall(C_Spell.IsSpellUsable, target)
        if ok and usable ~= nil and not IsSecretValue(usable) then
            return usable and true or false
        end
    end

    -- 3) 老客户端：读冷却时间；如果是 secret 值就跳过比较
    if type(GetSpellCooldown) == "function" then
        local ok, start, duration = pcall(GetSpellCooldown, target)
        if ok and start ~= nil and not IsSecretValue(start) and not IsSecretValue(duration) then
            return start == 0 or (duration or 0) == 0
        end
    end

    -- 全部接口都读不到时（secret 环境），交给外面的「释放间隔」控制频率
    return true
end

local combatFrame = CreateFrame("Frame")
combatFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
if combatFrame.RegisterEvent then
    -- 德鲁伊在熊/猫形态之间切换时，头顶特效立刻换成对应专精的样式
    pcall(combatFrame.RegisterEvent, combatFrame, "UPDATE_SHAPESHIFT_FORM")
end
combatFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
        combatCheckAcc = 0
    elseif event == "UPDATE_SHAPESHIFT_FORM" then
        if frame:IsShown() then
            ApplyHeadFor(activeHeadClass or CurrentClass(), activeHeadFaction, activeHeadSpecOverride)
        end
    else
        inCombat = false
        triggerToken = triggerToken + 1
        frame:Hide()
    end
end)

local lastHeadAt = 0          -- 上次触发时间，用来遵守「释放间隔」
local HEAD_SHOW_SECONDS = 8   -- 每次触发显示多久

combatFrame:SetScript("OnUpdate", function(_, elapsed)
    if not inCombat then return end
    combatCheckAcc = combatCheckAcc + elapsed
    if combatCheckAcc < 0.4 then return end
    combatCheckAcc = 0

    EnsureDB()
    local db = AP_DB.spotlight
    local enabled = db.headAuraEnabled and IsHeadUnlocked() and IsCoreReady()
    local cooldownSec = (db.cooldownMinutes or 1) * 60
    local now = GetTime()
    local canTrigger = cooldownSec <= 0 or lastHeadAt == 0 or (now - lastHeadAt) >= cooldownSec

    if enabled and canTrigger and not frame:IsShown() then
        lastHeadAt = now
        ShowHead()
        local token = triggerToken
        if C_Timer and C_Timer.After then
            C_Timer.After(HEAD_SHOW_SECONDS, function()
                if triggerToken == token and inCombat then
                    triggerToken = triggerToken + 1
                    frame:Hide()
                end
            end)
        end
    elseif (not enabled) and frame:IsShown() then
        triggerToken = triggerToken + 1
        frame:Hide()
    end
end)

AP_HeadAura = {
    Trigger = Trigger,
    GetCurrentSpecIndex = function(classToken)
        return GetSpecIndex(classToken or CurrentClass())
    end,
    GetSpecCount = GetSpecCount,
    GetSpecName = GetSpecName,
    IsUnlocked = IsHeadUnlocked,
    IsEnabled = function()
        EnsureDB()
        return AP_DB.spotlight.headAuraEnabled
    end,
    SetEnabled = function(value)
        EnsureDB()
        AP_DB.spotlight.headAuraEnabled = value and true or false
        if not AP_DB.spotlight.headAuraEnabled then
            triggerToken = triggerToken + 1
            frame:Hide()
        end
    end,
    Toggle = function()
        EnsureDB()
        AP_DB.spotlight.headAuraEnabled = not AP_DB.spotlight.headAuraEnabled
        if not AP_DB.spotlight.headAuraEnabled then
            triggerToken = triggerToken + 1
            frame:Hide()
        end
        if AP_DB.spotlight.headAuraEnabled and not IsHeadUnlocked() then
            print("|cffffd700[AP]|r 头顶特效需要核心 Lv.50。")
        else
            print("|cffffd700[AP]|r 头顶特效：" .. (AP_DB.spotlight.headAuraEnabled and "已开启" or "已关闭"))
        end
        if AP_Spotlight and AP_Spotlight.RefreshCoreUI then AP_Spotlight.RefreshCoreUI() end
    end,
}

-- 本文件在 Spotlight 之后加载，补刷一次右页开关状态
if AP_Spotlight and AP_Spotlight.RefreshCoreUI then
    AP_Spotlight.RefreshCoreUI()
end
