local clips = require(script.Parent.Clips)
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local pi, sin = math.pi, math.sin
local Motion = {}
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
function Motion.solve(s, t, now, root, dt)
    local mode = s.mode
    local cycle = now * 2.78
    local travel = s.travel or 0
    local pose, visibility = nil, 1
    local offset = V(2.12 + 0.1 * sin(cycle * 0.5), 0.91 + 0.18 * sin(cycle), 1.68 + 0.11 * sin(cycle))
    if mode == "awakening" then
        local u = math.clamp((t - Flow.reveal) / (Flow.duration - Flow.reveal), 0, 1)
        pose = sample(s.kind == "The World" and "WorldReveal" or "StarReveal", u)
        visibility = smooth(u * 3.3)
        offset = V(0.5, -0.8, 1.42):Lerp(offset, smooth(u * 2.5)) + V(0.35, 0.51, 0) * sin(pi * u)
        travel = 0
    elseif mode == "show" then
        local a = t / Flow.show
        visibility = smooth(a * 1.37)
        pose = sample("Show", a)
        offset = V(0.36, -0.25, 0.8):Lerp(offset, smooth(a * 1.25))
            + V(0.39, 0.24, 0.21) * sin(pi * math.min(1, a))
        travel = 0
    elseif mode == "hide" then
        local a = t / Flow.hide
        visibility = 1 - smooth(a)
        pose = sample("Hide", a)
        offset = offset:Lerp(V(0, 0.18, 0.1), smooth(a))
        travel *= math.exp(-dt * 14)
    elseif mode == "jab" then
        local c = s.combo
        local a = t / Flow.contact[c]
        pose = sample("Jab" .. c, t / Flow.gap[c])
        travel = (s.entry or 0) + (1 - (s.entry or 0)) * smooth(a * 1.19)
        if c == 4 then
            travel *= 1 - smooth((t - 0.39) / 0.29)
        end
    elseif mode == "rush" then
        travel = math.max(s.entry or 0, smooth(t / Flow.wind * 1.19))
        if t < Flow.wind then
            pose = sample("Wind", t / Flow.wind)
        else
            pose = sample("Rush", ((t - Flow.wind) / (Flow.beat * 2)) % 1)
        end
    elseif mode == "finish" then
        travel = 1 - smooth((t - 0.32) / 0.30)
        pose = sample("Finish", t / Flow.finish)
    else
        pose = sample(s.kind == "The World" and "WorldRest" or "StarRest", (now / 2.26) % 1)
        travel = (s.entry or 0) * (1 - smooth((t - 0.035) / 0.21))
    end
    -- Sweep around the shoulder, clearing the player's body in both directions.
    local front = V(0.18, 0.49 + 0.035 * sin(cycle * 2), -3.56)
    offset = offset:Lerp(front, travel) + V(1.29, 0.14, 0) * sin(travel * pi)
    s.travel = travel
    if s.blend and t < 0.065 then
        local w = smooth(t / 0.065)
        for j = 1, 8 do
            pose[j] = s.blend[j]:Lerp(pose[j], w)
        end
    end
    s.pose = pose
    if not s.base or (s.base.Position - root.Position).Magnitude > 9 then
        s.base = root
    end
    s.base = s.base:Lerp(root, 1 - math.exp(-dt * (12 + 45 * travel)))
    local body = s.base * CF(offset) * pose[1]
    return {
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
