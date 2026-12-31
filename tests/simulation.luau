local r = require("@lune/roblox")
local fs = require("@lune/fs")
local lua = require("@lune/luau")
local Flow = require("../src/shared/Flow")
local clips = require("../src/client/Clips")
local V, CF = r.Vector3.new, r.CFrame.new
local function loadMod(name, overrides)
    local env = table.clone(r)
    for k, v in overrides do
        env[k] = v
    end
    return lua.load(fs.readFile("src/client/" .. name .. ".luau"), { environment = env, debugName = name })()
end
local Motion = loadMod("Motion", {
    game = {
        GetService = function()
            return { Stands = { Flow = Flow } }
        end,
    },
    script = { Parent = { Clips = clips } },
    require = function(m)
        return m
    end,
})
local function nohit()
    error("unexpected contact")
end
local function ready()
    local s = Flow.new()
    Flow.input(s, "punch", 0)
    Flow.input(s, "press", 0)
    assert(s.mode == "empty")
    assert(Flow.take(s, -7))
    assert(Flow.use(s, -6, {
        NextInteger = function()
            return 1
        end,
    }))
    assert(s.kind == "Star Platinum")
    Flow.advance(s, -1.3, nohit)
    Flow.input(s, "toggle", -1.2)
    Flow.advance(s, -0.7, nohit)
    assert(s.mode == "off")
    Flow.input(s, "toggle", 0)
    Flow.input(s, "press", 0.1)
    assert(s.mode == "show")
    Flow.advance(s, 0.6, nohit)
    assert(s.mode == "idle")
    return s
end
for _, fps in { 24, 30, 60, 120 } do
    local s = ready()
    local n, damage, finish = 0, 0, 0
    local function strike(d, heavy)
        n += 1
        damage += d
        if heavy then
            finish += 1
        end
    end
    Flow.input(s, "punch", 1)
    for i = 1, 3 * fps do
        local t = 1 + i / fps
        if s.mode == "jab" and t - s.start > 0.255 then
            Flow.input(s, "punch", t)
        end
        Flow.advance(s, t, strike)
    end
    assert(n == 4 and damage == 27 and finish == 1 and s.mode == "idle")
    Flow.input(s, "punch", 5)
    assert(s.combo == 1)
    Flow.input(s, "toggle", 5.02)
    Flow.advance(s, 6, nohit)
    assert(s.mode == "off")
    s = ready()
    n, damage, finish = 0, 0, 0
    Flow.input(s, "press", 1)
    for i = 1, 3 * fps do
        local t = 1 + i / fps
        Flow.advance(s, t, strike)
        if t >= 2 then
            Flow.input(s, "release", t)
        end
    end
    assert(n == 11 and finish == 1 and s.mode == "idle")
    print("Combo, cancellation, barrage release", fps, n, "contacts")
end
local s = ready()
Flow.input(s, "press", 1)
Flow.input(s, "release", 1.005)
local taps = 0
for i = 1, 80 do
    Flow.advance(s, 1 + i / 60, function()
        taps += 1
    end)
end
assert(taps == 2 and s.mode == "idle")
for name, frames in clips do
    for _, frame in frames do
        assert(#frame == 21, name)
    end
end
for combo = 1, 4 do
    local item = { mode = "jab", combo = combo }
    local t = Flow.contact[combo]
    local p = Motion.solve(item, t, t, CF(), 1 / 60)
    local wrist = p[combo % 2 == 1 and "Right Arm" or "Left Arm"] * V(0, -1, 0)
    print("Contact", combo, wrist)
    assert(wrist.Z < -4.7 and wrist.Z > -7 and math.abs(wrist.X) < 2.1 and math.abs(wrist.Y) < 2.8)
end
local idle = Motion.solve({ mode = "idle" }, 2, 2, CF(), 1 / 60)
assert(idle.Torso.Position.X > 1.5 and idle.Torso.Position.Z > 1)
local counts = {}
local function fake(kind)
    counts[kind] = (counts[kind] or 0) + 1
    local o = { ClassName = kind }
    function o:PivotTo(cf)
        self.pivot = cf
    end
    function o:Destroy()
        self.Parent = nil
    end
    function o:Clear() end
    function o:ClearAllChildren() end
    function o:Clone()
        return fake(self.ClassName)
    end
    function o:Emit(n)
        assert(n > 0)
    end
    return o
end
local service = { TouchEnabled = false, AddItem = function() end }
function service:Create(obj, _, props)
    return {
        Play = function()
            for k, v in props do
                obj[k] = v
            end
        end,
    }
end
local env = {
    Instance = { new = fake },
    game = {
        GetService = function()
            return service
        end,
    },
    workspace = {},
    TweenInfo = { new = function() end },
}
local draw = loadMod("Emblems", env)
draw({}, 1)
draw({}, 2)
assert(counts.Frame >= 138)
local atlas = require("../src/client/Reliefs")
env.script = { Parent = { Reliefs = atlas } }
env.require = function(m)
    return m
end
local Sculpt = loadMod("Sculpt", env)
env.script.Parent.Sculpt = Sculpt
for _, lite in { false, true } do
    service.TouchEnabled = lite
    local FX = loadMod("Effects", env)
    local item = { parts = {}, model = {}, kind = if lite then "The World" else "Star Platinum" }
    Sculpt.attach(item)
    assert(#item.segments.Head.blocks == #atlas[item.kind].Head and #item.segments.Head.blocks > 30)
    FX.gather(CF())
    FX.burst(CF(), item.kind)
    FX.bind(item)
    FX.summon(CF(), false, item.kind)
    for _, phase in { "awakening", "show", "idle", "jab", "rush", "finish", "hide" } do
        item.mode = phase
        item.entry, item.blend = item.travel, item.pose
        item.combo = 1
        for j = 0, if phase == "awakening" then 279 else 50 do
            local t = j / 60
            local p, a = Motion.solve(item, t, 2 + t, CF(0, 3, -t), 1 / 60)
            assert(a >= 0 and a <= 1)
            for _, c in p do
                assert(c.Position.Magnitude < 24 and c.LookVector.Magnitude > 0.99)
            end
            Sculpt.paint(item, p, a, 2 + t)
            if phase == "awakening" and t < 2.3 then
                assert(a == 0)
            end
            if phase == "awakening" and t > 3.3 then
                assert(a == 1)
            end
            FX.animate(item, t, 2 + t, a)
            for _, ghost in item.copies do
                if ghost.arm.CFrame then
                    assert(ghost.arm.CFrame.Position.Magnitude < 20)
                end
            end
        end
    end
    FX.contact(CF(), false, true)
    FX.contact(CF(), true, false)
    FX.hit(V(0, 1, 0), true)
    FX.summon(CF(), true)
    assert(not item.echoing)
    print("Pose and draw loop", #item.copies, "arm echoes")
end
-- A long hold does not silently expire. Release or loss of focus yields one finisher.
for _, disconnect in { true, false } do
    local state = ready()
    local regular, heavy = 0, 0
    Flow.input(state, "press", 1)
    local function contact(_, finisher)
        if finisher then
            heavy += 1
        else
            regular += 1
        end
    end
    for i = 1, 300 do
        local t = 1 + i / 60
        Flow.advance(state, t, contact)
        if i % 30 == 0 then
            Flow.input(state, "held", t)
        end
    end
    assert(state.mode == "rush" and regular == 58 and heavy == 0)
    if not disconnect then
        Flow.input(state, "release", 6)
    end
    for i = 1, 180 do
        Flow.advance(state, 6 + i / 60, contact)
    end
    assert(state.mode == "idle" and heavy == 1)
    print("Held barrage", regular, heavy)
end

-- Camera takeover and recovery, including reset during the first half of a reveal.
local me = { Character = { Parent = true } }
local char = me.Character
local root = { CFrame = CF(0, 3, 0), Size = V(1, 2, 1) }
function char:FindFirstChild(name)
    if name == "HumanoidRootPart" or name == "Right Arm" then
        return root
    end
end
function char:FindFirstChildOfClass()
    return { Health = 100 }
end
local relic = { Pickup = {}, CFrame = CF(1, 0.25, -6) }
function relic:WaitForChild()
    return self.Pickup
end
local cam = {
    CameraType = "Custom",
    FieldOfView = 70,
    CFrame = CF(0, 5, 12),
    Focus = CF(0, 3, 0),
    ViewportSize = r.Vector2.new(960, 540),
}
local scene = {
    CurrentCamera = cam,
    WaitForChild = function()
        return relic
    end,
}
local pre = {}
function pre:Connect(callback)
    self.fire = callback
end
local clock = 0
function scene:GetServerTimeNow()
    return clock
end
env.workspace = scene
service.LocalPlayer = me
service.PreSimulation = pre
service.Stands = { Flow = Flow }
env.script.Parent.Effects = loadMod("Effects", env)
env.Enum = setmetatable({ CameraType = { Scriptable = "Scriptable" } }, {
    __index = function(_, k)
        return r.Enum[k]
    end,
})
local ritual = loadMod("Awakening", env)
ritual.ground(true)
assert(relic.Pickup.Enabled)
for _, limit in { 1, 4.7 } do
    ritual.state(char, "carry", 0)
    assert(not relic.Pickup.Enabled)
    ritual.draw(0)
    ritual.state(char, "awakening", 0, "The World")
    for j = 0, math.floor(limit * 30) do
        clock = j / 30
        pre.fire()
        ritual.draw(clock)
        if clock < Flow.duration then
            assert(cam.CameraType == "Scriptable" and cam.CFrame.LookVector.Magnitude > 0.99)
        end
    end
    ritual.stop(char)
    assert(cam.CameraType == "Custom" and cam.FieldOfView == 70 and cam.CFrame.Position.Z == 12)
end
print("Pickup, reveal, interruption and camera recovery verified")
