-- Six local joint poses. Never move the physical root to make the player lean.
local clips = require(script.Parent.StrideClips)
local acting = require(script.Parent.ActingClips)
local CF, A = CFrame.new, CFrame.Angles
local sin, rad, abs, clamp = math.sin, math.rad, math.abs, math.clamp
local Stride = {}
local function ease(x)
    x = clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
local function mix(a, b, u)
    return a + (b - a) * u
end
local function follow(a, b, hz, dt)
    return mix(a, b, 1 - math.exp(-hz * dt))
end
local function sample(frames, phase)
    local t = phase * (#frames - 1)
    local k = math.floor(t) + 1
    return frames[k], frames[k + 1] or frames[k], t % 1
end
function Stride.new()
    return {
        phase = 0.73,
        clock = 0,
        body = table.create(14, 0),
        departure = table.create(14, 0),
        composite = table.create(14, 0),
        held = 0,
        weight = 0,
        run = 0,
        x = 0,
        f = 0,
        bank = 0,
        air = 0,
        flight = 0,
        impact = 0,
        land = 1,
        stand = 0,
        focus = 0,
        block = 0,
        hit = 0,
        hitSide = 1,
        dash = 0,
        surge = 0,
        stagger = 0,
        release = 0,
    }
end
-- Pitch, twist, sideways recoil, arm lag, head lag, release time.
local responses = {
    Guard = { 6, 7, 3, -13, 3, 0.15 },
    Parry = { -5, -18, 7, 16, -5, 0.18 },
    Break = { 28, 14, 8, -45, 12, 0.38 },
    Pierce = { -21, 12, 3, 29, 9, 0.24 },
    Impale = { -29, 19, 4, 36, 13, 0.32 },
    Knives = { -8, 17, 6, 18, 6, 0.15 },
    Slash = { -11, 27, 15, 12, 7, 0.14 },
    Chop = { -12, 32, 18, 9, 7, 0.23 },
    Fleche = { -10, 21, 9, 17, 6, 0.17 },
    Upper = { 30, 13, 8, -22, 15, 0.33 },
    Vault = { 22, 17, 10, -15, 10, 0.32 },
    Skip = { 25, 22, 16, -20, 11, 0.28 },
    Clutch = { -18, 9, 7, 29, 10, 0.27 },
    Bind = { -16, 7, 5, 32, 7, 0.25 },
    Beatdown = { 15, 17, 11, 17, 8, 0.14 },
    rush = { 10, 14, 7, 10, 5, 0.11 },
    finish = { 23, 19, 9, -21, 11, 0.26 },
    Dash = { -16, 14, 6, 15, 9, 0.22 },
    jab = { 14, 18, 9, 13, 7, 0.21 },
    heavy = { 24, 24, 13, 20, 14, 0.305 },
}
function Stride.hit(s, heavy, origin, source)
    s.response = responses[source] or responses[heavy and "heavy" or "jab"]
    s.sign = -(s.sign or 1)
    s.impactAge = 0
    s.hit = heavy and 1 or 0.65
    local length = origin and math.sqrt(origin.X ^ 2 + origin.Z ^ 2) or 0
    if length > 0.1 then
        s.hitSide = clamp(-origin.X / length, -1, 1)
        s.back = clamp(-origin.Z / length, -1, 1)
    else
        s.hitSide, s.back = -s.hitSide, 1
    end
end
-- A level hip pivot under a leaning chest keeps both block feet on the floor.
-- The trailing foot lifts through the passing position instead of clipping.
local function leg(side, pitch, roll, lift, yaw)
    local rot = A(0, rad(yaw), 0) * A(rad(pitch), 0, rad(roll))
    local reach = 2 * rot.UpVector.Y + 0.5 * (abs(rot.RightVector.Y) + abs(rot.LookVector.Y)) - lift
    return CF(side * 0.5, lift, 0) * rot * CF(0, -1, 0), reach
end
-- Add animation in local joint space, keeping stride phase and physics independent.
-- Positions in the compact Blender table are hundredths of a stud.
local swap = { 1, 2, 3, 4, 5, 6, 9, 10, 7, 8, 12, 11, 14, 13 }
local function layer(out, clip, u, w, flip)
    if w <= 0 or u >= 1 then
        return
    end
    local a, b, f = sample(acting[clip], clamp(u, 0, 1))
    for i = 1, 14 do
        local j = flip and swap[i] or i
        local sign = if flip and (i == 1 or i == 4 or i == 5 or i == 6) then -1 else 1
        out[i] += mix(a[j], b[j], f) * w * sign
    end
end
local function bodyMotion(s, v, dt)
    local body = s.body
    local action = v.action
    -- Preserve the outgoing player's weight on cancel or at the end of a rapid series.
    if s.previousAction ~= action and (not action or v.actionAge < 0.08) then
        for i = 1, 14 do
            s.departure[i] = body[i]
        end
        s.fade = 0
    end
    s.previousAction = action
    for i = 1, 14 do
        body[i] = 0
    end
    if action then
        local age, hit = v.actionAge, action.at
        local after = age - hit
        local u = if after <= 0
            then 0.5 * age / hit
            else 0.5 + 0.5 * after / math.min(0.41, action.span - hit)
        if action.clip == "Roller" then
            u = if age < 0.78
                then 0.5 * age / 0.78
                elseif age < 2.76 then 0.5 + 0.026 * sin((age - 0.78) * 14)
                else 0.5 + 0.5 * (age - 2.76) / 0.71
        end
        layer(body, action.clip, u, 1)
        if action.variant == "Slam" and action.clip ~= "Slam" then
            layer(body, "Slam", u, 0.35)
        end
        if action.beat and after > 0 then
            local beat = if type(action.beat) == "function" then action.beat(age) else after / action.beat
            local wave = math.cos(math.pi * beat)
            local fade = ease(after / 0.075) * (1 - ease((age - action.span + 0.23) / 0.23))
            if action.clip == "Splash" then
                fade *= 1 - ease((after - 0.21) / 0.12)
            end
            local kick = action.clip == "Muda"
            body[3] -= fade * (kick and 5 or 9)
            body[4] += wave * fade * (kick and 11 or 17)
            body[5] += fade * math.sin(math.pi * beat) * 6
            body[7] += fade * (39 + wave * 24)
            body[9] += fade * (39 - wave * 24)
            body[11] += fade * wave * (kick and 21 or 6)
            body[12] -= fade * wave * (kick and 21 or 6)
        end
        if action.sequence then
            -- Telegraph the last blow and alternate the supporting side on each beat.
            for index, stamp in action.sequence do
                local d = age - stamp
                if d < -0.16 then
                    break
                end
                if d < 0.18 then
                    local reach = if d < 0 then 0.16 else 0.18
                    local pulse = 1 - ease(abs(d) / reach)
                    local sign = if index % 2 == 1 then 1 else -1
                    body[3] -= 6 * pulse
                    body[4] += 17 * sign * pulse
                    body[5] += 6 * sign * pulse
                    body[7] += pulse * (21 + sign * 16)
                    body[9] += pulse * (21 - sign * 16)
                    body[11] += sign * 7 * pulse
                end
            end
            local lag = age - action.final
            layer(body, "Crusher", 0.5 + lag / (lag < 0 and 0.72 or 0.68), 0.89)
        elseif action.clip == "Roller" then
            local strike = ease((age - 2.55) / 0.5)
            local cadence = (0.5 + 0.5 * math.cos((age - hit) * math.pi / 0.11))
                * ease(after / 0.15)
                * (1 - strike)
            body[3] -= cadence * 8
            body[7] -= cadence * 21 + strike * 96 * (1 - ease((age - 3.06) / 0.41))
            body[9] = body[7]
            layer(body, "Breaker", 0.5 + (age - 3.06) / 0.83, 0.8)
        end
        if action.accent then
            local lag = age - action.accent
            local pulse = ease(lag / 0.032) * (1 - ease((lag - 0.032) / 0.106))
            body[3] += 4 * pulse
            body[2] -= 3 * pulse
            body[7] -= 7 * pulse
            body[9] -= 7 * pulse
        elseif not action.connected and action.clip:sub(1, 3) == "Jab" and after > 0 then
            local miss = ease(after / 0.09) * (1 - ease((age - action.span + 0.07) / 0.07))
            body[3] -= 7 * miss
            body[4] += body[4] * 0.24 * miss
        end
    end
    if s.fade then
        s.fade += dt
        local weight = ease(s.fade / 0.078)
        for i = 1, 14 do
            body[i] = mix(s.departure[i], body[i], weight)
        end
        if weight >= 1 then
            s.fade = nil
        end
    end
    local draw = s.composite
    for i = 1, 14 do
        draw[i] = body[i]
    end
    if v.dash and not s.wasDashing then
        s.dashAge = 0
        s.dashClip = if abs(v.dx) > 0.68 then "Slip" elseif v.df < 0 then "Retreat" else "Drive"
        s.mirrored = v.dx < 0
    end
    s.wasDashing = v.dash
    if s.dashAge then
        s.dashAge += dt
        local phase = s.dashAge / 0.32
        layer(draw, s.dashClip, phase, (action and 0.56 or 1) * (1 - s.stagger), s.mirrored)
        if phase >= 1 then
            s.dashAge = nil
        end
    end
    if s.brake then
        s.brake += dt
        layer(
            draw,
            "Plant",
            s.brake / 0.255,
            s.brakePower * (1 - s.weight) * (1 - s.air) * (1 - s.dash) * (1 - s.focus),
            s.brakeLeft
        )
        if s.brake >= 0.255 then
            s.brake = nil
        end
    end
    if s.wall then
        s.wall += dt
        layer(draw, "Wall", s.wall / 0.36, 1 - s.stagger, s.wallSide < 0)
        if s.wall >= 0.36 then
            s.wall = nil
        end
    end
    if s.dodge and s.dodge < 0.29 then
        layer(draw, "Lunge", s.dodge / 0.29, 0.53)
    end
    return draw
end
function Stride.solve(s, v, dt)
    dt = math.min(dt, 0.1)
    s.clock += dt
    local speed = math.min(30, math.sqrt(v.x * v.x + v.f * v.f))
    local grounded = v.ground and not v.dash
    local stepping = grounded and not v.locked and speed > 0.65
    local pace = stepping and speed or 0
    if grounded and not v.locked and pace < 6 and (s.recent or 0) > 13 and not v.stagger then
        s.brake, s.brakePower, s.brakeLeft =
            0, clamp(s.recent / 22, 0, 1), s.x < 0 or (abs(s.x) < 0.2 and s.phase > 0.5)
    end
    s.recent = math.max(pace, (s.recent or 0) - dt * 50)
    if not grounded or v.locked or v.stagger or s.brake == 0 then
        s.recent = 0
    end
    local run = ease((pace - 16) / 7)
    local w = ease(pace / 5) * (0.58 + 0.42 * ease(pace / 15))
    s.weight = follow(s.weight, w, stepping and 16 or 20, dt)
    s.run = follow(s.run, run, 12, dt)
    -- Bank briefly into lateral acceleration, including joystick reversals
    -- when shift lock keeps the character's yaw constant.
    local accel = (v.x - (s.previousX or v.x)) / math.max(dt, 1 / 240)
    s.previousX = v.x
    s.lean = follow(s.lean or 0, if stepping then clamp(accel / 170, -1, 1) else 0, 14, dt)
    if stepping then
        -- Same phase in both clips. The stride never restarts on Shift or a turn.
        local divisor = math.max(0.65, math.sqrt(v.x * v.x + v.f * v.f))
        s.x = follow(s.x, v.x / divisor, 17, dt)
        s.f = follow(s.f, v.f / divisor, 17, dt)
        local rate = math.min(2.48, pace / mix(10.2, 12.7, s.run))
        s.phase = (s.phase + dt * rate) % 1
    elseif s.weight < 0.01 then
        s.phase = 0.73
    end
    s.bank = follow(s.bank, clamp(v.turn, -1, 1) * s.weight, 10, dt)
    s.dash = follow(s.dash, v.dash and 1 or 0, v.dash and 31 or 15, dt)
    if v.dash then
        s.dx = follow(s.dx or v.dx, v.dx, 24, dt)
        s.df = follow(s.df or v.df, v.df, 24, dt)
    end
    local airborne = not v.ground and not v.locked and not v.dash
    if airborne then
        s.flight += dt
        s.impact = math.max(s.impact, -v.y)
    else
        if s.flight > 0.085 and grounded and not v.locked then
            s.land = 0
            s.depth = clamp(s.impact / 50, 0.3, 1)
        end
        s.flight, s.impact = 0, 0
    end
    s.air = follow(s.air, airborne and 1 or 0, airborne and 17 or 24, dt)
    s.land += dt
    local land = (s.depth or 0) * ease(s.land / 0.075) * (1 - ease((s.land - 0.075) / 0.19))
    local jump = s.air
    local lift = ease((v.y + 14) / 52) * jump
    s.stand = follow(s.stand, v.stand and 1 or 0, 9, dt)
    s.focus = follow(s.focus, v.attack and 1 or 0, 16, dt)
    s.block = follow(s.block, v.guard and 1 or 0, 21, dt)
    s.held = follow(s.held, v.held and 1 or 0, 19, dt)
    local response = s.response or responses.jab
    s.impactAge = (s.impactAge or 1) + dt
    s.surge = follow(s.surge, s.hit, 43, dt)
    s.hit = math.max(0, s.hit - dt / response[6])
    local recoil = s.surge
    local lag = ease(s.impactAge / 0.064) * (1 - ease((s.impactAge - 0.065) / response[6]))
    local twistHit = (s.sign or 1) * recoil
    local a, b, u = sample(clips.Walk, s.phase)
    local c, d, z = sample(clips.Sprint, s.phase)
    local function key(i)
        return mix(mix(a[i], b[i], u), mix(c[i], d[i], z), s.run) * s.weight
    end
    local t = s.clock
    local breath = sin(t * 2.56)
    local x, f = s.x, s.f
    local lateral = abs(x)
    local focus, block = s.focus, s.block
    local ready = s.stand * (1 - s.weight) * (1 - jump) * (1 - s.dash)
    local dx, df = (s.dx or 0) * s.dash, (s.df or 0) * s.dash
    local reaction = s.surge * s.hitSide
    local twist = 1 - 0.54 * block - 0.3 * focus
    local pitch = key(3) * f
        - 1.5 * ready
        - 3 * focus
        - 6 * block
        - 18 * land
        - 3 * jump
        - 4 * df
        + response[1] * recoil * (s.back or 1)
    local yaw = (key(4) * (f + 0.31 * x) - 14 * x * s.weight) * twist
        - 9 * ready
        + 6 * focus
        + response[2] * (reaction * 0.7 + twistHit * 0.55)
    local bank = key(5)
        - x * s.weight * (9 + 6 * s.run)
        + s.bank * (10 + 7 * s.run)
        - 6 * dx
        + response[3] * (reaction + twistHit * 0.38)
        - 10 * s.lean
    s.stagger = follow(s.stagger, v.stagger and 1 or 0, 16, dt)
    pitch -= 9 * s.stagger + (10 + sin(t * 8) * 3) * s.held
    if v.swing then
        local wave = v.swing == "Wave"
        local u = v.age / (wave and 0.75 or 0.42)
        s.load = ease(u / 0.64)
        s.release = ease((u - 0.66) / 0.32)
        s.punch = v.swing
    else
        s.release = follow(s.release, 0, 12, dt)
        s.load = follow(s.load or 0, 0, 12, dt)
    end
    local thrust = s.release
    local wind = (s.load or 0) - thrust
    local wave = s.punch == "Wave"
    local lead = s.punch == "Left" and -1 or 1
    pitch += wind * 8 - thrust * (wave and 23 or 12)
    if not wave then
        yaw += lead * (26 * thrust - 32 * wind)
        bank += lead * (7 * thrust - 6 * wind)
    end
    local rising = v.rise and 1 - ease(v.rise / 0.285) or 0
    s.dodge = math.min(1, (s.dodge or 1) + dt)
    local slip = sin(math.pi * math.min(1, s.dodge / 0.29))
    local body = bodyMotion(s, v, dt)
    pitch += body[3] - rising * 42 - 8 * slip
    yaw += body[4] - 18 * rising + 16 * slip
    bank += body[5] - 12 * rising - 17 * slip
    local torsoRot = A(rad(pitch), rad(yaw), rad(bank))
    local head = CF(0, 1, 0)
        * A(
            rad(-pitch * 0.78 + breath * 0.95 + lift * 6 - land * 3 + response[5] * lag * (s.back or 1)),
            rad(-yaw * 0.81 + body[6] - twistHit * 5),
            rad(-bank * 0.75 + reaction * 6)
        )
        * CF(0, 0.5, 0)
    local wallPose = if s.wall then ease(s.wall / 0.07) * (1 - ease((s.wall - 0.17) / 0.19)) else 0
    local raised = jump * (1 - 0.89 * focus) * (1 - 0.9 * recoil) * (1 - 0.85 * s.held) * (1 - 0.9 * wallPose)
    local function limb(side, i)
        local swing = key(8 + i)
        local strideArm = key(5 + i)
        local arm =
            mix(strideArm * (f + 0.45 * lateral) * (1 - 0.68 * focus), side == 1 and 111 or 120, block)
        arm += ready * (side == 1 and 7 or 14) + focus * (side == 1 and 9 or 13) + raised * (side == 1 and 169 or 165)
        arm += -lift * 27 - 21 * land - 6 * df + response[4] * recoil + s.held * (39 + side * 12)
        local out = 2 + key(8) + breath * 0.8 + ready * 3 + land * 16 + 6 * jump + 12 * s.dash + 7 * s.surge
        out = mix(out, side == 1 and -29 or -39, block)
        local reach = 0
        if wave or side == lead then
            arm += (wave and 149 or -31) * wind + (wave and 113 or 99) * thrust
            out += (wave and 24 or 17) * wind - 14 * thrust
            reach = 0.38 * thrust
        else
            arm += 63 * wind + 17 * thrust
        end
        arm += body[i == 1 and 7 or 9] + rising * (side == 1 and 18 or 59)
        out += body[i == 1 and 8 or 10] + slip * 17 + 9 * rising + 13 * math.max(0, -side * reaction) + s.held * 14
        reach += body[12 + i] * 0.01
        local shoulder = CF(side, 0.5, -reach)
            * A(rad(arm), 0, rad(side * out - 10 * dx))
            * CF(side * 0.5, -0.5, 0)
        -- During a strafe the outside leg leads and the inside leg closes the gap.
        local spread = math.max(-3, side * swing * x * 0.8)
        local forward = swing * f + side * (4 * ready + 5 * focus + 4 * block + 2 * jump + 12 * lift + 6 * df)
        forward += body[10 + i] * (1 - 0.54 * s.weight) + side * (rising * 22 + slip * 15)
        local foot, reach = leg(
            side,
            forward,
            side * (spread + 1.7 * ready + 8 * land + 2 * jump + math.max(0, side * dx * 29)),
            key(10 + i) + jump * 0.08 + land * 0.13,
            -x * s.weight * 24 + side * (ready * 4 + land * 6)
        )
        return shoulder, foot, reach
    end
    local armR, footR, reachR = limb(1, 1)
    local armL, footL, reachL = limb(-1, 2)
    local floor = math.max(-0.105, math.max(reachR, reachL) - 2)
    local y = floor + key(2) + 0.025 * (1 + breath) * (1 - s.weight) - 0.09 * s.dash - 0.1 * land
    y += body[2] * 0.01 - rising * 0.14 - slip * 0.08 - 0.05 * recoil
    local torso = CF(
        key(1) + 0.045 * ready + x * s.weight * 0.04 + body[1] * 0.01,
        y - 1,
        -math.max(body[13], body[14]) * 0.006
    ) * torsoRot * CF(0, 1, 0)
    -- On an R6 body the shin cannot bend. Absorb compression at the hip
    -- instead of burying the foot in the floor when the chest dips.
    local hips = CF(0, -1, 0) * torsoRot:Inverse()
    if v.ground then
        local right = math.max(0, reachR - 2 - y)
        local left = math.max(0, reachL - 2 - y)
        if right > 0 then
            footR = CF(0, right, 0) * footR
        end
        if left > 0 then
            footL = CF(0, left, 0) * footL
        end
    end
    return { torso, head, armR, armL, hips * footR, hips * footL }
end
return Stride
