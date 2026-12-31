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
                PivotTo = function() end,
                FindFirstChildOfClass = function()
                    return { Health = 200 }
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
                assert(a == 1 and b == 5)
                draws += 1
                return 5
            end,
        }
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
env.script = { Parent = { Arena = lua.load(fs.readFile("src/server/Arena.luau"), { environment = env })() } }
lua.load(fs.readFile("src/server/Stand.server.luau"), { environment = env })()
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
assert(caster.root.Anchored and draws == 1 and announced == "King Crimson")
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
tick(1.84)
input("release")
tick(1.92)
tick(2.18)
assert(math.abs(target.hum.Health - 83.85) < 0.001)
assert(
    rear.hum.Health == 100 and side.hum.Health == 100 and far.hum.Health == 100 and caster.hum.Health == 100
)
tick(3)
input("punch")
caster.hum.Health = 0
tick(3.25)
assert(math.abs(target.hum.Health - 83.85) < 0.001)
print("Server damage, directional bounds, deduplication and death verified")
