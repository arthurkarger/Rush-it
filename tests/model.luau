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
