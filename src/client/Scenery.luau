local Models = require(script.Parent.Models)
local layout = require(game.ReplicatedStorage.Lake.Layout)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local world = Instance.new("Folder")
world.Name = "Vale"
world.Parent = workspace
local S = { world = world, quality = if game:GetService("UserInputService").TouchEnabled then 2 else 3 }
local shown, wet, wind = {}, {}, {}
local function lantern(p)
	local orb = Instance.new("Part")
	orb.Anchored = true
	orb.Size = V(0.49, 0.78, 0.48)
	orb.Shape = Enum.PartType.Ball
	orb.CanCollide = false
	orb.CanTouch = false
	orb.CanQuery = false
	orb.CastShadow = false
	orb.Position = p
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(255, 188, 98)
	orb.Parent = world
	local l = Instance.new("PointLight")
	l.Range = 16
	l.Color = Color3.fromRGB(255, 168, 91)
	l.Brightness = 1.95
	l.Parent = orb
	return l
end
local function structure(name, cf)
	local m = Models.make(name, cf, 1, world, true)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon then
			table.insert(wet, p)
		end
	end
end
local lastRain = false
function S.wet(rain)
	if lastRain == rain then
		return
	end
	lastRain = rain
	for _, p in wet do
		p.Reflectance = if rain then 0.094 else 0
	end
end
local function updateGroup(list, loc, distance, fraction, animate, limit)
	local made = 0
	local close = {}
	for j, item in list do
		if not item.order then
			item.order = j * 137 % 101
		end
		local delta = item.pos - loc
		item.d2 = delta:Dot(delta)
		if item.d2 < distance * distance and (item.order < fraction or item.d2 < 625 and not animate) then
			table.insert(close, item)
		end
	end
	table.sort(close, function(a, b)
		return a.d2 < b.d2
	end)
	local visible = {}
	for j = 1, math.min(limit, #close) do
		visible[close[j]] = true
	end
	for j, item in list do
		local keep = visible[item]
		if keep and not shown[item] and made < 24 then
			local pose = CF(item.pos) * A(0, item.yaw, 0)
			shown[item] = Models.make(item.name, pose, item.size, world, not animate)
			made += 1
			if animate then
				wind[item] = pose
			end
		elseif not keep and shown[item] then
			shown[item]:Destroy()
			shown[item] = nil
			wind[item] = nil
		end
	end
end
local step = 0
function S.wind(t, loc)
	if t < step then
		return
	end
	step = t + 1 / ({ 8, 12, 18, 24 })[S.quality]
	for info, pose in wind do
		if (info.pos - loc).Magnitude < 38 then
			local f = 0.038 * math.sin(t * 1.6 + info.pos.X * 0.097 + info.pos.Z * 0.062)
			shown[info]:PivotTo(pose * A(f, 0.4 * f, f * 0.32))
		end
	end
end
function S.start()
	Models.load("Hazel")
	Models.load("Float")
	structure("Lodge", CF(-20, 4, 197))
	structure("Pier", CF(0, 3.09, 191))
	for _, p in layout.lights do
		lantern(p)
	end
	structure("Belfry", CF(38, 0, 7) * A(0, -0.19, 0))
	for j = 1, 36 do
		local a = j * math.pi / 18
		local r = 480 + 54 * math.sin(7 * a)
		local peak = Models.make(
			"Karst" .. j % 3,
			CF(r * math.cos(a), -22, r * math.sin(a)) * A(0, a, 0),
			40 + 17 * math.sin(j * 0.72),
			world,
			true
		)
		for _, p in peak:GetChildren() do
			p.Size *= V(1.3, 1.52, 1.42)
			p.Color = if p:IsA("MeshPart") then Color3.fromRGB(181, 192, 216) else Color3.fromRGB(70, 82, 92)
		end
	end
	task.spawn(function()
		for _, n in { "Fir0", "Fir1", "Fir2", "Alder", "Fern", "Reeds", "Sedge0", "Sedge1", "Sedge2", "Mantle" } do
			Models.load(n)
		end
		while true do
			local p = workspace.CurrentCamera.CFrame.Position
			local q = S.quality
			local rich = Models.hasMesh("Fir0")
			debug.profilebegin("Plant distances")
			updateGroup(
				layout.trees,
				p,
				({ 170, 240, 315, 425 })[q],
				({ 65, 81, 93, 101 })[q],
				false,
				if rich then 320 else 125
			)
			updateGroup(layout.rocks, p, ({ 80, 120, 180, 240 })[q], 101, false, 90)
			updateGroup(
				layout.grass,
				p,
				({ 31, 48, 70, 88 })[q],
				({ 37, 58, 78, 101 })[q],
				true,
				if rich then q * 56 else q * 17
			)
			debug.profileend()
			task.wait(0.4)
		end
	end)
end
return S
