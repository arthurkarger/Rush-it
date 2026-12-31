-- One aura per stock dummy. The summon and recall are independent of the combat clips.
local Debris = game:GetService("Debris")
local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local mobile = Input.TouchEnabled
local FX = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local rgb = Color3.fromRGB
local violet, lavender, gold, white =
    rgb(125, 54, 255), rgb(203, 160, 255), rgb(255, 194, 63), rgb(255, 250, 234)
local streak = ColorSequence.new(white, violet)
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
local function sparks(root, color, count, size, life, speed)
    local e = Instance.new("ParticleEmitter")
    e.Enabled = false
    e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    e.Color = ColorSequence.new(white, color)
    e.SpreadAngle = Vector2.new(180, 180)
    e.LightInfluence = 0
    e.LightEmission = 0.95
    e.Speed = NumberRange.new(speed * 0.45, speed)
    e.Acceleration = V(0, 4, 0)
    e.Drag = 2
    e.Rotation = NumberRange.new(0, 180)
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
local function trail(arm, ghost)
    local t = Instance.new("Trail")
    t.Attachment0 = point(arm, V(-0.46, -0.9, 0))
    t.Attachment1 = point(arm, V(0.46, -0.9, 0))
    t.FaceCamera = true
    t.LightInfluence = 0
    t.LightEmission = 0.66
    t.MinLength = 0.06
    t.Lifetime = ghost and 0.08 or 0.124
    t.WidthScale = NumberSequence.new(1, 0)
    t.Color = ghost and ColorSequence.new(gold, lavender) or streak
    t.Transparency = NumberSequence.new(ghost and 0.37 or 0.12, 1)
    t.Enabled = false
    t.Parent = arm
    return t
end
function FX.bind(s)
    local torso = s.parts.Torso
    local glow = Instance.new("Highlight")
    glow.DepthMode = Enum.HighlightDepthMode.Occluded
    glow.Adornee = s.model
    glow.FillColor = violet
    glow.OutlineColor = lavender
    glow.Parent = s.model
    local lamp = Instance.new("PointLight")
    lamp.Range = 9
    lamp.Color = violet
    lamp.Parent = torso
    s.glow, s.lamp = glow, lamp
    s.aura = sparks(torso, gold, 0, 0.54, 0.86, 2.7)
    s.aura.Rate = 6
    s.trails = { trail(s.parts["Right Arm"]), trail(s.parts["Left Arm"]) }
    s.copies = {}
    for j = 1, (mobile and 8 or 12) do
        local arm = s.parts[j % 2 == 1 and "Right Arm" or "Left Arm"]:Clone()
        arm:ClearAllChildren()
        arm.Name = "Echo"
        arm.Material = Enum.Material.Neon
        arm.Color = j % 3 == 0 and gold or (j % 2 == 0 and lavender or white)
        arm.Transparency = 1
        arm.Parent = s.model
        s.copies[j] = { arm = arm, trail = trail(arm, true) }
    end
end
function FX.summon(cf, recall)
    local root = anchor(cf, 1.05)
    local color = recall and lavender or gold
    sparks(root, color, recall and 24 or 48, 1.18, 0.88, 13)
    if not recall then
        ring(root, 4.1, 0.43, violet, 0.42, A(pi * 0.49, 0, 0))
        ring(root, 3.74, 0.15, gold, 0.38, A(pi * 0.34, 0.14, 0))
        shards(root, mobile and 9 or 16, 3.3, lavender, 0.3)
    else
        ring(root, 2.7, 0.21, color, 0.34, A(0.22, 0, 0.5))
    end
end
function FX.contact(cf, heavy, rapid)
    local p = anchor(cf, 0.52)
    local color = heavy and gold or lavender
    local size = heavy and 2.9 or (rapid and 1.04 or 1.44)
    if not rapid or not mobile then
        ring(p, size, 0.19, color, heavy and 0.23 or 0.15, A(0, 0.15, 0))
    end
    shards(p, heavy and 13 or (rapid and 4 or 7), size * 1.22, color, heavy and 0.22 or 0.108)
    sparks(p, color, heavy and 17 or 6, 0.58, 0.39, heavy and 23 or 12)
    if heavy then
        ring(p, size * 1.18, 0.11, white, 0.3, A(0.34, -0.14, 0))
    end
end
function FX.hit(p, heavy)
    local pulse = anchor(CF(p), 0.49)
    sparks(pulse, gold, heavy and 26 or 13, 0.9, 0.43, 17)
    local light = Instance.new("PointLight")
    light.Color = gold
    light.Brightness = 3
    light.Range = 6
    light.Parent = pulse
    tween(light, 0.14, { Brightness = 0 })
end

-- A fan of actual R6 arm copies follows staggered, outward-curving trajectories.
local function echoes(s, t)
    local active = s.mode == "rush" and t >= 0.135
    if not active and not s.echoing then
        return
    end
    s.echoing = active
    for i, copy in s.copies do
        if not active then
            copy.arm.Transparency = 1
            copy.trail.Enabled = false
            copy.trail:Clear()
            copy.pass = nil
            continue
        end
        local a = (t - 0.135) * 4.85 + (i - 1) / #s.copies
        local u = a % 1
        local pass = math.floor(a)
        local side = i % 2 == 1 and 1 or -1
        local theta = i * 2.4 + pass * 1.84
        local start = V(side * 1.16, 0.5, 0.15)
        local goal =
            V(side * (0.78 + 0.78 * sin(theta)), 0.54 + 1.27 * cos(theta), -3.4 - 0.47 * sin(theta * 3))
        local bend = V(side * (0.76 + 0.4 * cos(theta)), 0.74 * sin(theta), 0)
        local v = 1 - (1 - u) ^ 2
        local tip = start:Lerp(goal, v) + bend * sin(pi * v)
        local dir = (goal - start + bend * (pi * cos(pi * v))).Unit
        local frame = s.base * CF(0.17, 0.48, -3.52)
        copy.arm.CFrame = frame * CFrame.lookAt(tip - dir * 0.89, tip) * A(pi * 0.5, 0, 0)
        if copy.pass ~= pass then
            copy.pass = pass
            copy.trail:Clear()
        end
        copy.arm.Transparency = 1 - 0.65 * math.sin(pi * u) ^ 0.72
        copy.trail.Enabled = u < 0.8
    end
end
function FX.animate(s, t, now, visible)
    local casting = s.mode == "show" or s.mode == "hide"
    local attacking = s.mode == "jab" or s.mode == "rush" or s.mode == "finish"
    s.glow.FillTransparency = math.clamp(casting and 0.54 + 0.44 * visible or 0.96, 0, 1)
    s.glow.OutlineTransparency = 1 - visible * (attacking and 0.86 or 0.58)
    s.glow.OutlineColor = attacking and gold or lavender
    s.lamp.Brightness = visible * (casting and 4.3 or (0.66 + 0.19 * math.sin(now * 3)))
    s.aura.Enabled = visible > 0.6
    for _, trailObj in s.trails do
        trailObj.Enabled = attacking
    end
    echoes(s, t)
end
return FX
