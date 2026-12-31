local models = require(script.Parent.Models)
local B = {}
local mats =
	{ S = Enum.Material.SmoothPlastic, N = Enum.Material.Neon, W = Enum.Material.Wood, M = Enum.Material.Metal }
function B.part(parent, shape, size, cf, color, mat, solid)
	local p = Instance.new("Part")
	if shape == "s" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "c" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mats[mat] or mats.S
	p.Color = Color3.fromHex(color)
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end
function B.make(name, cf, parent)
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = cf
	for i, t in ipairs(models[name]) do
		local frame = cf * CFrame.new(t[4], t[5], t[6], table.unpack(t, 10, 18))
		local p = B.part(model, t[1], Vector3.new(t[7], t[8], t[9]), frame, t[2], t[3])
		p.Name = tostring(i)
	end
	model.Parent = parent
	return model
end
return B
