local fs = require("@lune/fs")
local r = require("@lune/roblox")
local path = require("@lune/process").args[1]
local place = r.deserializePlace(fs.readFile(path))
local world = place:GetService("Workspace")
assert(#world:GetChildren() == 3 and world.Baseplate.Anchored)
assert(world.Baseplate.CFrame.Position.Y + world.Baseplate.Size.Y * 0.5 == 0)
assert(world.StandArrow.Pickup.ClassName == "ProximityPrompt" and world.StandArrow.Anchored)
local spawn = world:FindFirstChild("Origin")
assert(spawn.ClassName == "SpawnLocation" and spawn.Transparency == 1)
local storage = place:GetService("ReplicatedStorage")
assert(storage.Combat.ClassName == "RemoteEvent" and storage.Stands.Flow.ClassName == "ModuleScript")
assert(
    storage.Stands.Moves.ClassName == "ModuleScript"
        and place:GetService("ServerScriptService").Stands.Arena.ClassName == "ModuleScript"
)
for _, name in { "Practice", "Breakables", "Links", "Duels", "Fates" } do
    assert(place:GetService("ServerScriptService").Stands:FindFirstChild(name).ClassName == "ModuleScript")
end
assert(place:GetService("StarterPlayer").EnableMouseLockOption == false)
local app = place:GetService("StarterPlayer").StarterPlayerScripts.Stands
assert(not app.Controller.Disabled and not place:GetService("ServerScriptService").Stands.Stand.Disabled)
for _, name in
    {
        "Sculpt",
        "Reliefs",
        "Awakening",
        "Clips",
        "Display",
        "Effects",
        "Hotbar",
        "Emblems",
        "Motion",
        "Battle",
        "DuelEffects",
        "FateEffects",
        "Techniques",
        "Locomotion",
        "Stride",
        "StrideClips",
        "TravelInput",
        "ShoulderLock",
        "WitnessDialog",
        "FruitDialog",
    }
do
    assert(app:FindFirstChild(name).ClassName == "ModuleScript")
end
print("Place verified", #place:GetDescendants())

-- Exercise the actual modules that were bundled into the place. Build
-- physics and decoration separately, as on a server with one client.
assert(not app.Scenery.Disabled)
local luau = require("@lune/luau")
local modules = {}
local env = table.clone(r)
env.require = function(m)
    return m
end
env.script = {
    Parent = {
        WaitForChild = function(_, name)
            return assert(modules[name])
        end,
    },
}
for _, name in { "District", "Heights", "Landscape" } do
    modules[name] = luau.load(storage.Stands[name].Source, { debugName = name, environment = env })()
end
local solids = modules.Landscape.build(world, false)
local scenery = modules.Landscape.build(world, true)
local V = r.Vector3.new
local blocks = {}
local counts = {}
local function obstacle(p)
    local cf, half = p.CFrame, p.Size * 0.5
    local span = cf.XVector:Abs() * half.X + cf.YVector:Abs() * half.Y + cf.ZVector:Abs() * half.Z
    table.insert(
        blocks,
        { name = p:GetFullName(), cf = cf, half = half, min = cf.Position - span, max = cf.Position + span }
    )
end
obstacle(world.Baseplate)
local details = 0
for _, folder in { solids, scenery } do
    for _, part in folder:GetDescendants() do
        if part:IsA("BasePart") then
            assert(part.Anchored and not part.CanTouch)
            if folder == solids then
                assert(part.CanCollide and part.CanQuery)
                obstacle(part)
                counts[part.Name] = (counts[part.Name] or 0) + 1
            else
                assert(not part.CanCollide and not part.CanQuery)
                details += 1
            end
        end
    end
end
assert(
    counts["Edifício"] == 13
        and counts["Fonte"] == 1
        and counts["Trilha"] == 4
        and counts["Acesso ao terraço"] == 3
)
assert(#blocks < 500 and details < 3000)

-- Test support below the foot and clearance to head height in three lanes.
-- Using the outer box of a cylinder is conservative off the fountain path.
local function contains(b, point)
    local d = b.cf:PointToObjectSpace(point):Abs()
    return d.X <= b.half.X and d.Y <= b.half.Y and d.Z <= b.half.Z
end
env.game = {
    GetService = function()
        return { Stands = modules }
    end,
}
local finds = luau.load(
    place:GetService("ServerScriptService").Stands.Finds.Source,
    { environment = table.clone(env) }
)()
local checked = 0
for _, area in finds.areas do
    for _, spot in area do
        for _, offset in { V(0, 0, 0), V(2, 0, 0), V(-2, 0, 0), V(0, 0, 2), V(0, 0, -2) } do
            local foot = spot + offset
            local support = false
            for _, b in blocks do
                if contains(b, foot - V(0, 0.05, 0)) then
                    assert(math.abs(b.max.Y - spot.Y) < 0.08, `Bad floor {b.name} at {foot}`)
                    support = true
                end
                for _, y in { 0.2, 1, 2, 3, 4, 5.4 } do
                    assert(not contains(b, foot + V(0, y, 0)), `Obstacle {b.name} on item {foot}`)
                end
            end
            assert(support, `Unsupported drop {foot}`)
        end
        checked += 1
    end
end
for _, fruit in { true, false } do
    local item, prompt = finds.model(finds.areas[1][1], fruit)
    assert(item.PrimaryPart and prompt.ClickablePrompt and prompt.HoldDuration == 0)
    for _, p in item:GetChildren() do
        assert(p.Anchored and not p.CanCollide and not p.CanQuery)
    end
    item:Destroy()
end
print("Pickup models, prompts and clear terrain verified", checked)
local samples = 0
local function route(points, width)
    for i = 2, #points do
        local a, b = points[i - 1], points[i]
        local side = (b - a):Cross(V(0, 1, 0)).Unit * width
        local steps = math.ceil((b - a).Magnitude * 2)
        for j = 0, steps do
            for _, d in { -1, 0, 1 } do
                local foot = a:Lerp(b, j / steps) + side * d
                local supported = false
                for _, block in blocks do
                    if
                        foot.X < block.min.X
                        or foot.X > block.max.X
                        or foot.Z < block.min.Z
                        or foot.Z > block.max.Z
                        or foot.Y - 0.55 > block.max.Y
                        or foot.Y + 5.5 < block.min.Y
                    then
                        continue
                    end
                    if contains(block, foot - V(0, 0.45, 0)) then
                        supported = true
                    end
                    for _, height in { 0.6, 1.8, 3, 4.2, 5.4 } do
                        assert(not contains(block, foot + V(0, height, 0)), `{block.name} in route at {foot}`)
                    end
                end
                assert(supported, `No surface at {foot}`)
                samples += 1
            end
        end
    end
end
route({ V(0, 0, 0), V(-56, 0, 0), V(-56, 0, -112), V(-96, 0.32, -112) }, 3)
route({
    V(0, 0, 0),
    V(0, 0, 56),
    V(154, 0, 56),
    V(172, 0.32, 56),
    V(260, 0.32, 56),
    V(378, 44, 56),
    V(390, 44, 56),
    V(390, 44, 22),
    V(378, 44, 22),
    V(275, 86, 22),
    V(263, 86, 22),
    V(263, 86, -10),
    V(275, 86, -10),
    V(357, 127, -10),
    V(369, 127, -10),
    V(369, 127, -43),
    V(357, 127, -43),
    V(284, 168, -43),
    V(272, 168, -43),
    V(272, 168, -104),
    V(316, 168, -104),
}, 3)
route(
    { V(-87, 0.32, 2.5), V(-93, 0.32, 2.5), V(-128, 29.32, 2.5), V(-131, 29.32, 2.5), V(-131, 29.32, 14) },
    1.8
)
route({
    V(-1, 0.32, -86),
    V(-1, 0.32, -91.5),
    V(-1, 29.32, -131.5),
    V(-1, 29.32, -134.5),
    V(-15, 29.32, -134.5),
}, 1.8)
route(
    { V(-111, 0.32, 85), V(-111, 0.32, 91), V(-111, 20.32, 130), V(-111, 20.32, 133), V(-95, 20.32, 133) },
    1.8
)
print("Baía do Sol verified", #blocks - 1, "solids", details, "local details", samples, "route samples")

-- Verify placement on the *side* shelf, the avatar fallback, and a later
-- successful appearance lookup without calling Roblox from CI.
local witness = place:GetService("ServerScriptService").Stands.Witness
assert(not witness.Disabled)
-- Lune does not simulate PVInstance pivots. The fixture is a one-part rig.
r.implementMethod("Model", "GetPivot", function(self)
    return self.PrimaryPart.CFrame
end)
r.implementMethod("Model", "PivotTo", function(self, cf)
    self.PrimaryPart.CFrame = cf
end)
local function checkWitness(available)
    local scene = r.Instance.new("Folder")
    local players = {}
    local calls = 0
    function players:GetUserIdFromNameAsync(name)
        assert(name == "Hindraa3")
        calls += 1
        if not available or calls == 1 then
            error("offline")
        end
        return 123
    end
    function players:CreateHumanoidModelFromUserIdAsync(id)
        assert(id == 123)
        local m = r.Instance.new("Model")
        local body = r.Instance.new("Humanoid")
        body.HipHeight = 2
        body.Parent = m
        local root = r.Instance.new("Part")
        root.Name, root.Size, root.CFrame = "HumanoidRootPart", V(2, 2, 1), r.CFrame.new()
        root.Parent = m
        m.PrimaryPart = root
        return m
    end
    local sandbox = table.clone(r)
    sandbox.workspace = scene
    sandbox.game = {
        GetService = function()
            return players
        end,
    }
    sandbox.task = { wait = function() end }
    sandbox.warn = function() end
    luau.load(witness.Source, { environment = sandbox })()
    local folder = scene.CliffWitness
    local target = folder.TalkPoint
    assert(#folder:GetChildren() == 2 and target.Speak.KeyboardKeyCode == r.Enum.KeyCode.V)
    local avatar = folder.Hindraa3
    for _, obj in avatar:GetDescendants() do
        if obj:IsA("BasePart") then
            assert(not obj.CanCollide and not obj.CanTouch and not obj.CanQuery)
        end
    end
    if available then
        assert(calls == 2 and avatar:GetAttribute("AvatarUserId") == 123)
        assert(avatar.HumanoidRootPart.Anchored and math.abs(avatar.HumanoidRootPart.CFrame.Y - 36) < 0.001)
    else
        assert(calls == 3 and avatar.Head.Anchored)
    end
    local foot = target.CFrame.Position - V(0, 3.8, 0)
    local onShelf, wall = false, false
    for _, b in blocks do
        if contains(b, foot - V(0, 0.2, 0)) and b.name:find("Serra.Cume", 1, true) then
            onShelf = true
        end
        if contains(b, foot + V(-2, 3, 0)) and b.name:find("Serra.Escarpa", 1, true) then
            wall = true
        end
        assert(not contains(b, foot + V(0, 3, 0)))
    end
    assert(onShelf and wall)
    scene:Destroy()
end
checkWitness(false)
checkWitness(true)
print("Witness shelf, cliff clearance and avatar fallback verified")
