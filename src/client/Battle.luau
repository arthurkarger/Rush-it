-- Local, disposable presentation. Only the server decides what was hit.
local DiscEffects = require(script.Parent.DiscEffects)
local T = require(script.Parent.Techniques)
local DuelEffects = require(script.Parent.DuelEffects)
local F = require(script.Parent.FateEffects)
local Chains = require(script.Parent.ChainEffects)
local FX = require(script.Parent.Effects)
local Sculpt = require(script.Parent.Sculpt)
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local Debris = game:GetService("Debris")
local Tween = game:GetService("TweenService")
local Players = game:GetService("Players")
local mobile = game:GetService("UserInputService").TouchEnabled
local me = Players.LocalPlayer
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local white = rgb(255, 248, 235)
local green = rgb(57, 255, 138)
local Battle = { shake = 0 }
local shots, webs, actors = {}, {}, {}
local function tween(o, seconds, props)
    Tween:Create(o, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function ease(u)
    u = math.clamp(u, 0, 1)
    return u * u * (3 - 2 * u)
end
-- Short Creator Store SFX only. Localize each layer at the striking limb or impact.
local sounds = {
    thud = "rbxassetid://9117971909",
    swipe = "rbxassetid://9120704522",
    clash = "rbxassetid://9116669896",
    shatter = "rbxassetid://9114890176",
    pulse = "rbxassetid://9117406383",
    boom = "rbxassetid://9120769331",
}
local function sound(root, clip, pitch, volume)
    local node = Instance.new("Sound")
    node.SoundId = sounds[clip]
    node.Volume = volume
    node.PlaybackSpeed = pitch
    node.RollOffMinDistance = 7
    node.RollOffMaxDistance = 85
    node.Parent = root
    node:Play()
    Debris:AddItem(node, 3)
end
local function kick(amount)
    Battle.shake = math.max(Battle.shake, amount)
end
local function cube(parent, name, color)
    local p = Sculpt.control(parent, name)
    p.Material = Enum.Material.Neon
    p.Color = color
    return p
end
local function debris(cf, color, radius, n)
    local at = FX.anchor(cf, 0.75)
    for j = 1, (mobile and math.ceil(n * 0.55) or n) do
        local theta = j * 2.4
        local v = V(cos(theta), sin(j * 13) * 0.81 + 0.33, sin(theta))
        local p = cube(at, "Chip", j % 4 == 0 and white or color)
        local d = 0.075 + 0.061 * (j % 4)
        p.Size = V(d, 1.7 * d, d)
        p.CFrame = cf * CF(v * 0.45) * A(theta, 0, theta)
        p.Transparency = 0.08
        tween(p, 0.24 + 0.068 * (j % 5), {
            CFrame = cf * CF(v * radius) * A(theta + 2, 1, theta + 1),
            Size = V(0.025, 0.025, 0.025),
            Transparency = 1,
        })
    end
end
-- Pixel-cut crescent with a narrow specular core, swept along the swing plane.
local function slash(cf, color, range, roll)
    local root = FX.anchor(cf * A(0, 0, roll), 0.4)
    local last
    local count = mobile and 8 or 14
    for i = 0, count do
        local u = i / count
        local ang = pi * (u - 0.5) * 1.18
        local v = V(sin(ang), cos(ang) * 0.42, -cos(ang)) * range
        local nextPoint = FX.point(root, v * 0.44)
        tween(nextPoint, 0.19, { Position = v })
        if last then
            for k = 1, 2 do
                local ray = Instance.new("Beam")
                ray.Attachment0, ray.Attachment1 = last, nextPoint
                ray.FaceCamera = true
                ray.LightEmission = 1
                ray.Color = ColorSequence.new(k == 1 and color or white)
                local r = k == 1 and 0.62 or 0.13
                ray.Width0 = r * math.max(0, sin((i - 1) * pi / count))
                ray.Width1 = r * math.max(0, sin(u * pi))
                ray.Parent = root
                tween(ray, 0.22, { Width0 = 0, Width1 = 0 })
            end
        end
        last = nextPoint
    end
end
-- A dark stem, a green vein and narrow pearl bands share a moving Bezier.
local function tendril(parent, small)
    local p = cube(parent, "Tendril", green)
    local start, finish = FX.point(p, V(0, 0, 0)), FX.point(p, V(0, 0, 0))
    local bands = ColorSequence.new({
        ColorSequenceKeypoint.new(0, green),
        ColorSequenceKeypoint.new(0.24, green),
        ColorSequenceKeypoint.new(0.25, white),
        ColorSequenceKeypoint.new(0.3, white),
        ColorSequenceKeypoint.new(0.31, green),
        ColorSequenceKeypoint.new(0.69, green),
        ColorSequenceKeypoint.new(0.7, white),
        ColorSequenceKeypoint.new(0.75, white),
        ColorSequenceKeypoint.new(0.76, green),
        ColorSequenceKeypoint.new(1, green),
    })
    local curves = {}
    for i = 1, 2 do
        local beam = Instance.new("Beam")
        beam.FaceCamera = true
        beam.Attachment0, beam.Attachment1 = start, finish
        beam.Color = i == 1 and ColorSequence.new(rgb(3, 56, 40)) or bands
        beam.Segments = mobile and 12 or 22
        beam.LightEmission = i == 1 and 0.05 or 0.64
        beam.Parent = p
        curves[i] = beam
    end
    return function(a, b, phase, thickness, bend)
        p.CFrame = CF(a)
        start.CFrame = A(phase, phase * 0.56, 1.1)
        finish.CFrame = CF(b - a) * A(-phase, phase * 0.4, -0.94)
        for i, curve in curves do
            curve.Width0 = (small and 0.16 or 0.44) * thickness * (i == 1 and 1 or 0.57)
            curve.Width1 = 0.78 * curve.Width0
            curve.CurveSize0 = bend * (1 + 0.24 * sin(phase))
            curve.CurveSize1 = bend * (1 + 0.23 * cos(phase))
        end
    end
end
local function ghost(char, color, life)
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end
    local holder = FX.anchor(root.CFrame, life + 0.1)
    for _, p in char:GetChildren() do
        if p:IsA("BasePart") and p ~= root and p.Transparency < 1 then
            local shard = cube(holder, "Afterimage", color)
            shard.Size = p.Size * 0.96
            shard.CFrame = p.CFrame
            shard.Transparency = 0.58
            tween(shard, life, { Transparency = 1, CFrame = p.CFrame * CF(0, 0.15, 0.42) })
        end
    end
end
local function createShot(serial, id, pos, vel, life)
    local piece = Sculpt.make("Props", id == "Web" and "Splash" or id, workspace)
    local first = piece.blocks[1]
    local kind = id == "Recall" and "Crazy Diamond"
        or id == "Blade" and "Silver Chariot"
        or id == "Knives" and "The World"
        or "Hierophant Green"
    local trail = FX.trail(first, true, kind)
    trail.Attachment0.Position = V(-0.11, 0, 0)
    trail.Attachment1.Position = V(0.11, 0, 0)
    trail.Lifetime = 0.145
    Sculpt.place(piece, CFrame.lookAt(pos, pos + vel), 1)
    trail.Enabled = true
    shots[serial] = { piece = piece, id = id, pos = pos, v = vel, life = life, age = 0, kind = kind }
end
local function clearWeb(char)
    if webs[char] then
        webs[char].folder:Destroy()
        webs[char] = nil
    end
end
local function web(char, center, stamp)
    clearWeb(char)
    local folder = Instance.new("Folder")
    folder.Name = "Emerald lattice"
    folder.Parent = workspace
    local links, gems = {}, {}
    for i = 0, 7 do
        local a = Moves.node(center, i)
        gems[i] = Sculpt.make("Props", "Splash", folder)
        for _, b in { Moves.node(center, i + 1), Moves.node(center, i + 3), center + V(0, 11, 0) } do
            table.insert(links, { line = tendril(folder, true), a = a, b = b })
        end
    end
    local rim, resize = DuelEffects.ring(folder, Moves.gardenRadius, green, 0.19)
    rim.CFrame = CF(center - V(0, 2.82, 0))
    local core = DuelEffects.ring(folder, Moves.gardenCore, white, 0.10)
    core.CFrame = rim.CFrame
    webs[char] = {
        folder = folder,
        center = center,
        gems = gems,
        links = links,
        resize = resize,
        stamp = stamp,
        age = 0,
    }
end
local function track(char)
    if not actors[char] then
        actors[char] = { tracks = {} }
    end
    return actors[char]
end
local function clearTime()
    if Battle.time and Battle.time.dial then
        Battle.time.dial:Destroy()
    end
    Battle.time = nil
end
local function touchTime(char, id, t, duration, center)
    clearTime()
    Battle.time = { char = char, id = id, stamp = t, finish = t + duration, center = center }
    local r = char and char:FindFirstChild("HumanoidRootPart")
    if not r then
        return
    end
    local erase = id == "Erase"
    if not erase then
        center = center or r.Position
        Battle.time.center = center
    end
    local p = FX.anchor(center and CF(center) or r.CFrame, 1.86)
    local col = if erase
        then rgb(244, 23, 75)
        elseif id == "StarStop" then rgb(151, 102, 255)
        else rgb(255, 198, 50)
    DuelEffects.field(Battle.time, col)
    T.dial(p, col, erase)
    FX.ring(p, Moves.stopRadius[id] or 54, 1.21, col, 0.83, A(pi / 2, 0, 0))
    FX.ring(p, 34, 0.67, white, 0.66, A(0.21, 0.13, 0.3))
    sound(p, erase and "shatter" or "pulse", erase and 0.56 or 0.38, 0.88)
    sound(p, "boom", 0.64, 0.6)
    if erase then
        debris(r.CFrame, col, 13, 38)
    end
    local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
    if root and (root.Position - (center or r.Position)).Magnitude <= (Moves.stopRadius[id] or 38) then
        kick(0.19)
    end
end
-- Keep the ground scars visual and bounded. Slabs replicate separately so
-- collision, aim rays and clearing a hole agree even on a distant client.
local impacts = {}
local function fracture(position, normal, kind, slam, groundNormal, brickColor)
    local cam = workspace.CurrentCamera
    if cam and (cam.CFrame.Position - position).Magnitude > (mobile and 72 or 110) then
        return
    end
    local wall = normal ~= nil
    local limit = mobile and 3 or 6
    if #impacts >= limit then
        local oldest = table.remove(impacts, 1)
        oldest.root:Destroy()
    end
    local base = FX.anchor(CF(position), 2.9)
    -- Ground hits are reported by the server with a walkable surface normal.
    -- Keep the rim tangent to the slope and stop chips as they cross it.
    local up = groundNormal or Vector3.yAxis
    local surface = CFrame.fromMatrix(position, up:Cross(Vector3.zAxis).Unit, up)
    local cell = {
        root = base,
        age = 0,
        chips = {},
        scars = {},
        up = up,
        floor = (wall and 0 or position:Dot(up)) + 0.13,
    }
    table.insert(impacts, cell)
    local _, edge = FX.palette(kind)
    local radius = (slam or wall) and 5.4 or 3.65
    local gray = brickColor or rgb(107, 109, 130)
    local size = mobile and 7 or 12
    local tangent = wall and CFrame.lookAt(position, position + normal) or surface * A(pi / 2, 0, 0)
    local orientation = tangent.Rotation
    FX.dust(base, wall)
    if not wall then
        FX.ring(base, radius * 1.23, 0.2, edge, 0.31, orientation)
    end
    FX.sparks(base, rgb(194, 188, 185), mobile and 7 or 14, 1.7, 0.46, 9)
    sound(base, wall and "shatter" or "boom", slam and 0.71 or 0.94, 0.38)
    for j = 1, size do
        local theta = (j + 0.21 * sin(j * 11)) * 2 * pi / size
        local dir = V(cos(theta), 0, sin(theta))
        local scale = 0.72 + 0.13 * (j % 4)
        local rock = cube(base, "Concrete", gray:Lerp(white, 0.045 * (j % 4)))
        rock.Material, rock.Transparency = Enum.Material.Concrete, 0
        local width = (wall and 0.63 or 0.36) * scale
        rock.Size = V(width, width * 0.72, width * 1.55)
        local origin = position + dir * 0.6
        local velocity = dir * (5 + j % 6) + V(0, 8 + (j * 7) % 11, 0)
        if wall then
            origin = tangent * V(cos(theta) * 1.7, sin(theta) * 1.8, 0)
            if kind then
                local arm = tangent * A(0, 0, theta)
                local len = 1.8 * scale
                for k = 1, 2 do
                    local line = cube(base, "Fissura", rgb(42, 37, 55))
                    line.Size = V(len, 0.12 / k, 0.042)
                    line.Transparency = 0.08
                    local part = arm * A(0, 0, 0.24 * (-1) ^ k)
                    line.CFrame = part * CF(len * 0.5, 0, -0.06)
                    arm = part * CF(len, 0, 0)
                    table.insert(cell.scars, line)
                end
            end
            velocity = dir * 5 + normal * (7 + j % 5) + V(0, 6 + j % 8, 0)
        else
            -- Skew a broken lip around the hit, with tapered radial cracks.
            local lip = cube(base, "Rim", gray:Lerp(white, 0.047 * (j % 4)))
            lip.Material, lip.Transparency = Enum.Material.Concrete, 0
            lip.Size = V(0.9, 0.48, 1.18) * scale
            local rest = surface * CF(dir * radius * scale) * A(0, -theta, 0.31 + 0.13 * (j % 3))
            lip.CFrame = rest - up * 0.61
            tween(lip, 0.13, { CFrame = rest })
            local cut = cube(base, "Crack", rgb(41, 42, 54))
            cut.Material, cut.Transparency = Enum.Material.SmoothPlastic, 0.06
            cut.CFrame = surface * CF(dir * radius * 0.55 * scale + V(0, 0.065, 0)) * A(0, -theta + 0.13, 0)
            cut.Size = V(radius * scale, 0.026, 0.056 + 0.022 * (j % 3))
            table.insert(cell.scars, lip)
            table.insert(cell.scars, cut)
        end
        rock.CFrame = CF(origin)
        table.insert(cell.chips, { part = rock, pos = origin, velocity = velocity, angle = theta })
    end
end
local function stepImpacts(dt)
    for i = #impacts, 1, -1 do
        local cell = impacts[i]
        cell.age += dt
        local t = cell.age
        if t > 2.55 or not cell.root.Parent then
            cell.root:Destroy()
            table.remove(impacts, i)
        elseif t < 0.82 then
            for _, chip in cell.chips do
                local p = chip.pos + chip.velocity * t - V(0, 29 * t * t, 0)
                if p:Dot(cell.up) < cell.floor then
                    chip.part.Transparency = 1
                else
                    chip.part.CFrame = CF(p) * A(t * 9, chip.angle + t * 6, t * 4)
                    chip.part.Transparency = ease((t - 0.36) / 0.39)
                end
            end
        elseif not cell.fading and t >= 1.72 then
            cell.fading = true
            for _, scar in cell.scars do
                tween(scar, 0.68, { Transparency = 1, CFrame = scar.CFrame - V(0, 0.7, 0) })
            end
        end
    end
end
-- Markers belong to the attacker. They are replaced atomically and expire
-- locally even if a character goes out of replication range.
local marks, traps = {}, {}
local function discard(items, owner)
    local old = items[owner]
    if old then
        old.folder:Destroy()
        items[owner] = nil
    end
end
local colors = {
    Pressure = rgb(189, 128, 255),
    Blindside = rgb(255, 53, 111),
    Knives = rgb(255, 211, 78),
    Shard = rgb(255, 121, 177),
    Pierce = rgb(139, 223, 255),
    Snare = green,
    Melt = rgb(114, 255, 212),
}
local function indicator(owner, target, id, expires)
    discard(marks, owner)
    if not owner or not target then
        return
    end
    local folder = Instance.new("Folder")
    folder.Name = "Combo_" .. id
    folder.Parent = workspace
    local item = { folder = folder, target = target, expires = expires, id = id, parts = {} }
    marks[owner] = item
    for index = 1, 3 do
        if id == "Knives" then
            item.parts[index] = Sculpt.make("Props", "Knives", folder)
        else
            local p = cube(folder, "Facet", colors[id])
            p.Size = if id == "Shard" then V(0.28, 0.46, 0.28) else V(0.08, 0.38, 0.08)
            item.parts[index] = p
        end
    end
end
local function tripwire(owner, center, expires, axis)
    discard(traps, owner)
    if not owner then
        return
    end
    local folder = Instance.new("Folder")
    folder.Name = "EmeraldSnare"
    folder.Parent = workspace
    local item = { folder = folder, center = center, expires = expires, gems = {} }
    traps[owner] = item
    for _, pos in Moves.bloom(center, axis or V(1, 0, 0)) do
        DuelEffects.ring(folder, Moves.tripRadius, green, 0.115).CFrame = CF(pos + V(0, 0.12, 0))
    end
    local function vertex(i)
        local a = i * pi / 3
        return center + V(cos(a) * Moves.tripRadius, 0.12, sin(a) * Moves.tripRadius)
    end
    for i = 1, 6 do
        local v = vertex(i)
        tendril(folder, true)(v, vertex(i + 1), i, 0.87, 0.17)
        if i % 2 == 1 then
            tendril(folder, true)(v, vertex(i + 2), i, 0.58, 0.18)
        end
        local p = cube(folder, "Emerald", green)
        p.Size = V(0.36, 0.63, 0.36)
        p.Transparency = 0.16
        item.gems[i] = { part = p, pos = v }
    end
end
local function drawLinks(now, cam)
    for owner, mark in marks do
        local root = mark.target:FindFirstChild("HumanoidRootPart")
        if now >= mark.expires or not root or not owner.Parent or not mark.target.Parent then
            discard(marks, owner)
            continue
        end
        if (root.Position - cam.CFrame.Position).Magnitude > 125 then
            mark.folder.Parent = nil
            continue
        end
        mark.folder.Parent = workspace
        local fade = ease((mark.expires - now) / 0.22)
        for i, p in mark.parts do
            if mark.id == "Knives" then
                local pin = root.CFrame
                    * CF((i - 2) * 0.57, 0.44 - (i % 2) * 0.48, -0.87)
                    * A(-0.24, pi + (i - 2) * 0.42, 0.38 * i)
                Sculpt.place(p, pin, fade)
            else
                p.CFrame = root.CFrame
                    * A(0, now * 3 + i * 2 * pi / 3, 0)
                    * CF(0, 0.31 + 0.19 * sin(now * 7 + i), -1.48)
                    * A(0.5, 0.61, 0.79)
                p.Transparency = 1 - 0.84 * fade
            end
        end
    end
    for owner, trap in traps do
        if now >= trap.expires or not owner.Parent then
            discard(traps, owner)
            continue
        end
        if (trap.center - cam.CFrame.Position).Magnitude > 125 then
            trap.folder.Parent = nil
            continue
        end
        trap.folder.Parent = workspace
        for i, v in trap.gems do
            v.part.CFrame = CF(v.pos + V(0, 0.25 + 0.12 * sin(i + now * 5), 0)) * A(0.65, now * 2, 0.79)
        end
    end
end
function Battle.event(event, a, b, c, d, e)
    if event == "extract" then
        local node = DiscEffects.eject(b, c)
        if node then
            sound(node, "shatter", 1.41, 0.39)
        end
    elseif event == "chain" then
        local root = Chains.play(a, b, c, slash)
        if root then
            local heavy = a == "prism" or a == "cathedral" or a == "fold" or a == "dive"
            local metal = a == "needle" or a == "bank" or a == "spire"
            sound(
                root,
                heavy and "boom" or metal and "clash" or a == "mend" and "pulse" or "swipe",
                heavy and 0.73 or metal and 1.39 or 0.92,
                heavy and 0.52 or 0.23
            )
            local cam = workspace.CurrentCamera
            if heavy and cam and (cam.CFrame.Position - b.Position).Magnitude < c + 9 then
                kick(0.14)
            end
        end
    elseif event == "seam" then
        local at = F.seam(a, b, c)
        if at and b then
            sound(at, "swipe", 0.67, 0.38)
        end
    elseif event == "relay" then
        F.relay(a, b)
    elseif event == "bloom" then
        local root = F.bloom(a, b)
        if root then
            sound(root, "shatter", 1.31, 0.31)
        end
    elseif event == "fracture" then
        local root = F.fracture(a, b, c, d, slash)
        if root then
            local strong = c == "garden" or c == "counter" or c == "fall"
            sound(root, strong and "boom" or "clash", strong and 0.59 or 0.89, strong and 0.62 or 0.26)
            local cam = workspace.CurrentCamera
            if strong and cam and (cam.CFrame.Position - a).Magnitude < d + 12 then
                kick(0.13)
            end
        end
    elseif event == "echo" then
        DuelEffects.echo(Battle.time, a)
    elseif event == "rupture" then
        local at = DuelEffects.rupture(a, b, c, d, e)
        if at then
            sound(
                at,
                e == "rift" and "clash" or "boom",
                e == "fault" and 0.85 or 0.62,
                e == "fault" and 0.21 or 0.55
            )
            local cam = workspace.CurrentCamera
            if cam and (cam.CFrame.Position - a).Magnitude < c + 14 then
                kick(e == "fault" and 0.05 or 0.13)
            end
        end
    elseif event == "link" then
        indicator(a, b, c, d)
    elseif event == "unlink" then
        discard(marks, a)
    elseif event == "tripwire" then
        tripwire(a, b, c, d)
    elseif event == "unwire" then
        discard(traps, a)
    elseif event == "blink" then
        local color = FX.palette(d)
        if a then
            ghost(a, color, 0.19)
        end
        for _, pos in { b, c } do
            local at = FX.anchor(CF(pos), 0.45)
            FX.ring(at, 2.7, 0.21, color, 0.28, A(pi / 2, 0, 0))
            FX.shards(at, 9, 2.7, color, 0.15)
        end
        if (b - c).Magnitude > 0.5 then
            FX.pressure(CFrame.lookAt(b, c), d, (c - b).Magnitude, 0.88, 0.14)
        end
        sound(FX.anchor(CF(c), 0.48), "swipe", 0.8, 0.38)
    elseif event == "rise" or event == "burstLink" or event == "wallCatch" then
        local target = b and b:FindFirstChild("HumanoidRootPart")
        if target then
            local color = FX.palette(c)
            if event == "rise" then
                slash(target.CFrame, color, 3.2, 1.47)
                FX.pressure(target.CFrame * A(pi / 2, 0, 0), c, 5, 1.27, 0.22)
            else
                debris(target.CFrame, color, 3.6, 8)
                sound(FX.anchor(target.CFrame, 0.58), "shatter", 1.45, 0.26)
            end
        end
    elseif event == "rebuild" then
        T.rebuild(CF(a), 0)
        sound(FX.anchor(CF(a), 0.68), "pulse", 1.4, 0.41)
    elseif event == "rebound" then
        local cam = workspace.CurrentCamera
        local dist = cam and (a - cam.CFrame.Position).Magnitude or 0
        if dist < 80 then
            local frame = CFrame.lookAt(a, a + b)
            FX.pressure(frame, c, d and 6 or 3.8, 2.65, 0.27)
            local at = FX.anchor(frame, 0.7)
            if not d then
                fracture(a, b, c, false)
            end
            sound(at, "clash", d and 0.55 or 0.81, 0.37)
            if dist < 24 then
                kick(0.1)
            end
        end
    elseif event == "crater" then
        fracture(a, nil, b, c, d)
    elseif event == "shatter" then
        fracture(a, b, nil, false, nil, c)
    elseif event == "shot" then
        createShot(a, b, c, d, e)
    elseif event == "endShot" then
        local p = shots[a]
        if p then
            p.piece.model:Destroy()
            if b then
                local col = FX.palette(p.kind)
                debris(CF(b), col, 1.94, 7)
                if p.id == "Splash" or p.id == "Web" then
                    sound(FX.anchor(CF(b), 0.48), "shatter", 1.7, 0.1)
                end
            end
            shots[a] = nil
        end
    elseif event == "web" and a then
        web(a, b, c)
    elseif event == "clearWeb" then
        clearWeb(a)
    elseif event == "time" then
        touchTime(a, b, c, d, e)
    elseif event == "resume" then
        clearTime()
        local r = a and a:FindFirstChild("HumanoidRootPart")
        if r then
            FX.ring(FX.anchor(r.CFrame, 0.47), 14, 0.56, white, 0.35, A(pi / 2, 0, 0))
            sound(r, "pulse", 0.8, 0.33)
        end
    elseif a and a.Parent then
        local root = a:FindFirstChild("HumanoidRootPart")
        if not root then
            return
        end
        if event == "heal" then
            T.rebuild(root.CFrame, b)
            sound(root, "pulse", 1.56, 0.52)
        elseif event == "wallKick" then
            local cam = workspace.CurrentCamera
            if cam and (cam.CFrame.Position - b).Magnitude < 85 then
                local pad = FX.anchor(CFrame.lookAt(b + c * 0.07, b + c), 0.68)
                FX.dust(pad, true)
                FX.ring(pad, 2.3, 0.12, white, 0.16, CF())
                sound(pad, "swipe", 1.48, 0.25)
            end
        elseif event == "evade" then
            ghost(a, rgb(245, 31, 84), 0.32)
            slash(CF(b) * root.CFrame.Rotation, rgb(255, 42, 71), 3, 0.2)
            sound(root, "swipe", 1.28, 0.48)
        elseif event == "block" then
            local origin = FX.anchor(root.CFrame * CF(0, 0.4, -1.6), 0.54)
            local color = b and rgb(255, 218, 80) or rgb(131, 222, 255)
            FX.shards(origin, b and 18 or 8, b and 4 or 2, color, 0.23)
            FX.ring(origin, b and 3 or 1.74, 0.19, color, 0.25, A(0, 0, 0))
            sound(root, "clash", b and 1.82 or 1.19, 0.62)
            if a == me.Character then
                kick(b and 0.18 or 0.074)
            end
            if b then
                FX.ring(origin, 4.25, 0.095, white, 0.28, A(0, 0.4, 0))
                if a == me.Character or c == me.Character then
                    Battle.frame = root.Position
                end
            end
        elseif event == "break" then
            local origin = FX.anchor(root.CFrame * CF(0, 0.6, -1.32), 0.63)
            local red = rgb(255, 89, 52)
            FX.shards(origin, mobile and 10 or 20, 4.5, red, 0.31)
            slash(origin.CFrame, red, 2.8, 0.9)
            sound(root, "shatter", 1.14, 0.65)
            if a == me.Character or b == me.Character then
                kick(0.15)
            end
        elseif event == "wind" then
            local big = b == "Wave"
            local col = rgb(255, 138, 69)
            local at = FX.anchor(root.CFrame, 0.8)
            FX.sparks(at, col, 10, 0.43, 0.5, 3)
            if big then
                -- The tell matches the server's 10 x 7 lane; it never follows the target.
                local zone = cube(at, "Shockwave", col)
                zone.Size, zone.CFrame = V(7, 0.04, 10), root.CFrame * CF(0, -2.94, -5)
                zone.Transparency = 0.86
                tween(zone, 0.72, { Transparency = 0.62 })
                sound(root, "pulse", 1.22, 0.38)
            end
        elseif event == "wave" then
            local origin = FX.anchor(root.CFrame * CF(0, 0, -1), 0.42)
            local col = rgb(255, 135, 61)
            FX.ring(origin, 3, 0.52, col, 0.28, CF())
            tween(origin, 0.21, { CFrame = root.CFrame * CF(0, 0, -10) })
            sound(root, "swipe", 0.75, 0.42)
        end
    end
end
local function status(char, r, dt, t)
    local f = char:GetAttribute("FrozenAt")
    local erased = char:GetAttribute("Erased")
    local b = char:GetAttribute("Bound")
    local dash = char:GetAttribute("DashDirection")
    local predicting = char:GetAttribute("Prediction")
    local info = actors[char]
    if not info and not (f or b or erased or dash or predicting) then
        return
    end
    info = info or track(char)
    if dash and not info.dash then
        local cam = workspace.CurrentCamera
        if cam and (cam.CFrame.Position - r.Position).Magnitude < (mobile and 34 or 60) then
            local cast = CFrame.lookAt(r.Position, r.Position - dash)
            ghost(char, rgb(157, 202, 244), 0.17)
            FX.pressure(cast, nil, 5.5, 1.8, 0.21)
            sound(r, "swipe", 1.15, 0.14)
        end
    end
    info.dash = dash
    if predicting then
        info.eye = info.eye or F.eye(char)
        info.eye.draw(r.CFrame, t)
    elseif info.eye then
        info.eye.root:Destroy()
        info.eye = nil
    end
    if f then
        local h = char:FindFirstChildOfClass("Humanoid")
        local animator = h and h:FindFirstChildOfClass("Animator")
        if animator then
            for _, v in animator:GetPlayingAnimationTracks() do
                if info.tracks[v] == nil then
                    info.tracks[v] = v.Speed
                end
                v:AdjustSpeed(0)
            end
        end
    elseif next(info.tracks) then
        for v, speed in info.tracks do
            if v.IsPlaying then
                v:AdjustSpeed(speed)
            end
        end
        table.clear(info.tracks)
    end
    if erased and not info.alpha then
        info.alpha = {}
        for _, part in char:GetDescendants() do
            if part:IsA("BasePart") and part ~= r then
                info.alpha[part] = part.LocalTransparencyModifier
                part.LocalTransparencyModifier = char == me.Character and 0.34 or 0.89
            end
        end
    elseif not erased and info.alpha then
        for part, k in info.alpha do
            if part.Parent then
                part.LocalTransparencyModifier = k
            end
        end
        info.alpha = nil
    end
    if b then
        if not info.snare then
            info.snare = T.snare(char)
        end
        info.snare.draw(r, f and 0 or dt)
    elseif info.snare then
        info.snare.release()
        info.snare = nil
    end
    if not (f or erased or b or dash or predicting) and os.clock() >= (info.nextHit or 0) then
        actors[char] = nil
    end
end
local function project(dt, now)
    local time = Battle.time
    for id, p in shots do
        p.age += Moves.flight(time, p.pos + p.v * p.age, p.v, dt)
        if p.age > p.life + 0.2 then
            p.piece.model:Destroy()
            shots[id] = nil
        else
            local pos = p.pos + p.v * math.min(p.life, p.age)
            Sculpt.place(
                p.piece,
                CFrame.lookAt(pos, pos + p.v) * A(0, 0, p.age * (p.id == "Knives" and 3 or 11)),
                1
            )
        end
    end
    for char, w in webs do
        if not char.Parent or w.age > 5.42 then
            clearWeb(char)
            continue
        end
        if not char:GetAttribute("FrozenAt") then
            w.age = if w.stamp then math.max(0, now - w.stamp) else w.age + dt
        elseif w.stamp then
            w.stamp += dt
        end
        local outer = Moves.front(w.age)
        local progress = ease(w.age / 0.38) * outer / Moves.gardenRadius
        if w.age >= Moves.gardenClose then
            w.resize(outer)
        end
        for i, gem in w.gems do
            local pos = w.center:Lerp(Moves.node(w.center, i), progress)
            local turn = A(pi / 2, w.age * 2, w.age * 2.5)
            Sculpt.place(gem, CF(pos) * turn, ease(w.age / 0.38) * (1 - ease((w.age - 4.98) / 0.22)))
        end
        for i, link in w.links do
            link.line(
                w.center:Lerp(link.a, progress),
                w.center:Lerp(link.b, progress),
                w.age * 1.9 + i,
                ease(w.age / 0.38) * (1 - ease((w.age - 4.98) / 0.22)),
                3.7
            )
        end
    end
    for char, info in actors do
        if not char.Parent then
            if info.snare then
                info.snare.release()
            end
            actors[char] = nil
        end
    end
    for _, pl in Players:GetPlayers() do
        local c = pl.Character
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if root then
            status(c, root, dt, now)
        end
    end
    for _, bot in workspace:GetChildren() do
        if bot.Name:sub(1, 6) == "Treino" and bot:IsA("Model") and bot:FindFirstChild("HumanoidRootPart") then
            status(bot, bot.HumanoidRootPart, dt, now)
        end
    end
end
local function impact(s, cf, heavy, rapid)
    FX.contact(cf, heavy, rapid, s.kind)
    local col = FX.palette(s.kind)
    local metal = s.kind == "Silver Chariot"
    local tone = if metal
        then 1.76
        elseif s.kind == "The World" then 0.76
        elseif s.kind == "King Crimson" then 0.87
        else 1
    Battle.pitch = (Battle.pitch or 0) % 5 + 1
    tone *= ({ 1.03, 0.95, 1.08, 0.985, 1 })[Battle.pitch]
    local p = FX.anchor(cf, 0.69)
    sound(p, metal and "clash" or "thud", tone * (heavy and 0.68 or 1.28), rapid and 0.18 or 0.48)
    if heavy then
        debris(cf, col, 4.5, 15)
        sound(p, "boom", 0.7, 0.54)
        Battle.frame = cf.Position
        Battle.flare = col
    end
    if s.char == me.Character then
        kick(heavy and 0.23 or (rapid and 0.042 or 0.095))
    end
end
-- A hit packet is the only source of melee hit sounds, camera kicks and flashes.
-- Even if a cast has ended, use the attack id that actually caused the damage.
function Battle.confirm(char, position, heavy, kind, id, victim)
    local root = char:FindFirstChild("HumanoidRootPart")
    local cf = CF(position) * (root and root.CFrame.Rotation or CF())
    if id == "Slam" then
        cf *= A(-1.18, 0, 0)
    elseif id == "Upper" then
        cf *= A(1.19, 0, 0)
    elseif id == "Launch" then
        cf *= A(0.53, 0, 0)
    elseif id == "Chop" then
        cf *= A(-0.42, 0.26, -0.64)
    end
    local rapid = id == "rush"
        or id == "Fleche"
        or id == "Slash"
        or id == "Beatdown"
        or id == "Splash"
        or id == "Web"
        or id == "Knives"
        or id == "Roller"
    if rapid and not heavy then
        -- Multiple gems in a salvo share a single sound and particle budget.
        local info = track(victim or char)
        local now = os.clock()
        if now < (info.nextHit or 0) then
            return
        end
        info.nextHit = now + 0.052
    end
    impact({ kind = kind, char = char }, cf, heavy, rapid)
    if not rapid or heavy then
        FX.hit(position, heavy, kind)
    end
    if victim == me.Character then
        kick(heavy and 0.19 or 0.049)
    end
    local col, accent = FX.palette(kind)
    if id == "Launch" or id == "Upper" or id == "Slam" then
        local sign = id == "Slam" and -1 or 1
        slash(cf * CF(0, 0, 1.5), col, id == "Upper" and 2.5 or 3.1, sign * 1.32)
        if id == "Upper" then
            ghost(char, accent, 0.21)
            sound(FX.anchor(cf, 0.6), "swipe", 0.83, 0.27)
        end
    elseif id == "Dash" then
        FX.pressure(cf * CF(0, 0, 1.75), kind, 4, 0.85, 0.17)
    elseif id == "Counter" or id == "Blade" then
        local node = FX.anchor(cf, 0.52)
        slash(cf, col, 4.1, 0.83)
        slash(cf, accent, 3.6, -0.83)
        FX.ring(node, 5.6, 0.24, accent, 0.31, A(0, 0, 0))
        sound(node, "clash", id == "Counter" and 0.72 or 1.6, 0.38)
        if id == "Counter" then
            ghost(char, col, 0.17)
        end
    elseif id == "Prison" and not heavy then
        FX.ring(FX.anchor(cf, 0.38), 2.4, 0.18, col, 0.2, A(pi / 2, 0, 0))
        FX.sparks(FX.anchor(cf, 0.39), accent, 8, 0.45, 0.25, 5)
    elseif id == "Knives" then
        slash(cf, accent, 1.6, 0.74)
        FX.shards(FX.anchor(cf, 0.34), 5, 1.8, col, 0.15)
    elseif id == "Breaker" or id == "Prison" and heavy then
        local node = FX.anchor(cf, 0.68)
        slash(cf, accent, 4.3, 0.87)
        debris(cf, accent, 6, 17)
        sound(node, "shatter", 0.84, 0.45)
    elseif id == "Crusher" then
        local node = FX.anchor(cf * CF(0, -2.7, 0), 0.69)
        FX.ring(node, 5.2, 0.36, col, 0.42, A(pi / 2, 0, 0))
        debris(node.CFrame, accent, 3, 10)
    elseif id == "Chop" or id == "Slash" then
        slash(cf * CF(0, 0, 0.54), accent, 2.4, id == "Chop" and -1.02 or 0.71)
    elseif id == "Impale" or id == "Pierce" or id == "Finger" then
        local node = FX.anchor(cf, 0.5)
        FX.pressure(cf * CF(0, 0, 1.75), kind, 8.5, 0.94, 0.19)
        FX.shards(node, 11, 3.1, col, 0.18)
    elseif id == "Bind" then
        FX.sparks(FX.anchor(cf, 0.75), green, 20, 0.69, 0.47, 6)
    end
end
function Battle.clear(s)
    if s.action then
        s.action.folder:Destroy()
        s.action = nil
    end
end
local function init(s, id, root)
    local folder = Instance.new("Folder")
    folder.Name = "Cast_" .. id
    folder.Parent = s.model
    local state = { id = id, folder = folder, beat = -1 }
    s.action = state
    local c = FX.palette(s.kind)
    if id == "Roller" then
        state.roller = Sculpt.make("Props", "Roller", folder)
    elseif id == "Finger" then
        state.fingers = {}
        for i = 1, 2 do
            local finger = cube(folder, "Star Finger", rgb(136, 118, 219))
            finger.Material = Enum.Material.SmoothPlastic
            local edge = cube(folder, "Glint", rgb(207, 212, 255))
            local nail = cube(folder, "Tip", rgb(255, 217, 102))
            local joints = {}
            for j = 1, 2 do
                local cuff = cube(folder, "Knuckle", rgb(61, 42, 114))
                cuff.Material = Enum.Material.SmoothPlastic
                cuff.Size = V(0.32, 0.33, 0.2)
                joints[j] = cuff
            end
            table.insert(state.fingers, { finger, edge, nail, joints[1], joints[2] })
        end
    elseif id == "Grapple" or id == "Bind" then
        state.vine = T.vines(folder, id == "Bind")
    elseif id == "Prison" then
        state.shell = T.prison(folder)
    elseif id == "Knives" or id == "Splash" then
        state.volley = {}
        for i = 1, (id == "Knives" and 5 or 3) do
            state.volley[i] = Sculpt.make("Props", id, folder)
        end
    end
    local pitch = if id == "Erase" or id == "Roller"
        then 0.48
        elseif id == "Chop" or id == "Pierce" then 1.72
        else 1.04
    sound(root, "swipe", pitch, 0.26)
    local node = FX.anchor(root.CFrame * CF(0, 0.48, -1.6), 0.95)
    FX.sparks(node, c, 10, 0.45, 0.52, 3.9)
    return state
end
local function finger(x, arm, cf, t)
    local k = ease((t - 0.2) / 0.14) * (1 - ease((t - 0.41) / 0.24))
    local base = arm * V(0, -0.94, 0)
    for i, p in x.fingers do
        local spread = Moves.fork * (1 - ease((t - 0.34) / 0.11))
        local dest = cf * V((i == 1 and -1 or 1) * spread, 0.64, -Moves.fingerReach)
        local axis = CFrame.lookAt(base, dest)
        local dist = math.max(0.04, (dest - base).Magnitude * k)
        local offset = (i - 1.5) * 0.28
        p[1].Size = V(0.25, 0.26, dist)
        p[1].CFrame = axis * CF(offset, 0, -dist * 0.5)
        p[2].Size = V(0.112, 0.045, dist)
        p[2].CFrame = axis * CF(offset, 0.14, -dist * 0.5)
        p[3].Size = V(0.25, 0.26, 0.32)
        p[3].CFrame = axis * CF(offset, 0, -dist)
        p[4].CFrame = axis * CF(offset, 0, -dist * 0.38)
        p[5].CFrame = axis * CF(offset, 0, -dist * 0.74)
        for _, piece in p do
            piece.Transparency = 1 - k
        end
    end
end
local function roller(s, x, t, cf)
    local u = ease((t - 0.18) / 0.78)
    local endAt = s.cast.dest + V(0, 2.46, 0)
    local apex = ease(t / 0.54) * (1 - ease((t - 0.62) / 0.34))
    local pos = (cf.Position + V(0, 6, 0)):Lerp(endAt, ease(t / 0.68))
        + V(0, apex * 11.0 + 0.16 * math.abs(sin((t - 0.96) * pi / 0.22)), 0)
    local opacity = ease(t / 0.21) * (1 - ease((t - 3.08) / 0.39))
    Sculpt.place(x.roller, CF(pos) * cf.Rotation * A(0.88 * (1 - u), 0, -0.25 * (1 - u)), opacity)
    if t > Moves.rollerEnd and not x.explode then
        x.explode = true
        local place = CF(endAt)
        FX.shards(FX.anchor(place, 0.65), 14, 6, white, 0.27)
        local node = FX.anchor(place, 1.14)
        FX.ring(node, 12, 0.84, rgb(255, 158, 36), 0.55, A(pi / 2, 0, 0))
        FX.sparks(node, rgb(255, 144, 20), 32, 1.35, 0.85, 16)
        debris(place, rgb(255, 193, 60), 10, 29)
        sound(node, "shatter", 0.47, 0.81)
    end
end
local repeaters = { Slash = { 0, #Moves.cuts }, Beatdown = { 0, #Moves.oraBeats }, Roller = { 0.22, 10 } }
function Battle.actor(s, root, now)
    local t = math.max(0, now - s.start)
    local cf = root.CFrame
    local cast = s.cast
    local m = s.move
    if s.action and (not cast or s.action.id ~= cast.id) then
        Battle.clear(s)
    end
    local arm = s.parts["Right Arm"]
    if not cast then
        DuelEffects.wind(s, t, cf, Flow.wind)
        local i = if s.mode == "rush"
            then math.floor((t - Flow.wind) / Flow.rate(s.kind))
            elseif s.mode == "jab" or s.mode == "finish" then s.contact - 1
            else -1
        if s.mode == "rush" then
            i = math.min(i, Flow.rushCount - 1)
        end
        if i >= 0 and (s.note ~= s.start or s.soundBeat ~= i) then
            s.note, s.soundBeat = s.start, i
            if not s.distant then
                DuelEffects.combo(s, t, cf, i)
                local boot = s.kind == "The World" and (s.mode == "rush" or s.mode == "finish")
                local limb = boot and s.parts[i % 2 == 0 and "Right Leg" or "Left Leg"] or arm
                sound(
                    limb,
                    "swipe",
                    (boot and 0.82 or 1.2) + (i % 4) * 0.13,
                    s.mode == "rush" and 0.065 or 0.17
                )
            end
        end
        return
    end
    local id = cast.id
    local x = s.action or init(s, id, root)
    local col, accent = FX.palette(s.kind)
    local frame = cf * CF(0, 0.6, -5.9)
    local right = s.poses and s.poses["Right Arm"] or arm.CFrame
    local hand = right * CF(0, -0.98, 0)
    DuelEffects.warn(s, x, t, cf)
    F.warn(s, x, t, cf)
    Chains.wind(s, x, t, hand)
    if Moves.discs[id] and not s.distant then
        DiscEffects.draw(s, x, t, hand, slash, ghost, sound)
    end
    if cast.reply and not x.reply and t >= 0.19 then
        x.reply = true
        ghost(s.char, rgb(244, 23, 75), 0.36)
        FX.pressure(hand, s.kind, 6, 1.27, 0.17)
    end
    if x.fingers then
        finger(x, right, cf, t)
    elseif x.roller then
        roller(s, x, t, cf)
    elseif x.volley then
        local k = ease(t / m.hit)
        local origin = id == "Knives" and s.parts["Left Arm"].CFrame * V(0, -1, 0) or (cf * V(1, 0.84, -2.6))
        for j, prop in x.volley do
            local l = j - (#x.volley + 1) * 0.5
            local a = l * 0.91 + t * 6
            local off = id == "Splash" and V(cos(a), sin(a), 0) * (1.29 - 0.84 * k)
                or V(l * 0.44, 0.75 - math.abs(l) * 0.23, 0)
            local pos = origin + cf:VectorToWorldSpace(off)
            if id == "Knives" then
                local offset = Moves.knifeOffset(l, cast.stopped)
                local axis = CFrame.lookAt(cf.Position, cf.Position + cast.dir)
                local release = cf.Position
                    + cast.dir * 0.95
                    + axis.RightVector * offset.X
                    + V(0, offset.Y, 0)
                pos = pos:Lerp(release, ease(k / 0.78)) + V(0, sin(k * pi) * 1.4, 0)
            end
            local aim = CFrame.lookAt(pos, pos + cast.dir) * A(0, -l * 0.14, t * 3)
            if id == "Knives" then
                local victim = cast.target and cast.target:FindFirstChild("HumanoidRootPart")
                local focus = victim and victim.Position or cf.Position + cast.dir * 38
                if (focus - pos).Magnitude > 0.1 then
                    aim = CFrame.lookAt(pos, focus) * A(0, 0, l * 0.46 * (1 - k))
                end
            end
            if id == "Splash" then
                local age = t - (m.hit + (j - 1) * Moves.shotGap)
                local axis = CFrame.lookAt(cf.Position, cf.Position + cast.dir)
                local gem = Moves.gem(j)
                local socket = cf.Position
                    + cast.dir * 1.12
                    + (axis * A(0, 0, 1.64 * (1 - k))):VectorToWorldSpace(gem)
                local p = origin:Lerp(socket, ease(k * 1.28))
                Sculpt.place(
                    prop,
                    CFrame.lookAt(p, p + cast.dir) * A(0, 0, t * 5),
                    ease(k * 3) * (1 - ease((age + 0.05) / 0.05))
                )
                if age >= 0 and j > (x.sent or 0) then
                    x.sent = j
                    FX.ring(FX.anchor(CF(p) * axis.Rotation, 0.27), 1.63, 0.13, green, 0.21, A(0, 0, 0))
                    if j > 1 then
                        sound(arm, "shatter", 1.18 + 0.21 * j, 0.21)
                    end
                end
            else
                Sculpt.place(prop, aim, ease(k * 3) * (1 - ease((k - 0.92) / 0.08)))
            end
        end
        if t >= m.hit + (id == "Splash" and 2 * Moves.shotGap or 0) then
            for _, prop in x.volley do
                prop.model:Destroy()
            end
            x.volley = nil
        end
    elseif x.vine then
        x.vine(s, t, cf)
    elseif x.shell and cast.connected then
        local target = cast.target and cast.target:FindFirstChild("HumanoidRootPart")
        if target and not cast.finished then
            x.center = target.Position
        end
        x.shell(x.center, t, cast.finished)
    end
    if not s.distant and not x.wind and t >= m.hit * 0.54 and t < m.hit then
        x.wind = true
        local profile = Moves.style[id]
        if profile then
            local shoulder = profile[4] == -1 and s.parts["Left Arm"] or arm
            local palm = shoulder.CFrame * CF(0, -0.95, 0)
            local p = FX.anchor(palm, 0.32)
            FX.sparks(p, accent, 5, 0.38, 0.22, 5)
            if profile[1] >= 1.75 then
                ghost(s.char, col, 0.16)
                sound(p, "swipe", 0.85 + profile[6] * 0.3, 0.15)
            end
        end
    end
    if t >= m.hit and not x.active then
        x.active = true
        if id == "Skip" then
            local foot = s.parts["Right Leg"].CFrame
            slash(foot, col, 3.15, 1.32)
            FX.pressure(foot * A(pi / 2, 0, 0), s.kind, 3, 0.84, 0.16)
        elseif id == "Fleche" or id == "Blindside" then
            slash(hand, accent, 3.7, id == "Fleche" and 0.93 or -0.52)
            if id == "Fleche" then
                sound(arm, "clash", 1.94, 0.24)
            end
        elseif id == "Clutch" then
            FX.ring(FX.anchor(hand, 0.39), 1.8, 0.17, col, 0.24, A(0, 0, 0.37))
        elseif id == "Snare" and cast.dest then
            FX.ring(FX.anchor(CF(cast.dest), 0.59), Moves.tripRadius, 0.18, green, 0.36, A(pi / 2, 0, 0))
        elseif id == "Crusher" or id == "Chop" or id == "Impale" or id == "Pierce" then
            if id == "Chop" then
                slash(cf * CF(0, 1, -3), col, 5, -1.08)
            elseif id == "Impale" then
                FX.shards(FX.anchor(hand, 0.38), 7, 2.1, accent, 0.16)
            elseif id == "Pierce" then
                slash(frame, white, 2.83, 0.15)
            else
                slash(hand, col, 2.5, pi * 0.47)
            end
        elseif id == "Breaker" or id == "Prison" then
            slash(hand * CF(0, 0, 1.2), accent, 2.7, id == "Prison" and -1.48 or 1.31)
        elseif id == "Restore" or id == "Recall" then
            local node = FX.anchor(hand, 0.56)
            FX.ring(node, 1.7, 0.17, accent, 0.31, A(0, 0, 0))
            FX.sparks(node, col, 9, 0.61, 0.38, 4)
            sound(node, id == "Recall" and "shatter" or "pulse", 1.39, 0.35)
        elseif id == "Finger" then
            FX.pressure(frame, s.kind, 10.4, 1.28, 0.24)
        elseif id == "Armor" then
            debris(s.parts.Torso.CFrame, accent, 5, 24)
            sound(root, "shatter", 1.19, 0.58)
        elseif id == "Epitaph" then
            FX.ring(FX.anchor(s.parts.Head.CFrame, 0.6), 2.14, 0.1, rgb(161, 255, 64), 0.38, A(0, 0, 0))
            sound(root, "pulse", 0.61, 0.58)
        elseif id == "Knives" or id == "Blade" or id == "Splash" then
            sound(arm, id == "Splash" and "shatter" or "clash", 1.42, 0.49)
            FX.shards(FX.anchor(hand, 0.42), 9, 2.3, accent, 0.19)
        elseif id == "Web" or id == "Bind" or id == "Grapple" then
            sound(arm, "swipe", 0.72, 0.47)
            if id == "Web" then
                FX.ring(FX.anchor(cf, 0.69), 20, 0.22, green, 0.52, A(pi / 2, 0, 0))
            elseif id == "Grapple" then
                local r = cast.target and cast.target:FindFirstChild("HumanoidRootPart")
                local node = FX.anchor(CF(r and r.Position or cast.dest or cf.Position), 0.69)
                FX.ring(node, 2.6, 0.23, green, 0.36, A(pi / 2, 0, 0))
                FX.sparks(node, accent, 16, 0.76, 0.49, 8)
                sound(node, "clash", 1.39, 0.36)
            end
        end
    end
    if
        not x.second
        and (
            (id == "Fleche" and t >= Moves.vaultHit)
            or (id == "Clutch" and cast.connected and t >= Moves.gripHit)
            or (id == "Grapple" and cast.target and t >= 0.99)
        )
    then
        x.second = true
        slash(frame, col, id == "Clutch" and 2.1 or 3.5, id == "Fleche" and 1.45 or -0.73)
        FX.pressure(frame, s.kind, 2.6, 1.22, 0.16)
    end
    local pattern = repeaters[id]
    if pattern and not cast.air and (id ~= "Beatdown" or cast.target) then
        local index
        if id == "Beatdown" or id == "Slash" then
            local beats = id == "Slash" and Moves.cuts or Moves.oraBeats
            index = x.beat
            while beats[index + 2] and t >= beats[index + 2] do
                index += 1
            end
        else
            index = math.floor((t - m.hit) / pattern[1])
        end
        if index >= 0 and index < pattern[2] and index > x.beat then
            x.beat = index
            local point = if id == "Roller"
                then CF(cast.dest + V(sin(index) * 2.4, 4.17, 1.7))
                else frame * CF(0.79 * sin(index * 2), 0.64 * cos(index * 3), 0)
            if id == "Beatdown" and (index < 3 or index == #Moves.oraBeats - 1) then
                slash(cf * CF(0, 0, -3.5), col, 3.7, index < 3 and (-1) ^ index * 0.39 or 1.37)
                FX.pressure(point, s.kind, 4.7, 2.1, 0.21)
            end
            if id == "Slash" then
                local side = Moves.cutSides[index + 1]
                local reach = s.light and 8.9 or 6.65
                slash(
                    cf * CF(side * 1.6, 0.48, -3.7),
                    side == 0 and accent or col,
                    reach,
                    side * 0.65 + index * 0.14
                )
                if index == #Moves.cuts - 1 then
                    slash(cf * CF(0, 0, -3), white, reach, -0.96)
                end
            end
            if id == "Roller" then
                FX.shards(FX.anchor(point, 0.39), 6, 2.1, col, 0.15)
            end
        end
        if id == "Beatdown" and t >= Moves.collapse and not x.finish then
            x.finish = true
            slash(hand, accent, 3.2, 1.32)
        end
    end
end
local activeCamera, restFov
local speedFov = 0
local grade, blur, overlay
local streaks = {}
local function optics()
    grade = Instance.new("ColorCorrectionEffect")
    grade.Name = "StandContrast"
    grade.Parent = game:GetService("Lighting")
    blur = Instance.new("BlurEffect")
    blur.Size = 0
    blur.Parent = grade.Parent
    overlay = Instance.new("ScreenGui")
    overlay.Name = "Impact"
    overlay.IgnoreGuiInset = true
    overlay.ResetOnSpawn = false
    overlay.DisplayOrder = -1
    overlay.Parent = me:WaitForChild("PlayerGui")
    for i = 1, mobile and 16 or 28 do
        local line = Instance.new("Frame")
        line.BorderSizePixel = 0
        line.BackgroundColor3 = white
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.Parent = overlay
        streaks[i] = line
    end
end
local function cinematic(s, cam, now)
    if not s or not s.cast then
        return 0, 0
    end
    local c = s.cast
    -- Keep the aiming ray unchanged on release. Only the local caster sees
    -- the focus pull. A missed grab never moves the lens.
    local age = (s.char:GetAttribute("FrozenAt") or now) - s.start
    if c.id == "Blade" then
        local coil = ease(age / 0.27) * (1 - ease((age - 0.29) / 0.105))
        local recoil = ease((age - 0.31) / 0.085) * (1 - ease((age - 0.40) / 0.32))
        return 0.7 * coil + 0.48 * recoil, (mobile and 0.65 or 1) * (-8 * coil + 10 * recoil)
    elseif c.id == "Prison" and c.connected then
        local gather = ease((age - 0.43) / 0.33) * (1 - ease((age - 2) / 0.16))
        local burst = ease((age - 2.02) / 0.10) * (1 - ease((age - 2.14) / 0.30))
        local beat = 0
        for _, stamp in Flow.restoreBeats do
            beat += 1 - ease(math.abs(age - stamp) / 0.12)
        end
        local k = gather + burst
        if k > 0 and s.action and s.action.center then
            local target = s.action.center + V(0, 0.7 + gather * 0.59, 0)
            -- Pan from the normal collision-safe camera position without
            -- sending a mobile player's camera through a wall.
            local eye = cam.CFrame.Position
            if (target - eye).Magnitude > 1 then
                local aim = CFrame.lookAt(eye, target) * A(0, 0, 0.028 * gather * sin(age * 5))
                cam.CFrame = cam.CFrame:Lerp(aim, math.min(1, k * 0.72))
            end
        end
        return math.min(1, k),
            (mobile and 0.64 or 1) * (-gather * (6 + 4 * ease(age / 2)) + beat * 3 + burst * 11)
    end
    local beat = c.id == "Beatdown" and c.target
    local road = c.id == "Roller"
    if not (beat or road) then
        return 0, 0
    end
    local t = age
    local k = ease((t - (beat and 0.32 or 0)) / 0.31) * (1 - ease((t - (beat and 4.66 or 3.1)) / 0.43))
    local origin = c.origin
    local rise = if beat
        then ease((t - 3.68) / 0.53) * (1 - ease((t - 4.34) / 0.28))
        else ease(t / 0.48) * (1 - ease((t - 0.61) / 0.35))
    local focus = if beat then origin * V(0, 0.64 + rise * 1.9, -4.35) else c.dest + V(0, 4 + rise * 6, 0)
    local theta = if beat
        then 1.17 + 0.71 * ease(t / 4.3) - 0.87 * ease((t - 4.14) / 0.56)
        else 1.98 - 0.87 * ease(t / 3.1)
    local radius = if beat
        then 7.9 - 2.1 * ease(t / 4.3) + 2.5 * ease((t - 4.33) / 0.44)
        else 19 - 6 * ease(t) + rise * 7 + ease((t - 2.66) / 0.42) * 9
    radius *= math.max(1, 0.97 / math.max(0.39, cam.ViewportSize.X / cam.ViewportSize.Y))
    local eye = focus
        + origin:VectorToWorldSpace(
            V(
                radius * sin(theta),
                beat and 1.08 + 0.63 * cos(2 * t) or 4.3 - 3.84 * ease(t),
                -radius * cos(theta)
            )
        )
    cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(eye, focus) * A(0, 0, 0.043 * sin(4 * t)), k)
    return k, if beat then -10 * k else 6 * k
end
function Battle.render(live, now, dt, cam, mode)
    if not grade then
        optics()
    end
    if Battle.time and now >= Battle.time.finish + 0.16 then
        clearTime()
    end
    project(dt, now)
    drawLinks(now, cam)
    stepImpacts(dt)
    local time = Battle.time
    if time and time.id == "Erase" and time.char ~= me.Character then
        local observer = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        local caster = time.char and time.char:FindFirstChild("HumanoidRootPart")
        if not observer or not caster or (observer.Position - caster.Position).Magnitude > 38 then
            time = nil
        end
    end
    if time and time.draw then
        time.draw(now)
    end
    if time and time.center then
        local observer = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        if observer and (observer.Position - time.center).Magnitude > Moves.stopRadius[time.id] then
            time = nil
        end
    end
    local temporal = 0
    local erase = time and time.id == "Erase"
    local tint = white
    if time then
        temporal = ease((now - time.stamp) / 0.25) * ease((time.finish - now) / 0.32)
        tint = if erase
            then rgb(255, 74, 106)
            elseif time.id == "StarStop" then rgb(208, 203, 255)
            else rgb(255, 231, 153)
        if erase and time.char == me.Character and now >= (time.next or 0) then
            time.next = now + (mobile and 0.23 or 0.15)
            for _, pl in Players:GetPlayers() do
                local char = pl.Character
                local r = char and char:FindFirstChild("HumanoidRootPart")
                if r and (cam.CFrame.Position - r.Position).Magnitude < 68 then
                    ghost(char, tint, 0.46)
                    if char == time.char then
                        debris(r.CFrame, tint, 4.1, 6)
                    end
                end
            end
        end
    end
    local localStand = live[me.Character]
    local k, fov = 0, 0
    if mode ~= "awakening" then
        k, fov = cinematic(localStand, cam, now)
    end
    if
        Battle.frame
        and (Battle.frame - cam.CFrame.Position).Magnitude < 23
        and now >= (Battle.nextFrame or 0)
        and mode ~= "awakening"
    then
        Battle.nextFrame = now + 0.32
        Battle.flash = 0.095
    end
    Battle.frame = nil
    local flash = (Battle.flash or 0) / 0.095
    Battle.flash = math.max(0, (Battle.flash or 0) - dt)
    -- A brief lens pulse, followed by a small damped undershoot.
    local lens = flash > 0 and flash * cos((1 - flash) * pi * 1.04) or 0
    if mobile then
        flash *= 0.68
    end
    if not time and Battle.flare then
        tint = white:Lerp(Battle.flare, flash * 0.61)
    end
    local shake = Battle.shake
    Battle.shake *= math.exp(-dt * 19)
    local strength = math.min(1, k * 0.44 + flash + 0.25 * temporal + shake)
    grade.Enabled = strength > 0.001
    grade.TintColor = Color3.new(1, 1, 1):Lerp(tint, math.max(temporal * 0.91, flash * 0.38))
    grade.Saturation = -(erase and 0.26 or 0.9) * temporal - 0.84 * flash
    grade.Contrast = 0.28 * temporal + 0.12 * k + 0.63 * flash
    grade.Brightness = -0.074 * temporal + 0.23 * flash
    blur.Size = flash * 5 + temporal * (erase and 1.67 or 0.55)
    overlay.Enabled = strength > 0.02
    if overlay.Enabled then
        local size = cam.ViewportSize
        for j, streak in streaks do
            local a = j * 2 * pi / #streaks
            local u = (now * 2.4 + j * 0.618) % 1
            local d = V(cos(a) * size.X, sin(a) * size.Y, 0)
            local dist = 0.37 + (1 - u) * 0.23
            streak.Rotation = math.deg(math.atan2(d.Y, d.X))
            streak.Size = UDim2.fromOffset(d.Magnitude * (0.06 + 0.16 * u) * strength, 1 + j % 3)
            streak.Position = UDim2.fromScale(0.5 + cos(a) * dist, 0.5 + sin(a) * dist)
            streak.BackgroundColor3 = tint
            streak.BackgroundTransparency = 1 - strength * sin(pi * u) * 0.86
        end
    end
    local actor = me.Character
    local root = actor and actor:FindFirstChild("HumanoidRootPart")
    local goal = 0
    if
        root
        and mode ~= "awakening"
        and k == 0
        and cam.CameraType ~= Enum.CameraType.Scriptable
        and not actor:GetAttribute("FrozenAt")
        and not actor:GetAttribute("Downed")
        and not actor:GetAttribute("Staggered")
    then
        local v = root.AssemblyLinearVelocity
        local horizontal = if v then math.sqrt(v.X ^ 2 + v.Z ^ 2) else 0
        goal = (actor:GetAttribute("DashDirection") and 5 or math.clamp((horizontal - 16) * 0.28, 0, 2.25))
            * (mobile and 0.55 or 1)
    end
    speedFov = goal + (speedFov - goal) * math.exp(-dt * (goal > speedFov and 17 or 12))
    if mode == "awakening" or cam.CameraType == Enum.CameraType.Scriptable then
        speedFov = 0
    end
    if mode ~= "awakening" and (k > 0 or temporal > 0 or shake > 0.002 or flash > 0 or speedFov > 0.015) then
        if not activeCamera or activeCamera ~= cam then
            activeCamera = cam
            restFov = cam.FieldOfView
        end
        local wave = if time then sin((now - time.stamp) * 14) * temporal else 0
        cam.FieldOfView = math.clamp(
            restFov + speedFov + fov + lens * (mobile and 3.5 or 6) + wave * (erase and 3.1 or 1.14),
            26,
            103
        )
        cam.CFrame *= CF(shake * sin(now * 108), shake * cos(now * 94), 0) * A(
            0,
            0,
            shake * 0.12 * sin(now * 86) + wave * 0.008
        )
    elseif activeCamera then
        if mode ~= "awakening" then
            activeCamera.FieldOfView = restFov
        end
        activeCamera = nil
    end
end
return Battle
