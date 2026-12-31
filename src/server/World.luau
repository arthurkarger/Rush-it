local RS = game:GetService("ReplicatedStorage")
local B = require(RS.Disco.Build)
local Rig = require(RS.Disco.Rig)
local Players = game:GetService("Players")
local physics = game:GetService("PhysicsService")
local v, cf = Vector3.new, CFrame.new
local W = {}
local map = Instance.new("Model")
map.Name = "Disco Dome"
map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
map.Parent = workspace
local function floor(size, at, rot)
	local p = B.part(map, "b", size, at * (rot or cf()), "20163F", "S", true)
	p.Transparency = 1
	return p
end
floor(v(68, 1, 25), cf(0, 5.5, 52))
for _, s in ipairs({ -1, 1 }) do
	floor(v(1, 14, 25), cf(34 * s, 12, 52))
	floor(v(68, 14, 1), cf(0, 12, 52 + s * 12.5))
end
floor(v(74, 1, 74), cf(0, -0.5, 0))
for _, k in ipairs({ -23, 23, 0 }) do
	local p = floor(v(9, 0.25, 9), cf(k, 6.12, 57))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = k == -23 and "Cadeiras" or k == 23 and "Danças" or "Treino"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 7
	prompt.Parent = p
	prompt.Triggered:Connect(function(user)
		if user.Character and (user.Character:GetPivot().Position - p.Position).Magnitude < 9 then
			RS.Party:FireClient(user, "shop", k == -23 and "chairs" or k == 23 and "dances" or "train")
		end
	end)
end
physics:RegisterCollisionGroup("Dancers")
physics:CollisionGroupSetCollidable("Dancers", "Dancers", false)
local function setup(m, id)
	m:SetAttribute("Contestant", id)
	local root = m:FindFirstChild("HumanoidRootPart")
	root.Anchored = true
	m.PrimaryPart = root
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.WalkSpeed = 18
	hum.UseJumpPower = true
	hum.JumpPower = 42
	hum.BreakJointsOnDeath = false
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Dancers"
		elseif p:IsA("Script") or p:IsA("LocalScript") then
			p:Destroy()
		end
	end
	m.Parent = workspace
	return m
end
function W.bot(i)
	local m = Rig.dummy(i)
	m:PivotTo(cf(0, 4, 0))
	return setup(m, -9000 - i)
end
function W.spawn(user)
	local ok, m = pcall(function()
		local desc = Players:GetHumanoidDescriptionFromUserIdAsync(user.UserId)
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R6)
	end)
	if not user.Parent then
		if ok then
			m:Destroy()
		end
		return
	end
	if not ok then
		m = Rig.dummy(user.UserId % 5 + 1)
	end
	m.Name = user.Name
	m:PivotTo(cf(0, 10, 46))
	if user.Character then
		user.Character:Destroy()
	end
	setup(m, user.UserId)
	user.Character = m
	W.lobby(m)
	return m
end
function W.lobby(m)
	if not m or not m.Parent or not m.PrimaryPart then
		return
	end
	m:SetAttribute("Pose", "Free")
	local root = m.PrimaryPart
	root.Anchored = true
	root.CFrame = cf(math.random(-11, 11), 9.25, math.random(44, 50))
	m.Humanoid.AutoRotate = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.Anchored = false
end
function W.pose(m, pose, x, y, z, a)
	local root = m.PrimaryPart
	root.Anchored = true
	m.Humanoid.AutoRotate = false
	if m:GetAttribute("Pose") ~= pose then
		m:SetAttribute("Pose", pose)
	end
	root.CFrame = cf(x, y, z) * CFrame.Angles(0, a, 0)
end
function W.out(m)
	if not m or not m.PrimaryPart then
		return
	end
	local r = m.PrimaryPart
	m:SetAttribute("Pose", "Out")
	local diff = r.Position * Vector3.new(1, 0, 1)
	local dir = diff.Magnitude > 0.1 and diff.Unit or v(0, 0, 1)
	r.Anchored = false
	m.Humanoid.PlatformStand = true
	pcall(function()
		r:SetNetworkOwner(nil)
	end)
	r.AssemblyLinearVelocity = dir * 20 + v(0, 30, 0)
	r.AssemblyAngularVelocity = v(6, 3, 4)
	task.delay(1.03, function()
		if m.Parent and m:GetAttribute("Pose") == "Out" then
			m.Humanoid.PlatformStand = false
			if m:GetAttribute("Contestant") < 0 and m.Name:sub(1, 3) == "DJ " then
				m:Destroy()
			else
				W.lobby(m)
				pcall(function()
					r:SetNetworkOwnershipAuto()
				end)
			end
		end
	end)
end
return W
