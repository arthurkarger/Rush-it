-- Telegraphs use the same measurements as Duels. Keep the central sightline clear.
local FX = require(script.Parent.Effects)
local Sculpt = require(script.Parent.Sculpt)
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local Tween = game:GetService("TweenService")
local mobile = game:GetService("UserInputService").TouchEnabled
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local up = Vector3.yAxis
local flat = A(pi / 2, 0, 0)
local white = Color3.fromRGB(255, 248, 220)
local DuelEffects = {}
local function fade(item, span, goals)
    Tween:Create(item, TweenInfo.new(span, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
end
local function tile(folder, cf, size, color, alpha)
    local p = Sculpt.control(folder, "Trace")
    p.Material = Enum.Material.Neon
    p.Color = color
    p.Size = size
    p.CFrame = cf
    p.Transparency = alpha
    return p
end
local function ribbon(at, a, b, color, width)
    local beam = Instance.new("Beam")
    beam.Attachment0, beam.Attachment1 = a, b
    beam.LightEmission, beam.LightInfluence = 0.85, 0
    beam.FaceCamera = true
    beam.Color = ColorSequence.new(color, white)
    beam.Width0, beam.Width1 = width, width
    beam.Segments = mobile and 6 or 10
    beam.Parent = at
    return beam
end
-- Four cubic arcs, one pivot. No attachments are allocated on the render loop.
local function ring(folder, r, color, w)
    local root = Sculpt.control(folder, "Boundary")
    local nodes, arcs = {}, {}
    for i = 1, 4 do
        local a = i * pi / 2
        nodes[i] = FX.point(root, V(cos(a) * r, 0, sin(a) * r))
        nodes[i].Axis = V(-sin(a), 0, cos(a))
    end
    for i = 1, 4 do
        local arc = ribbon(root, nodes[i], nodes[i % 4 + 1], color, w)
        arc.CurveSize0, arc.CurveSize1 = r * 0.552285, r * 0.552285
        arcs[i] = arc
        arc.Transparency = NumberSequence.new(0.27)
    end
    return root,
        function(radius)
            for i, node in nodes do
                local a = i * pi / 2
                node.Position = V(cos(a) * radius, 0, sin(a) * radius)
                arcs[i].CurveSize0, arcs[i].CurveSize1 = radius * 0.552285, radius * 0.552285
            end
        end
end
function DuelEffects.field(time, color)
    local r = Moves.stopRadius[time.id]
    if not r or not time.center then
        return
    end
    local base = CF(time.center - up * 2.85)
    local root = FX.anchor(base, math.max(0.1, time.finish - time.stamp + 0.23))
    time.dial = root
    ring(root, r, color, 0.18).CFrame = base
    local star = time.id == "StarStop"
    local n = star and 10 or 12
    local ticks = {}
    for i = 1, n do
        local cf = base * A(0, 2 * pi * i / n, 0)
        local size = i % (star and 2 or 3) == 0 and 2.45 or 1.4
        ticks[i] = tile(root, cf * CF(0, 0, -r + size * 0.7), V(0.39, 0.09, size), color, 0.26)
        if star and i % 2 == 0 then
            local p = cf * V(0, 0, -r * 0.91)
            local q = cf * A(0, 4 * pi / 5, 0) * V(0, 0, -r * 0.91)
            tile(root, CFrame.lookAt((p + q) * 0.5, q), V(0.078, 0.054, (p - q).Magnitude), color, 0.68)
        end
    end
    local hand = tile(root, base, V(0.18, 0.07, r * 0.83), white, 0.43)
    local prior = 0
    time.draw = function(now)
        local fraction = math.clamp((now - time.stamp) / math.max(0.01, time.finish - time.stamp), 0, 1)
        local index = math.floor(fraction * n)
        if index ~= prior then
            for k = prior + 1, index do
                ticks[k].Transparency = 0.91
            end
            prior = index
        end
        hand.CFrame = base * A(0, 2 * pi * fraction, 0) * CF(0, 0.08, -r * 0.5)
    end
end

function DuelEffects.echo(time, at)
    if not time or not time.dial or time.id ~= "StarStop" then
        return
    end
    local color = FX.palette("Star Platinum")
    local r = Moves.echoRadius
    local center = CF(at)
    ring(time.dial, r, color, 0.12).CFrame = center * CF(0, -2.8, 0)
    for i = 1, 5 do
        local axis = center * A(0, i * pi * 0.4, 0)
        local p = axis * V(0, 0, -r * 0.71)
        local q = axis * A(0, pi * 0.8, 0) * V(0, 0, -r * 0.71)
        local edge =
            tile(time.dial, CFrame.lookAt((p + q) * 0.5, q), V(0.115, 0.085, (p - q).Magnitude), color, 0.36)
        fade(edge, 0.35, { CFrame = edge.CFrame + V(0, -2.67, 0), Transparency = 0.16 })
    end
end
local function markers(x, n, col)
    x.ticks = {}
    for i = 1, n do
        x.ticks[i] = tile(x.folder, CF(), V(0.21, 0.09, 1.7), i % 2 == 1 and white or col, 0.31)
    end
end
local function erase(x)
    if x.boundary then
        x.boundary:Destroy()
        x.boundary = nil
    end
    if x.outer then
        x.outer:Destroy()
        x.outer = nil
    end
    if x.ticks then
        for _, piece in x.ticks do
            piece:Destroy()
        end
        x.ticks = nil
    end
end
function DuelEffects.warn(s, x, t, cf)
    local cast = s.cast
    local id = cast.id
    local col, edge = FX.palette(s.kind)
    local r = Moves.stopRadius[id]
    local duration = s.move.hit
    local center = cf.Position - up * 2.87
    local lane = false
    if id == "Roller" then
        r = 8.3
        center = cast.dest + up * 0.14
        if t >= 1.98 then
            r = 12
        end
        duration = Moves.rollerEnd
    elseif id == "Beatdown" and cast.target and t >= 3.49 then
        local victim = cast.target:FindFirstChild("HumanoidRootPart")
        if not victim then
            return
        end
        center = victim.Position - up * 2.88
        r = Moves.crashRadius
        duration = Moves.collapse
    elseif id == "Breaker" or (id == "Slash" and cast.air) then
        r = id == "Breaker" and Moves.hammerRadius or Moves.diveRadius
        center += cf.LookVector * (id == "Breaker" and 5.1 or 5) - up * (cast.air and (s.airGap or 0) or 0)
    elseif id == "Prison" and cast.connected and t >= 0.82 then
        local target = cast.target and cast.target:FindFirstChild("HumanoidRootPart")
        if not target then
            return
        end
        r = Moves.prisonRadius
        center = target.Position - up * 2.86
        duration = Moves.prisonEnd
    elseif id == "Crusher" and not cast.rising then
        if cast.air then
            r = Moves.crashRadius
            center += cf.LookVector * 5 - up * (s.airGap or 0)
        else
            lane = true
        end
    elseif id == "Skip" and cast.aimed then
        r = cast.marked and Moves.knifeBurst or 2.5
        center = cast.aimed - up * 2.86
    elseif not r then
        return
    end
    local rolling = id == "Roller" and t >= Moves.rollerEnd and Moves.rollerFront(t) < Moves.rollerRadius
    if t >= duration and not rolling then
        if x.ticks then
            erase(x)
        end
        return
    end
    if lane then
        if not x.ticks then
            markers(x, 6, col)
        end
        for i, tick in x.ticks do
            local ridge = Moves.fissure[math.ceil(i / 2)]
            local side = i % 2 == 1 and 1 or -1
            tick.Size = V(0.17, 0.08, 4.56)
            tick.CFrame = cf * CF(side * (ridge[3] - 0.57), -2.88, -ridge[2] + 0.47) * A(0, -side * 0.18, 0)
            tick.Transparency = 0.69 - 0.47 * math.min(1, t / duration)
        end
        return
    end
    if x.radius ~= r then
        erase(x)
        markers(x, mobile and 6 or 12, col)
        x.radius = r
        x.boundary, x.resize = ring(x.folder, r, col, 0.17)
        if id == "Roller" and r == 12 then
            x.outer = ring(x.folder, Moves.rollerRadius, edge, 0.1)
        end
    end
    if rolling then
        r = Moves.rollerFront(t)
        x.resize(r)
    end
    x.boundary.CFrame = CF(center)
    if x.outer then
        x.outer.CFrame = CF(center)
    end
    local p = math.clamp((duration - t) / (id == "Roller" and (t < 0.96 and 3.06 or 2.1) or 1), 0, 1)
    if id == "Roller" and t < 0.96 then
        p = 1 - t / 0.96
    end
    for i, tick in x.ticks do
        local theta = 2 * pi * i / #x.ticks + p * 1.18
        tick.CFrame = CF(center) * A(0, theta, 0) * CF(0, 0.025, -r - 2.3 * p) * A(0, 0.53 * p, 0)
    end
end

-- Whorls converge on the palms. Each beam follows a different stream line.
local function drawIn(cf, kind)
    local col, edge = FX.palette(kind)
    local root = FX.anchor(cf, 0.36)
    local n = mobile and 4 or 7
    for i = 1, n do
        local a = pi * 2 * i / n
        local u = V(cos(a), sin(a) * 0.37, 0)
        local across = V(-sin(a), cos(a), 0)
        local outer = FX.point(root, u * 7.9 + V(0, 0.28, -12.5))
        local inner = FX.point(root, u * 4.4 + V(0, 0.38, -9.4))
        outer.Axis, inner.Axis = across, -across
        local b = ribbon(root, outer, inner, i % 2 == 0 and col or edge, 0.035)
        b.CurveSize0, b.CurveSize1 = 4.1, 1.9
        b.Width1 = 0.47
        fade(inner, 0.18, { Position = V(0, 0.2, -3.2) + across * 0.63 })
        fade(outer, 0.29, { Position = V(0, 0.2, -4.6) + across * 1.36 })
        fade(b, 0.3, { CurveSize0 = 0, CurveSize1 = 0, Width0 = 0, Width1 = 0 })
    end
end
-- A heel paints a tapered arc in its actual sweep plane, mirrored per leg.
local function crescent(cf, r, side, col)
    local root = FX.anchor(cf, 0.31)
    local a = FX.point(root, V(0, 0, -r * 0.55))
    local b = FX.point(root, V(side * r * 0.6, 0, 0.1))
    a.Axis, b.Axis = V(side, 0, 0), V(0, 0, 1)
    local beam = ribbon(root, a, b, col, 0.73)
    beam.Width1 = 0.02
    beam.CurveSize0, beam.CurveSize1 = r * 0.44, r * 0.44
    fade(a, 0.19, { Position = V(0, 0, -r) })
    fade(b, 0.19, { Position = V(side * r, 0, 0.1) })
    fade(beam, 0.23, { Width0 = 0, Width1 = 0, CurveSize0 = r * 0.66, CurveSize1 = r * 0.66 })
end
function DuelEffects.wind(s, t, cf, wind)
    if s.mode ~= "rush" or s.distant then
        return
    end
    if s.kind == "Star Platinum" and s.coil ~= s.start and t < wind + 0.1 then
        s.coil = s.start
        drawIn(cf, s.kind)
    elseif s.kind == "The World" and t >= 0.52 and s.coil ~= s.start then
        s.coil = s.start
        local base = cf * CF(0, -2.86, 0)
        local col = FX.palette(s.kind)
        local pivot = FX.anchor(base, 0.48)
        ring(pivot, Moves.heelRadius, col, 0.12).CFrame = base
    end
end
function DuelEffects.combo(s, t, cf, index)
    if s.distant or not (s.kind == "Star Platinum" or s.kind == "The World") then
        return
    end
    local col, edge = FX.palette(s.kind)
    if s.mode == "rush" then
        if s.kind == "The World" then
            local side = index % 2 == 0 and 1 or -1
            crescent(cf * CF(0, 0.09, 0) * A(0, 0, side * 0.17), 8.8, side, side == 1 and col or edge)
        end
    elseif s.mode == "finish" then
        if s.kind == "Star Platinum" then
            FX.pressure(cf * CF(0, 0.57, -3), s.kind, 10, 4.7, 0.32)
            for _, j in { -1, 1 } do
                FX.ring(
                    FX.anchor(cf * CF(0, 0.4, -7 - j * 2), 0.43),
                    j == 1 and 4.2 or 2.3,
                    0.43,
                    j == 1 and col or white,
                    0.29,
                    A(0, 0, 0)
                )
            end
        else
            for i = 0, 3 do
                crescent(cf * A(0, i * pi * 0.5, 0), Moves.heelRadius, 1, i % 2 == 0 and col or white)
            end
            FX.ring(FX.anchor(cf * CF(0, -1.6, 0), 0.4), Moves.heelRadius, 0.51, col, 0.28, flat)
        end
    end
end

function DuelEffects.rupture(pos, kind, r, dir, mode)
    local col, edge = FX.palette(kind)
    local cam = workspace.CurrentCamera
    if cam and (cam.CFrame.Position - pos).Magnitude > (mobile and 92 or 128) then
        return
    end
    local base = CF(pos + up * 0.16)
    local root = FX.anchor(base, 0.97)
    local rift = mode == "rift" or mode == "echo"
    local fault = mode == "fault"
    local n = if fault then (mobile and 4 or 6) else (mobile and 8 or 14)
    local forward = V(dir.X, 0, dir.Z)
    local facing = forward.Magnitude > 0.05 and CFrame.lookAt(base.Position, base.Position + forward) or base
    for j = 1, n do
        local theta = if fault then (j % 2 == 0 and 1 or -1) * (1.03 + 0.16 * j) else j * pi * 2 / n
        local axis = facing * A(0, theta, 0)
        local height = if rift then 0.56 else (1.76 + 1.23 * sin(j * 7 + 0.9))
        local shard = tile(root, axis * CF(0, 0, -1), V(0.13, 0.16, 2.4), j % 2 == 0 and col or edge, 0.13)
        fade(shard, 0.35, {
            CFrame = axis * CF(0, height, -r * 0.85) * A(0.47, 0, 0.22),
            Size = V(0.05, 0.07, r * 0.42),
            Transparency = 1,
        })
        if not rift then
            local start = axis * CF(0, -0.4, -r * 0.54)
            local slab = tile(root, start, V(1 + j % 3 * 0.58, 0.75, 2.72), Color3.fromRGB(87, 82, 109), 0.06)
            slab.Material = Enum.Material.Concrete
            fade(slab, 0.53, {
                CFrame = axis * CF(0, height, -r * 0.81) * A(-1.05, 0.4, j * 0.73),
                Size = V(0.41, 0.17, 0.32),
                Transparency = 1,
            })
        end
    end
    FX.ring(root, r, 0.58, col, 0.4, flat)
    if not fault then
        FX.ring(root, r * 0.83, 0.23, white, 0.27, A(pi / 2, 0, 0.13))
        FX.pressure(base * A(pi / 2, 0, 0), kind, rift and 6 or 13, rift and 3.2 or 6, 0.33)
    end
    if not rift then
        FX.dust(root, false)
    end
    return root
end
DuelEffects.ring = ring
DuelEffects.tile = tile
return DuelEffects
