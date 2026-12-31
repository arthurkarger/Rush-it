-- Headless place integration. Lune provides the serializer, instances, geometry and Roblox datatypes.
-- Signals, network, physics, services, viewport rendering and elapsed time are simulated.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local g = r.deserializePlace(fs.readFile(process.args[1]))
local ws = g:GetService("Workspace")
local rs = g:GetService("ReplicatedStorage")
local sp = g:GetService("StarterPlayer").StarterPlayerScripts.Disco
local server = g:GetService("ServerScriptService").Disco
assert(ws.StreamingEnabled and server.Main:IsA("Script") and sp.Main:IsA("LocalScript") and rs.Party:IsA("RemoteEvent"))
local clock = 100
local function signal()
	local funcs = {}
	return {
		Connect = function(_, fn)
			table.insert(funcs, fn)
		end,
		emit = function(_, ...)
			for _, fn in funcs do
				fn(...)
			end
		end,
	}
end
local render = nil
local runs = {
	PreSimulation = signal(),
	Heartbeat = signal(),
	BindToRenderStep = function(_, name, _, fn)
		render = fn
	end,
}
local inputs = { TouchEnabled = true, TouchTap = signal(), InputBegan = signal() }
local screen = r.Instance.new("Folder")
local client = {
	Name = "Hindraa3",
	UserId = 24,
	DisplayName = "DJ",
	Parent = true,
	WaitForChild = function()
		return screen
	end,
}
local players = {
	LocalPlayer = client,
	PlayerAdded = signal(),
	PlayerRemoving = signal(),
	GetPlayers = function()
		return {}
	end,
}
local events = { client = signal(), server = signal(), removed = signal() }
local remote = {}
local mockDb = {}
local function store(_, k, cb)
	local result = cb(mockDb[k])
	if result then
		mockDb[k] = result
	end
	return result
end
local services = {
	Players = players,
	UserInputService = inputs,
	RunService = runs,
	DataStoreService = {
		GetDataStore = function()
			return { UpdateAsync = store }
		end,
	},
	HttpService = {
		GenerateGUID = function()
			return "session-test"
		end,
	},
	PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end },
	TweenService = {
		Create = function()
			return { Play = function() end, Cancel = function() end }
		end,
	},
}
local game = setmetatable({
	GetService = function(_, n)
		return services[n] or g:GetService(n)
	end,
	BindToClose = function() end,
}, {
	__index = function(_, k)
		return g[k]
	end,
})
local function sigProp(c, n, s)
	r.implementProperty(c, n, function()
		return s or signal()
	end)
end
local function fn(c, n, cb)
	r.implementMethod(c, n, cb or function() end)
end
fn("Instance", "WaitForChild", function(self, key)
	return self:FindFirstChild(key)
end)
fn("Model", "PivotTo", function(m, c)
	m.WorldPivot = c
	if m.PrimaryPart then
		m.PrimaryPart.CFrame = c
	end
end)
fn("Model", "GetPivot", function(m)
	return m.WorldPivot
end)
fn("Workspace", "GetServerTimeNow", function()
	return clock
end)
fn("Sound", "Play")
fn("Sound", "Stop")
fn("ParticleEmitter", "Emit")
fn("BasePart", "SetNetworkOwner")
fn("BasePart", "SetNetworkOwnershipAuto")
fn("Instance", "GetPropertyChangedSignal", function()
	return signal()
end)
sigProp("ProximityPrompt", "Triggered")
sigProp("Instance", "ChildAdded")
sigProp("Instance", "ChildRemoved", events.removed)
sigProp("Humanoid", "Died")
sigProp("GuiButton", "Activated")
sigProp("RemoteEvent", "OnClientEvent", events.client)
sigProp("RemoteEvent", "OnServerEvent", events.server)
fn("RemoteEvent", "FireClient", function(_, p, ...)
	if p == client then
		events.client:emit(...)
	end
end)
fn("RemoteEvent", "FireAllClients", function(_, ...)
	events.client:emit(...)
end)
fn("RemoteEvent", "FireServer", function(_, ...)
	events.server:emit(client, ...)
end)
r.implementProperty("ScreenGui", "AbsoluteSize", function()
	return r.Vector2.new(844, 390)
end)
local cache = {}
math.randomseed(25)
local rng = {
	NextNumber = function(_, a, b)
		if a then
			return a + math.random() * (b - a)
		end
		return math.random()
	end,
	NextInteger = function(_, a, b)
		return math.random(a, b)
	end,
}
local delays = {}
local task = {
	wait = function()
		coroutine.yield()
	end,
	delay = function(t, fun)
		table.insert(delays, { due = clock + t, run = fun })
	end,
	spawn = function(fn, ...)
		coroutine.wrap(fn)(...)
	end,
	defer = function(fn)
		fn()
	end,
}
local function load(obj)
	if cache[obj] then
		return cache[obj]
	end
	local env = table.clone(r)
	env.Random = {
		new = function()
			return rng
		end,
	}
	env.script = obj
	env.require = load
	env.workspace = ws
	env.game = game
	env.task = task
	env.TweenInfo = {
		new = function()
			return {}
		end,
	}
	local src = obj.Source
		:gsub("ui%.AbsoluteSize", "Vector2.new(844,390)")
		:gsub("cam%.ViewportSize", "Vector2.new(844,390)")
		:gsub("root%.Position", "root.CFrame.Position")
		:gsub("r%.Position", "r.CFrame.Position")
		:gsub("hum%.MoveDirection", "Vector3.zero")
	local f = luau.load(src, { environment = env, debugName = obj.Name })
	local result = f()
	cache[obj] = result
	return result
end
local model = load(rs.Disco.Models)
for i = 1, 10 do
	local pieces = model["Seat" .. i]
	assert(#pieces >= 7)
	for _, p in ipairs(pieces) do
		assert(#p == 18 and math.min(p[7], p[8], p[9]) > 0)
	end
end
local cam = r.Instance.new("Camera")
cam.Parent = ws
ws.CurrentCamera = cam
load(server.Main)
players.PlayerAdded:emit(client)
assert(client.Character and client.Character.PrimaryPart and client.Character.Humanoid)
load(sp.Main)
local hud = load(sp.Hud)
local seen = {}
events.client:Connect(function(k, s)
	if k == "state" then
		seen[s.phase] = true
	end
end)
local function step(dt)
	clock += dt
	for i = #delays, 1, -1 do
		if delays[i].due <= clock then
			table.remove(delays, i).run()
		end
	end
	runs.Heartbeat:emit(dt)
	runs.PreSimulation:emit(dt)
	render(dt)
end
for i = 1, 3 do
	step(0.32)
end
assert(hud.data.coins == 60)
hud.open("chairs")
step(0.2)
hud.open("dances")
step(0.2)
rs.Party:FireServer("item", "dances", 2)
step(0.2)
rs.Party:FireServer("start")
for i = 1, 6 do
	step(0.18)
end
assert(hud.state.practice and #hud.state.ids == 20)
rs.Party:FireServer("event", 8)
step(0.2)
assert(hud.state.total == 18)
rs.Party:FireServer("final")
step(0.2)
assert(#hud.state.ids == 2)
for i = 1, 360 do
	step(0.065)
	if seen.Win then
		break
	end
end
for _, name in ipairs({ "Ready", "Dance", "Rush", "Result", "Win" }) do
	assert(seen[name], name)
end
assert(hud.data.xp == 0 and hud.data.coins == 0)
players.PlayerRemoving:emit(client)
local row = mockDb.user_24
assert(row.profile.dances == 2 and row.session == "")
print("Loaded real RBXLX, simulated join, shop, 19 bots, double, duel, podium, mock save OK", #ws:GetDescendants())
events.removed:emit(client.Character)
-- Exercise a standard two-player server, including quick rejoin after the dev game.
step(0.4)
players.PlayerAdded:emit(client)
assert(hud.data.dances == 2 and hud.data.coins == 0)
local second = { Name = "Visitante", DisplayName = "Visitante", UserId = 44, Parent = true }
players.PlayerAdded:emit(second)
events.server:emit(second, "start")
step(0.4)
assert(hud.state.phase == "Lobby" and hud.state.count == 2 and hud.state.finish)
-- A public round accepts motion inputs, never a client claim or a result.
for i = 1, 450 do
	step(0.08)
	if hud.state.phase == "Rush" then
		break
	end
end
assert(hud.state.phase == "Rush")
events.server:emit(second, "final")
events.server:emit(second, "move", math.huge, 1)
for i = 1, 55 do
	local at = second.Character.PrimaryPart.CFrame.Position
	local vel = r.Vector3.new(-at.X, 0, -at.Z).Unit
	events.server:emit(second, "move", vel.X, vel.Z)
	step(0.04)
	if hud.state.phase == "Result" then
		break
	end
end
assert(hud.state.phase == "Result" and hud.state.seats[1].id == 44)
for _ = 1, 50 do
	step(0.05)
end
assert(hud.state.phase == "Win" and hud.state.winner == "Visitante")
players.PlayerRemoving:emit(second)
players.PlayerRemoving:emit(client)
assert(mockDb.user_44.profile.wins == 1 and mockDb.user_44.profile.coins == 225)
assert(mockDb.user_24.profile.coins == 85 and mockDb.user_24.profile.wins == 0)
print("Human input protocol, rejoin, public queue, podium and payout OK")
