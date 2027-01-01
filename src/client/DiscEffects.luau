-- Presentation only. The cast folder owns each moving part. A confirmed
-- extraction is short-lived and survives a handoff to the next attack.
local FX = require(script.Parent.Effects)
local Sculpt = require(script.Parent.Sculpt)
local Rings = require(script.Parent.DuelEffects)
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local Tween = game:GetService("TweenService")
local mobile = game:GetService("UserInputService").TouchEnabled
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local purple, mint, white = FX.palette("Whitesnake")
local flat = A(pi / 2, 0, 0)
local DiscEffects = {}
local function smooth(t)
    local f = math.clamp(t, 0, 1)
    return f * f * (3 - 2 * f)
end
local function part(parent, color, size)
    local p = Sculpt.control(parent, "Iridescence")
    p.Material = Enum.Material.Neon
    p.Size = size
    p.Color = color
    return p
end
local function fade(p, cf, t)
    Tween:Create(
        p,
        TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { CFrame = cf, Transparency = 1 }
    ):Play()
end
function DiscEffects.eject(victim, twin)
    local r = victim and victim:FindFirstChild("HumanoidRootPart")
    if not r then
        return
    end
    local from = r.CFrame * CF(0, 1.42, -0.4)
    local node = FX.anchor(from, 0.67)
    for i = 1, twin and 2 or 1 do
        local spin = i == 1 and 1 or -1
        local disc = Sculpt.make("DISC", "Relic", node)
        local start = from * CF(0, (i - 1) * 0.42, 0) * A(0.28, 0, 0.15 * spin)
        local goal = from * CF(1.76 * spin, 1.37, -1.95) * A(1.2, 2.33 * spin, 0.5 * spin)
        for _, block in disc.blocks do
            local localCF = block.CFrame
            block.CFrame = start * localCF
            fade(block, goal * localCF, 0.58)
        end
        FX.ring(node, 2.6, 0.2, i == 1 and mint or purple, 0.31, flat * A(0, 0.6 * spin, 0))
    end
    FX.sparks(node, mint, 11, 0.38, 0.35, 7)
    return node
end
local function flight(x, c, t, hand, other)
    local times = Moves.discs.DiscArc
    local u = math.clamp((t - times[1]) / (times[2] - times[1]), 0, 2)
    if not x.prop then
        x.prop = Sculpt.make("DISC", "Relic", x.folder)
        x.pivot = Sculpt.control(x.folder, "Wake")
        x.trail = FX.trail(x.pivot, true, "Whitesnake")
        x.trail.Attachment0.Position = V(-0.54, 0, 0)
        x.trail.Attachment1.Position = V(0.54, 0, 0)
    end
    local at = Moves.discPoint(c, u)
    local near = math.clamp((at - c.origin.Position).Magnitude / 4, 0, 1)
    local grip = u < 1 and hand.Position or other.Position
    local cf = CF(grip:Lerp(at, smooth(near))) * A(0.26 * sin(u * pi), 0, 0.29 * cos(t * 11))
    x.pivot.CFrame = cf
    x.trail.Enabled = u > 0 and u < 2
    Sculpt.place(x.prop, cf * A(0, t * 31, 0), smooth(t / 0.09) * (1 - smooth((t - times[3]) / 0.16)))
    return cf
end
local function pool(x, c, t, twin, beats)
    local radii = twin and Moves.eclipseRadius or Moves.acidRadius
    local floor = c.dest + V(0, 0.12, 0)
    local color = twin and purple or mint
    if not x.pool then
        -- The warning always shows the maximum footprint, including the last wave.
        x.pool = Rings.ring(x.folder, twin and radii[1] or radii[#radii], color, 0.12)
        x.pool.CFrame = CF(floor)
        x.gel = part(x.folder, color, V(0.04, 1, 1))
        x.gel.Shape = Enum.PartType.Cylinder
        x.gel.CFrame = CF(floor) * A(0, 0, pi / 2)
        x.motes = {}
        for i = 1, (mobile and 9 or 16) do
            local p = part(x.folder, i % 2 == 0 and mint or purple, V(0.15, 0.15, 0.15))
            if not twin then
                p.Shape = Enum.PartType.Ball
            end
            x.motes[i] = p
        end
        if twin then
            x.orbit = {}
            for i = 1, 2 do
                local disc = Sculpt.make("DISC", "Relic", x.folder)
                local ring = Rings.ring(x.folder, 1.24, i == 1 and mint or purple, 0.16)
                x.orbit[i] = { disc, ring }
            end
        end
    end
    local close = beats[#beats]
    local rise = smooth(t / beats[1])
    local finish = smooth((t - close) / 0.24)
    local radius = radii[#radii] * rise
    if twin then
        radius *= 1 - 0.82 * smooth((t - 0.38) / (close - 0.38))
        for i, pair in x.orbit do
            local angle = i * pi + t * 6
            local at = floor
                + V(
                    cos(angle) * radius * 0.8,
                    3.9 + sin(angle) * 1.6 + 2.4 * sin(t * pi / close),
                    sin(angle) * radius * 0.8
                )
            local cf = CF(at) * A(0.91, 0, 0.6 * sin(angle))
            pair[2].CFrame = cf
            Sculpt.place(pair[1], cf * A(0, angle * 3, 0), rise * (1 - finish))
        end
    end
    x.gel.Transparency = 0.86 + 0.14 * finish
    x.gel.Size = V(0.045, 0.2 + 2 * radius, 0.2 + 2 * radius)
    for i, p in x.motes do
        local u = (i * 0.381 + t * 1.75) % 1
        local angle = i * 2.4 + t * (twin and 4.1 or 0.76)
        local r = radius * (0.43 + (i % 6) * 0.09)
        local h = sin(pi * u)
        p.CFrame = CF(floor + V(cos(angle) * r, 0.2 + h * (twin and 4.7 or 1.25), sin(angle) * r))
            * A(0.36, -angle, 0.18)
        p.Transparency = 0.26 + 0.74 * finish
        local size = 0.11 + 0.36 * h
        p.Size = twin and V(0.12, size * 3, 0.12) or V(size, size, size)
    end
    return CF(floor)
end
function DiscEffects.draw(s, x, t, hand, slash, ghost, sound)
    local c, id = s.cast, s.cast.id
    local beats = Moves.discs[id]
    local other = s.parts["Left Arm"].CFrame * CF(0, -0.95, 0)
    local at = hand
    local twin = id == "TwinDISC"
    if id == "DiscArc" then
        at = flight(x, c, t, hand, other)
    elseif (id == "Melt" or twin) and c.dest then
        at = pool(x, c, t, twin, beats)
    elseif id == "Mirage" and not x.illusion and t >= 0.075 then
        x.illusion = true
        ghost(s.char, mint, 0.38)
        ghost(s.model, purple, 0.29)
    end
    local i = x.discBeat or 0
    while beats[i + 1] and t >= beats[i + 1] do
        i += 1
    end
    if i == 0 or i == x.discBeat then
        return
    end
    x.discBeat = i
    local last = i == #beats
    local color = i % 2 == 1 and mint or purple
    if id == "Extract" or id == "Mirage" then
        local right = (id == "Extract") == last
        at = right and hand or other
        slash(at, color, last and 3.34 or 2.24, right and -0.62 or 0.73)
        FX.pressure(at * A(pi / 2, 0, 0), s.kind, 3.3, 1.04, 0.15)
    end
    local node = FX.anchor(at, 0.46)
    if id == "Melt" or twin then
        local r = (twin and Moves.eclipseRadius or Moves.acidRadius)[i]
        FX.ring(node, r, last and 0.38 or 0.21, color, 0.25, flat)
        if twin and last then
            FX.ring(node, r * 0.82, 0.3, white, 0.36, flat * A(0, 0.25, 0.16))
            FX.shards(node, 21, 9, purple, 0.31)
        else
            FX.sparks(node, color, 8, 0.4, 0.28, 7)
        end
    else
        FX.ring(node, 1.85, 0.13, color, 0.21, flat)
    end
    sound(
        node,
        twin and last and "boom" or (id == "Melt" and "pulse" or "clash"),
        twin and last and 0.79 or 1.18 + i * 0.1,
        twin and last and 0.58 or 0.19
    )
end
return DiscEffects
