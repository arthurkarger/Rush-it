local r = require("@lune/roblox")
local fs = require("@lune/fs")
local lua = require("@lune/luau")
local CF, A, V = r.CFrame.new, r.CFrame.Angles, r.Vector3.new
local env = table.clone(r)
local clips = require("../src/client/StrideClips")
local acting = require("../src/client/ActingClips")
env.script = { Parent = { StrideClips = clips, ActingClips = acting } }
env.require = function(m)
    return m
end
local function load(name)
    return lua.load(fs.readFile("src/client/" .. name .. ".luau"), { environment = env, debugName = name })()
end
local stride = load("Stride")
local total = 0
for name, frames in acting do
    total += 1
    assert(#frames == 21, name)
    for _, row in frames do
        assert(#row == 14)
    end
    for i, v in frames[1] do
        assert(v == 0 and frames[21][i] == 0, name)
    end
end
assert(total == 44)

env.script.Parent.Stride = stride
for name, frames in clips do
    assert(#frames > 25 and #frames[1] == 12)
    for i, k in frames[1] do
        assert(k == frames[#frames][i], name .. " seam")
    end
end
local function lowest(cf)
    return cf.Position.Y
        - math.abs(cf.UpVector.Y)
        - 0.5 * (math.abs(cf.LookVector.Y) + math.abs(cf.RightVector.Y))
end
for _, fps in { 24, 30, 60, 120 } do
    for index = 0, 7 do
        local s = stride.new()
        local angle = math.pi * index / 4
        local v = { ground = true, turn = 0, y = 0 }
        local last
        for i = 1, fps * 2 do
            local speed = i > fps and 24 or 16
            v.x, v.f = speed * math.sin(angle), speed * math.cos(angle)
            local pose = stride.solve(s, v, 1 / fps)
            local body = CF(0, 3, 0) * pose[1]
            local low = math.min(lowest(body * pose[5]), lowest(body * pose[6]))
            assert(low >= -0.002 and low < 0.68, "foot height " .. tostring(low))
            for j, m in pose do
                assert(m.Position.Magnitude < 3 and m.UpVector.Magnitude > 0.99)
                if last then
                    assert(last[j].UpVector:Dot(m.UpVector) > 0.25, "animation discontinuity")
                end
            end
            last = pose
        end
        assert(s.run > 0.95 and s.weight > 0.95)
        v.ground, v.x, v.f = false, 0, 0
        for i = 1, math.floor(fps / 2) do
            v.y = 50 - 196.2 * i / fps
            local pose = stride.solve(s, v, 1 / fps)
            assert(pose[1].UpVector.Y > 0.79)
            if i >= fps * 0.25 then
                assert(pose[3].UpVector.Y < -0.6 and pose[4].UpVector.Y < -0.6)
            end
        end
        v.ground, v.y = true, 0
        local trough = 0
        for i = 1, fps do
            local pose = stride.solve(s, v, 1 / fps)
            assert(pose[1].UpVector.Y > 0.87, "landing flipped the player")
            trough = math.min(trough, pose[1].Position.Y)
        end
        assert(trough < -0.1 and s.weight < 0.01)
    end
end
print("R6 stride loops, eight headings and upright landings at 24/30/60/120 fps verified")

for _, fps in { 24, 30, 60, 120 } do
    for name, m in require("../src/shared/Moves").byId do
        local state = stride.new()
        local action = { clip = name, at = m.hit, span = m.length }
        local v =
            { x = 0, y = 0, f = 0, turn = 0, stand = true, attack = true, ground = true, action = action }
        for i = 1, math.ceil(fps * m.length) do
            v.actionAge = i / fps
            local p = stride.solve(state, v, 1 / fps)
            local torso = CF(0, 3, 0) * p[1]
            local floor = math.min(lowest(torso * p[5]), lowest(torso * p[6]))
            assert(floor >= -0.002 and floor < 0.5, name .. " foot depth " .. floor)
        end
    end
end
print("44 R6 curves and grounded foot clearance at four frame rates verified")
-- Exercise the client animation layer with stock R6 joint orientations.
local signal = {}
function signal:Connect(fn)
    self.tick = fn
end
local root = { Parent = true, CFrame = CF(), Position = V(0, 0, 0), AssemblyLinearVelocity = V(0, 0, -16) }
local torso = {}
local hum = { Parent = true, Health = 100, WalkSpeed = 16 }
function hum:GetState()
    return r.Enum.HumanoidStateType.Running
end
local char = { Parent = true, Torso = torso, HumanoidRootPart = root }
local player = { Character = char }
local players = { LocalPlayer = player }
function players:GetPlayers()
    return { player }
end
function char:FindFirstChild(n)
    return self[n]
end
function char:FindFirstChildOfClass()
    return hum
end
function char:GetAttribute(n)
    return self[n]
end
function torso:FindFirstChild(n)
    return self[n]
end
root.FindFirstChild = torso.FindFirstChild
local function joint(parent, name, c0, c1)
    local m = { Parent = true, Part0 = parent, Part1 = {}, C0 = c0, C1 = c1 }
    function m:IsA(kind)
        return kind == "Motor6D"
    end
    parent[name] = m
    return m
end
local invert = A(-math.pi / 2, 0, math.pi)
local base = joint(root, "RootJoint", invert, invert)
local neck = joint(torso, "Neck", CF(0, 1, 0) * invert, CF(0, -0.5, 0) * invert)
for _, n in { "Right", "Left" } do
    local side = n == "Right" and 1 or -1
    local a = A(0, side * math.pi / 2, 0)
    joint(torso, n .. " Shoulder", CF(side, 0.5, 0) * a, CF(-side * 0.5, 0.5, 0) * a)
    joint(torso, n .. " Hip", CF(side, -1, 0) * a, CF(side * 0.5, 1, 0) * a)
end
local services = {
    ReplicatedStorage = {
        Stands = {
            Flow = require("../src/shared/Flow"),
            Moves = require("../src/shared/Moves"),
        },
    },
    CollectionService = {
        GetTagged = function()
            return {}
        end,
    },
    Players = players,
    RunService = { PreSimulation = signal },
}
env.game = {
    GetService = function(_, n)
        return services[n]
    end,
}
env.workspace = {}
local movement = load("Locomotion")
movement.start()
local function tick(n)
    for i = 1, n do
        signal.tick(1 / 60)
    end
end
tick(16)
assert(base.Transform ~= CF())
local function relative(j)
    return j.C0 * j.Transform * j.C1:Inverse()
end
assert(relative(base).Position.Magnitude < 0.35 and relative(neck).Position.Y > 1.38)
char.FrozenAt = 1
local saved = base.Transform
base.Transform = CF()
tick(5)
assert(base.Transform == saved)
char.FrozenAt = nil
local right = torso["Right Shoulder"]
movement.state(char, "carry")
right.Transform = A(0, 1, 0)
tick(5)
assert(right.Transform == A(0, 1, 0))
movement.state(char, "awakening")
neck.Transform = A(0, 0.3, 0)
tick(5)
assert(neck.Transform == A(0, 0.3, 0))
movement.state(char, "idle")
movement.hit(char, false)
tick(8)
assert(right.Transform ~= A(0, 1, 0))
hum.PlatformStand = true
tick(2)
assert(base.Transform == CF())
hum.PlatformStand = false
tick(2)
assert(base.Transform ~= CF())
local stamp = 0
function env.workspace:GetServerTimeNow()
    return stamp
end
local book = services.ReplicatedStorage.Stands.Moves
for id, m in book.byId do
    local rush = m.barrage
    assert(rush or book.style[id], id)
    movement.state(char, rush and "rush" or "skill", 0, 0, not rush and { id = id } or nil, nil, m.kind)
    stamp = 0
    tick(1)
    local start = relative(right)
    stamp = m.hit
    tick(1)
    assert((relative(right).Position - start.Position).Magnitude > 0.01, id)
end
movement.state(char, "jab", 0, 3, nil, "Upper", "Star Platinum")
stamp = 0.17
tick(1)
local lifted = relative(base)
movement.state(char, "jab", 0, 4, nil, "Slam", "Star Platinum")
stamp = 0.245
tick(1)
assert(lifted.LookVector:Dot(relative(base).LookVector) < 0.87)
movement.state(char, "idle")
movement.dodge(char)
tick(8)
char.RiseAt = stamp
tick(1)
local rising = relative(base)
stamp += 0.4
tick(24)
assert(rising.LookVector:Dot(relative(base).LookVector) < 0.95)
for _, id in { "Prison", "Beatdown", "Roller", "Clutch", "Slash", "Muda" } do
    local m = book.byId[id]
    movement.state(
        char,
        m.barrage and "rush" or "skill",
        0,
        0,
        { id = id, connected = true, target = char },
        nil,
        m.kind
    )
    for i = 1, math.floor(m.length * 60) do
        stamp = i / 60
        if i % 8 == 0 then
            movement.hit(char, false, char, id)
        end
        tick(1)
        assert(relative(base).Position.Magnitude < 2)
    end
end
movement.state(char, "idle")
movement.kickOff(char, V(1, 0, 0))
tick(8)
local kicked = relative(base)
tick(22)
assert(kicked.LookVector:Dot(relative(base).LookVector) < 0.99)
print("Paired player poses for 30 skills, uppercut, slam, dodge and get-up verified")
char.Parent = nil
tick(2)
print("Motor6D conversion, ritual ownership, time stop and ragdoll handoff verified")
return true
