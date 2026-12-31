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
local keys = { Unknown = "Unknown", E = "E", Q = "Q" }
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
    if class == "TextButton" then
        table.insert(made, o)
    end
    return o
end
local svc = {
    UserInputService = input,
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
env.workspace = { CurrentCamera = { ViewportSize = r.Vector2.new(1000, 600) } }
env.Instance = { new = new }
env.TweenInfo = {
    new = function()
        return {}
    end,
}
env.task = { spawn = function() end }
env.script = { Parent = {} }
env.require = function()
    return function() end
end
local hotbar = lua.load(fs.readFile("src/client/Hotbar.luau"), { environment = env })()
local status = hotbar.new(function(x)
    table.insert(controls, x)
end)
assert(#made == 2 and made[1].Name == "Stand" and made[2].Name == "Barragem")
status("idle")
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
made[2].InputBegan.fire(first)
input.InputEnded.fire(second)
assert(#controls == 3)
input.InputEnded.fire(first)
local mouse = { UserInputType = kinds.MouseButton1, Position = r.Vector3.new(333, 300, 0) }
local key = { KeyCode = keys.E, UserInputType = kinds.Keyboard }
input.InputBegan.fire(mouse, true)
input.InputBegan.fire(mouse, false)
input.InputBegan.fire(key, false)
input.WindowFocusReleased.fire()
input.InputEnded.fire(key)
input.InputBegan.fire({ KeyCode = keys.Q }, false)
assert(table.concat(controls, ",") == "toggle,punch,press,release,punch,press,release,toggle")
print("Hotbar, keyboard, UI exclusion, multitouch, focus verified")
