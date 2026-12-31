local share = game.ReplicatedStorage.Lake
local lake = require(share.Lake)
local map = require(share.Layout)
local V, CF, M = Vector3.new, CFrame.new, Enum.Material
local terrain = workspace.Terrain
local function ground()
	terrain.WaterColor = Color3.fromRGB(40, 83, 86)
	terrain.WaterTransparency = 0.38
	terrain.WaterWaveSize = 0.15
	terrain.WaterWaveSpeed = 8
	terrain.WaterReflectance = 0.54
	for k, v in
		{
			Grass = "777941",
			Ground = "80684b",
			Rock = "655f58",
			Sand = "ab986c",
			LeafyGrass = "596134",
			Mud = "514739",
			Slate = "515357",
		}
	do
		terrain:SetMaterialColor(M[k], Color3.fromHex(v))
	end
	for a = -352, 351, 88 do
		for d = -352, 351, 88 do
			debug.profilebegin("Basin voxels")
			local mats, amounts = {}, {}
			for ix = 1, 22 do
				mats[ix] = {}
				amounts[ix] = {}
				for j = 1, 46 do
					mats[ix][j] = {}
					amounts[ix][j] = {}
				end
				for iz = 1, 22 do
					local x, y = a + ix * 4 - 2, -(d + iz * 4 - 2)
					local h = lake.height(x, y)
					local surface = if lake.path(x, y)
						then M.Ground
						elseif h < -6 then M.Mud
						elseif h < 1.85 then M.Sand
						elseif h > 43 then M.Rock
						elseif h > 18 and math.noise(x / 39, y / 39) > 0.14 then M.LeafyGrass
						else M.Grass
					for j = 1, 46 do
						local base = (j - 1) * 4 - 52
						local occ = math.clamp((h - base) / 4, 0, 1)
						local mat = if base < h - 7 then M.Rock else surface
						if occ == 0 then
							mat = if base < 0 then M.Water else M.Air
							if base < 0 then
								occ = 1
							end
						end
						mats[ix][j][iz] = mat
						amounts[ix][j][iz] = occ
					end
				end
			end
			terrain:WriteVoxels(Region3.new(V(a, -52, d), V(a + 88, 132, d + 88)), 4, mats, amounts)
			debug.profileend()
			task.wait()
		end
	end
end
return function()
	ground()
	local folder = Instance.new("Folder")
	folder.Name = "Banks"
	folder.Parent = workspace
	local function part(name, p, size, color, material, shape)
		local t = Instance.new("Part")
		t.Name = name
		t.Anchored = true
		t.Size = size
		t.CFrame = if typeof(p) == "Vector3" then CF(p) else p
		if color then
			t.Color = Color3.fromHex(color)
			t.Material = material or M.Fabric
			t.CanCollide = false
		else
			t.Transparency = 1
		end
		if shape then
			t.Shape = shape
		end
		t.Parent = folder
		return t
	end
	for _, i in map.trees do
		part("Bark", i.pos + V(0, 6, 0), V(1.6, 15, 1.6) * i.size)
	end
	for _, i in map.rocks do
		part("Rock", i.pos, V(4.3, 3.3, 3.8) * i.size, nil, nil, Enum.PartType.Ball)
	end
	part("Pier", V(0, 2.96, 164), V(9.9, 0.6, 54))
	for _, x in { -4.45, 4.45 } do
		for z = 140, 190, 10 do
			part("Pile", V(x, 0.2, z), V(0.65, 11.6, 0.65))
		end
	end
	part("Lodge", V(-20, 3.59, 197), V(22, 1.22, 18))
	for _, x in { -30.5, -9.5 } do
		part("Side", V(x, 8.5, 197), V(0.65, 9, 18))
	end
	for _, x in { -26.5, -13.5 } do
		part("Door", V(x, 8.5, 205.65), V(8.6, 9, 0.75))
	end
	part("Back", V(-20, 8.5, 188.5), V(21, 9, 0.75))
	part("Rafters", V(-20, 14, 197), V(22, 2, 19))
	part("Ledger", V(-20, 5.83, 195), V(12, 3.55, 2.4))
	for i = 0, 4 do
		part("Steps", V(-20, 3.96 - i * 0.23, 206.8 + i), V(6 + i * 0.36, 0.64, 1.1))
	end
	for _, x in { -1, 1 } do
		local c = CF(38, 0, 7) * CFrame.Angles(0, -0.19, 0) * CF(8 * x, 22, 0)
		part("Bell", c, V(5, 56, 20))
	end
	for _, x in { -58, -42, -26, -10, 20, 33, 52 } do
		part("Arch", CF(38, 0, 7) * CFrame.Angles(0, -0.19, 0) * CF(x, 3, 0), V(3.8, 20, 3.8))
	end
	for _, k in { -1, 1 } do
		part("Boundary", V(349 * k, 65, 0), V(3, 250, 702))
		part("Boundary", V(0, 65, 349 * k), V(702, 250, 3))
	end
	local ball = Enum.PartType.Ball
	local function npc(name, x, y, z, w, h, d, c)
		return part(name, V(-20 + x, y, 192.6 + z), V(w, h, d), c, M.Fabric, ball)
	end
	npc("Capa", 0, 6.38, 0, 2.76, 4.3, 1.7, "384642")
	npc("Linho", 0, 7, 0.24, 2.21, 2.5, 1.42, "735438")
	local head = npc("Elias", 0, 8.64, 0, 1.72, 1.9, 1.7, "ac7854")
	npc("Barba", 0, 8.08, 0.54, 1.51, 1.52, 1, "a19b87")
	npc("Nariz", 0, 8.59, 0.87, 0.33, 0.4, 0.31, "ba8055")
	npc("Chapéu", 0, 9.26, 0, 2.84, 0.23, 2.67, "493d32")
	npc("Feltro", 0, 9.5, 0, 1.96, 1.21, 1.86, "4e4334")
	for _, k in { -1, 1 } do
		npc("Olho", k * 0.33, 8.81, 0.771, 0.129, 0.136, 0.115, "241d18")
		npc("Ombro", k * 1.11, 7.16, 0.36, 0.86, 1.64, 1, "3e5149")
		npc("Mão", k * 1.11, 7.61, 1.34, 0.63, 0.47, 0.85, "a16c48")
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Trade"
	prompt.ActionText = "Negociar"
	prompt.ObjectText = "Elias • Pescador"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 11
	prompt.Parent = head
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Trilha"
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = V(4, 0.2, 4)
	spawn.CFrame = CF(-4, lake.height(-4, -217) + 1, 217)
	spawn.Parent = folder
	workspace:SetAttribute("BasinReady", true)
	return prompt, spawn
end
