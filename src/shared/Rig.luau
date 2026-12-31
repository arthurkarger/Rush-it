local Rig = {}
local cf, v = CFrame.new, Vector3.new
-- Simple six-piece R6 for training bots, previews and avatar service outages.
function Rig.dummy(n)
	local m = Instance.new("Model")
	m.Name = "DJ " .. n
	local function limb(name, size, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = Color3.fromHex(color)
		p.CanCollide = false
		p.Massless = true
		p.Parent = m
		return p
	end
	local r = limb("HumanoidRootPart", v(2, 2, 1), "000000")
	r.Transparency = 1
	r.Anchored = true
	r.Massless = false
	m.PrimaryPart = r
	local color = ({ "F93475", "8053FF", "07CBC6", "FFC031", "536EFF" })[(n - 1) % 5 + 1]
	local t = limb("Torso", v(2, 2, 1), color)
	local function join(a, b, name, c0, c1)
		local j = Instance.new("Motor6D")
		j.Name = name
		j.Part0 = a
		j.Part1 = b
		j.C0 = c0
		j.C1 = c1
		b.CFrame = a.CFrame * c0 * c1:Inverse()
		j.Parent = a
	end
	join(r, t, "RootJoint", cf(), cf())
	local h = limb("Head", v(1.6, 1.25, 1.23), "FFCF81")
	join(t, h, "Neck", cf(0, 1, 0), cf(0, -0.625, 0))
	local function accent(part, size, frame, c)
		local a = limb("Detail", size, c)
		a.CFrame = part.CFrame * frame
		local w = Instance.new("WeldConstraint")
		w.Part0 = part
		w.Part1 = a
		w.Parent = a
	end
	accent(h, v(1.78, 0.44, 1.32), cf(0, 0.08, 0), "191537")
	accent(h, v(1.77, 0.29, 1.46), cf(0, 0.64, 0), color)
	accent(h, v(0.48, 0.07, 0.06), cf(0, -0.33, -0.62), "401639")
	for _, s in ipairs({ -1, 1 }) do
		local side = s == 1 and "Right" or "Left"
		accent(h, v(0.25, 0.16, 0.09), cf(0.37 * s, 0.09, -0.67), "46FFFE")
		join(t, limb(side .. " Arm", v(1, 2, 1), "FFCF81"), side .. " Shoulder", cf(s, 0.6, 0), cf(-s * 0.5, 0.6, 0))
		local leg = limb(side .. " Leg", v(1, 2, 1), "30245B")
		join(t, leg, side .. " Hip", cf(0.5 * s, -1, 0), cf(0, 1, 0))
		accent(leg, v(1.015, 0.36, 1.13), cf(0, -0.81, -0.05), color)
	end
	local hum = Instance.new("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = m
	return m
end
return Rig
