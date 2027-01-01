local fs = require("@lune/fs")
local lua = require("@lune/luau")
local r = require("@lune/roblox")
local Flow = require("../src/shared/Flow")
local function event()
    return {
        Connect = function(self, fn)
            self.fire = fn
        end,
    }
end
local clock = 0
local draws = 0
local scene = {
    Raycast = function()
        return nil
    end,
    StandArrow = {
        Position = r.Vector3.new(1, 0.25, -6),
        Pickup = {
            MaxActivationDistance = 8,
            Triggered = event(),
        },
    },
    GetServerTimeNow = function()
        return clock
    end,
}
local owner = {}
local function character(x, z)
    local cf = r.CFrame.new(x, 3, z)
    local hum = {
        ChangeState = function() end,
        Health = 100,
        WalkSpeed = 16,
        JumpPower = 50,
        JumpHeight = 7,
        AutoRotate = true,
        TakeDamage = function(self, n)
            self.Health -= n
        end,
    }
    local char = {
        GetDescendants = function()
            return {}
        end,
        root = {
            CanSetNetworkOwnership = function()
                return false
            end,
            Parent = true,
            Anchored = false,
            AssemblyMass = 12,
            AssemblyLinearVelocity = r.Vector3.zero,
            CFrame = cf,
            Position = cf.Position,
        },
        hum = hum,
    }
    function char:SetAttribute(k, v)
        self[k] = v
    end
    function char:GetAttribute(k)
        return self[k]
    end
    function char:FindFirstChildOfClass()
        return self.hum
    end
    function char:FindFirstChild()
        return self.root
    end
    function char:FindFirstAncestorOfClass()
        return self
    end
    owner[char] = { Character = char }
    return char
end
local caster = character(0, 0)
local target = character(0, -5)
local side = character(4, -2)
local rear = character(0, 1)
local far = character(0, -12)
local function emit() end
local announced
local remote = { OnServerEvent = event(), FireClient = emit }
function remote:FireAllClients(action, char, phase, b, c, d, kind)
    if action == "state" and phase == "awakening" then
        assert(char == caster and not announced)
        announced = kind
    elseif action == "hit" then
        assert(char == caster and c == announced)
    end
end
function scene:GetPartBoundsInBox(cf, size, params)
    assert(params.FilterDescendantsInstances[1] == caster and cf.Position.Z < 0 and size.Z > 6)
    return { target, target, target, side, rear, far }
end
local heartbeat = event()
local players = {
    PlayerRemoving = event(),
    GetPlayers = function()
        return { owner[caster], owner[side], owner[rear], owner[far], owner[target] }
    end,
    GetPlayerFromCharacter = function(_, c)
        return owner[c]
    end,
}
function players:CreateHumanoidModelFromDescriptionAsync(_, rig)
    assert(rig == r.Enum.HumanoidRigType.R6)
    self.rig = {
        Clone = function()
            return {
                Humanoid = {},
                AddTag = emit,
                PivotTo = function() end,
                FindFirstChildOfClass = function()
                    return { Health = 200, MoveTo = emit }
                end,
                FindFirstChild = function()
                    return {
                        CanSetNetworkOwnership = function()
                            return false
                        end,
                        Parent = true,
                        Position = r.Vector3.new(105, 3, 35),
                    }
                end,
                GetAttribute = function() end,
                SetAttribute = function() end,
            }
        end,
    }
    return self.rig
end
local svc = {
    Players = players,
    StarterPlayer = {},
    RunService = { Heartbeat = heartbeat },
    ReplicatedStorage = { Combat = remote, Stands = { Flow = Flow, Moves = require("../src/shared/Moves") } },
}
local env = table.clone(r)
env.Random = {
    new = function()
        return {
            NextInteger = function(_, a, b)
                assert(a == 1 and b == 6)
                draws += 1
                return 1
            end,
        }
    end,
}
local map = {}
svc.ReplicatedStorage.Stands.Landscape = {
    build = function(world, decor)
        assert(world == scene and not decor)
        return map
    end,
}
env.game = {
    GetService = function(_, k)
        return svc[k]
    end,
}
env.workspace = scene
env.require = function(m)
    return m
end
env.Instance = {
    new = function()
        return { Destroy = emit }
    end,
}
env.OverlapParams = {
    new = function()
        return {}
    end,
}
env.Enum = setmetatable(
    { RaycastFilterType = { Exclude = "exclude" }, AssetTypeVerification = { Always = "always" } },
    {
        __index = function(_, k)
            return r.Enum[k]
        end,
    }
)
env.task = { spawn = function() end }
env.RaycastParams = {
    new = function()
        return {}
    end,
}
env.script = { Parent = {} }
env.script.Parent.Fates = lua.load(fs.readFile("src/server/Fates.luau"), { environment = env })()
env.script.Parent.Links = lua.load(fs.readFile("src/server/Links.luau"), { environment = env })()
env.script.Parent.Duels = lua.load(fs.readFile("src/server/Duels.luau"), { environment = env })()
env.script.Parent.Chains = lua.load(fs.readFile("src/server/Chains.luau"), { environment = env })()
env.script.Parent.Mobility = lua.load(fs.readFile("src/server/Mobility.luau"), { environment = env })()
env.script.Parent.Discs = lua.load(fs.readFile("src/server/Discs.luau"), { environment = env })()
env.script.Parent.Arena = lua.load(fs.readFile("src/server/Arena.luau"), { environment = env })()
for _, module in { "Breakables", "Practice", "Finds" } do
    env.script.Parent[module] =
        lua.load(fs.readFile("src/server/" .. module .. ".luau"), { environment = env })()
end
local adapter =
    lua.load(fs.readFile("src/server/Stand.server.luau") .. "\nreturn io", { environment = env })()
assert(
    players.CharacterAutoLoads
        and players.rig.Parent == svc.ReplicatedStorage
        and players.rig.Name == "StandRig"
)
local function input(cmd)
    remote.OnServerEvent.fire(owner[caster], cmd)
end
local function tick(t)
    clock = t
    heartbeat.fire()
end
input("toggle")
input("use")
input("punch")
assert(draws == 0 and target.hum.Health == 100)
local prompt = scene.StandArrow.Pickup.Triggered
caster.root.Position = r.Vector3.new(0, 3, -60)
prompt.fire(owner[caster])
input("use")
assert(draws == 0)
caster.root.Position = caster.root.CFrame.Position
prompt.fire(owner[caster])
prompt.fire(owner[caster])
input("use")
input("use")
assert(caster.root.Anchored and draws == 1 and announced == "Star Platinum")
input("punch")
tick(2.1)
assert(target.hum.Health == 100)
tick(4.7)
assert(not caster.root.Anchored)
prompt.fire(owner[caster])
input("use")
assert(draws == 1)
tick = function(t)
    clock = t + 5
    heartbeat.fire()
end
tick(1)
input("punch")
tick(1.14)
assert(target.hum.Health == 100)
tick(1.17)
assert(target.hum.Health == 95)
tick(1.6)
input("press")
for i = 1, 87 do
    tick(1.6 + i * 0.02)
end
assert(math.abs(target.hum.Health - 76.95) < 0.001)
assert(rear.hum.Health == 100 and side.hum.Health == 100 and caster.hum.Health == 100)
-- At 12 studs, without a floor for the pull, only the gust and end wave reach.
assert(math.abs(far.hum.Health - 93.15) < 0.001)
tick(4)
side.root.Position = r.Vector3.new(201, -12, 91)
tick(4.01)
assert(side.root.CFrame.Position == r.Vector3.new(0, 4, 10))
side.root.Position = side.root.CFrame.Position
input("punch")
caster.hum.Health = 0
tick(4.25)
assert(math.abs(target.hum.Health - 76.95) < 0.001)
print("Server damage, directional bounds, deduplication and death verified")
-- Exercise real collision parts, per-column damage and safe reassembly.
local walls = lua.load(fs.readFile("src/server/Breakables.luau"), { environment = table.clone(r) })()
local f = r.Instance.new("Folder")
local calls = 0
local panels = walls.new(f, function(event)
    assert(event == "shatter")
    calls += 1
end)
assert(#panels.folder:GetChildren() == 60)
local brick = panels.folder:GetChildren()[10]
local pos = brick.CFrame.Position
local crash = { Instance = brick, Position = pos, Normal = r.Vector3.new(0, 0, 1) }
assert(panels:breakAt(crash, 1))
assert(not brick.CanCollide and not brick.CanQuery and brick.Transparency == 1)
assert(not panels:breakAt(crash, 2) and calls == 1)
panels:repair(9, {})
assert(not brick.CanCollide)
panels:repair(11, { { root = { Position = pos } } })
assert(not brick.CanCollide)
panels:repair(12, {})
for _, part in panels.folder:GetChildren() do
    assert(part.Transparency == 0 and part.CanQuery and part.CanCollide)
end
assert(not next(panels.missing))
local rebuilt = 0
panels.fx = function(id)
    if id == "rebuild" then
        rebuilt += 1
    end
end
assert(panels:breakAt(crash, 15))
local focus = panels:aim(pos + r.Vector3.new(0, 0, 12), r.Vector3.new(0, 0, -1))
assert(focus and not panels:aim(pos + r.Vector3.new(0, 0, 12), r.Vector3.new(0, 0, 1)))
assert(not panels:restore(focus, 16, { { root = { Position = pos } } }) and not brick.CanCollide)
assert(panels:restore(focus, 16.1, {}) and brick.CanCollide and rebuilt == 1)
print("Breakable walls, duplicate impacts, targeted rebuild and delayed repair around players verified")

-- Real R6 constraints with a small Humanoid stub (no physics solver in Lune).
local tree = r.Instance.new("Model")
local torso = r.Instance.new("Part")
torso.Name, torso.Parent = "Torso", tree
local motors = {}
for _, name in { "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip", "Neck" } do
    local limb = r.Instance.new("Part")
    limb.Parent, limb.CanCollide = tree, false
    local j = r.Instance.new("Motor6D")
    j.Name, j.Part0, j.Part1, j.Enabled, j.Parent = name, torso, limb, true, torso
    j.C0, j.C1 = r.CFrame.new(), r.CFrame.new()
    table.insert(motors, j)
end
local liveEnv = table.clone(r)
liveEnv.io = adapter
local scriptBody = fs.readFile("src/server/Stand.server.luau")
local rigAdapter = lua.load(
    scriptBody:sub(
        scriptBody:find("function io.ragdoll", 1, true),
        scriptBody:find("local finds", 1, true) - 1
    ) .. "return io.ragdoll",
    { environment = liveEnv }
)()
local dummyState = { h = target.hum, root = target.root, char = tree, down = 1 }
dummyState.h.PlatformStand = false
local initial = #tree:GetDescendants()
local craters = 0
local groundY, groundNormal = 0, r.Vector3.yAxis
adapter.wall = function(p, d)
    if d.Y <= -3 then
        return { Position = r.Vector3.new(p.X, groundY, p.Z), Normal = groundNormal }
    end
end
adapter.fx = function(key, point, _, slam, normal)
    if key == "crater" then
        assert(slam and math.abs(point.Y - groundY) < 0.001 and normal == groundNormal)
        craters += 1
    end
end
for i = 1, 20 do
    groundY = ({ 0, 29.32, 106, 168 })[1 + i % 4]
    groundNormal = if groundY == 106 then r.Vector3.new(-0.5, 1, 0).Unit else r.Vector3.yAxis
    dummyState.root.Position = r.Vector3.new(0, groundY + 3, 0)
    rigAdapter(dummyState, true)
    rigAdapter(dummyState, true)
    assert(dummyState.h.PlatformStand and #tree:GetDescendants() == initial + 16)
    assert(motors[5].Enabled and not motors[1].Enabled and motors[1].Part1.CanCollide)
    adapter.push(dummyState, r.Vector3.new(0, -56, -9))
    assert(dummyState.root.AssemblyAngularVelocity.Magnitude > 0)
    dummyState.crash = { pos = dummyState.root.Position, id = "Slam" }
    adapter.crash(dummyState, i)
    adapter.crash(dummyState, i + 0.05)
    assert(craters == i)
    rigAdapter(dummyState, false)
    assert(dummyState.root.AssemblyAngularVelocity.Magnitude == 0 and not dummyState.h.PlatformStand)
    assert(#tree:GetDescendants() == initial and motors[1].Enabled and not motors[1].Part1.CanCollide)
end
print("20 R6 ragdolls, joint restoration, impulses and one landing event per slam verified")

local hits = 0
adapter.wall = function(p, d)
    if d.Z < 0 then
        return { Position = p + r.Vector3.new(0, 0, -1.08), Normal = r.Vector3.new(0, 0, 1) }
    end
end
adapter.fx = function(name)
    if name == "rebound" then
        hits += 1
    end
end
dummyState.crash = { pos = dummyState.root.Position, id = "Breaker" }
adapter.push(dummyState, r.Vector3.new(3, 21, -55))
assert(adapter.crash(dummyState, 30))
local v = dummyState.root.AssemblyLinearVelocity
assert(hits == 1 and v.Z > 0 and v.Z <= 24 and v.Y <= 19)
adapter.push(dummyState, r.Vector3.new(0, 0, -55))
assert(not adapter.crash(dummyState, 30.05))
assert(hits == 1)
adapter.wall = function()
    return nil
end
adapter.dash(dummyState, r.Vector3.xAxis)
adapter.coast(dummyState, 0.37)
local fast = dummyState.dashMotor.PlaneVelocity.Magnitude
adapter.coast(dummyState, 0.97)
assert(fast > 50 and fast < 64 and dummyState.dashMotor.PlaneVelocity.Magnitude < 20)
local motor = dummyState.dashMotor
local turn = r.Vector3.new(1, 0, -1).Unit
dummyState.steering = { heading = turn }
adapter.coast(dummyState, 0.42)
assert(
    dummyState.dashMotor == motor
        and motor.PlaneVelocity.Y < 0
        and motor.PlaneVelocity.X > 0
        and motor.PlaneVelocity.Magnitude <= 62.01
)
adapter.wall = function(_, dir)
    assert(dir.Unit:Dot(turn) > 0.999)
    return { Distance = 1.19 }
end
adapter.coast(dummyState, 0.52)
assert(motor.PlaneVelocity.Magnitude == 0)
dummyState.steering = nil
adapter.dash(dummyState, nil)
assert(not dummyState.dashMotor and not dummyState.dashMount)
print("Single wall rebound, capped impulse and tapered dash verified")
