local clips = require(game.ReplicatedStorage.Lake.Clips)
local models = require(script.Parent.Models)
local anim = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local function joint(c, name, r6)
	return c:FindFirstChild(name, true) or c:FindFirstChild(r6, true)
end
function anim.start(c, folder)
	local t = { c = c, pose = { 0, 0, 0, 0, 0 }, began = time(), last = "Stow" }
	t.right = joint(c, "RightShoulder", "Right Shoulder")
	t.left = joint(c, "LeftShoulder", "Left Shoulder")
	t.body = joint(c, "Waist", "RootJoint")
	t.coat = models.coat(folder)
	t.cape = models.make("Mantle", CF(), 1, folder)
	t.rod = models.make("Hazel", CF(), 1, nil)
	t.folder = folder
	return t
end
local function bend(m, angles, weight)
	if not m or not m:IsA("Motor6D") or not m.Part0 or weight < 0.01 then
		return
	end
	local basis = m.C0.Rotation
	m.Transform = m.Transform:Lerp(basis:Inverse() * angles * basis, weight)
end
function anim.step(t, s, dt, own)
	local c = t.c
	local root = c:FindFirstChild("HumanoidRootPart")
	local hand = joint(c, "RightHand", "Right Arm")
	if not root or not hand then
		return
	end
	local pose = if not s.rod
		then "Stow"
		elseif s.phase == "Ready" then "Equip"
		elseif s.phase == "Fight" and s.run == 1 then "Strain"
		else s.phase
	if t.last ~= pose then
		t.last = pose
		t.began = time()
	end
	local age = time() - t.began
	local curve = clips[pose] or clips.Equip
	local i = if pose == "Fight"
			or pose == "Wait"
			or pose == "Equip" and age > 0.52
		then #curve
		else math.min(#curve, math.floor(30 * age) + 1)
	local row = curve[i]
	for k = 1, 5 do
		t.pose[k] += (row[k] - t.pose[k]) * (1 - math.exp(-dt * 16))
	end
	local r, l, sp, tip, inward = table.unpack(t.pose)
	local flow = math.sin(time() * 2.45)
	local pressure = if pose == "Strain" or pose == "Fight" then s.tension else 0
	local reel = if pose == "Fight" or pose == "Strain" then math.sin(time() * 13) * 14 else flow * 2
	local weight = if s.rod then 1 else math.clamp(1 - age * 2.65, 0, 1)
	bend(t.right, A(rad(r + flow), rad(inward), rad(-inward * 0.24)), weight)
	bend(t.left, A(rad(l + reel), -rad(inward * 1.51), rad(6)), weight)
	bend(t.body, A(rad(-sp + flow * 0.97), rad(s.dir * 9), 0), 0.74 * weight)
	local sway = math.min(root.AssemblyLinearVelocity.Magnitude / 22, 1)
	local torso = c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso")
	t.coat:PivotTo(if torso then torso.CFrame else root.CFrame)
	t.cape:PivotTo(root.CFrame * CF(0, 0.19, 0.08) * A(0.05 + 0.37 * sway + 0.033 * flow, 0, flow * 0.029))
	t.rod.Parent = if weight > 0.12 then t.folder else nil
	if weight <= 0.12 then
		return root.Position
	end
	local base = hand.CFrame * CF(0, -hand.Size.Y * 0.42, 0)
	local heading = root.CFrame.Rotation
	if s.cast and pose ~= "Equip" and pose ~= "Charge" then
		local v = s.cast - root.Position
		if V(v.X, 0, v.Z).Magnitude > 0.1 then
			heading = CF():Lerp(CFrame.lookAt(Vector3.zero, V(v.X, 0, v.Z)), 1)
		end
	elseif own then
		local v = workspace.CurrentCamera.CFrame.LookVector
		if V(v.X, 0, v.Z).Magnitude > 0.1 then
			heading = CFrame.lookAt(Vector3.zero, V(v.X, 0, v.Z))
		end
	end
	local pole = CF(base.Position)
		* heading
		* A(rad(-56 + tip - pressure * 8 + flow * 1.15), rad(s.dir * 11), 0)
	t.rod:PivotTo(pole)
	if own then
		models.flex("Hazel", pressure)
	end
	return pole:PointToWorldSpace(
		V(0, 7.6 - pressure * 0.34, if models.hasMesh("Hazel") then -1.64 * pressure else 0)
	)
end
function anim.stop(t)
	t.coat:Destroy()
	t.rod:Destroy()
	t.cape:Destroy()
end
return anim
