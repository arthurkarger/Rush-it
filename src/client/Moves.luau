local Moves = {}
local R = require(game.ReplicatedStorage.Disco.Rules)
local cf, angle = CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local cache = setmetatable({}, { __mode = "k" })
local function index(m)
	local joints = {}
	for _, j in ipairs(m:GetDescendants()) do
		if j:IsA("Motor6D") and j.Part1 then
			local base = j.C0.Rotation
			joints[j.Part1.Name] = { j, base, base:Inverse() }
		end
	end
	if joints.Torso and joints.Head then
		cache[m] = joints
	end
	return joints
end
local function move(info, f, q)
	if info then
		local j = info[1]
		local goal = info[3] * f * info[2]
		info[4] = (info[4] or cf()):Lerp(goal, q)
		j.Transform = info[4]
	end
end
function Moves.pose(m, pose, t, style, dt)
	local joints = cache[m] or index(m)
	local q = 1 - math.exp(-dt * 19)
	local beat = t * pi
	local a, b = sin(beat), cos(beat)
	local bob, lean, turn, tilt = 0, 0, 0, 0
	local l, r, la, ra, ls, rs = 0, 0, 0, 0, 0.09, -0.09
	local head = 0
	if pose == "Dance" or pose == "Win" then
		bob = math.abs(a) * 0.26
		tilt = b * 0.17
		turn = a * 0.28
		l = a * 0.43
		r = -a * 0.43
		la = -a * 0.57
		ra = a * 0.57
		if pose == "Win" then
			bob = math.abs(a) * 1.36
			ls = 2.54 + a * 0.39
			rs = -2.54 + a * 0.39
			turn = sin(beat * 0.5) * 0.75
		elseif style == 1 then
			ls = 0.5 + math.abs(a) * 0.58
			rs = -ls
		elseif style == 2 then
			local k = math.tanh(6 * a)
			turn = k * 0.5
			tilt = 0
			la = 1.2 + k * 0.8
			ra = 1.2 - k * 0.8
			l = math.max(0, k) * 0.78
			r = math.max(0, -k) * 0.78
		elseif style == 3 then
			tilt = a * 0.34
			rs = -1.63 - 1.27 * a
			ls = 0.46
			la = 0.66
			ra = 0.18
			head = 0.22 * a
		elseif style == 4 then
			la = beat * 2 % (2 * pi)
			ra = -la
			ls = 0.68
			rs = -0.68
			turn = a * 0.58
		elseif style == 5 then
			ls = 1.9 + a
			rs = -1.9 + a
			tilt = a * 0.39
			bob = 0.15 * b
			la = 0.22
			ra = 0.22
		elseif style == 6 then
			turn = 0.8 * sin(beat * 0.5)
			lean = -0.34
			ls = 1.55 + 0.24 * b
			rs = -1.55 + 0.24 * b
			la = 0
			ra = 0
		elseif style == 7 then
			ls = 0.32 + 2.43 * math.abs(a)
			rs = -ls
			bob = 0.82 * math.abs(a)
			l = 0.13
			r = 0.13
		else
			l = math.max(sin(beat * 2), 0) * 1.21
			r = math.max(-sin(beat * 2), 0) * 1.21
			la = -l
			ra = -r
			turn = 0.51 * b
			bob = math.abs(sin(beat * 2)) * 0.21
		end
	elseif pose == "Sit" then
		l = 1.55
		r = 1.55
		lean = 0.04
		la = 0.79
		ra = 0.79
		ls = 0.12
		rs = -0.12
		head = b * 0.05
	elseif pose == "Run" then
		local step = sin(t * 15)
		l = step * 1.01
		r = -l
		la = -l
		ra = l
		lean = -0.23
		turn = 0.18 * step
		bob = 0.14 * math.abs(step)
	elseif pose == "Ready" then
		lean = -0.18
		ls = 0.47
		rs = -0.47
		l = 0.19
		r = -0.19
		bob = 0.095 * b
	elseif pose == "Out" then
		ls = 1.61 + a
		rs = -1.61 + b
		la = 2 * b
		ra = 2 * a
		l = 1.2 * b
		r = -a
		tilt = 0.5 * b
	else
		bob = 0.036 * a
		turn = 0.035 * b
		ls = 0.13 + a * 0.045
		rs = -ls
	end
	move(joints.Torso, cf(0, bob, 0) * angle(lean, turn, tilt), q)
	move(joints.Head, angle(-lean * 0.57 + head, -turn * 0.5, -tilt * 0.63), q)
	move(joints["Left Arm"], angle(la, 0, -ls), q)
	move(joints["Right Arm"], angle(ra, 0, -rs), q)
	move(joints["Left Leg"], angle(l, 0, 0), q)
	move(joints["Right Leg"], angle(r, 0, 0), q)
end
function Moves.connect(state)
	local models = {}
	local function add(m)
		if not m:IsA("Model") then
			return
		end
		if m:GetAttribute("Contestant") then
			models[m] = true
		else
			task.defer(function()
				if m:GetAttribute("Contestant") then
					models[m] = true
				end
			end)
		end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		add(m)
	end
	workspace.ChildAdded:Connect(add)
	workspace.ChildRemoved:Connect(function(m)
		models[m] = nil
		cache[m] = nil
	end)
	game:GetService("RunService").PreSimulation:Connect(function(dt)
		local s = state()
		local t = workspace:GetServerTimeNow()
		for m in pairs(models) do
			if m.PrimaryPart then
				local pose = m:GetAttribute("Pose") or "Free"
				if pose == "Free" and m.PrimaryPart.AssemblyLinearVelocity.Magnitude > 2 then
					pose = "Run"
				end
				if pose == "Dance" and s.phase == "Dance" and m.PrimaryPart.Anchored then
					local slot = table.find(s.ids, m:GetAttribute("Contestant"))
					if slot then
						local x, z, a = R.orbit(s, slot, math.max(0, t - s.start))
						m.PrimaryPart.CFrame = cf(x, 3, z) * angle(0, a, 0)
					end
				end
				local stamp = pose == "Dance" and math.max(0, t - (s.start or t)) * (s.bpm or 120) / 60 or t
				Moves.pose(m, pose, stamp, m:GetAttribute("Dance") or 1, dt)
			end
		end
	end)
end
return Moves
