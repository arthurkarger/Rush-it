-- Run the actual input router with simulated Roblox signals, including multi-touch.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local lua = require("@lune/luau")
local function event()
    local e = {}
    function e:Connect(fn)
        self.fire = fn
    end
    return e
end
local env = table.clone(r)
local controls = {}
local kinds = r.Enum.UserInputType
local keys = { Unknown = "Unknown", E = "E", Q = "Q", R = "R", T = "T", Y = "Y", G = "G", F = "F" }
local made = {}
env.Enum = setmetatable({ KeyCode = keys }, {
    __index = function(_, k)
        return r.Enum[k]
    end,
})
local input = {
    KeyboardEnabled = true,
    TouchEnabled = true,
    InputBegan = event(),
    InputEnded = event(),
    WindowFocusReleased = event(),
    TouchTapInWorld = event(),
    GetFocusedTextBox = function()
        return nil
    end,
}
local function new(class)
    local o = {
        InputBegan = event(),
        Activated = event(),
        GetPropertyChangedSignal = event,
        AbsolutePosition = r.Vector2.new(400, 500),
        AbsoluteSize = r.Vector2.new(200, 94),
    }
    function o:Destroy()
        self.Parent = nil
    end
    if class == "TextButton" then
        table.insert(made, o)
    end
    return o
end
local svc = {
    UserInputService = input,
    ReplicatedStorage = {
        Stands = { Flow = require("../src/shared/Flow"), Moves = require("../src/shared/Moves") },
    },
    Players = { LocalPlayer = {
        WaitForChild = function()
            return {}
        end,
    } },
    TweenService = {
        Create = function()
            return { Play = function() end }
        end,
    },
}
env.game = {
    GetService = function(_, service)
        return svc[service]
    end,
}
env.workspace = {
    GetServerTimeNow = function()
        return 1
    end,
    CurrentCamera = { ViewportSize = r.Vector2.new(1000, 600) },
}
env.Instance = { new = new }
env.TweenInfo = {
    new = function()
        return {}
    end,
}
env.task = { spawn = function() end }
env.script = { Parent = {} }
env.require = function(m)
    if m then
        return m
    end
    return function() end
end
local hotbar = lua.load(fs.readFile("src/client/Hotbar.luau"), { environment = env })()
local status, update, ends, hint, confirm = hotbar.new(function(x)
    table.insert(controls, x)
end)
assert(#made == 3 and made[1].Name == "Stand" and made[2].Name == "Defesa" and made[3].Name == "M1")
status("idle", "Star Platinum")
assert(#made == 8 and made[4].Name == "Ora Barrage")
local function tap(x, y, blocked)
    input.TouchTapInWorld.fire(r.Vector2.new(x, y), blocked)
end
tap(120, 520, false)
tap(967, 557, false)
tap(455, 515, false)
tap(600, 120, true)
assert(#controls == 0)
made[1].Activated.fire()
tap(550, 240, false)
local first = { UserInputType = kinds.Touch, KeyCode = keys.Unknown }
local second = { UserInputType = kinds.Touch, KeyCode = keys.Unknown }
made[4].InputBegan.fire(first)
input.InputEnded.fire(second)
assert(#controls == 3)
input.InputEnded.fire(first)
local mouse = { UserInputType = kinds.MouseButton1, Position = r.Vector3.new(333, 300, 0) }
local key = { KeyCode = keys.E, UserInputType = kinds.Keyboard }
input.InputBegan.fire(mouse, true)
input.InputBegan.fire(mouse, false)
input.InputEnded.fire(mouse)
input.InputBegan.fire(key, false)
input.WindowFocusReleased.fire()
input.InputEnded.fire(key)
input.InputBegan.fire({ KeyCode = keys.Q }, false)
assert(table.concat(controls, ",") == "toggle,punch,press,release,punch,press,release,toggle")
print("Hotbar, keyboard, UI exclusion, multitouch, focus verified")
table.clear(controls)
for i, k in { "R", "T", "Y", "G" } do
    input.InputBegan.fire({ KeyCode = keys[k], UserInputType = kinds.Keyboard }, false)
    made[4 + i].InputBegan.fire(first)
end
ends.R = 2
update(1.5)
made[5].InputBegan.fire(first)
local block = { KeyCode = keys.F, UserInputType = kinds.Keyboard }
input.InputBegan.fire(block, false)
input.InputEnded.fire(block)
made[2].InputBegan.fire(first)
input.InputEnded.fire(second)
input.WindowFocusReleased.fire()
assert(table.concat(controls, ",") == "R,R,T,T,Y,Y,G,G,block,unblock,block,unblock")
for name, set in svc.ReplicatedStorage.Stands.Moves.sets do
    status("empty")
    assert(not next(ends))
    status("idle", name)
    assert(made[#made].Name == set.G.title)
end
table.clear(controls)
made[3].InputBegan.fire(first)
input.InputEnded.fire(second)
update(1.19)
input.InputEnded.fire(first)
update(1.6)
input.InputBegan.fire(mouse, false)
update(1.21)
input.WindowFocusReleased.fire()
update(1.6)
assert(table.concat(controls, ",") == "punch,punch,punch,punch")
confirm({}, 11, true)
status("empty")
assert(not made[3].Visible)
print("Touch and mouse hold, multi-touch release and loss of focus verified")
print("All skill shortcuts, cooldown, guard release and respawns verified")

-- Movement is independent of unlocking a Stand. Keyboard release, focus loss
-- and the touch threshold must all end the sprint lease.
local travel = {}
local oldNew = env.Instance.new
local button
env.Instance.new = function(class)
    local o = oldNew(class)
    if class == "TextButton" then
        button = o
    end
    return o
end
local character = { Parent = true }
local human = { Health = 100, MoveDirection = r.Vector3.new(1, 0, 0) }
function character:FindFirstChildOfClass()
    return human
end
function character:GetAttribute(k)
    return self[k]
end
svc.Players.LocalPlayer.Character = character
svc.Players.LocalPlayer.CharacterRemoving = event()
svc.RunService = { Heartbeat = event() }
input.TextBoxFocused = event()
local touch = false
function input:GetLastInputType()
    return touch and kinds.Touch or kinds.Keyboard
end
for _, name in { "LeftControl", "RightControl", "ButtonL3", "ButtonB", "C" } do
    keys[name] = name
end
local install = lua.load(fs.readFile("src/client/TravelInput.luau"), { environment = env })()
install({
    FireServer = function(_, name, vector)
        if name == "dash" then
            assert(vector == human.MoveDirection)
        end
        table.insert(travel, name)
    end,
})
local beat = svc.RunService.Heartbeat.fire
local ctrl = { KeyCode = keys.LeftControl }
input.InputBegan.fire(ctrl, true)
beat(0.05)
assert(#travel == 0)
input.InputBegan.fire(ctrl, false)
beat(0.05)
beat(0.9)
input.InputEnded.fire(ctrl)
beat(0.05)
input.InputBegan.fire({ KeyCode = keys.C }, false)
assert(table.concat(travel, ",") == "sprint,sprint,walk,dash")
touch = true
table.clear(travel)
beat(0.16)
assert(#travel == 0)
beat(0.18)
button.Activated.fire()
character.DashReadyAt = 2
button.Activated.fire()
human.MoveDirection = r.Vector3.zero
beat(0.01)
assert(table.concat(travel, ",") == "sprint,dash,walk")
input.InputBegan.fire(ctrl, false)
beat(0.05)
input.WindowFocusReleased.fire()
assert(travel[#travel] == "walk")
print("Keyboard and mobile sprint, focus and dash inputs verified")
