local Sculpt = require(script.Parent.Sculpt)
local Debris = game:GetService("Debris")
local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local mobile = Input.TouchEnabled
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local FX = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local rgb = Color3.fromRGB
local violet, lavender, gold, white =
    rgb(125, 54, 255), rgb(203, 160, 255), rgb(255, 194, 63), rgb(255, 250, 234)
local function palette(kind)
    if kind == "Whitesnake" then
        return rgb(146, 83, 254), rgb(86, 255, 201), rgb(239, 234, 255)
    end
    if kind == "Crazy Diamond" then
        return rgb(246, 65, 127), rgb(126, 229, 255), rgb(255, 231, 246)
    elseif kind == "King Crimson" then
        return rgb(225, 7, 61), rgb(255, 63, 111), rgb(255, 205, 216)
    elseif kind == "Hierophant Green" then
        return rgb(6, 192, 126), rgb(103, 255, 150), rgb(209, 255, 233)
    elseif kind == "Silver Chariot" then
        return rgb(117, 161, 225), rgb(139, 244, 255), rgb(247, 252, 255)
    elseif kind == "The World" then
        return rgb(255, 167, 18), rgb(192, 255, 86), rgb(255, 235, 135)
    end
    return violet, rgb(77, 190, 255), lavender
end
FX.palette = palette
local function point(parent, p)
    local a = Instance.new("Attachment")
    a.Position = p
    a.Parent = parent
    return a
end
local function tween(obj, seconds, props)
    Tween:Create(obj, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function anchor(cf, life)
    local p = Instance.new("Part")
    p.Name = "Pulse"
    p.Size = V(0.1, 0.1, 0.1)
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.Transparency = 1
    p.CFrame = cf
    p.Parent = workspace
    Debris:AddItem(p, life)
    return p
end
local function line(parent, a, b, w, c)
    local l = Instance.new("Beam")
    l.Attachment0, l.Attachment1 = a, b
    l.Width0, l.Width1 = w, 0.01
    l.LightInfluence, l.LightEmission = 0, 0.84
    l.Color = ColorSequence.new(c, white)
    l.FaceCamera = true
    l.Segments = 1
    l.Parent = parent
    return l
end
-- An expanding four-sided flash repeats the pattern on the cowl. Its
-- attachments share the burst's lifetime, including on an interrupted summon.
local function diamond(root, radius, color, duration, tilt)
    local corners = {}
    for i = 1, 4 do
        local theta = i * pi * 0.5 + tilt
        local p = V(cos(theta), 1.25 * sin(theta), 0.12)
        local a = point(root, p * 0.3)
        corners[i] = a
        tween(a, duration, { Position = p * radius })
    end
    for i = 1, 4 do
        local ray = line(root, corners[i], corners[i % 4 + 1], 0.18, color)
        ray.Width1 = 0.06
        tween(ray, duration, { Width0 = 0, Width1 = 0 })
    end
end
local function ring(root, r, w, color, duration, tilt)
    local curve = 0.552285
    local nodes = {}
    for n = 1, 4 do
        local a = n * pi * 0.5
        local d = V(cos(a), sin(a), 0)
        local rot = tilt * A(0, 0, a + pi * 0.5)
        local node = point(root, V(0, 0, 0))
        node.CFrame = CF(tilt:VectorToWorldSpace(d) * 0.26) * rot
        tween(node, duration, { CFrame = CF(tilt:VectorToWorldSpace(d) * r) * rot })
        nodes[n] = node
    end
    for n = 1, 4 do
        local b = line(root, nodes[n], nodes[n % 4 + 1], w, color)
        b.Width1 = w
        b.Segments = mobile and 7 or 12
        b.CurveSize0, b.CurveSize1 = 0.26 * curve, 0.26 * curve
        tween(b, duration, { Width0 = 0, Width1 = 0, CurveSize0 = r * curve, CurveSize1 = r * curve })
    end
end
local function shards(root, count, size, color, duration)
    if mobile then
        count = math.ceil(count * 0.57)
    end
    for i = 1, count do
        local a = 2 * pi * i / count + 0.2 * math.sin(i * 31)
        local d = V(cos(a), sin(a), 0.5 * sin(i * 11))
        local from, to = point(root, d * 0.2), point(root, d * 0.52)
        local beam =
            line(root, from, to, (0.08 + 0.13 * (i % 3)) * size * 0.46, i % 2 == 0 and color or white)
        local dist = size * (0.72 + 0.3 * cos(4 * i))
        tween(from, duration, { Position = d * dist * 0.72 })
        tween(to, duration, { Position = d * dist })
        tween(beam, duration, { Width0 = 0, Width1 = 0 })
    end
end
-- Sixteen-frame, nearest-grid glitter atlas. Retain the built-in glint when
-- editable images are unavailable or the device is out of texture memory.
local function paint(pattern)
    local size = Vector2.new(128, 128)
    local texture = assert(game:GetService("AssetService"):CreateEditableImage({ Size = size }))
    local rgba = buffer.create(128 * 128 * 4)
    for frame = 0, 15 do
        local u = frame / 15
        local r = math.floor(1 + 5 * math.sin(u * pi) ^ 0.72)
        for i = 0, 15 do
            for j = 0, 15 do
                local x, y = math.abs(i - 7), math.abs(j - 7)
                local lit
                if pattern == "heart" then
                    local h = (j - 7) / r
                    lit = x <= r and h >= math.abs(x / r - 0.5) * 0.66 - 0.85 and h <= 1 - x / r * 1.27
                elseif pattern == "cut" then
                    lit = x * 0.8 + math.abs(j + i - 14) * 2.7 <= r
                elseif pattern == "gem" then
                    lit = x * 1.38 + y <= r and (x * 1.38 + y >= r - 2 or i == 6)
                else
                    lit = x + y <= r * 0.72
                        or (x * y == 0 and x + y <= r)
                        or (x == y and x == r - 1 and frame >= 9)
                end
                if lit then
                    local offset = frame % 4 * 32 + i * 2 + (math.floor(frame / 4) * 32 + j * 2) * 128
                    for _, delta in { 0, 1, 128, 129 } do
                        buffer.writeu32(rgba, 4 * (offset + delta), 0xffffffff)
                    end
                end
            end
        end
    end
    texture:WritePixelsBuffer(Vector2.zero, size, rgba)
    return Content.fromObject(texture)
end
local stamps = {}
for _, name in { "spark", "heart", "gem", "cut" } do
    local ok, stamp = pcall(paint, name)
    if not ok then
        break
    end
    stamps[name] = stamp
end
local function sparks(root, color, count, size, life, speed, pattern)
    local glitter = stamps[pattern] or stamps.spark
    local e = Instance.new("ParticleEmitter")
    e.Enabled = false
    e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    if glitter then
        local ok = pcall(function()
            e.TextureContent = glitter
            e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
            e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
        end)
        if not ok then
            e.FlipbookLayout = Enum.ParticleFlipbookLayout.None
            e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        end
    end
    e.Color = ColorSequence.new(white, color)
    e.SpreadAngle = Vector2.new(180, 180)
    e.LightInfluence = 0
    e.LightEmission = 0.95
    e.Speed = NumberRange.new(speed * 0.45, speed)
    e.Acceleration = V(0, 4, 0)
    e.Drag = 2
    e.Rotation = pattern == "heart" and NumberRange.new(-18, 18) or NumberRange.new(0, 180)
    e.RotSpeed = NumberRange.new(-95, 95)
    e.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.08),
        NumberSequenceKeypoint.new(0.16, size),
        NumberSequenceKeypoint.new(1, 0),
    })
    e.Lifetime = NumberRange.new(life * 0.62, life)
    e.Transparency = NumberSequence.new(0.04, 1)
    e.Parent = root
    if count > 0 then
        e:Emit(mobile and math.ceil(count * 0.65) or count)
    end
    return e
end
local function trail(arm, ghost, kind)
    local t = Instance.new("Trail")
    t.Attachment0 = point(arm, V(-0.46, -0.9, 0))
    t.Attachment1 = point(arm, V(0.46, -0.9, 0))
    if kind == "Silver Chariot" and (ghost or arm.Name == "Right Arm") then
        t.Attachment0.Position = V(0, -1.54, 0)
        t.Attachment1.Position = V(0, -3.25, 0)
    end
    t.FaceCamera = true
    t.LightInfluence = 0
    t.LightEmission = 0.66
    t.MinLength = 0.06
    t.Lifetime = ghost and 0.08 or 0.124
    t.WidthScale = NumberSequence.new(1, 0)
    local primary, accent, hot = palette(kind)
    t.Color = ghost and ColorSequence.new(accent, primary) or ColorSequence.new(hot, primary)
    t.Transparency = NumberSequence.new(ghost and 0.37 or 0.12, 1)
    t.Enabled = false
    t.Parent = arm
    return t
end
function FX.bind(s)
    local torso = s.parts.Torso
    local primary, accent, hot = palette(s.kind)
    local glow = Instance.new("Highlight")
    glow.DepthMode = Enum.HighlightDepthMode.Occluded
    glow.Adornee = s.model
    glow.FillColor = primary
    glow.OutlineColor = hot
    glow.Parent = s.model
    local lamp = Instance.new("PointLight")
    lamp.Range = 9
    lamp.Color = primary
    lamp.Parent = torso
    s.glow, s.lamp = glow, lamp
    s.aura = sparks(torso, accent, 0, 0.54, 0.86, 2.7)
    s.aura.Rate = 6
    s.trails = { trail(s.parts["Right Arm"], false, s.kind), trail(s.parts["Left Arm"], false, s.kind) }
    if s.kind == "The World" then
        s.boots = { trail(s.parts["Right Leg"], false, s.kind), trail(s.parts["Left Leg"], false, s.kind) }
    end
    if s.kind == "King Crimson" then
        -- Epitaph's two eyes are centred at (+/-3.67, 10.19, 20.05)
        -- in the sculpt's front view. Attach the glints to the actual head.
        s.epitaph = {}
        for _, side in { -1, 1 } do
            local head = s.parts.Head
            local eye = V(side * 3.67, 10.19, -20.95) / 24
            local a, b = point(head, eye), point(head, eye + V(side * 0.56, 0.066, 0))
            local flash = line(head, a, b, 0.08, rgb(163, 255, 91))
            flash.LightEmission = 1
            flash.Width1 = 0
            flash.Enabled = false
            table.insert(s.epitaph, flash)
        end
    elseif s.kind == "Hierophant Green" then
        s.filaments = {}
        for j = 1, (mobile and 2 or 3) do
            local a, b = point(torso, V(0, 0, 0)), point(torso, V(0, 0, 0))
            local arc = line(torso, a, b, 0.052, accent)
            arc.Segments = 9
            arc.Transparency = NumberSequence.new(0.26, 1)
            arc.CurveSize0, arc.CurveSize1 = 2.6, -1.5
            table.insert(s.filaments, arc)
        end
    elseif s.kind == "Silver Chariot" then
        s.glints = {}
        for j = 1, 2 do
            local glint = Sculpt.control(s.model, "Polish")
            glint.Color = hot
            glint.Material = Enum.Material.Neon
            glint.Size = V(0.033, 0.48, 0.033)
            table.insert(s.glints, glint)
        end
    end
    s.copies = {}
    s.bits = {}
    for j = 1, (mobile and 9 or 15) do
        local p = Sculpt.control(s.model, "Aura")
        p.Material = Enum.Material.Neon
        p.Color = if j % 3 == 0 then accent elseif j % 2 == 0 then primary else hot
        local k = 0.034 + (j % 4) * 0.021
        p.Size = if s.filaments
            then V(k, 2.15 * k, k)
            elseif s.glints then V(0.4 * k, 2.74 * k, 0.4 * k)
            elseif s.epitaph then V(1.33 * k, 1.33 * k, 0.3 * k)
            else V(k, k, k)
        table.insert(s.bits, p)
    end
end
local function borrow(s)
    for j = 1, (mobile and 6 or 10) do
        local arm = Sculpt.control(s.model, "Echo joint")
        local piece = Sculpt.make(
            s.light and "Chariot Core" or s.kind,
            (s.glints or j % 2 == 1) and "Right Arm" or "Left Arm",
            s.model,
            true
        )
        s.copies[j] = { arm = arm, trail = trail(arm, true, s.kind), shape = piece }
    end
end
function FX.summon(cf, recall, kind)
    local primary, accent, hot = palette(kind)
    local root = anchor(cf, 1.05)
    local color = recall and accent or hot
    sparks(root, color, recall and 24 or 48, 1.18, 0.88, 13)
    if not recall then
        if kind == "King Crimson" then
            diamond(root, 3.7, accent, 0.36, 0)
        else
            ring(root, 4.1, 0.43, primary, 0.42, A(pi * 0.49, 0, 0))
        end
        ring(root, 3.74, 0.15, accent, 0.38, A(pi * 0.34, 0.14, 0))
        shards(root, mobile and 9 or 16, 3.3, hot, 0.3)
    else
        ring(root, 2.7, 0.21, color, 0.34, A(0.22, 0, 0.5))
    end
end
-- Asymmetric swept ribbons. Local -Z is the impulse direction and each
-- streak has a bright advancing edge and a tapering wake.
function FX.pressure(cf, kind, length, radius, life)
    local core, edge, hot = palette(kind)
    local base = anchor(cf, life + 0.055)
    local count = mobile and 4 or 7
    local narrow = kind == "Silver Chariot"
    local bend = if narrow
        then 0.03
        elseif kind == "Hierophant Green" then 0.88
        elseif kind == "King Crimson" then -0.62
        else 0.39
    for j = 1, count do
        local angle = j * 2 * pi / count + sin(3 * j) * 0.28
        local path = V(cos(angle), sin(angle), 0)
        local span = radius * (0.74 + 0.25 * cos(j * 3.1)) * (narrow and 0.63 or 1)
        local along = V(0, 0, -length * (0.67 + 0.29 * sin(j * 5)))
        local root = point(base, path * 0.17)
        local tip = point(base, path * span * 0.29 + along * 0.17)
        root.Axis, tip.Axis = path, path
        local ray = line(base, root, tip, 0.04, j % 3 == 0 and hot or j % 2 == 1 and edge or core)
        ray.Width1 = math.min(0.44, radius * 0.15) * (j % 2 == 0 and 0.54 or 1)
        ray.Segments = mobile and 4 or 7
        ray.CurveSize0, ray.CurveSize1 = bend * span, -bend * span * 0.64
        tween(tip, life * 0.82, { Position = path * span + along })
        tween(root, life, { Position = path * span * 1.3 + along * 0.74 })
        tween(ray, life, { Width0 = 0, Width1 = 0, CurveSize0 = 0, CurveSize1 = 0 })
    end
end
function FX.dust(root, wall)
    local dust = Instance.new("ParticleEmitter")
    dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
    dust.Color = ColorSequence.new(rgb(170, 165, 158), rgb(102, 108, 125))
    dust.Lifetime = NumberRange.new(0.26, 0.61)
    dust.Transparency = NumberSequence.new(0.58, 1)
    dust.Size = NumberSequence.new(0.64, wall and 4.7 or 3.65)
    dust.Speed = NumberRange.new(6, 14)
    dust.Rotation = NumberRange.new(-180, 180)
    dust.RotSpeed = NumberRange.new(-80, 80)
    dust.SpreadAngle = Vector2.new(78, 78)
    dust.Drag = 3.8
    dust.Acceleration = V(0, 4, 0)
    dust.Enabled = false
    dust.Parent = root
    dust:Emit(mobile and 6 or 13)
end
function FX.contact(cf, heavy, rapid, kind)
    local primary, accent, hot = palette(kind)
    local p = anchor(cf, 0.52)
    local color = heavy and accent or hot
    local size = heavy and 2.9 or (rapid and 1.04 or 1.44)
    if not rapid or heavy then
        FX.pressure(cf, kind, heavy and 5.9 or 2.75, size, heavy and 0.21 or 0.13)
    end
    shards(p, heavy and 13 or (rapid and 4 or 7), size * 1.22, color, heavy and 0.22 or 0.108)
    local mark = kind == "Crazy Diamond" and "heart"
        or kind == "Hierophant Green" and "gem"
        or kind == "Silver Chariot" and "cut"
        or "spark"
    local spray = sparks(p, color, 0, 0.68, 0.39, heavy and 27 or 14, mark)
    spray.EmissionDirection = Enum.NormalId.Front
    spray.SpreadAngle = Vector2.new(43, 48)
    spray:Emit(heavy and (mobile and 10 or 17) or (mobile and 3 or 7))
    if kind == "Crazy Diamond" then
        diamond(p, size * 1.19, accent, 0.19, 0)
    elseif kind == "The World" and not rapid then
        diamond(p, size * 0.89, primary, 0.18, pi / 4)
    elseif kind == "Silver Chariot" then
        local a = point(p, V(0, 0, 0))
        for _, side in { -1, 1 } do
            local tip = point(p, V(side * size * 1.65, side * size, 0))
            local edge = line(p, a, tip, 0.23, hot)
            tween(edge, 0.13, { Width0 = 0 })
        end
    elseif kind == "Hierophant Green" and not rapid then
        diamond(p, size * 0.78, primary, 0.24, 0.13)
    end
    if heavy and kind == "King Crimson" then
        diamond(p, size, primary, 0.21, 0.15)
    end
end
function FX.hit(p, heavy, kind)
    local primary, accent = palette(kind)
    local pulse = anchor(CF(p), 0.49)
    sparks(pulse, accent, heavy and 26 or 13, 0.9, 0.43, 17)
    local light = Instance.new("PointLight")
    light.Color = primary
    light.Brightness = 3
    light.Range = 6
    light.Parent = pulse
    tween(light, 0.14, { Brightness = 0 })
end

-- A fan of actual R6 arm copies follows staggered, outward-curving trajectories.
local function echoes(s, t)
    local beat = s.cast and s.cast.id == "Beatdown" and s.cast.target and t > 1.38 and t < 3.63
    local active = not s.distant and (s.mode == "rush" and s.kind ~= "The World" or beat) and t >= 0.135
    if not active and not s.echoing then
        return
    end
    if active and #s.copies == 0 then
        borrow(s)
    end
    s.echoing = active
    for i, copy in s.copies do
        if not active then
            Sculpt.place(copy.shape, CF(), 0)
            copy.trail.Enabled = false
            copy.trail:Clear()
            copy.pass = nil
            continue
        end
        local a = (t - 0.135) * (beat and 4.5 or 0.51 / Flow.rate(s.kind)) + (i - 1) / #s.copies
        local u = a % 1
        local pass = math.floor(a)
        local side = i % 2 == 1 and 1 or -1
        local theta = i * 2.4 + pass * 1.84
        local start = V(side * 1.16, 0.5, 0.15)
        local goal =
            V(side * (0.78 + 0.78 * sin(theta)), 0.54 + 1.27 * cos(theta), -3.4 - 0.47 * sin(theta * 3))
        if s.glints then
            start = V(1.16, 0.48, -1.2)
            goal = V(sin(theta) * 1.32, 0.36 + 1.04 * cos(theta), -2.56 - 0.34 * sin(theta * 3))
        end
        local bend = V(side * (0.76 + 0.4 * cos(theta)), 0.74 * sin(theta), 0)
        if s.kind == "Star Platinum" then
            local spread = beat and 1.25 or (1.54 + 0.87 * math.max(0, 1 - t / 0.55))
            bend = V(side * spread, 1.25 * cos(theta), -0.52)
            goal = V(
                side * spread * (0.7 + 0.47 * sin(theta)),
                0.24 + 1.46 * cos(theta),
                -4.05 - 0.63 * sin(2 * theta)
            )
        elseif s.kind == "Crazy Diamond" then
            bend = V(side * 1.16, 0.67 * cos(theta), 0)
            goal = V(0.62 * side, 0.68 + 0.77 * sin(theta), -3.46)
        elseif s.epitaph then
            bend = V(0.33 * side, -0.65, 0)
        elseif s.filaments then
            bend = V(1.45 * side, 0.9 * sin(theta), 0)
        elseif s.glints then
            bend = V(0, 0, 0)
        end
        local v = 1 - (1 - u) ^ 2
        local tip = start:Lerp(goal, v) + bend * sin(pi * v)
        local dir = (goal - start + bend * (pi * cos(pi * v))).Unit
        local frame = s.base * CF(0.17, 0.48, s.glints and -2.14 or -3.52)
        if s.glints then
            dir = V(0.21 * sin(theta) - 0.16, 0.18 * cos(theta), -1).Unit
        end
        copy.arm.CFrame = frame * CFrame.lookAt(tip - dir * 0.89, tip) * A(pi * 0.5, 0, 0)
        if copy.pass ~= pass then
            copy.pass = pass
            copy.trail:Clear()
        end
        Sculpt.place(copy.shape, copy.arm.CFrame, 0.68 * math.sin(pi * u) ^ 0.72)
        copy.trail.Enabled = u < 0.8
    end
end
function FX.animate(s, t, now, visible)
    local _, accent = palette(s.kind)
    for i, b in s.bits do
        local u = (now * 0.62 + i * 0.618) % 1
        local a = i * 2.4 + u * 2
        local r = 1.56 + 0.68 * sin(i * 3.6 + u)
        local rot = if s.epitaph then A(0, 0.42 * sin(a), pi * 0.25) else A(a, u * 6, a)
        b.CFrame = s.parts.Torso.CFrame * CF(cos(a) * r, -2.63 + u * 5.8, sin(a) * r * 0.63) * rot
        b.Transparency = 1 - visible * 0.88 * sin(pi * u)
    end
    local casting = s.mode == "awakening" or s.mode == "show" or s.mode == "hide"
    local attacking = s.mode == "jab" or s.mode == "rush" or s.mode == "finish" or s.cast ~= nil
    if s.epitaph then
        local peak = if s.mode == "awakening"
            then 3.28
            elseif s.mode == "show" then 0.24
            elseif s.mode == "finish" then 0.18
            else nil
        local light = if s.predicting
            then 0.67 + 0.32 * math.sin(now * 12)
            elseif peak then math.max(0, 1 - math.abs(t - peak) / 0.21)
            else 0
        for _, flash in s.epitaph do
            flash.Enabled = light > 0 and visible > 0.35
            flash.Width0 = 0.092 * light * visible
        end
    elseif s.filaments then
        for j, arc in s.filaments do
            local angle = now * 2.3 + j * 2.4
            local radius = attacking and 1.31 or 1.88
            local x, z = cos(angle) * radius, sin(angle) * radius
            arc.Enabled = visible > 0.2
            arc.Attachment0.CFrame = CF(x, -1.85 + 0.5 * sin(angle), z) * A(0, -angle, 1.18)
            arc.Attachment1.CFrame = CF(-z, 1.5 + 0.38 * cos(angle), x) * A(0, -angle - 0.8, 1.07)
            arc.Width0 = visible * (casting and 0.12 or 0.046)
        end
    elseif s.glints then
        local u = (now * 0.68) % 1
        for j, p in s.glints do
            p.CFrame = s.parts["Right Arm"].CFrame
                * CF(0, -1.53 - 1.65 * u, -0.043)
                * A(0, 0, pi * 0.5 * j + 0.43)
            p.Transparency = if s.disarmed then 1 else 1 - visible * math.sin(pi * u) ^ 6
        end
    end
    s.glow.FillTransparency = math.clamp(casting and 0.54 + 0.44 * visible or 0.96, 0, 1)
    s.glow.OutlineTransparency = 1 - visible * (attacking and 0.86 or 0.91)
    s.glow.OutlineColor = attacking and accent or rgb(19, 11, 40)
    s.lamp.Brightness = visible * (casting and 1.6 or (0.66 + 0.19 * math.sin(now * 3)))
    s.aura.Enabled = visible > 0.6
    local kicking = s.boots and (s.mode == "rush" or s.mode == "finish" or s.cast and s.cast.id == "Skip")
        or false
    if s.boots then
        for _, boot in s.boots do
            boot.Enabled = kicking and visible > 0.3
        end
    end
    for _, trailObj in s.trails do
        trailObj.Enabled = attacking and not kicking
    end
    echoes(s, t)
end
function FX.relic(root)
    local lamp = Instance.new("PointLight")
    lamp.Color = gold
    lamp.Range = 5
    lamp.Parent = root
    local e = sparks(root, gold, 0, 0.54, 0.92, 1.81)
    e.Enabled = true
    e.Rate = 9
    return lamp, e
end
function FX.burst(cf, kind)
    local primary, accent, hot = palette(kind)
    local origin = anchor(cf, 1.5)
    ring(origin, 8, 0.61, primary, 0.57, A(pi * 0.48, 0, 0))
    if kind == "King Crimson" then
        diamond(origin, 5.8, accent, 0.49, 0)
        if not mobile then
            diamond(origin, 4.5, hot, 0.35, -0.22)
        end
    else
        ring(origin, 7, 0.24, hot, 0.45, A(pi * 0.35, 0.12, 0.12))
    end
    ring(origin, 4.2, 0.19, accent, 0.36, A(0, 0.6, 0))
    shards(origin, 18, 5.6, hot, 0.26)
    sparks(origin, accent, 36, 0.74, 1.04, 18)
    for j = 1, (mobile and 20 or 37) do
        local angle = j * 2.4
        local d = V(cos(angle), 0.3 + sin(7 * j) * 0.84, sin(angle))
        local cube = Sculpt.control(origin, "Shard")
        cube.Color = if j % 3 == 0 then accent else primary
        cube.Material = Enum.Material.Neon
        cube.Transparency = 0.12
        cube.Size = Vector3.one * (0.11 + 0.13 * (j % 3))
        if kind == "Hierophant Green" then
            cube.Size *= V(0.67, 1.61, 0.67)
        elseif kind == "King Crimson" then
            cube.Size *= V(2.74, 0.35, 0.25)
        elseif kind == "Silver Chariot" then
            cube.Size *= V(0.22, 3.2, 0.22)
        end
        cube.CFrame = cf * CF(d * 1.09) * A(angle, 0, angle)
        tween(cube, 0.45 + 0.07 * (j % 6), {
            CFrame = cf * CF(d * (4 + j % 5)) * A(angle + 2, 1.1, angle + 2),
            Size = Vector3.one * 0.025,
            Transparency = 1,
        })
    end
    -- Short segmented bolts only at the reveal. Leave the silhouette clear afterwards.
    for j = 1, 7 do
        local dir = V(cos(j * 0.898), sin(j * 0.898), sin(j * 7.14) * 0.61)
        local a = point(origin, dir * 0.28)
        for i = 1, 6 do
            local pos = dir * (i * 0.74) + V(sin(i * 21 + j), cos(i * 16 - j), 0) * 0.38
            local b = point(origin, pos)
            local ray = line(origin, a, b, 0.18 - i * 0.016, accent)
            ray.Width1 = ray.Width0 * 0.91
            tween(ray, 0.16 + j * 0.016, { Width0 = 0, Width1 = 0 })
            a = b
        end
    end
end
function FX.gather(cf)
    local center = anchor(cf, 1.35)
    local lamp = Instance.new("PointLight")
    lamp.Range = 13
    lamp.Color = gold
    lamp.Brightness = 0
    lamp.Parent = center
    tween(lamp, 0.96, { Brightness = 3 })
    for i = 1, (mobile and 18 or 32) do
        local d = V(cos(i * 2.4) * 4, sin(i * 13) * 2.6, sin(i * 2.4) * 4)
        local b = Sculpt.control(center, "Ember")
        b.Material = Enum.Material.Neon
        b.Color = i % 2 == 0 and gold or white
        b.Size = V(0.09, 0.09, 0.09) * (1 + i % 3 * 0.55)
        b.Transparency = 0.04
        b.CFrame = cf * CF(d) * A(i, 0, i)
        local t = trail(b, true, "The World")
        t.Attachment0.Position = V(0.052, 0, 0)
        t.Attachment1.Position = V(-0.052, 0, 0)
        t.Lifetime = 0.17
        t.Enabled = true
        Tween:Create(
            b,
            TweenInfo.new(0.68 + (i % 8) * 0.055, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { CFrame = cf, Transparency = 0.45 }
        ):Play()
    end
end
FX.ring = ring
FX.anchor = anchor
FX.shards = shards
FX.sparks = sparks
FX.trail = trail
FX.point = point
return FX
