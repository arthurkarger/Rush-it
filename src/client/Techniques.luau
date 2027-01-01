local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
-- Continuous geometry lives under the cast or the victim. No per-frame instances.
local FX = require(script.Parent.Effects)
local Sculpt = require(script.Parent.Sculpt)
local touch = game:GetService("UserInputService").TouchEnabled
local tween = game:GetService("TweenService")
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local green, ink, jade, mint = rgb(41, 246, 145), rgb(7, 74, 55), rgb(12, 185, 110), rgb(190, 255, 225)
local rose, ice, milk = rgb(255, 82, 145), rgb(140, 230, 255), rgb(255, 248, 240)
local T = {}
local function ease(x)
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
local function facet(parent, name, col, size, glow)
    local p = Sculpt.control(parent, name)
    p.Color, p.Size = col, size
    if glow then
        p.Material = Enum.Material.Neon
    end
    return p
end
local function fade(part, time, props)
    tween:Create(part, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

-- Articulated dark sleeve with a separate moving highlight. The axis of the
-- cylinder is X, and a small overlap hides seams on bends viewed edge-on.
local function cord(folder, count, radius)
    local bones = {}
    local anchor = Sculpt.control(folder, "Vascular line")
    local prev = FX.point(anchor, Vector3.zero)
    local start = prev
    for i = 1, count do
        local p = facet(folder, "Vine", i % 4 == 0 and mint or (i % 2 == 1 and ink or jade), Vector3.one)
        p.Shape = Enum.PartType.Cylinder
        local tip = FX.point(anchor, Vector3.zero)
        local light = Instance.new("Beam")
        light.Attachment0, light.Attachment1 = prev, tip
        light.FaceCamera, light.Segments = true, 1
        light.LightEmission, light.LightInfluence = 0.65, 0
        light.Color = ColorSequence.new(green, mint)
        light.Parent = anchor
        bones[i] = { p = p, tip = tip, beam = light }
        prev = tip
    end
    return function(path, phase, size)
        local origin = path(0)
        local before = origin
        anchor.CFrame = CF(origin)
        start.Position = Vector3.zero
        for i, bone in bones do
            local u = i / count
            local after = path(u)
            local delta = after - before
            local len = delta.Magnitude
            local p = bone.p
            local w = radius * size * (1.1 - 0.26 * u) * (1 + 0.1 * sin(phase - 15 * u))
            local show = len > 0.003 and w > 0.01
            p.Transparency = if show then 0 else 1
            bone.beam.Enabled = show
            if show then
                local axis = CFrame.lookAt(before, after)
                p.CFrame = axis * CF(0, 0, -len * 0.5) * A(0, pi / 2, 0)
                p.Size = V(len + math.min(w * 0.34, len * 0.4), w, w)
                local v = phase * 0.63 - u * 12
                bone.tip.Position = after
                    - origin
                    + (axis.UpVector * cos(v) + axis.RightVector * sin(v)) * w * 0.54
                bone.beam.Width0, bone.beam.Width1 = w * 0.26, w * 0.19
            end
            before = after
        end
        return before
    end
end
function T.vines(folder, bind)
    local lines = { cord(folder, touch and 14 or 22, 0.4) }
    if bind then
        lines[2] = cord(folder, touch and 11 or 17, 0.26)
    end
    local hook = Sculpt.make("Props", "Hook", folder)
    return function(s, t, cf)
        local c, m = s.cast, s.move
        local r = c.target and c.target:FindFirstChild("HumanoidRootPart")
        local goal = (r and r.Position) or c.dest or (c.origin.Position + c.dir * 36)
        local delta = goal - c.origin.Position
        if delta.Magnitude > (bind and 36 or 58) then
            goal = c.origin.Position + delta.Unit * (bind and 36 or 58)
        end
        local pull = ease((t - m.hit) / 0.67)
        local out = ease((t - 0.045) / (m.hit - 0.045))
        local back = ease((t - (bind and 0.61 or 0.96)) / (bind and 0.29 or 0.18))
        local k = out * (1 - back)
        local tension = ease((t - m.hit + 0.055) / 0.21)
        for i, line in lines do
            local side = (i == 1 and bind) and -1 or 1
            local bone = side == -1 and "Left Arm" or "Right Arm"
            local hand = (s.poses or s.parts)[bone]
            local a = (s.poses and hand or hand.CFrame) * V(0, -1, 0)
            local endAt = goal + (bind and V(0.48 * side, 0.4 * side, 0) or V(0, 0.15, 0))
            local length = (endAt - a).Magnitude
            local axis = length > 0.05 and CFrame.lookAt(a, endAt) or cf
            local bend = math.min(4.8, length * 0.17) * (1 - 0.85 * tension + 0.36 * back)
            local function path(u)
                local f = u * k
                local phase = 9 * f - 14 * t + side
                local wing = axis.RightVector * (side * 0.97 + sin(phase) * 0.66)
                local lift = axis.UpVector * (cos(phase) * 0.84 + 0.35)
                return a:Lerp(endAt, f) + (wing + lift) * bend * sin(pi * f)
            end
            local tip = line(path, t * 19, math.sqrt(k))
            if i == 1 then
                local tangent = tip - path(0.96)
                local aim = tangent.Magnitude > 0.001 and CFrame.lookAt(tip, tip + tangent) or axis
                Sculpt.place(hook, aim * A(0, 0, t * 9), k)
                if not bind and t >= m.hit and pull < 1 and not s.distant then
                    local beat = math.floor(pull * 5)
                    if s.action.wake ~= beat then
                        s.action.wake = beat
                        local node = FX.anchor(cf, 0.45)
                        FX.shards(node, 6, 2.2, mint, 0.24)
                        FX.ring(node, 2.3, 0.14, green, 0.29, A(0, 0, 0))
                    end
                end
            end
        end
    end
end

-- Drive the victim's local shoulders relative to the original bind pose.
-- Restore only our own offsets if another animation has taken control.
function T.snare(char)
    local folder = Instance.new("Folder")
    folder.Name = "Emerald coils"
    folder.Parent = workspace
    local line = cord(folder, touch and 24 or 35, 0.44)
    local motors = {}
    for _, name in { "Right Shoulder", "Left Shoulder", "Neck", "RootJoint" } do
        local m = char:FindFirstChild(name, true)
        if m and m.C0 then
            table.insert(motors, { m = m, rest = m.C0, name = name })
        end
    end
    local function release()
        for _, j in motors do
            if j.m.Parent and j.m.C0 == j.last then
                j.m.C0 = j.rest
            end
        end
        folder:Destroy()
    end
    local age = 0
    local function update(root, dt)
        age += dt
        local u = ease(age / 0.34)
        local struggle = sin(age * 17) * 0.08 + sin(age * 7) * 0.06
        local function coil(f)
            local h = f * u
            local a = h * pi * 6.55 + 0.4 + struggle
            local radius = 1 + (1 - u) * 0.58 + struggle * 0.26
            return root.CFrame * V(cos(a) * 2.18 * radius, -1.88 + h * 3.04, sin(a) * 1.15 * radius)
        end
        local tip = line(coil, age * 13, 0.53 + u * 0.47)
        if dt > 0 and math.floor(age * 6) ~= math.floor((age - dt) * 6) then
            FX.sparks(FX.anchor(CF(tip), 0.56), green, 5, 0.48, 0.44, 4, "gem")
        end
        for _, j in motors do
            local m = j.m
            if not m.Parent then
                continue
            end
            if j.last and j.last ~= m.C0 then
                j.rest = m.C0
            end
            local turn = j.name == "Neck" and A(-0.22 + struggle, 0, 0.18 * sin(age * 8))
                or j.name == "RootJoint" and A(0.13 + struggle, 0, struggle)
                or A(0, 0, (j.name == "Right Shoulder" and 1 or -1) * (0.43 + struggle))
            m.C0 = j.rest * CF():Lerp(turn, u)
            j.last = m.C0
        end
    end
    return { draw = update, release = release }
end

-- Each rock rises from the ground, rotates into a fitted shell, then breaks
-- outward on the server finisher. The folder disappears immediately on cancel.
function T.prison(folder)
    local count = touch and 8 or 12
    local rocks = {}
    for i = 1, count do
        local color = i % 2 == 0 and rgb(95, 87, 112) or rgb(68, 65, 85)
        local w = 12 / count
        local p = facet(folder, "Basalt", color, V(w, 3.9 + 0.34 * sin(i * 37), 0.69))
        local ridge = facet(folder, "Fracture", i % 2 == 0 and rose or ice, V(0.084, 3.6, 0.08), true)
        local crown = facet(folder, "Keystone", color:Lerp(milk, 0.23), V(w * 0.84, 1.12, 0.74))
        rocks[i] = { p, ridge, crown }
    end
    return function(goal, t, finished)
        if not goal then
            return
        end
        local burst = finished and ease((t - 2.12) / 0.31) or 0
        -- Chips jump out and are drawn back in before the final fracture.
        local fracture = 0
        for _, stamp in Flow.restoreBeats do
            local age = t - stamp
            if age > 0 and age < 0.36 then
                fracture = sin(age / 0.36 * pi)
            end
        end
        for i, group in rocks do
            local u = ease((t - 0.43 - i % 4 * 0.045) / 0.48)
            local angle = 2 * pi * i / count
            local f = CF(goal)
                * A(0, angle + 0.6 * (1 - u), 0)
                * CF(0, -0.57 - 3.6 * (1 - u) + burst * (i % 4 - 0.5), -1.87 - (1 - u) * 3 - burst * 5)
                * A(-0.24 * (1 - u) + burst * 3, burst * 2, 0.07 * sin(i) + burst * i)
            f *= CF(0, fracture * 0.19, -fracture * (i % 3 + 1) * 0.25) * A(0.24 * fracture, 0, 0)
            group[1].CFrame = f
            group[2].CFrame = f * CF(5.8 / count, 0, -0.36)
            group[3].CFrame = f * CF(0, 1.89, 0.31) * A(-0.65, 0, 0)
            for _, p in group do
                p.Transparency = 1 - u * (1 - burst)
            end
        end
    end
end

function T.rebuild(cf, amount)
    local root = FX.anchor(cf, 1.18)
    FX.sparks(root, ice, 18, 0.81, 0.72, 5, "heart")
    for i = 1, (touch and 9 or 15) do
        local a = i * 2.4
        local p = facet(root, "Restoring shard", i % 2 == 0 and rose or ice, V(0.27, 0.27, 0.085), true)
        p.CFrame = cf * CF(4 * cos(a), sin(i * 19) * 2.5, 4 * sin(a)) * A(i, 0, pi / 4)
        p.Transparency = 0.06
        local trail = FX.trail(p, true, "Crazy Diamond")
        trail.Attachment0.Position, trail.Attachment1.Position = V(-0.09, 0, 0), V(0.09, 0, 0)
        trail.Enabled = true
        tween
            :Create(
                p,
                TweenInfo.new(0.23 + 0.07 * (i % 4), Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                { CFrame = cf * CF(0, 0.34, 0), Transparency = 1 }
            )
            :Play()
    end
    if amount <= 0 then
        return
    end
    local sign = Instance.new("BillboardGui")
    sign.Size = UDim2.fromOffset(100, 32)
    sign.StudsOffset = V(0, 2, 0)
    sign.Parent = root
    local n = Instance.new("TextLabel")
    n.BackgroundTransparency, n.Size, n.TextSize = 1, UDim2.fromScale(1, 1), 22
    n.TextColor3, n.TextStrokeTransparency = ice, 0.19
    n.Font, n.Text, n.Parent = Enum.Font.GothamBold, "+" .. math.ceil(amount), sign
    fade(sign, 1, { StudsOffset = V(0, 4, 0) })
    fade(n, 1.1, { TextTransparency = 1, TextStrokeTransparency = 1 })
end
function T.dial(root, col, erase)
    local n = touch and 12 or 24
    for i = 1, n do
        local angle = i * 2 * pi / n
        local p = facet(
            root,
            erase and "Rift" or "Tick",
            i % 3 == 0 and milk or col,
            V(0.1, erase and 2.4 or i % 3 == 0 and 1.6 or 0.63, 0.09),
            true
        )
        local axis = root.CFrame * A(0, angle, 0)
        p.CFrame = axis * CF(0, 0, -2) * A(pi / 2, 0, 0)
        p.Transparency = 0.1
        local dest = if erase
            then axis * CF(0, sin(i * 8) * 3, -11) * A(1.2, i, 0.72)
            else axis * CF(0, -2.4, -9) * A(pi / 2, 0, 0)
        fade(p, 0.68 + 0.1 * (i % 3), { CFrame = dest, Transparency = 1 })
    end
end
return T
