-- No per-frame scenery work. The server owns the entire playable surface.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Stands")
local Landscape = require(shared:WaitForChild("Landscape"))
Landscape.build(workspace, true, function()
    task.wait()
end)
