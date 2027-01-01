-- Run the actual input router with simulated Roblox signals, including multi-touch.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local lua = require("@lune/luau")
local function event()
    local e = {}
    function e:Connect(fn)
        self.fire = fn
        return {
            Disconnect = function()
                self.fire = nil
            end,
        }
    end
    return e
end
local env = table.clone(r)
local controls = {}
local kinds = r.Enum.UserInputType
local keys = { X = "X", Unknown = "Unknown", E = "E", Q = "Q", R = "R", T = "T", Y = "Y", G = "G", F = "F" }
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
local status, update, ends, hint, confirm, suspend, indicate = hotbar.new(function(x)
    table.insert(controls, x)
end)
assert(#made == 4 and made[1].Name == "Stand" and made[2].Name == "Defesa" and made[3].Name == "M1")
status("idle", "Star Platinum")
assert(#made == 9 and made[5].Name == "Ora Vortex")
indicate("Pressure", 2.5)
update(1)
indicate(nil)
update(1.1)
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
made[5].InputBegan.fire(first)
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
assert(table.concat(controls, ",") == "toggle,punch,press,punch,press,toggle")
print("Hotbar, keyboard, UI exclusion, multitouch, focus verified")
table.clear(controls)
made[9].InputBegan.fire(first)
assert(#controls == 0)
svc.Players.LocalPlayer.Character = {
    GetAttribute = function(_, k)
        if k == "SpecialEnergy" then
            return 100
        end
    end,
}
input.InputBegan.fire({ KeyCode = { Name = "Five" }, UserInputType = kinds.Keyboard }, false)
assert(table.remove(controls) == "G")
for i, k in { "R", "T", "Y", "G" } do
    input.InputBegan.fire({ KeyCode = keys[k], UserInputType = kinds.Keyboard }, false)
    made[5 + i].InputBegan.fire(first)
end
ends.R = 2
update(1.5)
made[6].InputBegan.fire(first)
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
    if name == "Whitesnake" then
        table.clear(controls)
        for j = 4, 0, -1 do
            made[#made - j].InputBegan.fire(first)
        end
        assert(table.concat(controls, ",") == "press,R,T,Y,G")
        local player = svc.Players.LocalPlayer
        local getter = player.Character.GetAttribute
        player.Character.GetAttribute = function(self, k)
            return k == "DiscSeal" and 2 or getter(self, k)
        end
        table.clear(controls)
        update(1.3)
        made[#made - 4].InputBegan.fire(first)
        input.InputBegan.fire(key, false)
        assert(#controls == 0)
        player.Character.GetAttribute = getter
    end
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
table.clear(controls)
local upperKey = { KeyCode = keys.X, UserInputType = kinds.Keyboard }
input.InputBegan.fire(upperKey, false)
update(1.22)
input.InputEnded.fire(upperKey)
assert(made[4].Name == "Uppercut")
made[4].InputBegan.fire(first)
input.InputEnded.fire(second)
update(1.22)
input.InputEnded.fire(first)
update(1.6)
assert(table.concat(controls, ",") == "upper,upper,upper,upper")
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
input.JumpRequest = event()
local travelRoot = { CFrame = r.CFrame.new() }
function character:FindFirstChild()
    return travelRoot
end
env.workspace.CurrentCamera.CFrame = r.CFrame.new()
local travelTime = 1
env.workspace.GetServerTimeNow = function()
    return travelTime
end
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
button.InputBegan.fire(first)
assert(travel[#travel] == "dash" and not button.Activated.fire)
character.DashReadyAt = 2
button.InputBegan.fire(second)
human.MoveDirection = r.Vector3.zero
beat(0.01)
assert(table.concat(travel, ",") == "sprint,dash,walk")
input.InputBegan.fire(ctrl, false)
beat(0.05)
input.WindowFocusReleased.fire()
assert(travel[#travel] == "walk")
table.clear(travel)
character.PursueUntil = 1.29
button.InputBegan.fire(second)
assert(travel[1] == "dash")
character.DashReadyAt, character.PursueUntil = nil, nil
button.InputBegan.fire(first)
for i = 1, 10 do
    env.workspace.CurrentCamera.CFrame = r.CFrame.Angles(0, i * 0.16, 0)
    beat(0.04)
end
assert(travel[2] == "dash" and travel[3] == "steer" and #travel <= 6)
input.JumpRequest.fire()
human.FloorMaterial = r.Enum.Material.Air
travelTime = 1.05
input.JumpRequest.fire()
assert(travel[#travel] ~= "wallJump")
travelTime = 1.22
input.JumpRequest.fire()
assert(travel[#travel] == "wallJump")
human.FloorMaterial = nil
env.workspace.GetServerTimeNow = function()
    return 1
end
print("Keyboard and touch-down dash, camera steering, air follow and wall jump inputs verified")

-- Right shoulder, input handoff and obstruction handling. Use fresh camera
-- transforms to represent the Roblox camera pass each render frame.
keys.LeftShift, keys.RightShift = "LeftShift", "RightShift"
local V, CF = r.Vector3.new, r.CFrame.new
local root = { CFrame = CF(0, 3, 0), Position = V(0, 3, 0) }
function character:FindFirstChild(name)
    return name == "HumanoidRootPart" and root
end
human.Parent, human.AutoRotate = character, true
input.WindowFocused = event()
input.MouseEnabled = true
input.MouseIconEnabled = true
input.MouseBehavior = r.Enum.MouseBehavior.Default
svc.GuiService = { MenuIsOpen = false }
env.RaycastParams = {
    new = function()
        return {}
    end,
}
local distance
function env.workspace:Raycast()
    if distance then
        return { Distance = distance }
    end
end
local chat = false
function input:GetFocusedTextBox()
    return chat and {} or nil
end
local lock = lua.load(fs.readFile("src/client/ShoulderLock.luau"), { environment = env })()
local function frame(mode, actor)
    local cam = { CFrame = CF(0, 4, 12), Focus = CF(0, 4, 0) }
    lock.update(cam, 0.033, mode or "idle", actor)
    return cam.CFrame.Position.X
end
local shift = { KeyCode = keys.LeftShift }
assert(button.Name == "ShiftLock")
input.InputBegan.fire(shift, true)
assert(frame() == 0 and not lock.active)
touch = false
input.InputBegan.fire(shift, false)
assert(frame() > 0 and lock.active and not human.AutoRotate)
assert(input.MouseBehavior == r.Enum.MouseBehavior.LockCenter and not input.MouseIconEnabled)
for i = 1, 20 do
    frame()
end
assert(math.abs(frame() - 1.88) < 0.01)
distance = 0.56
assert(math.abs(frame() - 0.22) < 0.01)
distance = nil
root.CFrame = CF(0, 3, 0) * r.CFrame.Angles(0, 1, 0)
local angle = root.CFrame
character.FacingLocked = true
frame()
assert(angle == root.CFrame)
character.FacingLocked = false
for i = 1, 9 do
    frame()
end
assert(root.CFrame.LookVector.Z < -0.999)
chat = true
assert(frame() == 0 and not lock.active and human.AutoRotate and input.MouseIconEnabled)
chat = false
assert(frame() > 0)
assert(frame("skill", { cast = { id = "Beatdown", target = character } }) == 0)
assert(frame("skill", { cast = { id = "Roller" } }) == 0 and frame("awakening") == 0)
assert(frame() > 0)
input.WindowFocusReleased.fire()
assert(frame() == 0 and input.MouseBehavior == r.Enum.MouseBehavior.Default)
input.WindowFocused.fire()
assert(frame() > 0)
input.InputBegan.fire(shift, false)
assert(frame() >= 0 and not lock.active and input.MouseIconEnabled)
touch = true
button.Activated.fire()
assert(frame() > 0 and lock.active and input.MouseIconEnabled)
local foeRoot = { Position = V(1.7, 3, -6) }
local foe = {
    Parent = true,
    FindFirstChild = function()
        return foeRoot
    end,
    FindFirstChildOfClass = function()
        return { Health = 90 }
    end,
    GetAttribute = function() end,
}
lock.surfaces = {}
lock.contact(foe)
local cam = { CFrame = CF(0, 3, 12) }
assert(lock.target(cam, root) == foeRoot)
distance = 2
assert(not lock.target(cam, root))
distance = nil
foeRoot.Position = V(0, 3, 6)
assert(not lock.target(cam, root))
foeRoot.Position = V(0, 3, -6)
touch = false
assert(not lock.target(cam, root))
touch = true
env.workspace.GetServerTimeNow = function()
    return 1.65
end
assert(not lock.target(cam, root))
env.workspace.GetServerTimeNow = function()
    return 1
end
svc.Players.LocalPlayer.CharacterRemoving.fire()
assert(not lock.active and human.AutoRotate)
print("Touch aim assist rejects blocked, rear, expired and mouse targets")
print("Shift Lock, shoulder obstruction, focus, mobile, cinematics and respawn verified")

-- The real dialogue on a simulated phone. Walk away mid-line, try each
-- branch, close by button, take damage, and reopen using the keyboard.
local uiNodes = {}
env.Instance.new = function(class)
    local obj = new(class)
    table.insert(uiNodes, obj)
    return obj
end
for _, name in { "One", "Two", "Return", "Backspace", "ButtonX", "ButtonY" } do
    keys[name] = name
end
local prompt = { Enabled = true, Triggered = event(), ObjectText = "Hindraa3", MaxActivationDistance = 11 }
local anchor = {
    Position = root.Position,
    WaitForChild = function()
        return prompt
    end,
}
function env.workspace:WaitForChild()
    return {
        WaitForChild = function()
            return anchor
        end,
    }
end
local setup = lua.load(fs.readFile("src/client/WitnessDialog.luau"), { environment = env })()
local paused
setup(lock, function(active)
    suspend(active)
    paused = active
end)
local nodes = {}
for _, n in uiNodes do
    if n.Name then
        nodes[n.Name] = n
    end
end
local function talk()
    if input.TouchEnabled then
        svc.RunService.Heartbeat.fire(0.12)
        assert(nodes.Talk.Visible)
        nodes.Talk.Activated.fire()
        assert(not nodes.Talk.Visible)
    else
        prompt.Triggered.fire(svc.Players.LocalPlayer)
    end
    assert(paused and nodes.CliffConversation.Enabled and lock.talking and not prompt.Enabled)
    assert(nodes.Line.Text:find("pastor") and nodes.Line.Text:find("CDs"))
    assert(frame() == 0 and not lock.active)
end
local function closed()
    assert(not paused and not nodes.CliffConversation.Enabled and prompt.Enabled and not lock.talking)
end
prompt.Triggered.fire({})
assert(not nodes.CliffConversation.Enabled)
talk()
local before = #controls
tap(550, 240, false)
assert(#controls == before)
local reply, alternate = nodes.Reply1.Activated.fire, nodes.Reply2.Activated.fire
reply()
assert(nodes.Line.Text:find("parede") and not nodes.Reply2.Visible)
reply()
alternate()
assert(nodes.Line.Text:find("pinheiros"))
reply()
assert(nodes.Line.Text:find("jantar"))
reply()
assert(nodes.Line.Text:find("torneira"))
reply()
closed()
assert(frame() > 0)
talk()
root.Position += V(0, 0, 18)
svc.RunService.Heartbeat.fire()
closed()
svc.RunService.Heartbeat.fire(0.12)
assert(not nodes.Talk.Visible)
root.Position = anchor.Position
talk()
character.Staggered = true
svc.RunService.Heartbeat.fire()
closed()
character.Staggered = nil
talk()
nodes.Close.Activated.fire()
closed()
input.TouchEnabled = false
talk()
input.InputBegan.fire({ KeyCode = keys.Two }, false)
assert(nodes.Line.Text:find("prateados"))
input.InputBegan.fire({ KeyCode = keys.One }, false)
assert(nodes.Line.Text:find("jantar"))
input.InputBegan.fire({ KeyCode = keys.Backspace }, false)
closed()
talk()
svc.Players.LocalPlayer.CharacterRemoving.fire()
closed()
print("Witness replies, keyboard, distance, combat interruption, Shift Lock and respawn verified")
local answer = {}
local askFruit = lua.load(fs.readFile("src/client/FruitDialog.luau"), { environment = env })()(
    {
        FireServer = function(_, command, token)
            table.insert(answer, command .. token)
        end,
    },
    lock,
    function(value)
        paused = value
    end
)
local consume, cancel
for _, node in uiNodes do
    if node.Text == "Remover Stand" then
        consume = node
    end
    if node.Text == "Cancelar" then
        cancel = node
    end
end
input.TouchEnabled = true
askFruit(character, 11, "The World", root.Position)
assert(lock.talking and paused and #answer == 0)
cancel.Activated.fire()
assert(not paused and not lock.talking)
askFruit(character, 12, "The World", root.Position)
consume.Activated.fire()
consume.Activated.fire()
askFruit(character, 13, "The World", root.Position + V(14, 0, 0))
svc.RunService.Heartbeat.fire()
assert(table.concat(answer, ",") == "decline11,eat12,decline13")
assert(not paused and not lock.talking)
print("Rokakaka mobile confirmation, double taps and distance verified")
