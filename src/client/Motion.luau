local clips = require(script.Parent.Clips)
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local pi, sin = math.pi, math.sin
local Motion = {}
local prefix = {
    Whitesnake = "Snake",
    ["Star Platinum"] = "Star",
    ["The World"] = "World",
    ["Hierophant Green"] = "Green",
    ["Silver Chariot"] = "Silver",
    ["King Crimson"] = "Crimson",
    ["Crazy Diamond"] = "Diamond",
}
local rushClips = {
    Snake = "Ora",
    Star = "Ora",
    World = "Kick",
    Green = "Vine",
    Silver = "Sword",
    Crimson = "Crimson",
    Diamond = "Dora",
}
local function smooth(x)
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
local function mixPose(p, other, k)
    for i = 1, 8 do
        p[i] = p[i]:Lerp(other[i], k)
    end
    return p
end
-- DISC choreography. Rows specify seconds, chest height, pitch, twist,
-- lean, right lift/spread, left lift/spread and the leading knee.
-- Interpolate in joint space. Wind-up can flow into the next gesture without
-- inserting a neutral pose between hits.
-- stylua: ignore
local snake = {
    SnakeReveal = {
        {0,-.4,-23,-58,13,65,-38,64,38,24},
        {.37,.19,12,26,-7,129,39,46,-47,-21},
        {.74,.08,6,4,4,93,-22,17,-8,14},
        {1,0,-3,-16,3,24,-4,8,-13,10},
    },
    Extract = {
        {0,0,4,-28,8,46,18,31,-21,10},
        {.08,-.17,2,32,-9,57,24,34,-49,-14},
        {.18,0,-11,-28,9,36,18,104,15,24},
        {.265,.11,4,-43,6,56,55,71,-15,12},
        {.36,.02,-15,32,-7,116,-14,23,-24,-17},
        {.47,.19,11,-24,9,95,34,49,13,21},
        {.71,0,-3,-16,3,24,-4,8,-13,10},
    },
    Melt = {
        {0,0,-4,24,4,44,-12,34,-28,13},
        {.12,.39,15,-23,9,157,26,106,-52,5},
        {.25,-.44,-37,18,-9,83,-9,68,14,-26},
        {.47,-.28,-24,-18,6,64,49,87,-23,-11},
        {.69,.23,8,14,-7,77,76,94,-81,24},
        {.85,.12,4,18,-2,98,-22,79,24,13},
        {1.04,0,-3,-16,3,24,-4,8,-13,10},
    },
    DiscArc = {
        {0,-.1,3,-41,9,54,59,61,8,12},
        {.085,.03,9,-54,11,93,76,63,19,17},
        {.16,.04,-12,31,-13,100,-22,28,-51,-12},
        {.32,-.15,-8,59,-6,87,-51,-18,-36,-23},
        {.52,.05,7,8,6,34,23,63,-32,9},
        {.72,.08,-12,-29,8,61,45,105,11,20},
        {.81,.15,8,16,-4,23,16,62,22,4},
        {.97,0,-3,-16,3,24,-4,8,-13,10},
    },
    Mirage = {
        {0,0,3,25,-12,46,-36,67,36,18},
        {.12,-.37,-26,-42,17,18,64,60,-56,-24},
        {.23,.16,-14,39,-14,104,-21,24,-31,22},
        {.32,.39,15,56,-9,56,32,144,-35,32},
        {.40,-.13,-21,-22,11,36,17,109,11,-21},
        {.55,-.18,-15,-36,15,63,-9,65,27,-13},
        {.75,0,-3,-16,3,24,-4,8,-13,10},
    },
    TwinDISC = {
        {0,0,4,-18,4,52,-22,49,21,13},
        {.21,-.22,-16,-8,6,88,-32,82,29,24},
        {.34,.34,11,6,-2,141,65,149,-72,-14},
        {.54,-.04,-16,36,-9,115,-8,46,-41,21},
        {.78,.06,-11,-39,12,54,44,108,17,-18},
        {1,-.11,-12,38,-14,105,-21,34,-55,19},
        {1.28,.28,9,-28,6,136,44,145,-28,32},
        {1.45,.51,22,13,-8,174,4,160,-9,9},
        {1.62,-.36,-36,2,2,111,-18,112,19,-24},
        {1.81,-.23,-19,17,-5,71,65,78,-63,-15},
        {2.09,0,-3,-16,3,24,-4,8,-13,10},
    },
}
local function coils(rows, t)
    local i = 2
    while i < #rows and rows[i][1] < t do
        i += 1
    end
    local a, b = rows[i - 1], rows[i]
    local span = b[1] - a[1]
    local u = math.clamp((t - a[1]) / span, 0, 1)
    local first, last = rows[i - 2] or a, rows[i + 1] or b
    local function curve(j)
        local v = (b[j] - first[j]) * span / (b[1] - first[1])
        local w = (last[j] - a[j]) * span / (last[1] - a[1])
        return a[j] + (b[j] - a[j]) * smooth(u) + u * (1 - u) * ((1 - u) * v - u * w)
    end
    local pitch, twist, roll = math.rad(curve(3)), math.rad(curve(4)), math.rad(curve(5))
    local knee = math.rad(curve(10))
    return {
        CF(0, curve(2), 0) * A(pitch, twist, roll),
        A(-pitch * 0.72, -twist * 0.85, -roll * 0.74),
        A(math.rad(curve(6)), -twist * 0.24, math.rad(curve(7))),
        A(math.rad(curve(8)), -twist * 0.24, math.rad(curve(9))),
        A(knee - pitch * 0.44, 0, 0.09 - roll * 0.32),
        A(-knee * 0.82 - pitch * 0.41, 0, -0.13 - roll * 0.32),
        CF(0, 0, -math.max(0, twist) * 0.45),
        CF(0, 0, math.min(0, twist) * 0.45),
    }
end
local function sample(name, u)
    if name == "SnakeReveal" then
        return coils(snake.SnakeReveal, u)
    end
    if name == "SnakeRest" then
        local p = coils(snake.SnakeReveal, 1)
        local breath = sin(2 * pi * u)
        p[1] *= A(0.035 * breath, 0.07 * breath, 0)
        p[2] *= A(-0.035 * breath, -0.05 * breath, 0.055)
        p[3] *= A(0.12 * breath, 0, 0.15)
        p[4] *= A(-0.07 * breath, 0, 0.035 * breath)
        return p
    end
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
-- Body motion is authored in the same contact clock as the damage.
-- Interpolate the preparation and recovery separately so fast hits keep
-- their apex even if presentation skips a frame.
-- Overlap the recoil of one strike with the preparation of the next.
-- Each blend ends before its next server beat. Do not interpolate through
-- an entire turn by averaging two hand positions in world space.
local function hook(move, t, index)
    local u = t - move.beats[index]
    local side = index == 2 and -1 or 1
    local weight = 1 - smooth(math.abs(u) / 0.17)
    local pose = sample(index == 2 and "Jab2" or "Jab1", 0.51 + u * 2.5)
    pose[1] *= CF(-side * (1 - weight) * 0.6, 0, -0.47 * weight) * A(
        -0.18 * weight,
        side * (0.53 - weight * 0.85),
        0
    )
    return pose
end
local function orbit(move, t, u)
    local pose
    if t < 1.47 then
        if t < 0.96 then
            pose = hook(move, t, 1)
            if t < 0.71 then
                pose = mixPose(sample("Beatdown", u), pose, smooth((t - 0.51) / 0.2))
            elseif t > 0.84 then
                mixPose(pose, hook(move, t, 2), smooth((t - 0.84) / 0.12))
            end
        elseif t < 1.245 then
            pose = hook(move, t, 2)
            if t > 1.125 then
                mixPose(pose, hook(move, t, 3), smooth((t - 1.125) / 0.12))
            end
        else
            pose = hook(move, t, 3)
        end
        if t < 1.35 then
            return pose
        end
    end
    if t < 3.73 then
        local phase = (t - move.beats[4]) / 0.24
        local rush = sample("Ora", phase % 1)
        rush[1] *= CF(0.4 * sin(phase * pi * 0.5), 0.33 * sin(phase * pi / 3), -0.24) * A(
            0,
            0.2 * sin(phase * pi * 0.5),
            0
        )
        if pose then
            return mixPose(pose, rush, smooth((t - 1.35) / 0.12))
        end
        if t < 3.56 then
            return rush
        end
        pose = rush
    end
    if t < 4.17 then
        local f = math.clamp((t - 3.63) / 0.45, 0, 1)
        local rise = sample("Upper", f)
        rise[1] *= CF(0, 1.14 * smooth(f), -0.31) * A(0.19 * sin(pi * f), 0, 0)
        if pose then
            return mixPose(pose, rise, smooth((t - 3.56) / 0.17))
        end
        if t < 3.99 then
            return rise
        end
        pose = rise
    end
    local lift = smooth((t - 4.08) / 0.33)
    local fall = smooth((t - 4.41) / 0.18)
    local hold = 1 - smooth((t - 4.64) / 0.43)
    local hammer = sample("Crusher", 0.26 * lift + 0.24 * fall + 0.5 * (1 - hold))
    hammer[1] *= CF(0, (1.14 + lift * 2.75 - fall * 4.55) * hold, -0.54 * fall * hold) * A(
        -0.31 * fall * hold,
        0,
        0
    )
    for j = 3, 4 do
        hammer[j] = hammer[j]:Lerp(A(2.87 - 1.67 * fall, 0, (j == 3 and -1 or 1) * 0.29), lift * hold)
    end
    return if pose then mixPose(pose, hammer, smooth((t - 3.99) / 0.18)) else hammer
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
        local close = id == "Extract"
            or id == "Mirage"
            or id == "TwinDISC"
            or id == "Chop"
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
        if close then
            travel = travel + (1 - travel) * (s.entry or 0) * (1 - smooth(t / m.hit))
        end
        if snake[id] then
            pose = coils(snake[id], t)
            if id == "Mirage" then
                visibility = 1 - 0.82 * smooth(t / 0.18) * (1 - smooth((t - 0.2) / 0.1))
            end
        elseif s.cast.reply then
            local first = smooth(t / 0.23)
            local second = smooth((t - 0.37) / (Moves.replyHit - 0.37))
            local hold = 1 - smooth((t - 0.63) / 0.31)
            local slash = sample("Chop", first * 0.5 + smooth((t - 0.23) / 0.14) * 0.5)
            local thrust = sample("Impale", 0.29 + second * 0.21 + 0.5 * (1 - hold))
            pose = {}
            for j = 1, 8 do
                pose[j] = slash[j]:Lerp(thrust[j], smooth((t - 0.23) / 0.2))
            end
            pose[1] *= CF(0, 0.76 * sin(first * pi) - 0.37 * second * hold, 0) * A(
                0,
                hold * (0.83 - 1.31 * first + 0.48 * second),
                0
            )
            pose[4] *= A(-0.36 * second, 0, -0.69 * hold)
        elseif id == "Prison" and t > m.hit then
            -- The last fist makes contact at 2.12 seconds.
            local endU = if t < 2.12
                then 0.5 + 0.45 * (t - m.hit) / (2.12 - m.hit)
                else 0.95 + 0.05 * (t - 2.12) / 0.36
            pose = sample(id, endU)
            if s.cast.connected then
                local rise = smooth((t - 1.68) / 0.29)
                local strike = smooth((t - 1.97) / (Moves.prisonEnd - 1.97))
                local hold = 1 - smooth((t - Moves.prisonEnd - 0.04) / 0.28)
                pose[1] *= CF(0, (rise * 2.35 - strike * 2.78) * hold, -0.82 * strike * hold) * A(
                    -0.34 * strike * hold,
                    0.72 * (rise - strike),
                    0
                )
                pose[3] *= A(1.27 * (rise - strike), 0, -0.44 * strike * hold)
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
            if s.cast.air then
                local dive = smooth(t / m.hit) * (1 - smooth((t - m.hit - 0.02) / 0.27))
                pose[1] *= CF(0, -0.78 * dive, 0) * A(-0.71 * dive, 0, 0.43 * dive)
                pose[6] *= A(-0.67 * dive, 0, -0.21 * dive)
            end
            pose[5] *= A(1.71 * snap + 0.75 * wind, 0.13, -0.20 * snap)
            local twist = smooth((t - 0.04) / 0.19) * (1 - smooth((t - 0.24) / 0.29))
            pose[1] *= A(0, 0.63 * twist, -0.36 * twist)
            pose[2] *= A(0, -0.13 * twist, 0.31 * twist)
            pose[6] *= A(-0.59 * snap, 0, 0.23 * snap)
            pose[3] *= A(-0.84 * snap, 0, 0.61 * snap)
            pose[4] *= A(0.72 * snap, 0, -0.15 * snap)
        elseif id == "Impale" then
            local coil = smooth(t / 0.26)
            local drive = smooth((t - 0.26) / 0.13)
            local hold = 1 - smooth((t - 0.49) / 0.53)
            pose = sample(id, 0.27 * coil + 0.23 * drive + 0.5 * (1 - hold))
            local wind = coil - drive
            pose[1] *= CF(-0.49 * wind, -0.33 * wind, -0.93 * drive * hold) * A(
                0.18 * wind - 0.15 * drive * hold,
                0.77 * wind,
                -0.16 * drive * hold
            )
            pose[3] *= A(-0.55 * wind, 0, -0.31 * wind)
            pose[4] *= A(0.71 * wind - 0.66 * drive * hold, 0, 0.57 * wind)
            local twist = smooth((t - 0.39) / 0.15) * (1 - smooth((t - 0.54) / 0.22))
            pose[1] *= CF(0.12 * twist, -0.08 * twist, -0.2 * twist) * A(-0.06 * twist, 0.21 * twist, 0)
            pose[3] *= A(0.07 * twist, -0.18 * twist, 0.19 * twist)
            pose[2] *= A(0, -0.16 * twist, 0)
            if s.cast.air then
                pose[1] *= CF(0, 1.27 * wind - math.clamp(s.airGap or 0, 0, 9) * drive * hold, 0) * A(
                    -0.8 * drive * hold,
                    0,
                    0
                )
            end
        elseif id == "Chop" then
            local right = smooth((t - 0.12) / 0.09)
            local left = smooth((t - 0.22) / 0.12)
            local hold = 1 - smooth((t - 0.36) / 0.26)
            pose = sample("Chop", u)
            pose[1] *= CF(0.46 * (right - left), 0.25 * left * hold, 0) * A(
                0,
                (0.43 * smooth(t / 0.12) - 1.16 * right + 1.19 * left) * hold,
                0
            )
            pose[4] = pose[4]:Lerp(A(1.52, -0.46, 1.38 - 2.25 * left), hold * right)
        elseif id == "Erase" then
            local spread = smooth(t / m.hit) * (1 - smooth((t - m.hit) / 0.34))
            pose = sample(id, u)
            pose[1] *= CF(0, 1.36 * spread, 0) * A(0, 0.5 * spread, 0.18 * spread)
            pose[2] *= A(0.39 * spread, -0.47 * spread, 0)
            pose[3] = pose[3]:Lerp(A(1.11, 0, 1.64), spread)
            pose[4] = pose[4]:Lerp(A(1.11, 0, -1.64), spread)
        elseif id == "Blindside" then
            local slash = smooth((t - 0.12) / 0.12) * (1 - smooth((t - 0.26) / 0.21))
            pose = mixPose(sample("CrimsonRest", 0), sample("Chop", u), smooth(t / 0.16))
            pose[1] *= CF(0.48 * (1 - slash), -0.31, -0.31 * slash) * A(-0.14, 0.62 * slash, -0.32 * slash)
            local fade = sin(pi * smooth(t / 0.24))
            pose[1] *= CF(1.71 * fade, -0.41 * fade, 0.74 * fade) * A(0, 0.93 * fade, -0.32 * fade)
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
            local arc = smooth((t - 0.18) / 0.245)
            pose[1] *= CF(0.84 * sin(arc * pi), 0.38 * up, 0) * A(0, -0.67 * sin(arc * pi), 0.26 * up)
            pose[5] *= A(0.77 * up, 0, 0)
            pose[6] *= A(-0.6 * up, 0, 0)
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
            pose[1] *= CF(-0.53 * grasp + 0.61 * hammer, -0.47 * grasp + 0.76 * hammer, 0) * A(
                0,
                0,
                0.31 * grasp - 0.54 * hammer
            )
            pose[5] *= A(-0.45 * grasp, 0, 0.19 * grasp)
            local pull = smooth((t - 0.21) / 0.17) * (1 - smooth((t - 0.38) / 0.17))
            pose[1] *= CF(0.16 * pull, 0.14 * pull, 0.36 * pull) * A(0.14 * pull, 0.38 * pull, -0.12 * pull)
            pose[4] *= A(0.12 * pull, -0.33 * pull, 0.07 * pull)
            pose[3] *= A(-0.89 * pull, 0.36 * pull, 0.48 * pull)
            pose[6] *= A(0.55 * pull, 0, -0.16 * pull)
        elseif id == "Web" then
            local gather = smooth(t / 0.43)
            local open = smooth((t - 0.43) / 0.29)
            local hold = 1 - smooth((t - 0.81) / 0.4)
            pose = sample(id, u)
            pose[1] *= CF(0, (1.92 * gather - 0.42 * open) * hold, 0) * A(-0.17 * open * hold, 0, 0)
            for j = 3, 4 do
                pose[j] = pose[j]:Lerp(
                    A(2.28 - 1.43 * open, 0, (j == 3 and 1 or -1) * (-0.43 + 2.39 * open)),
                    gather * hold
                )
            end
        elseif id == "Splash" then
            local draw = smooth(t / 0.27) * (1 - smooth((t - 0.61) / 0.35))
            local pulse = 0
            for j = 0, 2 do
                pulse += 1 - smooth(math.abs(t - m.hit - j * Moves.shotGap) / 0.089)
            end
            pose = sample(id, u)
            pose[1] *= CF(0, 0.57 * draw, 0.26 * pulse) * A(0.18 * pulse, -0.25 * draw, 0)
            for j = 3, 4 do
                pose[j] = pose[j]:Lerp(
                    A(1.57 - 0.19 * pulse, 0, (j == 3 and 1 or -1) * (1.14 - 0.92 * pulse)),
                    draw
                )
            end
        elseif id == "Grapple" then
            local swing = math.clamp((t - m.hit) / 0.67, 0, 1)
            local kick = smooth((t - 0.76) / 0.23) * (1 - smooth((t - 1) / 0.16))
            pose = sample(id, u)
            pose[1] *= A(-0.54 * sin(swing * pi) + 0.28 * kick, 0.43 * kick, 0.49 * sin(swing * pi))
            pose[5] = pose[5]:Lerp(A(1.66, 0, -0.28), kick)
            pose[6] *= A(-0.54 * sin(swing * pi), 0, 0.31 * kick)
        elseif id == "Bind" then
            local twist = sin(pi * smooth(t / m.hit))
            local knot = smooth((t - 0.27) / 0.18) * (1 - smooth((t - 0.51) / 0.39))
            pose = sample(id, u)
            pose[1] *= CF(-0.68 * twist, 0.31 * twist, -0.78 * knot) * A(-0.21 * knot, -0.57 * twist, 0)
            pose[3] *= A(0.38 * knot, 0, 0.65 * twist - 0.39 * knot)
        elseif id == "Snare" then
            local sweep = smooth(t / m.hit) * (1 - smooth((t - m.hit - 0.04) / 0.3))
            pose = sample("Bind", u)
            pose[1] *= CF(0, -0.36 * sweep, 0) * A(-0.24 * sweep, 0, 0)
            pose[1] *= A(0, 0.38 * sweep, 0)
            pose[4] *= A(-0.37 * sweep, 0, 0.89 * sweep)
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
            local last = s.cast.air and m.hit or Moves.cuts[#Moves.cuts]
            local phase = Moves.cutPhase(math.min(last, t))
            pose = sample(id, (phase * 0.5) % 1)
            local sway = math.sin(pi * phase)
            local pivot = math.sin(phase * 1.2566)
            pose[1] *= CF(pivot * 1.2, 0.48 * sway, -0.43 * math.abs(pivot)) * A(
                -0.19 * sway,
                -0.51 * sway,
                0.21 * pivot
            )
            pose[4] *= A(0.4 * sway, 0, 0.51 * pivot)
            pose[5] *= A(-0.42 * pivot, 0, 0)
            pose[6] *= A(0.42 * pivot, 0, 0)
            if t > last then
                local rest = sample("SilverRest", 0)
                for j = 1, 8 do
                    pose[j] = pose[j]:Lerp(rest[j], smooth((t - last - 0.055) / (m.length - last - 0.055)))
                end
            end
        elseif beat and t > 0.51 then
            pose = orbit(m, t, u)
        elseif id == "Roller" and t > 0.69 then
            if t < 2.82 then
                pose = sample("Muda", ((t - 0.96) / 0.44) % 1)
                if t < 0.94 then
                    pose = mixPose(sample(id, u), pose, smooth((t - 0.69) / 0.25))
                end
            end
            if t > 2.56 then
                local smash = sample(
                    "Crusher",
                    if t <= 3.06 then 0.5 * (t - 2.69) / 0.37 else 0.5 + 0.5 * (t - 3.06) / 0.49
                )
                pose = if pose then mixPose(pose, smash, smooth((t - 2.56) / 0.26)) else smash
            end
            local lean = smooth((t - 0.69) / 0.27) * (1 - smooth((t - 3.1) / 0.39))
            pose[1] *= A(-0.86 * lean, 0.14 * sin((t - 0.96) * pi / 0.22) * lean, 0)
        elseif id == "Breaker" then
            local raise = smooth(t / 0.275)
            local drive = smooth((t - 0.275) / (m.hit - 0.275))
            local catch = smooth((t - 0.445) / 0.25)
            local hold = 1 - smooth((t - 0.69) / 0.22)
            pose = sample(id, 0.27 * raise + 0.23 * drive + 0.5 * (1 - hold))
            pose[1] *= CF(
                -0.38 * raise,
                (1.35 * raise - 2.27 * drive + 0.74 * catch) * hold,
                -0.41 * drive * hold
            ) * A(-0.22 * drive * hold, -0.51 * (raise - drive), 0)
            for j = 3, 4 do
                local side = j == 3 and 1 or -1
                pose[j] = pose[j]:Lerp(
                    A(2.72 - 2.04 * drive + 0.89 * catch, 0, side * (0.44 - 0.38 * drive + 0.62 * catch)),
                    raise * hold
                )
            end
        elseif id == "Recall" or id == "Restore" then
            local drive = smooth((t - m.hit * 0.5) / (m.hit * 0.5))
            local hold = 1 - smooth((t - m.hit - 0.04) / 0.32)
            local sweep = sin(pi * smooth(t / m.hit))
            local pull = id == "Restore" and s.cast.recall
            local sign = pull and -1 or 1
            pose = sample(id, u)
            pose[1] *= CF(-sign * sweep * 0.63, 0.29 * sweep, -sign * drive * hold * 0.71) * A(
                -0.14 * sign * drive * hold,
                sign * (0.78 * sweep - 0.29 * drive * hold),
                0
            )
            pose[4] *= A(-0.4 * sweep, 0, sign * (0.65 * sweep - 0.81 * drive * hold))
            pose[3] *= A(0.38 * drive * hold, 0, -sign * 0.43 * sweep)
        elseif id == "Armor" then
            local toss = smooth(t / m.hit) * (1 - smooth((t - m.hit) / 0.34))
            local spread = sin(toss * pi)
            pose = sample(id, u)
            pose[1] *= CF(0, toss * 0.8 - spread * 0.6, 0) * A(-0.39 * spread + 0.19 * toss, 0, 0)
            for j = 3, 4 do
                pose[j] = pose[j]:Lerp(A(1.31, 0, (j == 3 and 1 or -1) * (2.13 * toss - 0.69)), toss)
            end
        elseif id == "Pierce" or id == "Blade" then
            local wind = sin(pi * smooth(t / m.hit))
            local push = smooth((t - 0.53 * m.hit) / (0.47 * m.hit)) * (1 - smooth((t - m.hit - 0.03) / 0.32))
            pose = sample(id, u)
            pose[1] *= CF(-0.57 * wind, 0.14 * push - 0.62 * wind, -0.63 * push) * A(
                -0.16 * push,
                0.59 * wind,
                -0.21 * push
            )
            pose[4] *= A(-0.67 * push, 0, -0.52 * wind)
            pose[5] *= A(0.61 * push, 0, 0.11 * push)
            pose[6] *= A(-0.49 * push, 0, 0)
        elseif id == "Crusher" then
            local lift = smooth(t / 0.285)
            local strike = smooth((t - 0.285) / 0.135)
            local hold = 1 - smooth((t - 0.48) / 0.39)
            pose = sample(id, 0.26 * lift + 0.24 * strike + 0.5 * (1 - hold))
            local recoil = smooth((t - 0.42) / 0.096) * (1 - smooth((t - 0.516) / 0.205))
            pose[1] *= CF(0, -0.18 * recoil, -0.19 * recoil) * A(-0.14 * recoil, 0.11 * recoil, 0)
            pose[4] *= A(-0.34 * recoil, 0, -0.3 * recoil)
            pose[1] *= CF(0.34 * lift * hold, (1.85 * lift - 2.53 * strike) * hold, -0.55 * strike * hold)
            pose[3] *= A(0.49 * (lift - strike) - 0.32 * strike * hold, 0, 0)
        elseif id == "WorldStop" or id == "StarStop" then
            local strength = smooth(t / m.hit) * (1 - smooth((t - m.hit) / 0.39))
            local twist = id == "StarStop" and 1 or -1
            pose = sample(id, u)
            pose[1] *= CF(0, strength * (twist == 1 and 0.81 or 1.67), 0) * A(0, twist * 0.31 * strength, 0)
            pose[2] *= A(0, -twist * 0.31 * strength, 0)
            if twist < 0 then
                pose[3] = pose[3]:Lerp(A(0.47, 0, 1.9), strength)
                pose[4] = pose[4]:Lerp(A(0.47, 0, -1.9), strength)
            end
        else
            pose = sample(id, u)
        end
        if s.cast.air and id ~= "Skip" then
            local dive = smooth(t / m.hit) * (1 - smooth((t - m.hit - 0.035) / 0.31))
            pose[1] *= CF(0, -0.72 * dive, 0) * A(-0.64 * dive, 0, 0.12 * dive)
            local tuck = sin(pi * math.clamp(t / m.hit, 0, 1))
            pose[5] *= A(0.72 * tuck - 0.36 * dive, 0, 0.19 * tuck)
            pose[6] *= A(-0.39 * tuck - 0.56 * dive, 0, -0.19 * tuck)
            if id == "Slash" then
                pose[1] *= A(0, 0.78 * tuck - 0.55 * dive, -0.34 * dive)
                pose[3] *= A(0.88 * tuck, 0, 0.25 * tuck)
            end
        elseif id == "Knives" then
            local release = smooth((t - m.hit + 0.115) / 0.115) * (1 - smooth((t - m.hit) / 0.23))
            pose[1] *= A(0, -0.37 * release, 0.08 * release)
            local open = smooth(t / 0.14) * (1 - release) * (1 - smooth((t - m.hit) / 0.2))
            pose[3] = pose[3]:Lerp(A(0.55, 0, 1.45), open):Lerp(A(1.62, -0.18, -0.27), release)
            pose[4] = pose[4]:Lerp(A(0.55, 0, -1.45), open):Lerp(A(1.62, 0.18, 0.27), release)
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
                local u = t / Flow.wind
                pose = sample("Wind", u)
                if style == "World" then
                    local chamber = sample("Kick", 0)
                    chamber[1] *= CF(0, 0.27, -0.34) * A(-0.21, 0.34, 0)
                    for j = 1, 8 do
                        pose[j] = pose[j]:Lerp(chamber[j], smooth((u - 0.55) / 0.45))
                    end
                elseif style == "Star" then
                    pose[1] *= CF(0, 0.48 * sin(pi * u), 0.42 * sin(pi * u))
                    pose[3] *= A(0, 0, 1.24 * sin(pi * u))
                    pose[4] *= A(0, 0, -1.24 * sin(pi * u))
                    local first = sample("Ora", 0)
                    first[1] *= CF(0, 0.22, -0.28)
                    mixPose(pose, first, smooth((u - 0.62) / 0.38))
                end
            else
                local phase = (t - Flow.wind) / Flow.rate(s.kind)
                pose = sample(rushClips[style], (phase * 0.5) % 1)
                if style == "World" then
                    pose[1] *= CF(0, 0.27, -0.34) * A(
                        -0.21,
                        0.34 * math.cos(phase * pi),
                        0.09 * sin(phase * pi)
                    )
                elseif style == "Star" then
                    pose[1] *= CF(0.38 * sin(phase * pi / 3), 0.22 * math.cos(phase * pi / 3), -0.28)
                end
            end
        end
    elseif mode == "finish" then
        travel = 1 - smooth((t - 0.32) / 0.30)
        if not blade then
            if style == "World" then
                local u = smooth(t / Flow.finishHit)
                local recover = smooth((t - Flow.finishHit) / 0.33)
                local spin = 2 * pi * u
                local leg = smooth(t / 0.15) * (1 - recover)
                pose = sample("Kick", 0)
                local rest = sample("WorldRest", 0)
                for j = 1, 8 do
                    pose[j] = pose[j]:Lerp(rest[j], recover)
                end
                pose[1] = A(0, spin, 0) * CF(0, 0.67 * leg, -0.43 * leg) * A(0.24 * leg, 0, -0.45 * leg)
                pose[5] = pose[5]:Lerp(A(1.46, 0, -0.24), leg)
                pose[6] *= A(-0.44 * leg, 0, 0)
            else
                pose = sample("Finish", t / Flow.finish)
                if style == "Star" then
                    local hit = smooth(t / Flow.finishHit) * (1 - smooth((t - Flow.finishHit) / 0.29))
                    pose[1] *= CF(0, 0, -0.55 * hit) * A(-0.19 * hit, 0, 0)
                    pose[3] = pose[3]:Lerp(A(1.64, 0, -0.39), hit)
                    pose[4] = pose[4]:Lerp(A(1.64, 0, 0.39), hit)
                end
            end
            local p = Flow.pattern(s.kind)
            local accent = smooth(t / Flow.finishHit) * (1 - smooth((t - Flow.finishHit) / 0.26))
            pose[1] *= CF(p[7] * accent, (p[5] - 20) * 0.025 * accent, -0.28 * accent) * A(
                (p[5] - 20) * 0.022 * accent,
                p[7] * accent,
                0
            )
        end
    else
        pose = sample(style .. "Rest", (now / 2.26) % 1)
        -- Float behind the outside shoulder. Leave the limbs trailing as the
        -- owner accelerates and bring the feet back under the chest at rest.
        local v = s.velocity or V(0, 0, 0)
        local follow = 1 - math.exp(-dt * 13)
        s.glide = (s.glide or V(0, 0, 0)):Lerp(
            V(math.clamp(v.X / 28, -1, 1), math.clamp(v.Y / 47, -1, 1), math.clamp(-v.Z / 28, -1, 1)),
            follow
        )
        local turn, air, pace = s.glide.X, s.glide.Y, s.glide.Z
        offset += V(-turn * 0.48, -air * 0.25 + 0.09 * pace, pace * 0.33)
        pose[1] *= A(-0.24 * pace - 0.09 * air, -0.12 * turn, -0.23 * turn)
        pose[2] *= A(0.17 * pace, 0.12 * turn, 0.19 * turn)
        for j = 3, 6 do
            local side = j % 2 == 1 and 1 or -1
            local trail = (j >= 5 and 0.37 or 0.2) * pace
            pose[j] *= A(
                -trail + side * air * 0.23 + side * 0.08 * math.sin(cycle * 1.7) * pace,
                0,
                turn * 0.21 + side * math.abs(pace) * 0.11
            )
        end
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
        local rate = if s.guarding then 8.8 else -7.7
        s.guardPhase = math.clamp((s.guardPhase or 0) + dt * rate, 0, 1)
        s.guardMix = smooth(s.guardPhase)
        if s.guardMix > 0.001 then
            local guard = s.guardMix
            local age = s.blockAt and now - s.blockAt or 1
            local bounce = smooth(age / 0.044) * (1 - smooth((age - 0.044) / 0.16)) * guard
            mixPose(pose, sample("Block", 0.5 + 0.06 * sin(cycle) - 0.18 * bounce), guard)
            offset = offset:Lerp(V(0.1, 0.42, -2.2), guard)
                + V(0.67 * sin(guard * pi), -0.13 * bounce, 0.52 * bounce)
            pose[1] *= A(0.21 * bounce, 0.09 * bounce, 0)
        end
        travel = (s.entry or 0) * (1 - smooth((t - 0.035) / 0.21))
    end
    if mode ~= "idle" then
        s.guardMix, s.guardPhase = 0, 0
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
        -- Distinct paths between accents, with the wrist back on the
        -- original hit line at the instant the server checks the target.
        local age = t - Flow.contact[s.combo]
        local wind = sin(pi * math.min(1, t / Flow.contact[s.combo]))
        local through = smooth(age / 0.087) * (1 - smooth((age - 0.087) / 0.13))
        local follow = through * (s.confirmed and 0.34 or 1)
        local arc = wind - follow * 0.68
        local power = s.combo == 4 and 1.25 or 1
        if blade then
            pose[1] *= CF(0.16 * arc, -0.11 * wind, 0.15 * arc) * A(
                0.14 * arc,
                -side * 0.23 * arc,
                0.06 * wind
            )
            pose[4] *= A(-0.38 * wind, 0, -0.29 * wind)
        elseif style == "Snake" then
            pose[1] *= CF(side * 0.26 * arc, 0.18 * wind, -0.23 * follow) * A(
                -0.12 * wind,
                0.22 * side * arc,
                -0.15 * side * wind
            )
            pose[2] *= A(0, -0.21 * side * arc, 0)
        elseif style == "Crimson" then
            pose[1] *= CF(side * 0.39 * arc, -0.28 * wind, -0.21 * follow) * A(
                -0.21 * wind,
                0.33 * side * arc,
                -0.22 * side * wind
            )
            pose[3] *= A(0.27 * wind, 0, 0.64 * wind)
        elseif style == "Green" then
            pose[1] *= CF(side * 0.46 * arc, 0.34 * wind, -0.24 * follow) * A(
                0.12 * wind,
                -0.37 * side * arc,
                0.24 * side * arc
            )
            pose[5] *= A(-0.32 * arc, 0, 0.14 * wind)
            pose[6] *= A(0.25 * arc, 0, -0.17 * wind)
        elseif style == "World" then
            pose[1] *= CF(0, 0.16 * wind, -0.26 * follow) * A(
                0.22 * wind,
                0.25 * side * arc,
                0.11 * side * wind
            )
            pose[side == 1 and 5 or 6] *= A(0.63 * wind, 0, 0)
        elseif style == "Diamond" then
            pose[1] *= CF(0.33 * side * arc, -0.33 * wind, 0.24 * arc) * A(
                -0.2 * wind,
                0.45 * side * arc,
                0.22 * side * arc
            )
            pose[side == 1 and 3 or 4] *= A(0.51 * wind, 0, 0.28 * side * wind)
        else
            pose[1] *= CF(0.14 * side * wind, 0.12 * arc, -0.3 * follow) * A(
                0.08 * wind,
                0.22 * side * arc,
                0.14 * side * arc
            )
        end
        pose[1] *= A(-0.16 * follow * power, -0.26 * side * follow, 0.065 * side * follow)
        pose[2] *= A(0.12 * follow, 0.18 * side * follow, 0)
        local hand = side == 1 and 4 or 3
        pose[hand] *= A(-0.21 * follow, 0.14 * side * follow, -0.22 * side * follow)
        front += V(-0.12 * side * follow, 0, -0.36 * follow * power)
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
    if mode == "rush" and t < Flow.wind and not blade then
        front -= V(0, 0, 0.16 * smooth((t / Flow.wind - 0.62) / 0.38))
    end
    offset = offset:Lerp(front, travel) + V(1.29, 0.14, 0) * sin(travel * pi)
    if s.recoil and s.recoil > 0.005 and mode == "idle" then
        offset = offset:Lerp(V(0.42, 0.05, 1.25), s.recoil)
        pose[1] *= A(0.71 * s.recoil, 0, -0.29 * s.recoil)
    end
    if s.cast and s.cast.air and (s.cast.id == "Slash" or s.cast.id == "Breaker") then
        local plunge = smooth(t / s.move.hit) * (1 - smooth((t - s.move.hit - 0.03) / 0.27))
        offset -= V(0, math.clamp(s.airGap or 0, 0, 7.5) * plunge, 0)
    end
    if s.cast and s.cast.id == "Crusher" and s.cast.air then
        local slam = smooth((t - 0.26) / 0.16) * (1 - smooth((t - 0.48) / 0.33))
        offset -= V(0, math.clamp(s.airGap or 0, 0, 9) * slam, 0.65 * slam)
    end
    if s.cast and s.cast.id == "Roller" then
        local rise = smooth(t / 0.74) * (1 - smooth((t - 3.06) / 0.49))
        local jump = smooth(t / 0.57) * (1 - smooth((t - 0.62) / 0.34))
        local goal = root:PointToObjectSpace(s.cast.dest) + V(0, 8.7 + 10.5 * jump + 0.14 * sin(30 * t), 1)
        offset = offset:Lerp(goal, rise)
    end
    s.travel = travel
    -- Fade the actual last local joints and shoulder offset on render time.
    -- Late state packets shorten the transition so contact stays on time.
    local fade = s.handoff
    if fade then
        fade.age += dt
        local cue = if mode == "jab"
            then Flow.contact[s.combo]
            elseif mode == "rush" then Flow.wind
            elseif mode == "finish" then Flow.finishHit
            elseif s.move then s.move.hit
            else nil
        local w = smooth(fade.age / fade.span)
        if cue then
            w = math.max(w, smooth((t / cue - 0.53) / 0.42))
        end
        if w < 1 then
            for j = 1, 8 do
                pose[j] = fade.pose[j]:Lerp(pose[j], w)
            end
            if fade.offset then
                offset = fade.offset:Lerp(offset, w)
            end
        else
            s.handoff = nil
        end
    end
    s.offset = offset
    if not s.base or (s.base.Position - root.Position).Magnitude > 9 then
        s.base = root
    end
    local stiffness = if mode == "idle"
        then (s.dashing and 34 or 16) + 27 * (s.guardMix or 0)
        else 25 + 39 * travel
    s.base = s.base:Lerp(root, 1 - math.exp(-dt * stiffness))
    local body = s.base * CF(offset) * pose[1]
    if s.cast and s.cast.reply then
        local at = s.cast.aimed
        local d = at - root.Position
        if d.Magnitude > 0.2 then
            local axis = CFrame.lookAt(at, at + d.Unit)
            local orbit = smooth((t - 0.13) / 0.39)
            local blend = smooth(t / 0.18) * (1 - smooth((t - 0.63) / 0.31))
            local shoulder = axis * A(0, orbit * pi, 0) * V(0, 0.34, 2.66)
            body = body:Lerp(CFrame.lookAt(shoulder, at) * pose[1], blend)
        end
    end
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
