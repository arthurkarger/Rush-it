-- Geometric accents for the two fighting styles. One packet per impact.
local FX = require(script.Parent.Effects)
local D = require(script.Parent.DuelEffects)
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local Tween = game:GetService("TweenService")
local mobile = game:GetService("UserInputService").TouchEnabled
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local pi, sin, cos = math.pi, math.sin, math.cos
local flat = A(pi / 2, 0, 0)
local ice, cyan, white = FX.palette("Silver Chariot")
local rose, blue = FX.palette("Crazy Diamond")
local rock = Color3.fromRGB(74, 69, 95)
local C = {}
local function slide(p, t, goal)
    Tween:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end
local function stroke(root, from, to, color, width, span)
    local d = to - from
    if d.Magnitude < 0.04 then
        return
    end
    local cf = CFrame.lookAt(from, to)
    local p =
        D.tile(root, cf * CF(0, 0, -0.17 * d.Magnitude), V(width, width, 0.34 * d.Magnitude), color, 0.06)
    slide(
        p,
        span,
        { CFrame = cf * CF(0, 0, -0.82 * d.Magnitude), Transparency = 1, Size = V(
            0.04,
            0.04,
            d.Magnitude * 0.36
        ) }
    )
end

-- Tapered ribbons rise along two offset helices, leaving the target readable.
local function helix(root, r)
    local n = mobile and 7 or 12
    for _, side in { -1, 1 } do
        local prev
        for i = 0, n do
            local u = i / n
            local angle = u * 2.6 * pi
            local ray = V(sin(angle) * side, 0, cos(angle) * side)
            local node = FX.point(root, ray * (r * (1 - u * 0.58)) + V(0, u * 5 - 2.2, 0))
            slide(node, 0.32, { Position = node.Position + V(0, 2.5 + u * 2, 0) + ray * u })
            if prev then
                local b = Instance.new("Beam")
                b.Attachment0, b.Attachment1 = prev, node
                b.FaceCamera = true
                b.LightEmission = 1
                b.Color = ColorSequence.new(side > 0 and ice or cyan, white)
                b.Width0, b.Width1 = 0.64 * (1 - u + 1 / n), 0.64 * (1 - u)
                b.Parent = root
                slide(b, 0.35, { Width0 = 0, Width1 = 0 })
            end
            prev = node
        end
    end
end
local function plates(root, frame, r, action)
    local inward = action == "fold" or action == "vice"
    local large = action == "cathedral"
    local count = mobile and 8 or 14
    for i = 1, count do
        local a = 2 * pi * i / count
        local axis = frame * A(0, a, 0)
        local h = (large and 6 or 3.1) * (0.82 + 0.26 * sin(i * 3.56))
        local near = axis * CF(0, large and -1.7 or 0.25, -1.65) * A(-0.3, 0, 0)
        local far = axis
            * CF(0, large and 1.4 + sin(i) * 2 or 0.5, -r * (0.74 + 0.14 * cos(i)))
            * A(-1.04, i * 0.51, 0.46)
        if inward then
            near, far = far, near
        end
        local col = i % 2 == 1 and rose or blue
        local span = large and 0.48 or 0.27
        local start = near * CF(0, inward and 0.8 or -1.35, 0)
        local body = D.tile(root, start, V(1.31, h, 0.79), rock:Lerp(col, 0.14), 0)
        body.Material = Enum.Material.Slate
        local seam = D.tile(root, start * CF(0, 0, -0.42), V(0.16, h, 0.13), col, 0.04)
        slide(body, span, { CFrame = far, Size = V(0.83, h * 0.62, 0.39), Transparency = 1 })
        slide(
            seam,
            span,
            { CFrame = far * CF(0, 0, -0.26), Size = V(0.07, h * 0.68, 0.08), Transparency = 1 }
        )
    end
    FX.ring(root, r, large and 0.69 or 0.33, inward and blue or rose, large and 0.41 or 0.25, flat)
    if large then
        FX.ring(root, r * 0.7, 0.31, blue, 0.32, A(pi / 2, 0.18, 0))
        FX.dust(root, true)
    end
end

function C.play(action, cf, r, slash)
    local cam = workspace.CurrentCamera
    if cam and (cam.CFrame.Position - cf.Position).Magnitude > (mobile and 88 or 140) then
        return
    end
    local root = FX.anchor(cf, 0.72)
    if action == "needle" or action == "mirror" then
        for _, s in { -1, 1 } do
            local offset = action == "mirror" and 0.42 * r * s or 0
            local tip = cf * V(offset, 0.45, -r)
            stroke(root, cf * V(s * 1.8, 0.13, -0.3), tip, cyan, 0.28, 0.19)
            stroke(root, cf * V(s * 0.4, 1, -0.3), tip, white, 0.14, 0.16)
            slash(cf * CF(offset * 0.58, 0, -0.41 * r), ice, 3.1, 1.09 * s)
        end
        if action == "needle" then
            for i = 1, 3 do
                FX.ring(
                    FX.anchor(cf * CF(0, 0.46, -i * r / 4), 0.38),
                    2.26 - i * 0.32,
                    0.14,
                    cyan,
                    0.23,
                    A(0, 0, 0)
                )
            end
        end
    elseif action == "wind" then
        slash(cf * CF(0, -0.83, -4), cyan, r * 0.62, -0.22)
    elseif action == "spire" then
        helix(root, r)
    elseif action == "prism" or action == "bank" or action == "dive" then
        local base = action == "dive" and cf * CF(0, 0.3, 0) * flat or cf
        local n = mobile and 8 or 12
        for i = 1, n do
            local axis = base * A(0, 0, i * 2 * pi / n)
            stroke(
                root,
                axis * V(0, 0.4, 0),
                axis * V(r, 0, i % 2 == 0 and 2 or -1),
                i % 2 == 0 and cyan or white,
                0.46,
                0.32
            )
        end
        FX.ring(root, r, 0.54, cyan, 0.29, action == "dive" and flat or A(0, 0, 0))
        slash(base, white, r * 0.74, 0.78)
        slash(base, ice, r * 0.74, -0.78)
    elseif action == "mend" then
        for i = 1, (mobile and 7 or 13) do
            local f = cf * A(0, 0, 2.4 * i)
            local p =
                D.tile(root, f * CF(2.3, 0, -0.45 * i), V(0.37, 0.47, 0.59), i % 2 == 0 and blue or rose, 0.1)
            slide(p, 0.24, { CFrame = f * CF(0, 0, -math.max(0, r - 4)), Transparency = 1 })
        end
        stroke(root, cf.Position, cf * V(0, 0, -r), blue, 0.29, 0.22)
    else
        plates(root, cf, r, action)
    end
    return root
end

-- A staged intake around the active hand. All pieces belong to this cast,
-- so a parry, death or unsummon removes even a half-built attack.
function C.wind(s, x, t, hand)
    local id = s.cast.id
    if s.distant or (id ~= "Recall" and id ~= "Blade" and id ~= "Restore" and id ~= "Breaker") then
        return
    end
    local u = math.clamp(t / s.move.hit, 0, 1)
    if u >= 1 then
        if x.orbit then
            for _, p in x.orbit do
                p:Destroy()
            end
            x.orbit = nil
        end
        return
    end
    if not x.orbit then
        x.orbit = {}
        for i = 1, (id == "Recall" and 3 or mobile and 5 or 8) do
            local color = id == "Blade" and (i % 2 == 0 and cyan or white) or (i % 2 == 0 and rose or blue)
            x.orbit[i] = D.tile(x.folder, hand, V(0.21, 0.21, id == "Blade" and 1.68 or 0.57), color, 0.2)
        end
    end
    for i, p in x.orbit do
        local a = i * 2 * pi / #x.orbit + u * pi * 1.4
        local radius = (id == "Restore" and 1 - u or sin(u * pi)) * 1.79
        p.CFrame = hand * A(0, 0, a) * CF(radius, 0, (1 - u) * 1.3) * A(u, 0, 0.74)
        p.Transparency = 0.14 + 0.86 * (1 - u) ^ 3
    end
end
return C
