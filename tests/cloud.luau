-- Read-only against the saved version. The runtime instance is discarded.
local server = game.ServerScriptService.Lake
local client = game.StarterPlayer.StarterPlayerScripts.Lake
local share = game.ReplicatedStorage.Lake
local world = require(server.World)
if not workspace:GetAttribute("BasinReady") then
	world()
end
local hit = workspace:Raycast(Vector3.new(0, 20, 90), Vector3.new(0, -100, 0))
assert(hit and hit.Material == Enum.Material.Water, "open water missing")
local library = require(client.Models)
local count = 0
for _, obj in share.Geometry:GetChildren() do
	local item = library.load(obj.Name)
	assert(item.model:FindFirstChildWhichIsA("BasePart"))
	if item.mesh then
		count += 1
	end
end
local shop = workspace.Banks:FindFirstChild("Trade", true)
assert(shop and shop:IsA("ProximityPrompt"))
return "World OK. Mesh count " .. count
