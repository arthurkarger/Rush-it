local AS = game:GetService("AssetService")
local codec = game:GetService("EncodingService")
local Geo = game.ReplicatedStorage.Lake.Geometry
local M, V, CF, A = Enum.Material, Vector3.new, CFrame.new, CFrame.Angles
local Models = {}
local cache, building = {}, {}
local allowed = true
local function decode(str)
	return codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(str)), Enum.CompressionAlgorithm.Zstd)
end
local function vec(b, i, unit)
	return V(buffer.readi16(b, i), buffer.readi16(b, i + 2), buffer.readi16(b, i + 4)) / unit
end
local function col(b, i)
	return Color3.fromRGB(buffer.readu8(b, i), buffer.readu8(b, i + 1), buffer.readu8(b, i + 2))
end
local function finish(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end
local function part(model, shape, cf, size, color, mat)
	local p = Instance.new("Part")
	finish(p)
	if shape == "Round" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	elseif shape == "Pole" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.CFrame = cf
	p.Size = size
	p.Color = if typeof(color) == "Color3" then color else Color3.fromHex(color)
	p.Material = mat or M.Fabric
	p.CastShadow = size.Magnitude > 3
	p.Parent = model
	return p
end
local function rod(model, a, b, w, h, color, mat, square)
	local endX = (b - a).Unit
	local y = if math.abs(endX.Y) > 0.998 then Vector3.zAxis else Vector3.yAxis
	local side = endX:Cross(y).Unit
	local up = side:Cross(endX)
	local c = CFrame.fromMatrix((a + b) / 2, endX, up, side)
	return part(model, if square then "Block" else "Pole", c, V((a - b).Magnitude, h, w), color, mat)
end
local function proxy(model, name, stringData)
	if name == "Float" then
		part(model, "Round", CF(), V(0.4, 0.6, 0.4), "e2d1ac")
		part(model, "Round", CF(0, 0.145, 0), V(0.406, 0.386, 0.405), "c64623")
		rod(model, V(0, -0.58, 0), V(0, 0.54, 0), 0.07, 0.07, "eabd60", M.Neon)
		return
	end
	local data = decode(stringData)
	local mat = { M.Slate, M.WoodPlanks, M.Metal, M.Neon, M.Fabric }
	for off = 0, buffer.len(data) - 1, 21 do
		local typ = buffer.readu8(data, off)
		local material = mat[buffer.readu8(data, off + 1) + 1]
		local color = col(data, off + 2)
		local a, b = vec(data, off + 5, 380), vec(data, off + 11, 380)
		local w, h = buffer.readi16(data, off + 17) / 380, buffer.readi16(data, off + 19) / 380
		if typ == 2 then
			part(model, "Round", CF(a), V(math.abs(b.X), math.abs(b.Y), math.abs(b.Z)) * 2, color, material)
		elseif (a - b).Magnitude > 0.008 then
			rod(model, a, b, w, h, color, material, typ == 0)
		end
	end
end
local function organic(model, name)
	local function oval(x, y, z, w, h, d, c, rot, mat)
		return part(model, "Round", CF(x, y, z) * A(0, 0, rot or 0), V(w, h, d), c, mat)
	end
	if name:sub(1, 3) == "Fir" or name == "Alder" then
		local alder = name == "Alder"
		local h = if alder then 20 else ({ 30, 39, 25 })[tonumber(name:sub(-1)) + 1]
		rod(model, V(0, -2, 0), V(0.54, h * 0.9, 0.27), 1.33, 1.33, "513827", M.Wood)
		for j = 1, 6 do
			local t = j / 6
			local a = j * 2.4
			local p = if alder
				then V(6 * math.cos(a), 14 + j, 6 * math.sin(a))
				else V(0.78 * math.cos(a), h * (0.18 + t * 0.75), 0.88 * math.sin(a))
			local w = if alder then 12 else (1.14 - t) * 10.8 + 1.5
			local m = part(
				model,
				"Round",
				CF(p) * A(0, a, 0.19 * math.sin(a)),
				V(w, if alder then 9 else h * 0.31, w * 0.9),
				if alder then "555d34" else ({ "2c4435", "344e39", "253e31" })[1 + j % 3],
				M.Grass
			)
			if not alder then
				local sp = m:FindFirstChildOfClass("SpecialMesh")
				sp.Scale = V(1, 1.02, 1)
			end
		end
	elseif name:sub(1, 5) == "Karst" then
		oval(0.4, -0.1, 0.25, 5.2, 3.6, 4.3, "61635b", -0.26, M.Rock)
		oval(-1.5, 0.1, -0.75, 2.8, 2, 3.21, "737066", 0.53, M.Slate)
	elseif name == "Mantle" then
		for i = -2, 2 do
			oval(i * 0.42, -0.78, -0.71, 0.72, 3.4, 0.28, "314b4a", i * 0.097)
		end
		oval(0, 0.64, -0.24, 2.42, 0.8, 1.23, "61452f")
	elseif name == "Fern" or name == "Reeds" or name:sub(1, 5) == "Sedge" then
		for j = 1, 7 do
			local a = j * 2.4
			local p = V(1.25 * math.sin(a), 0, math.cos(a))
			local h = if name == "Reeds" then 3.2 + 0.85 * math.sin(a) else 1.27 + 0.5 * math.cos(a)
			part(
				model,
				"Round",
				CF(p.X, h * 0.41, p.Z) * A(0, a, 0.24 * math.sin(j)),
				V(0.14, h * 1.47, 0.064),
				"8a8846",
				M.Grass
			)
			if name == "Reeds" then
				oval(p.X - 0.43 * math.sin(j) * math.cos(a), h, p.Z, 0.23, 0.86, 0.21, "784929")
			end
		end
	else
		local index = table.find({ "Trout", "Carp", "Perch", "Pike", "Lunar" }, name) or 1
		local c = ({ "9c9980", "bd873e", "8f954e", "6e784b", "b5d6e9" })[index]
		local fin = ({ "92543d", "ac4b29", "c45d24", "79733c", "70b3e1" })[index]
		local h = ({ 0.73, 1.11, 0.94, 0.5, 0.83 })[index]
		oval(-0.32, 0, 0, 2.5, h, h * 0.68, c, 0, M.SmoothPlastic)
		oval(-0.41, -0.14 * h, 0, 2.1, h * 0.78, h * 0.695, if index == 5 then "cbefff" else "c4ac80")
		oval(0.78, 0, 0, 0.81, 0.28, 0.2, c)
		oval(-1.24, -0.024, 0, if index == 4 then 1.16 else 0.69, h * 0.62, h * 0.57, c)
		oval(if index == 4 then 0.55 else -0.18, h * 0.47, 0, 0.74, 0.3, 0.052, fin, -0.44)
		for _, k in { -1, 1 } do
			oval(1.32, k * 0.18, 0, 0.77, 0.25, 0.06, fin, k * 0.65)
			oval(-1.26, 0.074, h * 0.234 * k, 0.185, 0.18, 0.073, "dfb45e")
			oval(-1.26, 0.074, (h * 0.234 + 0.03) * k, 0.112, 0.12, 0.06, "151d1d")
			oval(-0.47, -h * 0.26, k * h * 0.31, 0.58, 0.15, 0.094, fin, -0.63)
			for i = 1, 5 do
				local dx = i * 0.28 - 0.94
				local z = h * 0.339 * math.sqrt(math.max(0, 1 - ((dx + 0.32) / 1.25) ^ 2))
				oval(
					dx,
					0.09,
					z * k,
					if index == 3 then 0.077 else 0.112,
					if index == 3 then 0.5 else 0.067,
					0.045,
					if index > 3 then "d1d79a" else "4b4632",
					0.13
				)
			end
		end
	end
end
local function mesh(model, name, str)
	local em = AS:CreateEditableMesh()
	assert(em, "mesh budget")
	local data = decode(str)
	local v, fc, unit = buffer.readu16(data, 0), buffer.readu16(data, 2), buffer.readu16(data, 4)
	local vertices, colors, palette, flex = {}, {}, {}, {}
	local lo, hi = V(1e5, 1e5, 1e5), V(-1e5, -1e5, -1e5)
	local cursor = 6
	for i = 0, v - 1 do
		local pos = vec(data, cursor, unit)
		local color = col(data, cursor + 6)
		cursor += 9
		lo = lo:Min(pos)
		hi = hi:Max(pos)
		vertices[i] = em:AddVertex(pos)
		if not palette[color] then
			palette[color] = em:AddColor(color, 1)
		end
		colors[i] = palette[color]
		if
			(name == "Hazel" and pos.Y > 1)
			or (table.find({ "Trout", "Carp", "Perch", "Pike", "Lunar" }, name) and pos.X > 0.63)
		then
			table.insert(flex, { vertices[i], pos })
		end
	end
	local both = name:match("^Fir")
		or name:match("^Sedge")
		or name == "Fern"
		or name == "Reeds"
		or name == "Mantle"
		or (#flex > 0 and name ~= "Hazel")
	local function triangle(a, b, c)
		local id = em:AddTriangle(vertices[a], vertices[b], vertices[c])
		em:SetFaceColors(id, { colors[a], colors[b], colors[c] })
	end
	for k = 1, fc do
		local a, b, c =
			buffer.readu16(data, cursor), buffer.readu16(data, cursor + 2), buffer.readu16(data, cursor + 4)
		cursor += 6
		triangle(a, b, c)

		if k % 1600 == 0 then
			task.wait()
		end
	end
	local mp = AS:CreateMeshPartAsync(Content.fromObject(em))
	if both then
		pcall(function()
			mp.DoubleSided = true
		end)
	end
	finish(mp)
	mp.Color = Color3.new(1, 1, 1)
	mp.CFrame = CF((lo + hi) * 0.5)
	mp.Material = if name == "Lodge" or name == "Pier"
		then M.Wood
		else if name == "Belfry" or name:match("^Karst") then M.Rock else M.SmoothPlastic
	mp.Parent = model
	return em, flex
end
function Models.load(name)
	if cache[name] then
		return cache[name]
	end
	if building[name] then
		repeat
			task.wait()
		until cache[name]
		return cache[name]
	end
	building[name] = true
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = CF()
	local raw = require(Geo:WaitForChild(name))
	local ok, em, flex = false, nil, nil
	if allowed then
		ok, em, flex = pcall(mesh, model, name, raw[1])
		if not ok then
			if name == "Hazel" or string.find(tostring(em), "permission") then
				allowed = false
			end
			warn("Lake • modelo alternativo", name, em)
			em = nil
			model:ClearAllChildren()
		end
	end
	if not ok then
		if #raw[2] > 0 then
			proxy(model, name, raw[2])
		else
			organic(model, name)
		end
	end
	model.WorldPivot = CF()
	cache[name] = { model = model, mesh = em, flex = flex }
	building[name] = nil
	return cache[name]
end
function Models.make(name, cf, scale, parent, shadow)
	local source = Models.load(name)
	local m = source.model:Clone()
	if scale and math.abs(scale - 1) > 0.001 then
		m:ScaleTo(scale)
	end
	if not shadow then
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				p.CastShadow = false
			end
		end
	end
	m:PivotTo(cf)
	m.Parent = parent
	return m
end
function Models.hasMesh(name)
	return cache[name] and cache[name].mesh ~= nil
end
function Models.flex(name, n)
	local data = cache[name]
	if not data or not data.mesh then
		return
	end
	for _, v in data.flex do
		local p = v[2]
		local v3 = if name == "Hazel"
			then V(0, -0.34, -1.64) * n * ((p.Y - 1) / 6.6) ^ 2
			else V(0, 0, n * (p.X - 0.63) ^ 2 * 0.31)
		data.mesh:SetPosition(v[1], p + v3)
	end
end
function Models.coat(parent)
	local outfit = Instance.new("Model")
	outfit.Name = "Andarilho"
	outfit.WorldPivot = CF()
	part(outfit, "Round", CF(0, 0.6, 0), V(2.37, 1.04, 1.32), "334b47", M.Fabric)
	part(outfit, "Round", CF(0, -0.07, 0), V(2.28, 2.36, 1.25), "485953", M.Fabric)
	part(outfit, "Round", CF(0, -0.85, 0), V(2.24, 0.46, 1.26), "5c3f2c", M.Leather)
	part(outfit, "Round", CF(-0.69, 0.59, -0.54), V(0.38, 0.38, 0.14), "c69753", M.Metal)
	rod(outfit, V(-0.8, 0.74, -0.57), V(0.8, -0.85, -0.57), 0.18, 0.07, "79513a", M.Leather, true)
	outfit.WorldPivot = CF()
	outfit.Parent = parent
	return outfit
end
return Models
