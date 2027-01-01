-- Six local joint poses. Never move the physical root to make the player lean.
local clips = require(script.Parent.StrideClips)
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
function Stride.hit(s, heavy, origin)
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
function Stride.solve(s, v, dt)
    dt = math.min(dt, 0.1)
    s.clock += dt
    local speed = math.min(30, math.sqrt(v.x * v.x + v.f * v.f))
    local grounded = v.ground and not v.dash
    local stepping = grounded and not v.locked and speed > 0.65
    local pace = stepping and speed or 0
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
        s.dx, s.df = v.dx, v.df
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
    s.surge = follow(s.surge, s.hit, 29, dt)
    s.hit = math.max(0, s.hit - 5.3 * dt)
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
        - 26 * df
        + 18 * s.surge * (s.back or 1)
    local yaw = (key(4) * (f + 0.31 * x) - 14 * x * s.weight) * twist - 9 * ready + 12 * focus + 11 * reaction
    local bank = key(5)
        - x * s.weight * (9 + 6 * s.run)
        + s.bank * (10 + 7 * s.run)
        - 21 * dx
        + 11 * reaction
        - 10 * s.lean
    s.stagger = follow(s.stagger, v.stagger and 1 or 0, 16, dt)
    pitch -= 13 * s.stagger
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
    -- The player braces on the leg opposite the striking Stand. Anticipate,
    -- rotate through the contact and ease back without resetting stride.
    local action = v.action
    local load, connect, turn, side, quality = 0, 0, 0, 1, 0
    if action then
        local age = v.actionAge
        local u = age / action.at
        local out = ease((age - action.at - 0.035) / math.min(0.32, action.span - action.at - 0.035))
        side, turn, quality = action.side, action.turn, action.weight
        connect = ease((u - 0.59) / 0.41) * (1 - out)
        load = ease(u / 0.56) * (1 - ease((u - 0.59) / 0.41))
        if action.beat and age > action.at then
            local beat = if type(action.beat) == "function"
                then action.beat(age)
                else (age - action.at) / action.beat
            local fade = 1 - ease((age - action.span + 0.27) / 0.26)
            connect = (0.84 + 0.16 * math.cos(beat * math.pi)) * fade
            side = math.cos(beat * math.pi)
            turn *= 0.37
        end
    end
    local axis = side * (connect - 0.78 * load)
    local duck = quality * load
    local drive = quality * connect
    local upper = action and action.variant == "Upper"
    local slam = action and action.variant == "Slam"
    local rising = v.rise and 1 - ease(v.rise / 0.285) or 0
    s.dodge = math.min(1, (s.dodge or 1) + dt)
    local slip = sin(math.pi * math.min(1, s.dodge / 0.29))
    pitch += duck * (upper and -22 or 7) + drive * (upper and 12 or slam and -31 or -12) - rising * 42 - 11 * slip
    yaw += turn * axis - 18 * rising + 23 * slip
    bank += 7 * axis - 12 * rising - 23 * slip
    local torsoRot = A(rad(pitch), rad(yaw), rad(bank))
    local head = CF(0, 1, 0)
        * A(
            rad(-pitch * 0.78 + breath * 0.95 + lift * 6 - land * 3),
            rad(-yaw * 0.81),
            rad(-bank * 0.75 + reaction * 6)
        )
        * CF(0, 0.5, 0)
    local function limb(side, i)
        local swing = key(8 + i)
        local strideArm = key(5 + i)
        local arm = mix(strideArm * (f + 0.45 * lateral), side == 1 and 111 or 120, block)
            + ready * (side == 1 and 7 or 14)
            + focus * (side == 1 and 23 or 5)
            + jump * (side == 1 and 169 or 165) * (1 - 0.84 * focus)
            - lift * 27
            - 21 * land
            - 32 * df
            + 8 * s.surge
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
        local hand = 0.5 + 0.5 * side * (action and action.side or 0)
        arm = mix(arm, 24 + hand * (upper and 112 or 74), connect * 0.77)
            + load * (52 - 73 * hand)
            + rising * (side == 1 and 18 or 59)
        out += duck * 14 + slip * 28 + 9 * rising + 13 * math.max(0, -side * reaction)
        reach += 0.22 * hand * drive
        local shoulder = CF(side, 0.5, -reach)
            * A(rad(arm), 0, rad(side * out - 10 * dx))
            * CF(side * 0.5, -0.5, 0)
        -- During a strafe the outside leg leads and the inside leg closes the gap.
        local spread = math.max(-3, side * swing * x * 0.8)
        local forward = swing * f
            + side * (4 * ready + 5 * focus + 4 * block + 2 * jump + 12 * lift + 22 * df)
        forward += side * (axis * (upper and 31 or 13) + rising * 22 + slip * 15)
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
    y -= duck * 0.095 + rising * 0.14 + slip * 0.08
    local torso = CF(key(1) + 0.045 * ready + x * s.weight * 0.04 + 0.12 * axis, y - 1, -drive * 0.12)
        * torsoRot
        * CF(0, 1, 0)
    local hips = CF(0, -1, 0) * torsoRot:Inverse()
    return { torso, head, armR, armL, hips * footR, hips * footL }
end
return Stride
