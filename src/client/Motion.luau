local clips = require(script.Parent.Clips)
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local pi, sin = math.pi, math.sin
local Motion = {}
local prefix = {
    ["Star Platinum"] = "Star",
    ["The World"] = "World",
    ["Hierophant Green"] = "Green",
    ["Silver Chariot"] = "Silver",
    ["King Crimson"] = "Crimson",
    ["Crazy Diamond"] = "Diamond",
}
local rushClips =
    { Star = "Ora", World = "Muda", Green = "Vine", Silver = "Sword", Crimson = "Crimson", Diamond = "Dora" }
local function smooth(x)
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
local function sample(name, u)
    local frames = clips[name]
    local t = math.clamp(u, 0, 1) * (#frames - 1)
    local n = math.floor(t) + 1
    local a, b = frames[n], frames[n + 1] or frames[n]
    local function value(i)
        return a[i] + (b[i] - a[i]) * (t % 1)
    end
    local function turn(i)
        return A(math.rad(value(i)), math.rad(value(i + 1)), math.rad(value(i + 2)))
    end
    return {
        CF(0, value(1), 0) * turn(2),
        turn(5),
        turn(8),
        turn(11),
        turn(14),
        turn(17),
        CF(0, 0, -value(20)),
        CF(0, 0, -value(21)),
    }
end
-- Keep the point of the rapier aligned with the same hit clock as the unarmed combo.
local function fencing(mode, t, combo, kind)
    local u, index, extension
    if mode == "rush" then
        u = math.max(0, t - Flow.wind) / Flow.rate(kind)
        index = math.floor(u + 0.5) % 4 + 1
        extension = t < Flow.wind and smooth(t / Flow.wind) ^ 3 or (0.5 + 0.5 * math.cos(2 * pi * u))
        return sample("Sword", t < Flow.wind and 0.5 + t / Flow.wind * 0.5 or u % 1), extension, index
    end
    local heavy = mode == "finish"
    index = heavy and 4 or combo
    local hit, span =
        heavy and Flow.finishHit or Flow.contact[index], heavy and Flow.finish or Flow.gap[index]
    if t < hit then
        u = t / hit
        extension = smooth((u - 0.36) / 0.64)
        u *= 2 / 3
    else
        u = (t - hit) / (span - hit)
        extension = 1 - smooth((u - 0.08) * 1.6)
        u = (2 + u) / 3
    end
    return sample("Thrust", u), extension, index
end
function Motion.solve(s, t, now, root, dt)
    local mode = s.mode
    local style = prefix[s.kind] or "Star"
    local blade = style == "Silver"
    local cycle = now * 2.78
    local travel = s.travel or 0
    local pose, visibility = nil, 1
    local offset = V(2.12 + 0.1 * sin(cycle * 0.5), 0.91 + 0.18 * sin(cycle), 1.68 + 0.11 * sin(cycle))
    if mode == "awakening" then
        local u = math.clamp((t - Flow.reveal) / (Flow.duration - Flow.reveal), 0, 1)
        pose = sample(style .. "Reveal", u)
        visibility = smooth(u * 3.3)
        offset = V(0.5, -0.8, 1.42):Lerp(offset, smooth(u * 2.5)) + V(0.35, 0.51, 0) * sin(pi * u)
        travel = 0
    elseif mode == "show" then
        local a = t / Flow.show
        visibility = smooth(a * 1.37)
        pose = sample(style .. "Reveal", a)
        offset = V(0.36, -0.25, 0.8):Lerp(offset, smooth(a * 1.25))
            + V(0.39, 0.24, 0.21) * sin(pi * math.min(1, a))
        travel = 0
    elseif mode == "hide" then
        local a = t / Flow.hide
        visibility = 1 - smooth(a)
        pose = sample(style .. "Reveal", 1 - a)
        offset = offset:Lerp(V(0, 0.18, 0.1), smooth(a))
        travel *= math.exp(-dt * 14)
    elseif mode == "skill" then
        local m = s.move
        local id = m.id
        local beat = id == "Beatdown" and s.cast.target
        local duration = if s.cast.miss and id ~= "Bind" then 0.8 else m.length
        local u = if t < m.hit then 0.5 * t / m.hit else 0.5 + 0.5 * (t - m.hit) / (duration - m.hit)
        local close = id == "Chop"
            or id == "Impale"
            or id == "Crusher"
            or id == "Breaker"
            or id == "Prison"
            or id == "Beatdown"
            or id == "Skip"
            or id == "Clutch"
            or id == "Blindside"
            or id == "Fleche"
            or id == "Slash"
            or id == "Pierce"
        travel = close and smooth(t / m.hit * 1.2) * (1 - smooth((t - duration + 0.27) / 0.27)) or 0
        if id == "Prison" and t > m.hit then
            -- The last fist makes contact at 2.12 seconds.
            local endU = if t < 2.12
                then 0.5 + 0.45 * (t - m.hit) / (2.12 - m.hit)
                else 0.95 + 0.05 * (t - 2.12) / 0.36
            pose = sample(id, endU)
            if s.cast.connected then
                for index, stamp in Flow.restoreBeats do
                    local shift = t - stamp
                    if math.abs(shift) < 0.19 then
                        local weight = 1 - smooth(math.abs(shift) / 0.19)
                        local punch = sample("Dora", ((index - 1) * 0.5 + shift / 0.48) % 1)
                        for j = 1, 8 do
                            pose[j] = pose[j]:Lerp(punch[j], weight)
                        end
                        pose[1] *= CF(0, 0, -0.34 * weight) * A(0, (-1) ^ index * 0.19 * weight, 0)
                    end
                end
            end
        elseif s.cast.rising then
            local load = smooth(t / m.hit)
            local peak = load * (1 - smooth((t - m.hit) / 0.28))
            pose = sample("Upper", u)
            pose[1] *= CF(0, 0.48 * peak - 0.4 * sin(load * pi), -0.14 * peak) * A(
                0.13 * peak,
                0,
                0.27 * peak
            )
        elseif id == "Skip" then
            -- Chamber, extend the knee past the shoulder and recover on the other foot.
            local rise = smooth((t - 0.11) / 0.12)
            local snap = rise * (1 - smooth((t - 0.265) / 0.21))
            local wind = sin(math.pi * math.clamp(t / 0.23, 0, 1))
            pose = sample("WorldRest", 0)
            pose[1] *= CF(0.28 * snap, 0.65 * snap - 0.27 * wind, -0.51 * snap) * A(
                0.42 * snap,
                -0.71 * snap + 0.36 * wind,
                0.18 * snap
            )
            pose[5] *= A(1.71 * snap + 0.75 * wind, 0.13, -0.20 * snap)
            pose[6] *= A(-0.59 * snap, 0, 0.23 * snap)
            pose[3] *= A(-0.84 * snap, 0, 0.61 * snap)
            pose[4] *= A(0.72 * snap, 0, -0.15 * snap)
        elseif id == "Blindside" then
            local slash = smooth((t - 0.12) / 0.12) * (1 - smooth((t - 0.26) / 0.21))
            pose = sample("Chop", u)
            pose[1] *= CF(0.48 * (1 - slash), -0.31, -0.31 * slash) * A(-0.14, 0.62 * slash, -0.32 * slash)
            pose[3] *= A(0.34 * slash, 0.2 * slash, -0.92 * slash)
        elseif id == "Fleche" then
            local up = smooth((t - 0.24) / 0.15) * (1 - smooth((t - 0.42) / 0.25))
            local sweep = sin(math.pi * math.clamp((t - 0.18) / 0.21, 0, 1))
            pose = sample("Thrust", math.min(1, t / 0.27))
            local finish = sample("Upper", math.clamp((t - 0.21) / 0.36, 0, 1))
            for j = 1, 8 do
                pose[j] = pose[j]:Lerp(finish[j], smooth((t - 0.18) / 0.12))
            end
            pose[1] *= CF(-0.38 * sweep, 0.65 * up - 0.43 * sweep, -0.42 * up) * A(
                0.13 * up,
                0.4 * sweep,
                -0.17 * up
            )
            pose[3] *= A(0.34 * up, -0.4 * sweep, 0.7 * sweep)
        elseif id == "Clutch" then
            local grasp = smooth(t / 0.21) * (1 - smooth((t - 0.51) / 0.21))
            local hammer = smooth((t - 0.36) / 0.19) * (1 - smooth((t - 0.59) / 0.23))
            pose = sample("DiamondRest", 0)
            pose[1] *= CF(0.25 * grasp, -0.21 * grasp, -0.37 * hammer) * A(
                -0.14 * grasp,
                0.54 * grasp - 0.98 * hammer,
                0
            )
            pose[4] = pose[4]:Lerp(A(1.58, -0.35, 0.16), grasp)
            pose[3] = pose[3]:Lerp(A(0.5, -0.78, -1.17), grasp):Lerp(A(1.61, 0, -0.21), hammer)
            pose[8] = CF(0, 0, -0.52 * grasp)
        elseif id == "Snare" then
            local sweep = smooth(t / m.hit) * (1 - smooth((t - m.hit - 0.04) / 0.3))
            pose = sample("Bind", u)
            pose[1] *= CF(0, -0.36 * sweep, 0) * A(-0.24 * sweep, 0, 0)
            pose[4] *= A(-0.37 * sweep, 0, 0.44 * sweep)
            pose[3] *= A(0.98 * sweep, 0, -0.41 * sweep)
        elseif id == "Slash" and t < m.hit then
            local from = sample("SilverRest", 0)
            local chamber = sample(id, 0.83)
            local contact = sample(id, 0)
            pose = {}
            for i = 1, 8 do
                pose[i] = from[i]
                    :Lerp(chamber[i], smooth(t / m.hit * 1.65))
                    :Lerp(contact[i], smooth((t / m.hit - 0.58) / 0.42))
            end
        elseif id == "Slash" then
            local interval = 0.16
            local last = m.hit + interval * (s.cast.air and 0 or 5)
            pose = sample(id, ((math.min(last, t) - m.hit) / (2 * interval)) % 1)
            if t > last then
                local rest = sample("SilverRest", 0)
                for j = 1, 8 do
                    pose[j] = pose[j]:Lerp(rest[j], smooth((t - last - 0.055) / (m.length - last - 0.055)))
                end
            end
        elseif beat and t > 0.6 then
            pose = if t < 4.16
                then sample("Ora", ((t - 0.79) / 0.28) % 1)
                else sample("Crusher", (t - 4.16) / 0.86)
        elseif id == "Roller" and t > 0.79 then
            pose = if t < 2.69 then sample("Muda", (t / 0.22) % 1) else sample("Crusher", (t - 2.69) / 0.74)
        else
            pose = sample(id, u)
        end
        if s.cast.air and id ~= "Skip" then
            local dive = smooth(t / m.hit) * (1 - smooth((t - m.hit - 0.035) / 0.31))
            pose[1] *= CF(0, -0.72 * dive, 0) * A(-0.64 * dive, 0, 0.12 * dive)
        elseif id == "Knives" then
            local release = smooth((t - m.hit + 0.115) / 0.115) * (1 - smooth((t - m.hit) / 0.23))
            pose[1] *= A(0, -0.37 * release, 0.08 * release)
            pose[4] *= A(0.39 * release, 0, 0.32 * release)
        elseif id == "Epitaph" then
            local brace = smooth(t / m.hit) * (1 - smooth((t - m.hit) / 0.29))
            pose[1] *= CF(0, -0.21 * brace, 0.22 * brace) * A(0, 0.39 * brace, 0)
        elseif id == "Blade" then
            local drive = smooth(t / m.hit) * (1 - smooth((t - m.hit) / 0.27))
            pose[1] *= CF(0, -0.16 * drive, -0.9 * drive) * A(-0.18 * drive, 0, 0)
        end
        if not close then
            offset += V(-0.85, 0.14, -2.88) * smooth(t / m.hit) * (1 - smooth((t - duration + 0.28) / 0.28))
        end
    elseif mode == "jab" then
        local c = s.combo
        local a = t / Flow.contact[c]
        if not blade then
            -- Retime the baked contact frames to the authoritative damage clock.
            local peak = ({ 10 / 19, 10 / 20, 11 / 22, 17 / 41 })[c]
            local clip = "Jab" .. c
            if s.variant == "Upper" then
                peak, clip = 11 / 22, "Upper"
            elseif s.variant == "Slam" then
                peak, clip = 15 / 39, "Slam"
            end
            local u = if a <= 1
                then a * peak
                else peak + (1 - peak) * (t - Flow.contact[c]) / (Flow.gap[c] - Flow.contact[c])
            pose = sample(clip, u)
        end
        travel = (s.entry or 0) + (1 - (s.entry or 0)) * smooth(a * 1.19)
        if c == 4 then
            travel *= 1 - smooth((t - 0.36) / (Flow.gap[4] - 0.36))
        end
    elseif mode == "rush" then
        travel = math.max(s.entry or 0, smooth(t / Flow.wind * 1.19))
        if not blade then
            if t < Flow.wind then
                pose = sample("Wind", t / Flow.wind)
            else
                pose = sample(rushClips[style], ((t - Flow.wind) / (Flow.rate(s.kind) * 2)) % 1)
            end
        end
    elseif mode == "finish" then
        travel = 1 - smooth((t - 0.32) / 0.30)
        if not blade then
            pose = sample("Finish", t / Flow.finish)
            local p = Flow.pattern(s.kind)
            local accent = smooth(t / Flow.finishHit) * (1 - smooth((t - Flow.finishHit) / 0.26))
            pose[1] *= CF(p[7] * accent, (p[5] - 20) * 0.025 * accent, -0.28 * accent) * A(
                (p[5] - 20) * 0.022 * accent,
                p[7] * accent,
                0
            )
        end
    else
        pose = if s.guarding
            then sample("Block", 0.5 + 0.06 * sin(cycle))
            else sample(style .. "Rest", (now / 2.26) % 1)
        if
            mode == "idle"
            and s.dashAt
            and now - s.dashAt < 0.32
            and not s.guarding
            and not s.staggered
            and not s.disarmed
        then
            local age = now - s.dashAt
            local drive = smooth(age / 0.14) * (1 - smooth((age - 0.17) / 0.15))
            local jab = sample(blade and "Thrust" or "Jab1", blade and 2 / 3 or 10 / 19)
            for j = 1, 8 do
                pose[j] = pose[j]:Lerp(jab[j], drive)
            end
            offset = offset:Lerp(V(0.18, 0.34, blade and -2.05 or -3.26), drive)
        end
        if s.guarding then
            offset = V(0.1, 0.42, -2.2)
        end
        travel = (s.entry or 0) * (1 - smooth((t - 0.035) / 0.21))
    end
    local thrust, line
    if blade and (mode == "jab" or mode == "rush" or mode == "finish") then
        pose, thrust, line = fencing(mode, t, s.combo, s.kind)
    end
    -- Sweep around the shoulder, clearing the player's body in both directions.
    local front = V(0.18, 0.49 + 0.035 * sin(cycle * 2), blade and -2.14 or -3.56)
    if mode == "jab" then
        local reach = smooth(t / Flow.contact[s.combo])
            * (1 - smooth((t - Flow.contact[s.combo] - 0.035) / 0.12))
        local side = s.combo % 2 == 1 and -1 or 1
        front += V(0.24 * side, 0, blade and 0 or -0.28) * reach
        if s.variant == "Upper" then
            front += V(0, -0.38 * sin(math.min(1, t / Flow.contact[s.combo]) * pi) + 0.21 * reach, 0)
        elseif s.variant == "Slam" then
            local lift = smooth(t / 0.12) * (1 - smooth((t - 0.15) / 0.095))
            local drop = smooth((t - 0.15) / 0.095) * (1 - smooth((t - 0.32) / 0.24))
            front += V(0, 1.35 * lift - math.clamp(s.airGap or root.Position.Y - 3, 0, 5.5) * drop, 0)
        end
    end
    if mode == "rush" and t >= Flow.wind then
        local phase = pi * (t - Flow.wind) / Flow.rate(s.kind)
        local p = Flow.pattern(s.kind)
        front += V(
            (0.14 + p[7] * 0.34) * sin(phase),
            0.13 * sin(phase * 0.5),
            blade and 0 or -0.16 * math.cos(phase * 2)
        )
    end
    offset = offset:Lerp(front, travel) + V(1.29, 0.14, 0) * sin(travel * pi)
    if s.recoil and s.recoil > 0.005 and mode == "idle" then
        offset = offset:Lerp(V(0.42, 0.05, 1.25), s.recoil)
        pose[1] *= A(0.71 * s.recoil, 0, -0.29 * s.recoil)
    end
    if s.cast and s.cast.id == "Roller" then
        local rise = smooth(t / 0.74) * (1 - smooth((t - 3.06) / 0.49))
        local goal = root:PointToObjectSpace(s.cast.dest) + V(0, 8.7 + 0.14 * sin(30 * t), 1)
        offset = offset:Lerp(goal, rise)
    end
    s.travel = travel
    if s.blend and t < 0.065 then
        local w = smooth(t / 0.065)
        for j = 1, 8 do
            pose[j] = s.blend[j]:Lerp(pose[j], w)
        end
    end
    if not s.base or (s.base.Position - root.Position).Magnitude > 9 then
        s.base = root
    end
    s.base = s.base:Lerp(root, 1 - math.exp(-dt * (12 + 45 * travel)))
    local body = s.base * CF(offset) * pose[1]
    if s.cast and (s.cast.id == "Pierce" or s.cast.id == "Blade" or s.cast.id == "Finger") then
        thrust = smooth(t / s.move.hit) * (1 - smooth((t - s.move.hit - 0.04) / 0.23))
        line = 1
    end
    if thrust then
        local shoulder = body * CF(1, 0.5, 0)
        local target = s.base
            * V((line % 2 == 0 and -0.95 or -0.18), ({ 0.72, 1.44, 0.23, 1.07 })[line], -6.6)
        if s.variant == "Slam" then
            target -= V(0, math.clamp(s.airGap or root.Position.Y - 3, 0, 5.5) + 1.28, 0)
        elseif s.variant == "Upper" then
            target += V(0, -1.8 + 3.75 * smooth((t - 0.06) / 0.16), 0)
        end
        local aim = CFrame.lookAt(shoulder.Position, target) * A(pi / 2, 0, 0)
        pose[3] = pose[3]:Lerp(body.Rotation:ToObjectSpace(aim.Rotation), thrust)
        pose[7] = CF(0, 0, -(line == 4 and 0.46 or 0.18) * thrust)
    end
    if s.cast and (s.cast.id == "Bind" or s.cast.id == "Grapple" or s.cast.id == "Restore") then
        local bind = s.cast.id == "Bind"
        local target = s.cast.target and s.cast.target:FindFirstChild("HumanoidRootPart")
        local goal = (target and target.Position)
            or s.cast.rubble
            or s.cast.dest
            or root.Position + s.cast.dir * 32
        local k = smooth(t / s.move.hit) * (1 - smooth((t - s.move.hit - 0.09) / 0.33))
        local shoulder = body * V(bind and -1 or 1, 0.5, 0)
        if (shoulder - goal).Magnitude > 0.1 then
            local axis = CFrame.lookAt(shoulder, goal) * A(pi / 2, 0, 0)
            local j = bind and 4 or 3
            pose[j] = pose[j]:Lerp(body.Rotation:ToObjectSpace(axis.Rotation), k)
        end
    end
    s.pose = pose
    return {
        HumanoidRootPart = s.base * CF(offset),
        Torso = body,
        Head = body * CF(0, 1, 0) * pose[2] * CF(0, 0.5, 0),
        ["Right Arm"] = body * CF(1, 0.5, 0) * pose[7] * pose[3] * CF(0.5, -0.5, 0),
        ["Left Arm"] = body * CF(-1, 0.5, 0) * pose[8] * pose[4] * CF(-0.5, -0.5, 0),
        ["Right Leg"] = body * CF(0.5, -1, 0) * pose[5] * CF(0, -1, 0),
        ["Left Leg"] = body * CF(-0.5, -1, 0) * pose[6] * CF(0, -1, 0),
    },
        visibility
end
return Motion
