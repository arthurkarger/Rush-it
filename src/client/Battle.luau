-- Local, disposable presentation. Only the server decides what was hit.
local T = require(script.Parent.Techniques)
local FX = require(script.Parent.Effects)
local Sculpt = require(script.Parent.Sculpt)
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
local function web(char, center)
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
    webs[char] = { folder = folder, center = center, gems = gems, links = links, age = 0 }
end
local function track(char)
    if not actors[char] then
        actors[char] = { tracks = {} }
    end
    return actors[char]
end
local function touchTime(char, id, t, duration)
    Battle.time = { char = char, id = id, stamp = t, finish = t + duration }
    local r = char and char:FindFirstChild("HumanoidRootPart")
    if not r then
        return
    end
    local p = FX.anchor(r.CFrame, 1.86)
    local erase = id == "Erase"
    local col = if erase
        then rgb(244, 23, 75)
        elseif id == "StarStop" then rgb(151, 102, 255)
        else rgb(255, 198, 50)
    T.dial(p, col, erase)
    FX.ring(p, 54, 1.21, col, 0.83, A(pi / 2, 0, 0))
    FX.ring(p, 34, 0.67, white, 0.66, A(0.21, 0.13, 0.3))
    sound(p, erase and "shatter" or "pulse", erase and 0.56 or 0.38, 0.88)
    sound(p, "boom", 0.64, 0.6)
    if erase then
        debris(r.CFrame, col, 13, 38)
    end
    kick(0.19)
end
function Battle.event(event, a, b, c, d, e)
    if event == "shot" then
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
        web(a, b)
    elseif event == "clearWeb" then
        clearWeb(a)
    elseif event == "time" then
        touchTime(a, b, c, d)
    elseif event == "resume" then
        Battle.time = nil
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
        elseif event == "wind" then
            local j = a:FindFirstChild("Right Shoulder", true)
            if j then
                local old = j.C0
                tween(j, 0.39, { C0 = A(0.52, 0, 0.63) * old })
                task.delay(0.4, function()
                    if j.Parent then
                        tween(j, 0.12, { C0 = A(1.64, 0, -0.2) * old })
                    end
                end)
                task.delay(0.57, function()
                    if j.Parent then
                        tween(j, 0.23, { C0 = old })
                    end
                end)
            end
            FX.sparks(FX.anchor(root.CFrame, 0.8), rgb(255, 121, 66), 10, 0.43, 0.5, 3)
        end
    end
end
local function status(char, r, dt, t)
    local f = char:GetAttribute("FrozenAt")
    local erased = char:GetAttribute("Erased")
    local b = char:GetAttribute("Bound")
    local info = actors[char]
    if not info and not (f or b or erased) then
        return
    end
    info = info or track(char)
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
    if not (f or erased or b) and os.clock() >= (info.nextHit or 0) then
        actors[char] = nil
    end
end
local function project(dt, now)
    local time = Battle.time
    local pause = time and time.id ~= "Erase"
    for id, p in shots do
        if not pause then
            p.age += dt
        end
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
            w.age += dt
        end
        local progress = ease(w.age / 0.4)
        for i, gem in w.gems do
            local pos = w.center:Lerp(Moves.node(w.center, i), progress)
            local turn = A(pi / 2, w.age * 2, w.age * 2.5)
            Sculpt.place(gem, CF(pos) * turn, progress * (1 - ease((w.age - 4.77) / 0.44)))
        end
        for i, link in w.links do
            link.line(
                w.center:Lerp(link.a, progress),
                w.center:Lerp(link.b, progress),
                w.age * 1.9 + i,
                progress * (1 - ease((w.age - 4.77) / 0.44)),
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
    local p = FX.anchor(cf, 0.69)
    sound(p, metal and "clash" or "thud", tone * (heavy and 0.68 or 1.28), rapid and 0.18 or 0.48)
    if heavy then
        debris(cf, col, 4.5, 15)
        sound(p, "boom", 0.7, 0.54)
        Battle.frame = cf.Position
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
    local rapid = id == "rush"
        or id == "Kick"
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
    if id == "Breaker" or id == "Prison" and heavy then
        local node = FX.anchor(cf, 0.68)
        FX.ring(node, 5.7, 0.47, accent, 0.36, A(0.29, 0.1, 0))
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
        for j = 1, 2 do
            FX.ring(node, 1.3 * j, 0.21, j == 1 and col or accent, 0.18 + 0.05 * j, A(0, 0, 0))
        end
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
        for i = 1, (id == "Knives" and 5 or 7) do
            state.volley[i] = Sculpt.make("Props", id, folder)
        end
    elseif id == "Kick" then
        state.legs = {}
        for j = 1, (mobile and 3 or 5) do
            local leg = cube(folder, "Kick", j % 2 == 0 and white or c)
            leg.Size = V(0.88, 1.95, 0.88)
            local tail = FX.trail(leg, true, s.kind)
            tail.Enabled = true
            table.insert(state.legs, leg)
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
    local dest = cf * V(0, 0.64, -22)
    local axis = CFrame.lookAt(base, dest)
    local dist = math.max(0.04, (dest - base).Magnitude * k)
    for i, p in x.fingers do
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
    local u = ease((t - 0.11) / 0.85)
    local endAt = s.cast.dest + V(0, 2.46, 0)
    local pos = (cf.Position + V(0, 8, 0)):Lerp(endAt, u)
        + V(0, math.sin(u * pi) * 9 + 0.14 * math.abs(sin(t * 28)), 0)
    local opacity = ease(t / 0.21) * (1 - ease((t - 3.08) / 0.39))
    Sculpt.place(x.roller, CF(pos) * cf.Rotation * A(0.88 * (1 - u), 0, -0.25 * (1 - u)), opacity)
    if t > 3.06 and not x.explode then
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
local repeaters =
    { Kick = { 0.128, 10 }, Slash = { 0.16, 6 }, Beatdown = { 0.14, 26 }, Roller = { 0.22, 10 } }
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
        local i = if s.mode == "rush"
            then math.floor((t - 0.22) / 0.083)
            elseif s.mode == "jab" or s.mode == "finish" then s.contact - 1
            else -1
        if i >= 0 and (s.note ~= s.start or s.soundBeat ~= i) then
            s.note, s.soundBeat = s.start, i
            if not s.distant then
                sound(arm, "swipe", 1.2 + (i % 4) * 0.13, s.mode == "rush" and 0.065 or 0.17)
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
    if x.fingers then
        finger(x, right, cf, t)
    elseif x.roller then
        roller(s, x, t, cf)
    elseif x.legs then
        for j, leg in x.legs do
            local u = (t * 5.1 + j / #x.legs) % 1
            local side = j % 2 == 0 and -1 or 1
            local goal = V(side * (1.24 + 0.55 * sin(j * 7)), 0.61 + sin(4 * j) * 0.9, -6.5)
            local tip = V(0.6 * side, -1.1, -3):Lerp(goal, 1 - (1 - u) ^ 2)
            leg.CFrame = cf * CFrame.lookAt(tip, goal + V(0, 0, -0.08)) * A(pi / 2, 0, 0)
            leg.Transparency = 1 - 0.64 * sin(u * pi) * ease(t / 0.27) * (1 - ease((t - 1.41) / 0.24))
        end
    elseif x.volley then
        local k = ease(t / m.hit)
        local origin = id == "Knives" and s.parts["Left Arm"].CFrame * V(0, -1, 0) or (cf * V(1, 0.84, -2.6))
        for j, prop in x.volley do
            local l = j - (#x.volley + 1) * 0.5
            local a = l * 0.91 + t * 6
            local off = id == "Splash" and V(cos(a), sin(a), 0) * (1.29 - 0.84 * k)
                or V(l * 0.44, 0.75 - math.abs(l) * 0.23, 0)
            local pos = origin + cf:VectorToWorldSpace(off)
            local aim = CFrame.lookAt(pos, pos + cast.dir) * A(0, -l * 0.14, t * 3)
            Sculpt.place(prop, aim, ease(k * 3) * (1 - ease((k - 0.92) / 0.08)))
        end
        if t >= m.hit then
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
    if t >= m.hit and not x.active then
        x.active = true
        if id == "Crusher" or id == "Chop" or id == "Impale" or id == "Pierce" then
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
            FX.ring(FX.anchor(frame, 0.54), 1.5, 0.14, accent, 0.26, A(0, 0, 0))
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
    local pattern = repeaters[id]
    if pattern and (id ~= "Beatdown" or cast.target) then
        local index = math.floor((t - (id == "Beatdown" and 0.79 or m.hit)) / pattern[1])
        if index >= 0 and index < pattern[2] and index > x.beat then
            x.beat = index
            local point = if id == "Roller"
                then CF(cast.dest + V(sin(index) * 2.4, 4.17, 1.7))
                else frame * CF(0.79 * sin(index * 2), 0.64 * cos(index * 3), 0)
            if id == "Slash" then
                slash(cf * CF(0, 1, -3), col, 5.3, index % 2 == 0 and 0.82 or -0.92)
            end
            if id == "Roller" then
                FX.shards(FX.anchor(point, 0.39), 6, 2.1, col, 0.15)
            elseif id == "Kick" then
                local foot = s.parts[index % 2 == 0 and "Right Leg" or "Left Leg"]
                FX.ring(FX.anchor(foot.CFrame * CF(0, -1, 0), 0.3), 1.4, 0.12, accent, 0.17, A(pi / 2, 0, 0))
            end
        end
        if id == "Beatdown" and t >= 4.59 and not x.finish then
            x.finish = true
            slash(hand, accent, 3.2, 1.32)
        end
    end
end
local activeCamera, restFov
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
    local beat = c.id == "Beatdown" and c.target
    local road = c.id == "Roller"
    if not (beat or road) then
        return 0, 0
    end
    local t = (s.char:GetAttribute("FrozenAt") or now) - s.start
    local k = ease((t - (beat and 0.32 or 0)) / 0.31) * (1 - ease((t - (beat and 4.66 or 3.1)) / 0.43))
    local origin = c.origin
    local focus = if beat then origin * V(0, 0.64, -4.35) else c.dest + V(0, 4, 0)
    local theta = if beat
        then 1.17 + 0.71 * ease(t / 4.3) - 0.87 * ease((t - 4.14) / 0.56)
        else 1.98 - 0.87 * ease(t / 3.1)
    local radius = if beat
        then 7.9 - 2.1 * ease(t / 4.3) + 2.5 * ease((t - 4.33) / 0.44)
        else 19 - 6 * ease(t)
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
        Battle.time = nil
    end
    project(dt, now)
    local time = Battle.time
    local temporal = 0
    local erase = time and time.id == "Erase"
    local tint = white
    if time then
        temporal = ease((now - time.stamp) / 0.25) * ease((time.finish - now) / 0.32)
        tint = if erase
            then rgb(255, 74, 106)
            elseif time.id == "StarStop" then rgb(208, 203, 255)
            else rgb(255, 231, 153)
        if erase and now >= (time.next or 0) then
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
    if Battle.frame and (Battle.frame - cam.CFrame.Position).Magnitude < 23 then
        Battle.flash = 0.095
    end
    Battle.frame = nil
    local flash = (Battle.flash or 0) / 0.095
    Battle.flash = math.max(0, (Battle.flash or 0) - dt)
    local shake = Battle.shake
    Battle.shake *= math.exp(-dt * 19)
    local strength = math.min(1, k * 0.44 + flash + 0.25 * temporal + shake)
    grade.Enabled = strength > 0.001
    grade.TintColor = Color3.new(1, 1, 1):Lerp(tint, temporal * 0.91)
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
    if mode ~= "awakening" and (k > 0 or temporal > 0 or shake > 0.002 or flash > 0) then
        if not activeCamera or activeCamera ~= cam then
            activeCamera = cam
            restFov = cam.FieldOfView
        end
        local wave = if time then sin((now - time.stamp) * 14) * temporal else 0
        cam.FieldOfView = math.clamp(restFov + fov + flash * 6 + wave * (erase and 3.1 or 1.14), 26, 103)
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
