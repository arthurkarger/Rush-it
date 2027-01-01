-- The server owns the playable surfaces. The rock skin is local to each view.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Stands")
local Landscape = require(shared:WaitForChild("Landscape"))
local scenery = Landscape.build(workspace, true, function()
    task.wait()
end)

local Hideout = require(shared:WaitForChild("Hideout"))
local player = game:GetService("Players").LocalPlayer
local face = workspace:WaitForChild("BaiaDoSol"):WaitForChild("Serra"):WaitForChild("Ardósia")
local hidden = false
-- PopperCam can remain several studs outside the cliff when the player enters.
-- Change only this viewer's surface, never the shared collision or another view.
game:GetService("RunService").PreRender:Connect(function()
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local camera = workspace.CurrentCamera
    local interior = (root and Hideout.inside(root.Position))
        or (camera and Hideout.inside(camera.CFrame.Position))
        or false
    if interior ~= hidden then
        hidden = interior
        face.LocalTransparencyModifier = interior and 1 or 0
    end
end)

require(shared:WaitForChild("Cuts")).watch(
    scenery,
    workspace:WaitForChild("PracticeWalls"):WaitForChild("Damage")
)
