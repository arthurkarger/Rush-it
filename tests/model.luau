-- Local integration checks. Lune provides datatypes and the RBXLX reader.
-- The graphics and terrain engine are simulated. This test does not launch Studio.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local game = r.deserializePlace(fs.readFile(process.args[1] or "ForgottenLake.rbxlx"))
local ws = game:GetService("Workspace")
local rs = game:GetService("ReplicatedStorage")
local sp = game:GetService("StarterPlayer").StarterPlayerScripts.Lake
local server = game:GetService("ServerScriptService").Lake
local map = rs.Lake
assert(ws.StreamingEnabled and ws.Terrain.Decoration)
assert(server.Main:IsA("Script") and sp.Main:IsA("LocalScript") and rs.Angling:IsA("RemoteEvent"))
print("Place opened", #game:GetDescendants(), "instances")
local count, water, vox = 0, 0, 0
r.implementMethod("Terrain", "SetMaterialColor", function() end)
r.implementMethod("Terrain", "WriteVoxels", function(_, region, res, mats, occ)
	count += 1
	assert(res == 4 and #mats == 22 and #mats[1] == 46)
	for i, row in mats do
		for j, col in row do
			for k, val in col do
				vox += 1
				assert(occ[i][j][k] >= 0 and occ[i][j][k] <= 1)
				if val == r.Enum.Material.Water then
					water += 1
					assert(j <= 13)
				end
			end
		end
	end
end)
r.implementMethod("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name)
end)
local cache = {}
local pack = {}
for _, name in fs.readDir("tests/.bin") do
	pack[name] = buffer.fromstring(serde.decompress("zstd", fs.readFile("tests/.bin/" .. name)))
end
local function requireMock(obj)
	if cache[obj] then
		return cache[obj]
	end
	local src = obj.Source
	if obj.Name == "Models" then
		src = src:gsub(
			"local function decode%(str%).-\nend",
			"local function decode(str) return unpackData[str] end"
		)
	end
	local env = table.clone(r)
	env.unpackData = setmetatable({}, {
		__index = function(_, key)
			return pack[key:sub(-40):gsub("[^%w]", "X")]
		end,
	})
	env.game = game
	env.workspace = ws
	env.script = obj
	env.require = requireMock
	env.Random = {
		new = function()
			math.randomseed(17961)
			return {
				NextNumber = function(_, a, b)
					return a + (b - a) * math.random()
				end,
				NextInteger = function(_, a, b)
					return math.random(a, b)
				end,
			}
		end,
	}
	env.task = { wait = function() end }
	env.debug = { profilebegin = function() end, profileend = function() end }
	env.warn = function() end
	local fn = luau.load(src, { environment = env, injectGlobals = true })
	local result = fn()
	cache[obj] = result
	return result
end
local layout = requireMock(map.Layout)
print("layout", #layout.trees, #layout.grass, #layout.rocks)
local start = os.clock()
local prompt, spawn = requireMock(server.World)()
assert(prompt:IsA("ProximityPrompt") and spawn.CFrame.Position.Y > 2 and ws:GetAttribute("BasinReady"))
print("sample counts", count, vox, water)
assert(count == 64 and vox == 176 * 176 * 46 and water > 28000)
print(
	"Generated",
	vox,
	"voxel samples,",
	water,
	"water samples,",
	#ws.Banks:GetChildren(),
	"instances,",
	math.floor((os.clock() - start) * 1000),
	"ms in harness"
)
local models = requireMock(sp.Models)
local loaded = 0
for _, obj in map.Geometry:GetChildren() do
	local data = models.load(obj.Name)
	local size = #data.model:GetChildren()
	assert(size > 0, obj.Name)
	for _, p in data.model:GetChildren() do
		assert(p.Anchored and not p.CanCollide and p.Size.X > 0 and p.Size.Y > 0 and p.Size.Z > 0, obj.Name)
	end
	loaded += 1
end
assert(loaded == 23)
print(loaded, "fallback models loaded")
