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
for _, name in { "Practice", "Breakables" } do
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
        "Techniques",
        "Locomotion",
        "Stride",
        "StrideClips",
        "TravelInput",
        "ShoulderLock",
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
env.script = { Parent = {
    WaitForChild = function(_, name)
        return assert(modules[name])
    end,
} }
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
route(
    {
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
    },
    3
)
route(
    { V(-87, 0.32, 2.5), V(-93, 0.32, 2.5), V(-128, 29.32, 2.5), V(-131, 29.32, 2.5), V(-131, 29.32, 14) },
    1.8
)
route(
    { V(-1, 0.32, -86), V(-1, 0.32, -91.5), V(-1, 29.32, -131.5), V(-1, 29.32, -134.5), V(-15, 29.32, -134.5) },
    1.8
)
route(
    { V(-111, 0.32, 85), V(-111, 0.32, 91), V(-111, 20.32, 130), V(-111, 20.32, 133), V(-95, 20.32, 133) },
    1.8
)
print("Baía do Sol verified", #blocks - 1, "solids", details, "local details", samples, "route samples")
