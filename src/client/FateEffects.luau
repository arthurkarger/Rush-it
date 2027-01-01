-- World-space warnings are local. The server sends only the chosen path,
-- contact position and release beat, never a stream of particles.
local FX = require(script.Parent.Effects)
local W = require(script.Parent.DuelEffects)
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local Tween = game:GetService("TweenService")
local mobile = game:GetService("UserInputService").TouchEnabled
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local up = Vector3.yAxis
local red, pink, white = FX.palette("King Crimson")
local jade, mint, ice = FX.palette("Hierophant Green")
local dark = Color3.fromRGB(48, 4, 27)
local F = {}
local function fade(piece, time, goals)
    Tween:Create(piece, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
end
local function close(p)
    local cam = workspace.CurrentCamera
    return not cam or (cam.CFrame.Position - p).Magnitude < (mobile and 94 or 138)
end
local function trace(root, p, q, color, thickness, alpha)
    local d = q - p
    if d.Magnitude < 0.04 then
        return
    end
    return W.tile(root, CFrame.lookAt(p + d * 0.5, q), V(thickness, thickness, d.Magnitude), color, alpha)
end
-- Two rails show the actual corridor. The glass tears upward on resolution.
function F.seam(points, cut, delay)
    if not close(points[1]) then
        return
    end
    local root = FX.anchor(CF(points[1]), cut and 0.35 or delay)
    for i = 2, #points do
        local a, b = points[i - 1], points[i]
        local axis = (b - a):Cross(up)
        if axis.Magnitude < 0.04 then
            continue
        end
        axis = axis.Unit
        if not cut then
            for _, side in { -1, 1 } do
                local o = axis * Moves.eraseWidth * side - up * 2.82
                trace(root, a + o, b + o, pink, 0.14, 0.24)
            end
            trace(root, a - up * 2.73, b - up * 2.73, dark, 0.27, 0.25)
        else
            local p = trace(root, a, b, pink, 0.35, 0.1)
            if p then
                fade(
                    p,
                    0.23,
                    { CFrame = p.CFrame + up * 1.2, Transparency = 1, Size = V(0.02, 0.03, p.Size.Z) }
                )
            end
            if i % 2 == 0 or not mobile then
                local origin = (a + b) * 0.5
                local slash = trace(
                    root,
                    origin - up * 2.4 - axis * 1.65,
                    origin + up * 2.5 + axis * 1.65,
                    white,
                    0.15,
                    0.07
                )
                if slash then
                    fade(slash, 0.25, { CFrame = slash.CFrame + axis * 1.7, Transparency = 1 })
                end
            end
        end
    end
    return root
end
function F.bloom(at, axis)
    if not close(at) then
        return
    end
    local root = FX.anchor(CF(at), 0.72)
    for _, p in Moves.bloom(at, axis) do
        local n = mobile and 4 or 7
        for i = 1, n do
            local base = CF(p) * A(0, i * 2 * pi / n, 0)
            local tooth =
                W.tile(root, base * CF(0, -0.1, -4), V(0.38, 0.2, 0.62), i % 2 == 0 and jade or mint, 0.1)
            fade(
                tooth,
                0.44,
                { CFrame = base * CF(0, 2.7, -2.6) * A(0.72, 0.3, 0), Size = V(0.15, 4.6, 0.21), Transparency = 1 }
            )
        end
    end
    FX.sparks(root, mint, 12, 0.58, 0.39, 8, "gem")
    return root
end
function F.relay(from, to)
    if not close(from) then
        return
    end
    local base = CF(from)
    local root = FX.anchor(base, 0.41)
    local delta = to - from
    for _, k in { -1, 1 } do
        local a, b = FX.point(root, V(0, 0, 0)), FX.point(root, delta * 0.28)
        a.Axis, b.Axis = up, -up
        local vine = Instance.new("Beam")
        vine.Attachment0, vine.Attachment1 = a, b
        vine.CurveSize0, vine.CurveSize1 = 2 * k, 2 * k
        vine.FaceCamera = true
        vine.Width0, vine.Width1 = 0.45, 0.24
        vine.LightEmission = 0.58
        vine.Color = ColorSequence.new(jade, ice)
        vine.Parent = root
        fade(b, 0.13, { Position = delta })
        fade(vine, 0.4, { Width0 = 0, Width1 = 0, CurveSize0 = -k, CurveSize1 = -k })
    end
end
function F.fracture(at, dir, kind, radius, slash)
    if not close(at) then
        return
    end
    local cf = CFrame.lookAt(at, at + dir)
    local root = FX.anchor(cf, 0.66)
    if kind == "cross" then
        slash(cf, pink, radius, -0.33)
        slash(cf * CF(0, 0.14, 0), white, radius * 0.91, 0.37)
    elseif kind == "lance" then
        for i = -1, 1 do
            local start = cf * CF(i * 0.55, 0, -0.4)
            local blade = W.tile(root, start, V(0.2, 0.35, 0.3), i == 0 and white or red, 0.1)
            fade(
                blade,
                0.24,
                {
                    CFrame = cf * CF(i * 1.3, i * 0.38, -radius * 0.55),
                    Size = V(0.07, 0.13, math.max(0.1, radius * 0.88)),
                    Transparency = 1,
                }
            )
        end
        FX.pressure(cf, "King Crimson", radius, 2.4, 0.24)
    else
        local green = kind == "vault" or kind == "garden"
        local col = green and mint or pink
        local base = CF(at - up * 2.7)
        local n = mobile and 8 or 15
        for i = 1, n do
            local axis = base * A(0, 2 * pi * i / n, 0)
            local inward = kind == "garden"
            local p = W.tile(
                root,
                axis * CF(0, 1.6, inward and -radius or -0.9) * A(0.48, 0.8, 0.4),
                V(0.36, 1.72, 0.43),
                i % 2 == 0 and col or green and ice or white,
                0.08
            )
            fade(
                p,
                0.39,
                {
                    CFrame = axis
                        * CF(0, 1.5 + 1.33 * sin(i * 4), inward and -0.9 or -radius)
                        * A(-1.2, 0.2, 0.13),
                    Size = V(0.09, 4.1, 0.09),
                    Transparency = 1,
                }
            )
        end
        FX.ring(root, radius, 0.48, col, 0.31, A(pi / 2, 0, 0))
        if kind == "counter" then
            for i = 0, 2 do
                slash(cf * A(0, 2 * pi * i / 3, 0), red, radius, 0.24)
            end
        end
        FX.sparks(root, col, 14, 0.55, 0.38, 11, green and "gem" or nil)
    end
    return root
end

-- Open the prediction eye only for the time a counter can actually trigger.
function F.eye(char)
    local pivot = Instance.new("Folder")
    pivot.Name = "Prediction"
    pivot.Parent = char
    local pupil = W.tile(pivot, CF(), V(0.24, 0.69, 0.15), white, 0.07)
    local lids = {}
    for i = 1, 8 do
        lids[i] = W.tile(pivot, CF(), V(0.93, 0.09, 0.11), i % 2 == 0 and pink or red, 0.08)
    end
    return {
        root = pivot,
        draw = function(cf, t)
            local base = cf * CF(0, 3.78 + 0.09 * sin(t * 8), 0)
            pupil.CFrame = base
            for i, p in lids do
                local theta = i * pi / 4
                p.CFrame = base
                    * CF(1.04 * cos(theta), 0.52 * sin(theta), 0)
                    * A(0, 0, math.atan2(0.52 * cos(theta), -1.04 * sin(theta)))
            end
        end,
    }
end
function F.warn(s, x, t, cf)
    local c = s.cast
    local id = c.id
    local green = s.kind == "Hierophant Green"
    if not green and s.kind ~= "King Crimson" then
        return
    end
    local endAt = s.move.hit
    local at, radius, col = cf.Position, nil, green and mint or pink
    if id == "Web" then
        at, radius = c.dest, Moves.gardenRadius
    elseif id == "Grapple" then
        endAt = 0.99
        at, radius = (c.dest and c.dest + up * 3) or c.aimed, Moves.swingRadius
    elseif id == "Bind" and c.primed then
        at, radius = c.aimed, Moves.branchRadius
    elseif c.reply then
        endAt = Moves.replyHit
        at, radius = c.aimed, Moves.replyRadius
    elseif id == "Impale" and c.air then
        at, radius = at + cf.LookVector * 5 - up * (s.airGap or 0), Moves.spikeRadius
    elseif id == "Blindside" and c.aimed then
        at, radius = c.aimed, 2.36
    elseif id == "Chop" then
        endAt = 0.34
    elseif id ~= "Impale" then
        return
    end
    if t >= endAt then
        if x.sign then
            x.sign:Destroy()
            x.sign = nil
        end
        return
    end
    if not at then
        return
    end
    local k = t / endAt
    if not x.sign then
        x.sign = Instance.new("Folder")
        x.sign.Parent = x.folder
        if radius then
            x.outline = W.ring(x.sign, radius, col, 0.14)
            if id == "Web" then
                x.core = W.ring(x.sign, Moves.gardenCore, ice, 0.085)
            end
        else
            x.lines = {}
            for i = 1, 2 do
                x.lines[i] =
                    W.tile(x.sign, cf, V(0.14, 0.08, id == "Chop" and Moves.cutRadius or 19), col, 0.62)
            end
        end
    end
    if x.outline then
        x.outline.CFrame = CF(at - up * 2.84)
        if x.core then
            x.core.CFrame = x.outline.CFrame
        end
    else
        for i, p in x.lines do
            local side = i == 1 and 1 or -1
            p.CFrame = cf
                * CF(side * (id == "Chop" and 0.6 or 2.33), -2.86, 0)
                * A(0, -side * (id == "Chop" and 0.79 or 0.11), 0)
                * CF(0, 0, -p.Size.Z * 0.5)
            p.Transparency = 0.63 - 0.45 * k
        end
    end
end
return F
