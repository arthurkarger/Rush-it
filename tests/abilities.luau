-- Exercise the production server and animation clocks without a running Roblox client.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local lua = require("@lune/luau")
local flow = require("../src/shared/Flow")
local V, CF = r.Vector3.new, r.CFrame.new
local env = table.clone(r)
local shared = { Flow = flow }
env.game = {
    GetService = function()
        return { Stands = shared }
    end,
}
env.require = function(m)
    return m
end
env.script = { Parent = { Clips = require("../src/client/Clips") } }
local function load(path)
    return lua.load(fs.readFile("src/" .. path .. ".luau"), { environment = env, debugName = path })()
end
local moves = load("shared/Moves")
shared.Moves = moves
env.script.Parent.Fates = load("server/Fates")
env.script.Parent.Links = load("server/Links")
env.script.Parent.Duels = load("server/Duels")
env.script.Parent.Chains = load("server/Chains")
env.script.Parent.Mobility = load("server/Mobility")
env.script.Parent.Discs = load("server/Discs")
shared.Hideout = load("shared/Hideout")
local arena = load("server/Arena")
local motion = load("client/Motion")
local a, b, sim, clock, signals
local function character(kind, z)
    local char = {}
    local h =
        { WalkSpeed = 16, AutoRotate = true, JumpPower = 50, JumpHeight = 7.2, Health = 500, MaxHealth = 500 }
    function h:TakeDamage(v)
        self.Health -= v
    end
    local root = setmetatable(
        { CFrame = CF(0, 3, z), Parent = true, Anchored = false, AssemblyLinearVelocity = V(0, 0, 0) },
        {
            __index = function(t, k)
                if k == "Position" then
                    return t.CFrame.Position
                end
            end,
        }
    )
    function char:GetAttribute(k)
        return self[k]
    end
    function char:SetAttribute(k, v)
        self[k] = v
    end
    function char:FindFirstChildOfClass()
        return h
    end
    function char:FindFirstChild()
        return root
    end
    local s = sim:add(char, { Character = char })
    s.kind, s.mode = kind, "idle"
    assert(s.energy == 0)
    s.energy = 100
    return s
end
local function setup(kind, z)
    signals = {}
    clock = 0
    local function log(id)
        signals[id] = (signals[id] or 0) + 1
    end
    sim = arena.new({
        send = function()
            log("state")
        end,
        hit = function()
            log("hit")
        end,
        fx = log,
        hint = function()
            log("hint")
        end,
        server = function(p, on)
            p.owned = on
        end,
        push = function(p, v)
            p.forceLog = v
        end,
        ragdoll = function(p, on)
            p.ragdoll = on
        end,
        cool = function(p, key, stamp)
            signals.cool = stamp
        end,
        now = function()
            return clock
        end,
        wall = function(pos, delta)
            if delta.Y < 0 and pos.Y + delta.Y <= 0 then
                return { Position = pos + delta * (-pos.Y / delta.Y), Normal = V(0, 1, 0) }
            end
        end,
    })
    a = character(kind, 0)
    b = character("The World", z or -5)
    b.root.CFrame *= r.CFrame.Angles(0, math.pi, 0)
end
local function input(p, key, point)
    sim:command(p, key, clock, point)
end
local step = 1 / 60
local function run(t)
    while clock < t do
        clock = math.min(clock + step, t)
        sim:step(clock)
        for _, p in { a, b } do
            if p.cast then
                local item = { cast = p.cast, move = moves.byId[p.cast.id], kind = p.kind, mode = p.mode }
                local pose = motion.solve(item, clock - p.start, clock, p.root.CFrame, 1 / 60)
                for _, cf in pose do
                    assert(cf.Position.Magnitude < 200 and cf.LookVector.Magnitude > 0.99)
                end
            end
        end
    end
end
local count = 0
for _, kind in flow.roster do
    for _, key in moves.keys do
        local m = moves.sets[kind][key]
        local id = m.id
        setup(kind)
        if id == "Restore" then
            b.h.Health = 477
        end
        local cmd = if key == "E" then "press" else key
        input(a, cmd)
        assert(signals.cool == m.cd, id)
        run(m.hit + 0.03)
        if key == "E" then
            input(a, "release")
        end
        if id == "Beatdown" then
            assert(b.caught and a.victim and a.root.Anchored)
        elseif id == "Bind" then
            assert(b.root.Anchored and b.char.Bound)
        elseif id == "Restore" then
            assert(b.h.Health == 500 and signals.heal == 1)
        elseif id == "Armor" then
            assert(a.h.WalkSpeed > 16 and a.char.LightArmor)
            sim:hurt(b, a, 10, clock, 0, 0, false)
            assert(a.h.Health == 486.5)
        elseif id == "Epitaph" then
            assert(not sim:hurt(b, a, 12, clock, 0, 0.5, false) and a.h.Health == 500 and signals.evade)
        elseif id == "Erase" then
            assert(not b.root.Anchored and not a.root.Anchored)
            assert(not sim:hurt(b, a, 15, clock, 0, 0, false))
            assert(not sim:hurt(a, b, 15, clock, 0, 0, false))
        elseif id == "Blade" then
            assert(a.char.Disarmed)
        elseif id == "StarStop" or id == "WorldStop" then
            assert(b.root.Anchored and b.frozen and not a.root.Anchored)
            assert(math.abs(sim.time.untilTime - m.hit - (id == "StarStop" and 2.4 or 3)) < 0.03)
            assert(sim:hurt(a, b, 5, clock, 0, 0.1, false))
        end
        run(6.95)
        assert(not a.root.Anchored and not b.root.Anchored and not b.ragdoll and not sim.time, id)
        assert(a.mode == "idle", id)
        input(a, cmd)
        assert(a.mode == "idle" and signals.cool == m.cd, id .. " bypassed cooldown")
        if id == "Grapple" then
            assert(a.root.Position.Z < -40 and not a.owned)
        elseif id == "Restore" then
            assert(b.h.Health == 500 and signals.heal == 1)
        elseif id == "Armor" then
            run(15.6)
            assert(a.h.WalkSpeed == 16 and not a.char.LightArmor)
        elseif id ~= "Erase" and id ~= "Epitaph" then
            assert(b.h.Health < 500, id .. " missed")
        end
        if id == "Blade" then
            assert(not a.char.Disarmed)
        end
        assert(#sim.shots == 0)
        count += 1
        print("ok", m.title, math.round(500 - b.h.Health))
    end
end
assert(count == 35)
setup("Star Platinum", -13)
input(a, "G")
run(0.4)
assert(a.cast.miss and not a.victim and not b.root.Anchored)
run(0.9)
assert(a.mode == "idle")
setup("Star Platinum")
input(a, "G")
run(0.47)
b.h.Health = 0
run(0.52)
assert(not a.root.Anchored and not a.victim)
setup("Star Platinum")
input(a, "G")
run(0.47)
a.h.Health = 0
run(0.52)
assert(not b.root.Anchored and not b.caught)
setup("Star Platinum")
input(a, "Y")
input(b, "Y")
assert(not b.cd.Y)
run(0.9)
assert(b.frozen)
input(b, "R")
assert(not b.cd.R)
local extra = character("King Crimson", -12)
assert(extra.frozen)
a.h.Health = 0
run(1)
assert(not b.root.Anchored and not extra.root.Anchored and not sim.time)
setup("The World", -36)
input(a, "Y")
run(0.86)
run(1.31)
input(a, "R")
run(2.05)
assert(#sim.shots == 5 and b.h.Health == 500)
local pos = sim.shots[1].pos
run(3.6)
assert(sim.shots[1].pos == pos)
run(7.95)
assert(#sim.shots == 0 and b.h.Health < 500)
setup("Star Platinum")
input(a, "Y")
run(1.15)
input(a, "R")
run(1.72)
assert(b.frozen and b.pendingFall and not b.ragdoll and not b.forceLog)
run(3.28)
assert(b.ragdoll and not b.frozen and not b.root.Anchored and b.forceLog.Magnitude > 50)
run(5.8)
assert(not b.ragdoll and b.h.WalkSpeed == 16)
setup("King Crimson")
input(b, "block")
input(a, "punch")
run(0.17)
assert(signals.block and a.stun and b.h.Health == 500)
input(b, "unblock")
run(1.04)
input(b, "block")
run(1.42)
input(a, "punch")
run(1.65)
assert(not a.stun and b.h.Health == 500)
setup("Star Platinum")
input(a, "Y")
sim:hurt(b, a, 4, 0, 0, 0.3, false)
assert(not sim.pending)
run(1)
input(b, "Y")
run(2)
assert(a.frozen)
sim:remove(b, clock)
assert(not a.frozen and not a.root.Anchored)
print("35 skills, interruption, temporal exclusion, projectiles and guard verified")
-- A target is chosen before the vine leaves the hand. Do not swap victims
-- during anticipation, spend restoration on ourselves or heal beyond MaxHealth.
setup("Hierophant Green", -21)
input(a, "T", b.root.Position)
assert(a.cast.target == b.char and not b.bound)
local alternate = character("King Crimson", -8)
b.root.CFrame = CF(0, 3, -42)
run(0.5)
assert(a.cast.miss and not alternate.bound and not b.bound and not signals.hit)
setup("Hierophant Green", -9)
input(a, "T", b.root.Position)
run(0.34)
input(b, "block")
run(0.48)
assert(signals.block and a.stun and not b.bound and not b.root.Anchored)
setup("Hierophant Green", -30)
input(a, "Y", b.root.Position)
assert(a.cast.target == b.char)
run(0.62)
assert(a.owned and a.root.Position.Y > 5)
run(1.25)
assert(math.abs((b.root.Position - a.root.Position).Magnitude - 3.5) < 0.02 and not a.owned)
setup("Hierophant Green", -24)
input(a, "Y", b.root.Position)
b.h.Health = 0
run(0.55)
assert(not a.owned and a.mode == "idle" and a.root.Position.Z == 0)
setup("Crazy Diamond")
a.h.Health = 220
input(a, "T")
assert(not a.cd.T and signals.hint and a.h.Health == 220)
b.h.Health = 312
input(a, "T", b.root.Position)
run(0.51)
assert(b.h.Health == 347 and a.h.Health == 220 and signals.heal == 1)
setup("Crazy Diamond", -9)
b.h.Health = 200
input(a, "T", b.root.Position)
b.root.CFrame = CF(0, 3, -20)
run(0.58)
assert(not signals.heal and b.h.Health == 200)
setup("Crazy Diamond", -15)
input(a, "Y", b.root.Position)
run(0.7)
assert(b.h.Health == 491 and signals.hit == 1)
run(1.45)
assert(b.h.Health == 478 and signals.hit == 2 and #sim.shots == 0)
for _, who in { "owner", "target", "finish" } do
    setup("Crazy Diamond")
    input(a, "G", b.root.Position)
    run(0.6)
    assert(a.root.Anchored and b.root.Anchored and a.victim == b and b.caught == a and b.h.Health == 490)
    if who == "owner" then
        a.h.Health = 0
    elseif who == "target" then
        b.h.Health = 0
    end
    run(2.18)
    assert(not a.victim and not b.caught and not a.root.Anchored and not b.root.Anchored)
    if who == "finish" then
        assert(b.h.Health == 455 and b.ragdoll and signals.hit == 5)
    end
end
setup("Hierophant Green", -3)
input(a, "Y", b.root.Position)
assert(signals.hint and not a.cd.Y and not a.pulling)
print("Target lock, parry, grapple endpoint, healing, two-way shard and prison cleanup verified")

-- Player locomotion must never bypass the same locks as combat.
setup("Star Platinum")
sim.io.dash = function(p, dir)
    p.drive = dir
end
a.h.FloorMaterial = r.Enum.Material.Concrete
a.mode = "empty"
input(a, "sprint")
assert(a.h.WalkSpeed == 24)
input(a, "dash", V(0, 0, -100))
assert(not a.drive)
input(a, "dash", V(0 / 0, 0, 0))
assert(not a.drive)
a.h.FloorMaterial = r.Enum.Material.Air
input(a, "dash", V(1, 0, 0))
assert(not a.drive)
a.h.FloorMaterial = r.Enum.Material.Concrete
input(a, "dash", V(0.6, 0, -0.8))
assert(a.drive and a.drive.Magnitude <= 1.001 and a.drive.Y == 0 and a.char.DashDirection == a.drive)
assert(a.h.WalkSpeed == 0 and a.h.JumpPower == 0)
run(0.23)
assert(not a.drive and a.h.WalkSpeed == 24 and a.h.JumpPower == 50 and not a.char.DashDirection)
input(a, "dash", V(1, 0, 0))
assert(not a.drive)
run(2.23)
assert(a.h.WalkSpeed == 16)
a.mode = "idle"
input(a, "sprint")
input(a, "block")
input(a, "dash", V(0, 0, 0))
assert(not a.drive and a.h.WalkSpeed == 6)
input(a, "unblock")
input(a, "dash", V(0, 0, 0))
assert(a.drive and a.drive.Z < -0.99)
input(a, "R")
assert(not a.cast and not a.cd.R)
sim:freeze(a, clock)
assert(not a.drive and a.root.Anchored)
run(4.5)
sim:thaw(a, clock)
assert(not a.root.Anchored and a.h.WalkSpeed == 16)
input(a, "dash", V(1, 0, 0))
assert(a.drive)
sim:hurt(b, a, 1, clock, 0, 0.24, false)
assert(not a.drive and not a.char.DashDirection)
run(4.84)
input(a, "sprint")
input(a, "R")
assert(a.cast and a.h.WalkSpeed == 16)
run(5.91)
assert(a.h.WalkSpeed == 24)
input(a, "walk")
assert(a.h.WalkSpeed == 16)
run(6.25)
input(a, "dash", V(1, 0, 0))
assert(a.drive)
sim:remove(a, clock)
assert(not a.drive)
print("Sprint lease, grounded dash, stun, time stop and cooldown verified")

-- Recheck moving targets, but never damage the same model twice in an arc.
setup("Star Platinum", -10)
input(a, "punch")
run(0.16)
assert(not signals.hit)
b.root.CFrame = CF(0, 3, -6)
run(0.22)
assert(signals.hit == 1 and b.h.Health == 495)
setup("Star Platinum")
sim.io.wall = function()
    return { Position = V(0, 3, -2) }
end
input(a, "punch")
run(0.35)
assert(not signals.hit)
for _, air in { false, true } do
    for _, kind in flow.roster do
        setup(kind)
        for i = 1, 4 do
            if i == 4 and air then
                a.h.FloorMaterial = r.Enum.Material.Air
                a.root.CFrame = CF(0, 8.9, 0)
            end
            input(a, "punch")
            assert(a.mode == "jab" and a.combo == i)
            local stamp = a.start
            run(stamp + flow.contact[i] + 0.02)
            assert(signals.hit == i)
            if i == 4 then
                assert(a.variant == (air and "Slam" or "Launch") and b.ragdoll)
                assert(air and b.forceLog.Y < -40 or not air and b.forceLog.Y > 30)
                local pose = motion.solve(a, flow.contact[i], clock, a.root.CFrame, 1 / 60)
                local tip = if kind == "Silver Chariot"
                    then pose["Right Arm"] * V(0, -3.25, 0)
                    else pose["Left Arm"] * V(0, -1, 0)
                assert(tip.Y > 0 and tip.Y < 6 and tip.Z < -4, tostring(tip))
                assert(not sim:hurt(a, b, 15, clock, 42, 0.4, true))
                run(b.down + 0.02)
                assert(not b.ragdoll and not b.down and not sim:hurt(a, b, 7, clock, 0, 0, false))
                run(clock + 0.29)
                assert(sim:hurt(a, b, 7, clock, 0, 0, false))
            else
                run(stamp + flow.gap[i] + 0.001)
            end
        end
        assert(b.h.Health == 466)
    end
end
print("M1 active window, walls, ground/air finishers and wake-up protection verified on all seven sets")
setup("Star Platinum")
input(a, "punch")
run(0.18)
input(a, "R")
input(a, "punch")
run(0.34)
assert(a.cast and a.cast.id == "Crusher" and a.combo == 0)
run(0.9)
assert(signals.hit == 2 and b.ragdoll)
setup("Star Platinum")
input(a, "punch")
run(0.18)
input(a, "press")
run(2.2)
assert(a.mode == "idle" and signals.hit == flow.rushCount + 2)
setup("Star Platinum")
input(a, "punch")
run(0.18)
input(a, "R")
sim:hurt(b, a, 2, clock, 0, 0.32, false)
run(0.7)
assert(not a.cast and not a.cd.R and not a.buffered and a.combo == 0)

setup("The World")
input(b, "block")
input(a, "punch")
run(0.23)
assert(a.stun and signals.block == 1 and b.guardHP == flow.guardMax)
input(b, "unblock")
run(0.3)
input(b, "block")
assert(not b.perfect)
assert(not sim:hurt(a, b, 8, clock, 0, 0.1, false))
assert(b.guardHP < flow.guardMax and b.h.Health == 500)
assert(not sim:hurt(a, b, 11, clock, 42, 0.5, true))
assert(b.guardHP == 0 and not b.guard and b.stun and signals["break"] == 1)
run(3.6)
assert(b.guardHP == flow.guardMax and not b.stun)
input(b, "block")
b.root.CFrame = CF(0, 3, -5)
assert(sim:hurt(a, b, 10, clock, 0, 0.3, false) and not b.guard)
print("Buffered skills, interruption, parry cooldown, guard break, regeneration and back attacks verified")

local practice = load("server/Practice")
local function train(role)
    setup("Star Platinum", -4)
    sim.io.practice = practice
    b.user, b.role, b.home, b.mode = nil, role, b.root.Position, "empty"
    function b.h:MoveTo(p)
        self.goal = p
    end
end
train("Target")
run(4)
assert(not signals.hit and not b.guard)
train("Guard")
run(0.1)
assert(b.guard and not b.perfect)
input(a, "punch")
run(0.5)
assert(signals.block and not a.stun and not signals.hit)
run(1.65)
assert(not b.guard)
train("Duel")
run(0.14)
assert(b.swing and b.technique == "Right")
run(0.73)
assert(signals.hit == 1)
run(1.6)
assert(b.guard)
run(5.2)
assert(signals.wave == 1 and signals.hit == 3 and a.ragdoll)
train("Duel")
b.turn = 3
run(0.2)
assert(b.swing and b.technique == "Wave")
sim:freeze(b, clock)
run(2.5)
assert(not signals.hit)
sim:thaw(b, clock)
run(2.7)
assert(not signals.hit)
a.root.CFrame = CF(5, 3, 0)
run(3.3)
assert(signals.wave and not signals.hit)
train("Duel")
run(0.06)
input(a, "punch")
run(0.71)
assert(not b.swing and a.h.Health == 500)
a.root.CFrame = CF(0, 3, 22)
run(5)
assert(not b.swing and signals.wind == 1)
print("Training target, defender, sparring, interruption, time stop, sidestep and aggro range verified")

-- X and the up-arrow use the same held M1 clock. Step a ballistic arc
-- between samples to exercise both sides of the vertical overlap check.
for _, kind in flow.roster do
    setup(kind)
    for i = 1, 3 do
        input(a, "upper")
        if i < 3 then
            run(a.start + flow.gap[i] + 0.001)
        end
    end
    assert(a.combo == 3 and a.variant == "Upper")
    local contact = a.start + flow.contact[3]
    run(contact + 0.002)
    assert(b.liftUntil and b.launcher == a and not b.down and b.stun)
    assert(a.owned and b.owned and a.forceLog.Y > 40 and b.forceLog.Y > a.forceLog.Y)
    assert(not sim:hurt(a, b, 99, clock, 9, 0.1, true, false, "Upper"))
    local pose = motion.solve(a, flow.contact[3], clock, a.root.CFrame, 1 / 60)
    local tip = pose["Right Arm"] * V(0, kind == "Silver Chariot" and -3.25 or -1, 0)
    assert(tip.Z < -4 and tip.Y > 2 and tip.Y < 6.2, kind .. tostring(tip))
    run(contact + 0.06)
    input(a, "upper")
    run(contact + 0.20)
    assert(a.mode == "jab" and a.variant == "Slam")
    local strike = a.start + flow.contact[4]
    for _, p in { a, b } do
        local d = strike - contact
        p.root.CFrame += p.forceLog * d - V(0, 98.1 * d * d, 0)
    end
    run(strike + 0.016)
    assert(signals.hit == 4 and b.down and b.forceLog.Y <= -55 and b.h.Health == 473)
    run(strike + 1.2)
    assert(not a.owned and not b.down and not b.launcher)
end
setup("Crazy Diamond", -15)
for i = 1, 3 do
    input(a, "upper")
    run(a.start + flow.gap[i] + 0.002)
end
assert(not a.forceLog and not b.forceLog and not a.followUntil)
input(a, "upper")
assert(a.variant == "Launch")
setup("Star Platinum", -12)
input(a, "R")
run(0.435)
assert(not signals.hit)
b.root.CFrame = CF(0, 3, -6)
run(0.62)
assert(signals.hit == 1 and b.ragdoll)
setup("Silver Chariot", -15)
local distance, peak = 0, 0
sim.io.drive = function(p, v)
    p.vector = v
    if v then
        assert(v.Y == 0 and v.Z < 0)
        peak = math.max(peak, v.Magnitude)
        distance += v.Magnitude / 60
    end
end
input(a, "R")
run(0.42)
assert(distance > 3.3 and distance < 3.9 and peak <= 30 and not a.vector and a.root.Position.Z == 0)
setup("Silver Chariot")
sim.io.drive = function(p, v)
    p.vector = v
end
sim.io.wall = function(pos, delta)
    return { Position = pos + delta.Unit * 1.14, Normal = V(0, 0, 1) }
end
input(a, "R")
run(0.5)
assert(not signals.hit and not a.vector and a.root.Position.Z == 0)
print("6 air chains, juggle protection, active arcs, whiffs and wall-limited footwork verified")
setup("King Crimson")
input(a, "Y")
run(0.22)
input(a, "punch")
assert(not a.followInput)
run(0.34)
input(a, "punch")
assert(a.followInput and a.cast and signals.hit == 1)
run(0.64)
assert(a.mode == "jab" and a.combo == 1 and not a.followInput)
run(0.84)
assert(signals.hit == 2)
setup("King Crimson")
input(a, "Y")
run(0.54)
input(a, "punch")
sim:hurt(b, a, 1, clock, 0, 0.4, false)
run(1)
assert(not a.followInput and a.mode == "idle" and signals.hit == 2)
print("Recovery buffer, anti-cancel timing and interruption verified")

-- The special is a server-side cost. Invalid starts, misses and invulnerability
-- must not create energy or clear an unrelated cooldown.
for _, kind in flow.roster do
    setup(kind)
    a.energy, b.energy = 0, 0
    input(a, "G")
    assert(not a.cast and not a.cd.G)
    input(b, "block")
    assert(not sim:hurt(a, b, 20, clock, 0, 0, false))
    assert(a.energy == 0 and b.energy == 0)
    input(b, "unblock")
    run(1)
    assert(sim:hurt(a, b, 20, clock, 0, 0, false))
    assert(a.char.SpecialEnergy == 23 and b.char.SpecialEnergy == 9)
    assert(sim:hurt(a, b, 80, clock, 0, 0, false))
    assert(a.energy == 100 and a.char.SpecialEnergy == 100)
    input(a, "G", b.root.Position)
    assert(a.cast and a.cast.id == moves.sets[kind].G.id and a.energy == 0 and a.char.SpecialEnergy == 0)
    run(6)
    assert(a.energy == 0, kind .. " special recharged itself")
end
setup("The World")
sim.io.wall = function()
    return nil
end
input(a, "G")
assert(a.energy == 100 and not a.cd.G)
setup("King Crimson")
input(a, "G")
run(0.25)
input(b, "punch")
run(0.5)
assert(a.h.Health == 500 and b.h.Health == 492 and a.cast.reply and not a.evasion)
run(0.78)
assert(b.h.Health == 487 and not b.down)
run(1.15)
assert(a.h.Health == 500 and b.h.Health == 459 and b.down and not a.evasion)
print("Seven special unlocks, valid damage, no self-refill, invalid cast and Fatal Counter verified")

-- A lateral target crosses the whole volley segment between server ticks.
setup("The World", -6)
b.root.CFrame = CF(-3, 3, -6)
sim:launch(a, "Knives", V(0, 3, 0), V(0, 0, -120), 0, 4.5, 1)
b.root.CFrame = CF(3, 3, -6)
sim:projectiles(0.1)
assert(b.h.Health == 495.5 and #sim.shots == 0)
for _, z in { -1.3, -8, -32, -52 } do
    setup("The World", z)
    input(a, "R", b.root.Position)
    run(1.7)
    assert(signals.hit and signals.hit >= 3 and signals.hit <= 5, "Volley at " .. z)
end
setup("The World", -32)
input(a, "R", b.root.Position)
b.root.CFrame = CF(3, 3, -32)
b.root.AssemblyLinearVelocity = V(14, 0, 0)
run(0.34)
for i = 1, 29 do
    b.root.CFrame += V(14 / 60, 0, 0)
    run(clock + 1 / 60)
end
assert(signals.hit and signals.hit >= 3)
setup("The World", -16)
sim.io.wall = function(pos, d)
    if pos.Z >= -15 and pos.Z + d.Z <= -15 then
        return { Position = pos + d * ((-15 - pos.Z) / d.Z), Normal = V(0, 0, 1) }
    end
end
input(a, "R", b.root.Position)
assert(not a.cast.target)
run(1)
assert(not signals.hit and #sim.shots == 0)
print("Knife volley verified at four ranges, across frames, during windup and behind cover")

for _, kind in { "Star Platinum", "Crazy Diamond", "King Crimson", "The World" } do
    setup(kind)
    for i = 1, 3 do
        input(a, "upper")
        if i < 3 then
            run(a.start + flow.gap[i] + 0.01)
        end
    end
    run(a.start + 0.2)
    assert(b.liftUntil)
    input(a, "R", b.root.Position)
    run(clock + 0.67)
    if kind == "The World" then
        assert(signals.hit >= 6)
    else
        assert(signals.hit == 4 and b.ragdoll and b.forceLog.Y <= -55, kind)
    end
end
setup("Silver Chariot")
input(a, "R")
run(0.31)
input(a, "Y")
run(0.48)
assert(a.cast.id == "Slash" and a.cd.R and a.cd.Y)
run(1.6)
assert(signals.hit == 7)
setup("The World")
a.h.FloorMaterial = r.Enum.Material.Concrete
sim.io.dash = function() end
input(a, "dash", V(0, 0, -1))
run(0.12)
input(a, "punch")
run(0.46)
assert(signals.hit == 2 and b.h.Health == 490)
assert(sim:hurt(a, b, 5, clock, 20, 0.4, true))
input(b, "dash", V(1, 0, 0))
assert(not b.down and not b.ragdoll and b.safeUntil and b.char.EscapeReadyAt > clock)
assert(not sim:hurt(a, b, 1, clock, 0, 0, false))
run(1)
assert(sim:hurt(a, b, 5, clock, 20, 0.4, true))
input(b, "dash", V(1, 0, 0))
assert(b.down)
setup("Star Platinum")
for i = 1, 30 do
    if not sim:hurt(a, b, 1, clock, 0, 0.17, false) then
        break
    end
    run(clock + 0.1)
end
assert(b.safeUntil and not b.stun and signals.hit < 30)
print("Aerial skill branches, thrust into crosscut, dash buffer, recovery and stun limit verified")

-- Real item transactions with virtual time, competing players and stale prompts.
local delays = {}
env.task = {
    delay = function(seconds, cb)
        table.insert(delays, { seconds, cb })
    end,
}
local finds = load("server/Finds")
setup("The World")
local rng = {
    NextInteger = function(_, lo)
        return lo
    end,
}
local drops = finds.new(sim, { FireClient = function() end }, rng)
local destroyed = 0
local function item(fruit)
    local spot = V(0, 0, -2)
    local drop = {
        spot = spot,
        fruit = fruit,
        model = {
            Destroy = function()
                destroyed += 1
            end,
        },
    }
    drops.active[spot] = drop
    return drop
end
local fruit = item(true)
drops:collect(fruit, a.user)
assert(drops.pending[a.user] and a.kind)
drops:answer(a.user, 1, false)
assert(a.kind and destroyed == 0)
drops:collect(fruit, a.user)
drops:answer(a.user, 1, true)
assert(drops.pending[a.user] and a.kind)
a.root.CFrame = CF(0, 3, -42)
drops:answer(a.user, 2, true)
assert(a.kind and destroyed == 0)
a.root.CFrame = CF(0, 3, 0)
drops:collect(fruit, a.user)
clock = 11
drops:answer(a.user, 3, true)
assert(a.kind and destroyed == 0)
drops:collect(fruit, a.user)
drops:collect(fruit, b.user)
sim:launch(a, "Knives", a.root.Position, V(0, 0, -90), clock, 4, 1)
a.armor = clock + 1
sim:motion(a)
drops:answer(a.user, 4, true)
drops:answer(b.user, 5, true)
local fresh = sim.people[a.char]
assert(fresh.mode == "empty" and not fresh.kind and fresh.energy == 0 and fresh.h.WalkSpeed == 16)
assert(fresh.seq > a.seq and not fresh.char.LightArmor and b.kind and #sim.shots == 0)
assert(destroyed == 1 and #delays == 1)
local arrow = item(false)
drops:collect(arrow, b.user)
assert(destroyed == 1)
drops:collect(arrow, a.user)
drops:collect(arrow, a.user)
assert(fresh.mode == "carry" and destroyed == 2 and #delays == 2)
assert(flow.use(fresh, clock, rng) and fresh.mode == "awakening")
assert(not finds.safe(function()
    return nil
end, V(0, 0, 0)))
print("Item race, declined, expired, remote, repeated and confirmed pickups, arrow ritual verified")

-- Start all four neighborhoods and run the actual respawn callback against a flat floor.
table.clear(delays)
local count = 0
sim.io.wall = function(origin, delta)
    if delta.Y > -5 then
        return nil
    end
    return { Instance = { Name = "Quadra" }, Normal = V(0, 1, 0), Position = origin - V(0, 5.4, 0) }
end
finds.model = function()
    return { Destroy = function() end }, { Triggered = { Connect = function() end } }
end
env.Instance = {
    new = function()
        return {}
    end,
}
for _, area in finds.areas do
    drops:spawn(area, true)
    drops:spawn(area, false)
    assert(drops.active[area[1]].fruit and not drops.active[area[2]].fruit)
end
local district = finds.areas[1]
drops:consume(drops.active[district[1]])
assert(delays[1][1] == 45 and not drops.active[district[1]])
delays[1][2]()
for _ in drops.active do
    count += 1
end
assert(count == 8 and drops.active[district[3]].fruit)
print("Eight non-overlapping slots and rotating respawn verified")
do
    setup("Star Platinum")
    local spot = shared.Hideout.disc
    sim.io.wall = drops.arena.io.wall
    local desk = finds.new(sim, {}, rng)
    table.clear(delays)
    desk:start()
    local cd = desk.active[spot]
    assert(cd.disc and not cd.fruit)
    local function try()
        desk:collect(cd, a.user)
        assert(desk.active[spot] == cd and #delays == 0)
    end
    a.root.CFrame = CF(spot + V(0, 0.4, 0))
    try()
    a.mode = "off"
    try()
    a.mode = "empty"
    try() -- even an inconsistent mode cannot overwrite an owned Stand
    a.kind = nil
    a.mode = "carry"
    try()
    a.mode = "empty"
    a.stun = 0.5
    try()
    a.stun = nil
    a.root.CFrame = CF(0, 3, 0)
    try()
    a.root.CFrame = CF(spot + V(0, 0.4, 0))
    local clear = sim.io.wall
    sim.io.wall = function()
        return true
    end
    try()
    sim.io.wall = clear
    b.kind, b.mode, b.root.CFrame = nil, "empty", a.root.CFrame
    desk:collect(cd, a.user)
    desk:collect(cd, b.user)
    assert(a.kind == "Whitesnake" and a.mode == "awakening" and a.root.Anchored and not b.kind)
    assert(not desk.active[spot] and #delays == 1 and delays[1][1] == 45)
    run(flow.duration + 0.1)
    assert(a.mode == "idle" and not a.root.Anchored)
    delays[1][2]()
    desk:collect(cd, b.user)
    assert(not b.kind and desk.active[spot].disc and desk.active[spot] ~= cd)
    print(
        "Whitesnake CD: fixed desk, empty slot, blocked sight, stale prompt, race, reveal and respawn verified"
    )
end
-- End-to-end routes. Use only legal input, aim and server time. A queued move
-- must actually hit the intended victim, not merely start or play a cooldown.
local routes = {
    ["Star Platinum"] = {
        { "0:T .43:R 1.01:M", "Finger Crusher Slam", -14 },
        { "0:E .96:M 1.31:M 1.6:T", "rush finish jab jab Finger" },
        { "0:M .21:E 1.22:R 1.83:M", "jab finish Crusher Slam" },
        { "0:M .22:M .51:U .82:R", "jab jab Upper Crusher" },
        { "0:Y 1.12:T 1.56:E 2.66:G", "time Finger finish Beatdown" },
    },
    ["The World"] = {
        { "0:R .48:T .81:M", "Knives Skip Slam", -12 },
        { "0:E 1.04:R 1.62:T 1.98:M", "finish Knives Skip Slam" },
        { "0:M .21:M .5:U .82:R 1.39:T 1.78:M", "jab jab Upper Knives Skip Slam" },
        { "0:Y 1.3:R 2.12:E 3.23:G", "time finish Knives Roller" },
        { "0:M .22:M .51:M .82:E 1.88:M 2.27:M 2.56:T 3.02:M", "jab jab jab finish jab jab Skip Slam" },
    },
    ["Hierophant Green"] = {
        { "0:E .5:R", "Snare Splash", -18 },
        { "0:E .5:T 1.18:R", "Snare Bind Splash", -21 },
        { "0:G 1.34:E 1.85:T 2.54:R", "Web Snare Bind Splash", -15 },
        { "0:T .66:Y 1.77:M 2.04:R", "Bind Grapple jab Splash", -24 },
        { "0:Y 1.02:E 1.55:T 2.24:R", "Grapple Snare Bind Splash", -21 },
        { "0:E .48:T 1.16:G", "Snare Bind Web", -12 },
        { "0:M .21:T .93:E 1.53:R", "jab Bind Snare Splash" },
    },
    ["Silver Chariot"] = {
        { "0:E .46:M", "Fleche Vault Slam" },
        { "0:R .36:E .9:Y", "Pierce Fleche Vault Slash" },
        { "0:T .34:R .78:G", "Pierce Blade", -11 },
        { "0:Y 1.04:R 1.5:M", "Slash Pierce jab" },
        { "0:M .22:M .51:U .82:Y", "jab jab Upper Slash" },
    },
    ["King Crimson"] = {
        { "0:E .33:Y .73:M", "Blindside Chop Slam", -13 },
        { "0:E .35:Y .76:R", "Blindside Chop Impale", -10 },
        { "0:T 1:E 1.34:Y 1.73:M", "time Blindside Chop Slam", -11 },
        { "0:T .96:E 1.3:R", "time Blindside Impale", -10 },
        { "0:Y .35:M .64:R", "Chop jab Impale" },
        { "0:M .22:E .61:Y 1.05:R", "jab Blindside Chop Impale" },
        { "0:M .21:M .5:U .82:R", "jab jab Upper Impale" },
    },
    Whitesnake = {
        { "0:M .22:R 1.01:E 1.48:M", "jab Melt Melt Melt Extract Extract jab" },
        { "0:T .72:Y 1.24:E", "DiscArc DiscArc Mirage Mirage Extract Extract", -24 },
        { "0:Y .48:R 1.24:E", "Mirage Mirage Melt Melt Melt Extract Extract", -13 },
        { "0:R .71:E 1.21:G", "Melt Melt Melt Extract Extract TwinDISC" },
        { "0:E .43:Y .95:M", "Extract Extract Mirage Mirage jab" },
    },
    ["Crazy Diamond"] = {
        { "0:E .6:R", "Clutch Clutch Breaker" },
        { "0:Y .56:T 1.18:E 1.89:M", "Recall Mend Clutch jab", -19 },
        { "0:E .62:T 1.25:R", "Clutch Mend Breaker" },
        { "0:M .21:Y .81:E 1.54:G", "jab Recall Clutch Prison" },
        { "0:M .21:M .5:U .82:R", "jab jab Upper Breaker" },
    },
}
local function route(kind, case)
    setup(kind, case[3])
    local trace = {}
    local function record(id)
        table.insert(trace, id)
    end
    sim.io.hit = function(attacker, victim, _, id)
        assert(attacker == a and victim == b)
        record(id)
    end
    sim.io.fx = function(id)
        if id == "time" then
            record(id)
        end
    end
    for stamp, key in string.gmatch(case[1], "([%.%d]+):(%w)") do
        run(tonumber(stamp))
        input(a, ({ M = "punch", U = "upper", E = "press" })[key] or key, b.root.Position)
    end
    run(clock + 1.9)
    local index = 1
    for id in string.gmatch(case[2], "%w+") do
        index = table.find(trace, id, index)
        if not index then
            print("MISS", kind, case[1], id, table.concat(trace, ","))
            return false
        end
        index += 1
    end
    return true
end
for _, hz in { 24, 30, 60, 120 } do
    step = 1 / hz
    local successes = 0
    for kind, cases in routes do
        for _, case in cases do
            if route(kind, case) then
                successes += 1
            end
        end
    end
    assert(successes == 39)
    print(successes, "routes with confirmed contacts verified", hz, "Hz")
end
step = 1 / 60

-- Defense and counterplay. A skipped hit must not spend a follow-up,
-- transfer a mark to a different victim, or leave a stale capture.
for _, kind in { "The World", "King Crimson" } do
    local key = kind == "The World" and "T" or "press"
    setup(kind, -9)
    input(a, key, b.root.Position)
    run(0.1)
    input(b, "block")
    run(0.33)
    assert(a.stun and a.root.Position == V(0, 3, 0) and not signals.hit and not signals.blink)
    setup(kind, -9)
    input(a, key, b.root.Position)
    b.root.CFrame = CF(7, 3, -9)
    run(0.32)
    assert(not signals.hit and not signals.blink)
    setup(kind, -9)
    input(a, key, b.root.Position)
    sim.io.wall = function(pos, delta)
        if delta.Z < 0 then
            return { Position = pos + delta * 0.25, Normal = V(0, 0, 1) }
        end
    end
    run(0.32)
    assert(not signals.hit and not signals.blink)
    setup(kind, -36)
    sim.io.wall = function()
        return nil
    end
    input(a, key)
    run(0.32)
    assert(not signals.hit and a.root.Position == V(0, 3, 0))
end
setup("Star Platinum", -30)
input(a, "press")
run(0.97)
input(a, "R")
run(1.6)
assert(not a.followInput and not a.cd.R and not signals.hit)
setup("Star Platinum")
input(a, "press")
run(0.94)
input(a, "R")
assert(a.followInput)
sim:hurt(b, a, 2, clock, 0, 0.4, false)
run(1.68)
assert(not a.followInput and not a.cd.R)
setup("Crazy Diamond")
input(a, "press", b.root.Position)
run(0.32)
assert(a.victim == b and b.caught == a and b.root.Anchored)
sim:remove(a, clock)
assert(not b.caught and not b.root.Anchored)
setup("Crazy Diamond", -19)
input(a, "Y", b.root.Position)
run(1.2)
assert(a.link and a.link.target == b)
input(a, "T", b.root.Position)
sim.io.wall = function(pos, d)
    return { Position = pos + d * 0.5, Normal = V(0, 0, 1) }
end
run(1.85)
assert(not b.reel and not signals.heal and b.root.Position.Z == -19)
setup("Hierophant Green", -22)
input(a, "press", b.root.Position)
b.root.CFrame = CF(-10, 3, -22)
run(1)
assert(a.trap and not signals.hit)
b.root.CFrame = CF(0, 3, -22)
run(1.02)
assert(b.bound and not a.trap and signals.hit == 1)
run(2.5)
assert(not b.bound and not b.root.Anchored and signals.hit == 1)
setup("Hierophant Green", -25)
input(a, "press", b.root.Position)
b.root.CFrame = CF(-12, 3, -25)
run(5.3)
assert(not a.trap and not signals.hit and signals.unwire == 1)
setup("The World", -11)
input(a, "R", b.root.Position)
run(0.89)
assert(a.link and a.link.count == 5 and a.link.target == b)
local other = character("Star Platinum", -6)
b.root.CFrame = CF(12, 3, -11)
input(a, "T", other.root.Position)
run(1.3)
assert(other.h.Health == 490 and not signals.burstLink)
run(3.5)
assert(not a.link)
setup("The World", -11)
input(a, "R", b.root.Position)
run(0.89)
input(a, "T", b.root.Position)
run(1.27)
assert(not a.link and signals.burstLink == 1 and b.h.Health == 462.5)
setup("Silver Chariot")
input(a, "R")
run(0.35)
input(a, "G")
run(1.1)
assert(b.h.Health == 436 and signals.burstLink == 1 and a.energy == 0)
print("Parries, dodges, whiffs, interruptions, cover, trap expiry, link isolation and bonuses verified")

-- Regression checks for the two time users. The mocks deliberately do not
-- integrate knockback, so overlapping damage volumes cannot hide duplicate hits.
local function duelChecks()
    setup("Star Platinum", -13)
    local out = character("The World", -12)
    out.root.CFrame = CF(11, 3, -12)
    input(a, "press")
    run(0.52)
    assert(b.root.Position.Z > -7 and out.h.Health == 500, "cone")
    run(1.1)
    assert(a.link and a.link.target == b and a.link.id == "Pressure")
    setup("Star Platinum", -13)
    input(b, "block")
    input(a, "press")
    run(0.52)
    assert(not b.reel and b.root.Position.Z == -13 and signals.block)
    setup("Star Platinum", -21)
    b.root.CFrame = CF(4, 3, -21)
    input(a, "T")
    run(0.71)
    assert(b.h.Health == 487 and b.root.Position.Z > -7 and math.abs(b.root.Position.X) < 2, "pincer")

    setup("Star Platinum", -19)
    local edge = character("The World", -20)
    edge.root.CFrame = CF(4, 3, -20)
    input(a, "T")
    run(0.72)
    assert(a.link and a.link.target == b and edge.h.Health == 487 and b.h.Health == 487, "centred mark")

    setup("Star Platinum", -13)
    local far = character("The World", -23)
    local flank = character("The World", -17)
    flank.root.CFrame = CF(9, 3, -17)
    input(a, "R")
    run(0.49)
    assert(b.h.Health == 500 and far.h.Health == 500)
    run(0.60)
    assert(b.h.Health == 489 and far.h.Health == 500)
    run(1)
    assert(signals.rupture == 3 and b.h.Health == 489 and far.h.Health == 489 and flank.h.Health == 500)
    setup("Star Platinum", -13)
    local floor = sim.io.wall
    sim.io.wall = function(p, d)
        if p.Z > -9 and p.Z + d.Z <= -9 then
            return { Position = p + d * ((-9 - p.Z) / d.Z), Normal = V(0, 0, 1) }
        end
        return floor(p, d)
    end
    input(a, "R")
    run(1)
    assert(not signals.rupture and b.h.Health == 500, "wall")
    setup("Star Platinum", -12)
    a.h.FloorMaterial = r.Enum.Material.Air
    a.root.CFrame = CF(0, 8, 0)
    input(a, "R")
    run(0.96)
    assert(signals.rupture == 1 and b.h.Health == 490, "dive")

    setup("Star Platinum")
    local witness = character("The World", -16)
    input(a, "G")
    run(4.57)
    assert(witness.h.Health == 500 and b.caught)
    run(5.24)
    assert(witness.h.Health == 487 and not b.caught and not b.root.Anchored, "hammer")
    setup("The World")
    local behind = character("Star Platinum", 7)
    input(a, "press")
    run(0.79)
    assert(behind.h.Health == 500)
    run(1.2)
    assert(behind.h.Health == 494, "heel")
    setup("The World", -11)
    input(a, "R", b.root.Position)
    run(0.82)
    local beside = character("Star Platinum", -11)
    beside.root.CFrame = CF(5, 3, -11)
    input(a, "T", b.root.Position)
    run(1.29)
    assert(b.h.Health == 462.5 and beside.h.Health == 492 and signals.rupture == 1, "rift")

    setup("The World", -20)
    local outer = character("Star Platinum", -38)
    local safe = character("Star Platinum", -45)
    input(a, "G", b.root.Position)
    run(0.45)
    assert(math.abs(a.cast.dest.Z + 20) < 0.1)
    b.root.CFrame = CF(26, 3, -20)
    run(3.13)
    assert(outer.h.Health == 500 and b.h.Health == 500)
    run(3.55)
    assert(outer.h.Health == 488 and b.h.Health == 500 and safe.h.Health == 500, "wave")
    setup("Star Platinum", -5)
    local caught = character("The World", -6)
    caught.root.CFrame = CF(6, 3, -6)
    local beyond = character("The World", -15)
    input(a, "Y")
    run(1.18)
    input(a, "punch")
    run(1.56)
    input(a, "punch")
    run(2.55)
    local health = b.h.Health
    assert(health == 490 and signals.echo == 1 and caught.h.Health == 500)
    run(3.5)
    assert(b.h.Health == health - 5 and caught.h.Health == 495 and beyond.h.Health == 500, "echo")
    setup("The World", -18)
    b.evasion = 1.4
    input(a, "G", b.root.Position)
    run(1.10)
    assert(signals.evade and b.h.Health == 500 and a.h.Health == 500 and a.cast, "remote counter")
    setup("The World", -15)
    input(a, "G", b.root.Position)
    run(3.13)
    sim:freeze(a, clock)
    run(3.74)
    sim:thaw(a, clock)
    run(4.36)
    assert(not a.cast and not a.root.Anchored)
    for _, kind in { "Star Platinum", "The World" } do
        setup(kind, -26)
        local radius = moves.stopRadius[moves.sets[kind].Y.id]
        local walker = character("Star Platinum", -radius - 2)
        input(a, "Y")
        run(0.95)
        assert(b.frozen and not walker.frozen)
        assert(not sim:hurt(walker, b, 8, clock, 0, 0, false, false, "jab") and b.h.Health == 500)
        local field = sim.time
        local vel = V(0, 0, 180)
        assert(math.abs(moves.flight(field, walker.root.Position, vel, 1) - 2 / 180) < 0.0001)
        assert(moves.flight(field, walker.root.Position, -vel, 1) == 1)
        assert(moves.flight(field, b.root.Position, vel, 1) == 0)
        walker.root.CFrame = CF(0, 3, -radius + 1)
        run(1.09)
        assert(walker.frozen and walker.root.Anchored)
        run(4.05)
        assert(not b.frozen and not walker.frozen and not walker.root.Anchored)
    end
end
for _, hz in { 24, 30, 60, 120 } do
    step = 1 / hz
    duelChecks()
end
print(
    "Cone, pincer, quake, cover, dive, hammer, heel, rift, moving front and local time fields verified at 24/30/60/120 Hz"
)

-- PvP geometry must survive low tick rates, extra players and a cover change.
local function fateChecks()
    local function extra(x, z)
        local p = character("Silver Chariot", z)
        p.root.CFrame = CF(x, 3, z)
        return p
    end
    local function wall(z)
        local floor = sim.io.wall
        sim.io.wall = function(p, d)
            if (p.Z - z) * (p.Z + d.Z - z) <= 0 and math.abs(d.Z) > 0.01 then
                return { Position = p + d * ((z - p.Z) / d.Z), Normal = V(0, 0, 1) }
            end
            return floor(p, d)
        end
    end
    setup("King Crimson", -13)
    local flank = extra(1.6, -6)
    input(a, "press", b.root.Position)
    run(0.4)
    assert(a.link and a.link.target == b and b.h.Health == 488 and flank.h.Health == 494, "split")
    setup("King Crimson")
    local far = extra(0, -17)
    local edge = extra(6, -16)
    input(a, "R")
    run(0.48)
    assert(b.h.Health == 476 and far.h.Health == 500)
    run(0.84)
    assert(far.h.Health == 488 and edge.h.Health == 500 and b.h.Health == 476, "shock")
    setup("King Crimson", -17)
    wall(-11)
    input(a, "R")
    run(1.12)
    assert(b.h.Health == 500, "pierced cover")
    setup("King Crimson", -11)
    a.h.FloorMaterial = r.Enum.Material.Air
    a.root.CFrame = CF(0, 8, 0)
    input(a, "R")
    run(0.89)
    assert(b.h.Health == 490, "dive")
    setup("King Crimson")
    local wide = extra(6, -7)
    input(a, "Y")
    run(0.3)
    assert(b.h.Health == 486 and wide.h.Health == 500)
    run(0.55)
    assert(b.h.Health == 486 and wide.h.Health == 492, "return slice")

    setup("King Crimson", -4)
    local escape = extra(1, -5)
    input(a, "T")
    run(0.69)
    a.root.CFrame = CF(0, 3, -4)
    run(0.93)
    a.root.CFrame = CF(0, 3, -8)
    run(1.13)
    input(a, "punch")
    assert(a.seam and not a.erased and signals.seam == 1)
    run(1.39)
    assert(b.h.Health == 500)
    escape.root.CFrame = CF(8, 3, -5)
    run(1.64)
    assert(b.h.Health == 492 and escape.h.Health == 500 and not a.seam, "path once")
    setup("King Crimson", -4)
    input(a, "T")
    run(0.77)
    a.root.CFrame = CF(0, 3, -52)
    run(3.8)
    assert(not signals.seam and b.h.Health == 500, "teleport drew a cut")

    setup("King Crimson")
    local near = extra(8, -5)
    local outside = extra(12, -5)
    input(a, "G")
    run(0.3)
    input(b, "punch")
    run(0.9)
    assert(a.cast.reply and near.h.Health == 500 and a.energy == 0)
    run(1.6)
    assert(
        b.h.Health == 459
            and near.h.Health == 489
            and outside.h.Health == 500
            and not a.root.Anchored
            and a.energy == 0,
        "reversal"
    )
    setup("King Crimson")
    input(a, "G")
    run(0.3)
    input(b, "punch")
    run(0.62)
    wall(-3)
    run(1.6)
    assert(b.h.Health == 492 and not a.cast and not a.root.Anchored, "counter cover")

    setup("Hierophant Green", -22)
    local left = extra(-8, -22)
    local right = extra(8, -22)
    local miss = extra(10, -22)
    input(a, "press", b.root.Position)
    run(0.36)
    assert(not signals.hit)
    run(0.65)
    assert(
        b.bound
            and left.bound
            and right.bound
            and a.link.target == b
            and not miss.bound
            and signals.bloom == 1,
        "bloom"
    )
    run(1.2)
    input(a, "T", b.root.Position)
    run(1.78)
    assert(signals.relay == 2 and left.bound and right.bound and not miss.bound, "relay")
    run(3.6)
    assert(not left.root.Anchored and not right.root.Anchored and not b.root.Anchored)
    setup("Hierophant Green", -18)
    input(a, "press", b.root.Position)
    run(0.61)
    local behind = extra(0, -25)
    wall(-22)
    input(a, "T", b.root.Position)
    run(1.3)
    assert(b.bound and not behind.bound and not signals.relay)
    setup("Hierophant Green", -18)
    input(a, "R", b.root.Position)
    run(0.46)
    assert(signals.shot == 3)
    run(0.565)
    assert(signals.shot == 6)
    run(1.42)
    assert(signals.shot == 9 and b.h.Health <= 489.5 and b.h.Health >= 482.5, "prisms")
    setup("Hierophant Green", -24)
    input(a, "R", b.root.Position)
    run(0.46)
    sim:hurt(b, a, 5, clock, 0, 0.45, false)
    run(1.3)
    assert(signals.shot == 3, "volley after interruption")
    setup("Hierophant Green", -24)
    sim.io.wall = function()
        return nil
    end
    input(a, "Y", b.root.Position)
    run(1.3)
    assert(not a.owned and not a.cast and not signals.hit and a.root.Position.Z == 0, "swing over void")
    setup("Hierophant Green", -24)
    local nearby = extra(5, -22)
    input(a, "Y", b.root.Position)
    run(0.7)
    assert(math.abs(a.root.Position.X) > 2 and a.owned)
    run(1.28)
    assert(b.h.Health == 491 and nearby.h.Health == 493 and not a.owned, "swing")
    setup("Hierophant Green", -20)
    input(a, "G", b.root.Position)
    run(0.88)
    assert(a.web and math.abs(a.web.center.Z + 20) < 0.1 and not signals.shot)
    run(4.89)
    assert(signals.shot == 8 and b.h.Health < 500)
    run(5.45)
    local core = extra(5, -20)
    local rim = extra(14, -20)
    run(6.1)
    assert(
        not a.web and signals.clearWeb == 1 and core.h.Health == 488 and rim.h.Health == 500 and a.energy == 0,
        "eclipse"
    )
    setup("Hierophant Green", -15)
    input(a, "G")
    wall(-9)
    run(6)
    assert(not signals.shot and b.h.Health == 500, "web behind wall")
end
for _, hz in { 24, 30, 60, 120 } do
    step = 1 / hz
    fateChecks()
end
print(
    "King Crimson and Hierophant Green: ten moves, cover, interruptions, area ledgers and escape at 24/30/60/120 Hz"
)

-- Attempt a perfect guard on EVERY frame after the first contact. This catches
-- fake combos in which a passive target would have taken every hit.
local function pressure(kind, initial, commands, expected, ender)
    setup(kind, initial)
    local trace = {}
    sim.io.hit = function(owner, target, _, id)
        assert(owner == a and target == b)
        table.insert(trace, id)
    end
    sim.io.push = function(p, force)
        p.root.AssemblyLinearVelocity = force
        p.forceLog = force
    end
    sim.io.drive = function(p, v)
        p.drive = v
    end
    local function advance(untilTime)
        while clock + 0.000001 < untilTime do
            local dt = math.min(untilTime - clock, step)
            for _, p in { a, b } do
                if p.root.Anchored or p.reel then
                    continue
                end
                local v = p.drive or p.root.AssemblyLinearVelocity
                local pos = p.root.Position + dt * v - V(0, 98.1 * dt * dt, 0)
                if pos.Y <= 3 then
                    pos = V(pos.X, 3, pos.Z)
                    p.h.FloorMaterial = r.Enum.Material.Concrete
                    p.root.AssemblyLinearVelocity = V(0, 0, 0)
                else
                    p.h.FloorMaterial = r.Enum.Material.Air
                    p.root.AssemblyLinearVelocity = v - V(0, 196.2 * dt, 0)
                end
                p.root.CFrame = CF(pos) * p.root.CFrame.Rotation
            end
            clock += dt
            sim:step(clock)
            if #trace > 0 and not b.down then
                input(b, "block")
            end
        end
    end
    for _, pair in commands do
        advance(pair[1])
        input(a, pair[2], b.root.Position)
    end
    advance(ender)
    assert(
        not signals.block and b.down and table.concat(trace, " ") == expected,
        kind .. " gap " .. table.concat(trace, " ")
    )
end
local function discChecks()
    setup("Whitesnake")
    input(a, "press")
    run(1.02)
    assert(b.discSeal and b.char.DiscSeal and not b.stun and b.kind == "The World" and signals.extract == 1)
    for _, key in { "press", "R", "T", "Y", "G" } do
        input(b, key)
    end
    assert(not b.cast and b.mode == "idle" and not next(b.cd) and b.energy == 100)
    input(b, "block")
    assert(b.guard)
    input(b, "unblock")
    input(b, "punch")
    assert(b.mode == "jab")
    run(2.12)
    input(b, "R")
    assert(not b.char.DiscSeal and b.cast and b.cast.id == "Knives" and b.kind == "The World")
    setup("Whitesnake")
    input(b, "block")
    input(a, "press")
    run(0.77)
    assert(not b.discSeal and b.h.Health == 500 and not signals.extract)
    setup("Whitesnake")
    input(a, "R", b.root.Position)
    run(0.73)
    assert(b.h.Health == 485 and a.link.target == b)
    input(a, "press")
    run(1.29)
    assert(b.h.Health == 468 and b.discSeal and not a.link and signals.burstLink == 1)
    setup("Whitesnake")
    input(a, "G")
    run(0.62)
    assert(signals.hit == 2)
    sim:interrupt(a, clock)
    run(2.4)
    assert(signals.hit == 2 and not b.discSeal and a.energy == 0)
    setup("Whitesnake")
    a.h.FloorMaterial = r.Enum.Material.Air
    input(a, "Y", b.root.Position)
    run(0.49)
    assert(b.ragdoll and b.forceLog.Y < -40 and b.h.Health == 480)
    setup("Whitesnake", -19)
    sim.io.wall = function(p, d)
        if d.Z < 0 and p.Z + d.Z < -10 then
            return { Position = p + d * ((-10 - p.Z) / d.Z), Normal = V(0, 0, 1) }
        end
    end
    input(a, "T", b.root.Position)
    run(1.03)
    assert(b.h.Health == 500 and not b.reel)
    setup("Whitesnake")
    local behind = character("The World", -9)
    local far = character("The World", -25)
    local floor = sim.io.wall
    sim.io.wall = function(p, d)
        if d.Z < 0 and p.Z + d.Z < -7 then
            return { Position = p + d * ((-7 - p.Z) / d.Z), Normal = V(0, 0, 1) }
        end
        return floor(p, d)
    end
    input(a, "G", b.root.Position)
    run(1.75)
    assert(b.h.Health == 465 and b.discSeal and b.down and behind.h.Health == 500 and far.h.Health == 500)
end
local function chainChecks()
    discChecks()
    pressure(
        "Whitesnake",
        -6,
        { { 0, "punch" }, { 0.22, "R" }, { 1.01, "press" }, { 1.48, "G" } },
        "jab Melt Melt Melt Extract Extract TwinDISC TwinDISC TwinDISC TwinDISC TwinDISC TwinDISC",
        3.42
    )
    pressure(
        "Whitesnake",
        -26,
        { { 0, "T" }, { 0.72, "Y" }, { 1.23, "G" } },
        "DiscArc DiscArc Mirage Mirage TwinDISC TwinDISC TwinDISC TwinDISC TwinDISC TwinDISC",
        3.12
    )
    pressure(
        "Silver Chariot",
        -6,
        { { 0, "punch" }, { 0.22, "R" }, { 0.61, "press" }, { 1.13, "Y" } },
        "jab Pierce Fleche Vault Slash",
        1.54
    )
    pressure(
        "Crazy Diamond",
        -6,
        { { 0, "punch" }, { 0.22, "press" }, { 0.85, "R" } },
        "jab Clutch Clutch Breaker",
        1.58
    )
    pressure(
        "Silver Chariot",
        -12,
        { { 0, "R" }, { 0.37, "press" }, { 0.91, "Y" } },
        "Pierce Fleche Vault Slash",
        1.33
    )
    pressure(
        "Crazy Diamond",
        -19,
        { { 0, "Y" }, { 0.57, "T" }, { 1.22, "press" }, { 1.94, "R" } },
        "Recall Recall Mend Clutch Clutch Breaker",
        2.61
    )
    setup("Silver Chariot", -4)
    local flank = character("The World", -6)
    flank.root.CFrame = CF(7, 3, -6)
    input(a, "Y")
    run(1.28)
    assert(signals.hit == 9 and flank.h.Health < 500, "crossing cuts")
    setup("Silver Chariot", -24)
    input(a, "press")
    run(0.28)
    b.root.CFrame = CF(0, 3, -5)
    run(0.9)
    assert(not signals.hit and not b.liftUntil, "missed opener cannot launch")
    setup("Silver Chariot", -4)
    input(a, "press")
    run(0.1)
    input(b, "block")
    run(0.72)
    assert(a.stun and not b.liftUntil and not signals.hit)
    setup("Silver Chariot", -14)
    local other = character("Crazy Diamond", -14)
    other.root.CFrame = CF(7, 3, -14)
    input(a, "G", b.root.Position)
    run(1)
    assert(b.h.Health == 458 and other.h.Health == 487 and a.energy == 0, "single prism")
    setup("Silver Chariot", -12)
    b.root.CFrame = CF(60, 3, -12)
    sim.io.wall = function(p, d)
        if d.Z < 0 and p.Z >= -10 and p.Z + d.Z <= -10 then
            return { Position = p + d * ((-10 - p.Z) / d.Z), Normal = V(0, 0, 1) }
        end
    end
    local behind = character("Crazy Diamond", 7)
    input(a, "G")
    run(1.45)
    assert(behind.h.Health == 465 and signals.shot == 2 and #sim.shots == 0, "one reflection")
    setup("Crazy Diamond", -5)
    other = character("The World", -6)
    other.root.CFrame = CF(10, 3, -6)
    local cover = character("The World", -6)
    cover.root.CFrame = CF(-10, 3, -6)
    local floor = sim.io.wall
    sim.io.wall = function(p, d)
        if p.X + d.X < -8 then
            return { Position = p + d * 0.8, Normal = V(1, 0, 0) }
        end
        return floor(p, d)
    end
    input(a, "R")
    run(1.1)
    assert(b.h.Health == 478 and other.h.Health == 490 and cover.h.Health == 500, "fault cover and one hit")
    setup("Crazy Diamond", -5)
    other = character("The World", -6)
    other.root.CFrame = CF(12, 3, -5)
    input(a, "G", b.root.Position)
    run(2.06)
    assert(other.h.Health == 500)
    run(2.36)
    assert(other.h.Health == 483 and b.h.Health == 455 and a.energy == 0, "special area")
    setup("Crazy Diamond", -21)
    flank = character("The World", -21)
    flank.root.CFrame = CF(-4.15, 3, -21)
    input(a, "Y", b.root.Position)
    run(0.72)
    assert(b.h.Health == 491 and flank.h.Health == 491 and a.link.target == b, "fan priority")
    run(1.52)
    assert(b.h.Health == 478 and flank.h.Health == 478 and a.link.target == b, "fan return cap")
end
for _, hz in { 24, 30, 60, 120 } do
    step = 1 / hz
    chainChecks()
end
print(
    "Whitesnake seal, counterplay, aerial slam, bonus and area cover. Moving combos vs guard each frame, bank, mark priority, sweeps, prison and cover at 24/30/60/120 Hz"
)

local function bounceChecks()
    local function collide()
        setup("Crazy Diamond")
        sim.io.crash = function(victim, t)
            if not victim.crash.bounced then
                victim.crash.bounced = true
                return true
            end
        end
        input(a, "R")
        run(0.55)
        assert(b.down and b.ragdoll and b.crash.window and a.mode == "idle" and signals.wallOpen == 1)
    end
    collide()
    local third = character("The World", -2)
    assert(not sim:hurt(third, b, 15, clock, 0, 0.5, false, false, "jab"))
    assert(not sim:hurt(a, b, 15, clock, 0, 0.5, false, false, "Recall"))
    input(a, "punch")
    run(0.8)
    assert(b.h.Health == 473 and not b.down and not b.ragdoll and signals.wallCatch == 1)
    assert(sim:hurt(a, b, 1, clock, 44, 0.1, true, false, "Launch"))
    run(0.9)
    assert(b.down and not b.crash.window and signals.wallOpen == 1)
    collide()
    input(b, "dash", V(1, 0, 0))
    input(a, "punch")
    run(0.8)
    assert(not b.down and not b.ragdoll and signals.evade and not signals.wallCatch and b.h.Health == 478)
    collide()
    run(1.15)
    assert(b.down and not sim:hurt(a, b, 6, clock, 0, 0.31, false, false, "jab"))
    collide()
    input(a, "press", b.root.Position)
    run(0.87)
    assert(a.victim == b and b.caught == a and not b.ragdoll)
    run(1.52)
    assert(not b.caught and not b.root.Anchored)
end
for _, hz in { 24, 30, 60, 120 } do
    step = 1 / hz
    bounceChecks()
end
print("Wall conversions, expiry, third-party protection, escape and repeat lockout verified")

-- Exercise the real command order in both directions. The dash and attack
-- must never fight over the same planar actuator.
local function mobilityChecks(hz)
    local x, z = V(1, 0, 0), V(0, 0, -1)
    local function prepare(kind, distance)
        setup(kind, distance)
        a.h.FloorMaterial = r.Enum.Material.Concrete
        sim.io.dash = function(p, dir)
            p.motor = dir
        end
        sim.io.drive = function(p, dir)
            assert(not p.dash, "footwork stole the dash")
            p.foot = dir
        end
    end
    for _, kind in flow.roster do
        for _, punchFirst in { true, false } do
            prepare(kind)
            if punchFirst then
                input(a, "punch")
            end
            run(0.04)
            input(a, "dash", x)
            if not punchFirst then
                input(a, "punch")
            end
            assert(a.sideDash and a.mode == "jab" and a.motor and not a.foot and not a.rushHit)
            input(a, "steer", V(0 / 0, 0, 0))
            input(a, "steer", x * 100)
            assert(a.steering.samples == 0)
            input(a, "steer", z)
            run(0.06)
            assert(a.char.DashDirection.X > 0.98 and a.char.DashDirection.Z < 0)
            run(0.208)
            local d = a.char.DashDirection
            assert(
                d and math.abs(d.X - math.cos(flow.dashBend)) < 0.002 and math.abs(d.Magnitude - 1) < 0.001
            )
            assert(signals.hit == 1 and b.h.Health == 495 and not a.foot)
            run(0.28)
            assert(not a.motor and not a.steering and not a.sideDash and not a.char.DashDirection)
        end
        prepare(kind)
        input(a, "punch")
        run(0.116)
        input(a, "dash", x)
        assert(not a.dash and a.buffered)
        run(0.26)
        assert(a.dash and a.combo == 1 and signals.hit == 1)
        input(a, "punch")
        assert(a.combo == 2 and a.mode == "jab" and a.sideDash)
        run(0.52)
        assert(signals.hit == 2 and b.h.Health == 490)

        prepare(kind)
        for i = 1, 3 do
            input(a, "upper")
            if i < 3 then
                run(a.start + flow.gap[i] + 0.001)
            end
        end
        run(a.start + flow.contact[3] + 0.02)
        assert(a.jumpEnd and b.launcher == a and a.char.PursueUntil)
        a.h.FloorMaterial = r.Enum.Material.Air
        a.root.AssemblyLinearVelocity = V(0, 19, -4)
        local finish, window = a.jumpEnd, b.liftUntil
        local wall = sim.io.wall
        sim.io.wall = function()
            return true
        end
        input(a, "dash", x)
        assert(not a.pursued)
        sim.io.wall = wall
        input(a, "dash", x)
        assert(
            a.pursued and signals.evade == 1 and a.forceLog.Y == 19 and a.forceLog.X > 0 and a.forceLog.Z < 0
        )
        input(a, "dash", z)
        assert(
            not a.char.PursueUntil and signals.evade == 1 and a.jumpEnd == finish and b.liftUntil == window
        )
        input(a, "punch")
        run(a.start + flow.gap[3] + 0.03)
        assert(a.variant == "Slam")
        run(a.start + flow.contact[4] + 0.03)
        assert(signals.hit == 4 and b.down and not b.launcher)
    end

    prepare("Star Platinum", -22)
    input(a, "punch")
    run(0.125)
    input(a, "dash", x)
    run(0.38)
    assert(not a.dash and not a.nextDash and not a.buffered)
    prepare("The World", -5)
    b.root.CFrame = CF(4.6, 3, -4.6)
    input(a, "dash", z)
    input(a, "steer", x)
    input(a, "punch")
    run(0.185)
    assert(signals.hit == 1 and a.dash and a.dashFollow and a.mode == "idle")
    run(0.25)
    assert(not a.dash and a.mode == "jab")
    prepare("Star Platinum")
    input(a, "punch")
    run(0.11)
    input(a, "R")
    assert(a.buffered and not a.cast)
    run(0.26)
    assert(a.cast and a.cast.id == "Crusher" and signals.hit == 1)

    prepare("The World")
    local ceiling = true
    sim.io.wall = function(pos, d)
        if d.X > 2 then
            return { Position = pos + x * 2, Normal = -x }
        end
        if ceiling and d.Y > 2 then
            return { Position = pos + V(0, 2, 0), Normal = V(0, -1, 0) }
        end
    end
    input(a, "wallJump", x)
    assert(not a.jumpEnd)
    a.h.FloorMaterial = r.Enum.Material.Air
    run(0.14)
    input(a, "wallJump", x)
    assert(not a.jumpEnd)
    ceiling = false
    run(0.27)
    input(a, "wallJump", x)
    assert(a.wallUsed and signals.wallKick == 1 and a.forceLog.Y == 47 and a.forceLog.X < 0 and a.owned)
    run(0.84)
    input(a, "wallJump", x)
    assert(not a.owned and not a.jumpEnd and signals.wallKick == 1)
    a.h.FloorMaterial = r.Enum.Material.Concrete
    run(0.90)
    a.h.FloorMaterial = r.Enum.Material.Air
    run(1.04)
    a.stun = 1.1
    input(a, "wallJump", x)
    assert(signals.wallKick == 1)
    run(1.15)
    input(a, "wallJump", x)
    assert(signals.wallKick == 2)
    print(
        "Seven kits: lateral M1, curved dash, confirm-only cancel, launch pursuit and wall jump verified",
        hz,
        "Hz"
    )
end
for _, hz in { 24, 30, 60, 120 } do
    step = 1 / hz
    mobilityChecks(hz)
end
