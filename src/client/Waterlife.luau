local Models = require(script.Parent.Models)
local lake = require(game.ReplicatedStorage.Lake.Lake)
local species = require(game.ReplicatedStorage.Lake.Species)
local world = require(script.Parent.Scenery)
local weather = require(script.Parent.Weather)
local audio = require(script.Parent.Audio)
local rig = require(script.Parent.Animation)
local Players = game:GetService("Players")
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local life = { actors = {} }
local natives = {}
local function transform(pos, heading, wave)
	return CFrame.lookAt(pos, pos + heading) * A(0, -math.pi / 2 + wave, 0)
end
local function line(a)
	local rod = Instance.new("Attachment")
	rod.Parent = workspace.Terrain
	local bob = Instance.new("Attachment")
	bob.Parent = workspace.Terrain
	local l = Instance.new("Beam")
	l.Attachment0 = rod
	l.Attachment1 = bob
	l.Width0 = 0.022
	l.Width1 = 0.014
	l.Segments = 9
	l.FaceCamera = true
	l.Color = ColorSequence.new(Color3.fromRGB(216, 202, 164))
	l.Transparency = NumberSequence.new(0.2)
	l.Parent = rod
	a.ends = { rod, bob }
	a.line = l
	a.float = Models.make("Float", CF(), 1, world.world)
end
local function clear(a)
	if a.float then
		a.float:Destroy()
		a.float = nil
		for _, e in a.ends do
			e:Destroy()
		end
	end
	if a.fish then
		a.fish:Destroy()
		a.fish = nil
	end
	a.lastPos = nil
	a.launch = nil
	a.struggle = nil
	a.land = nil
	a.good = nil
	a.prev = nil
	a.direction = nil
end
function life.remove(id)
	local a = life.actors[id]
	if not a then
		return
	end
	clear(a)
	if a.rig then
		rig.stop(a.rig)
	end
	life.actors[id] = nil
end
function life.state(id, s)
	local a = life.actors[id]
	if not a then
		a = {}
		life.actors[id] = a
	end
	if a.state and s.seq < a.state.seq then
		return
	end
	local before = a.state and a.state.phase
	if before ~= s.phase then
		if s.phase == "Ready" or s.phase == "Charge" then
			clear(a)
		end
		if s.phase == "Wait" and s.cast then
			weather.ring(s.cast, 4.4)
			task.delay(0.22, weather.ring, s.cast, 3.3)
			if a.fish then
				a.fish:Destroy()
				a.fish = nil
			end
		end
		if s.phase == "Bite" and s.cast then
			weather.ring(s.cast, 3.7)
		end
		if id == Players.LocalPlayer.UserId then
			audio.play(s.phase)
		end
	end
	if s.run == 1 and a.state and a.state.run == 0 and id == Players.LocalPlayer.UserId then
		audio.play("Strain")
	end
	a.state = s
end
local function step(a, id, dt, now)
	local player = Players:GetPlayerByUserId(id)
	local c = player and player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if
		not root
		or not c:FindFirstChildOfClass("Humanoid")
		or c:FindFirstChildOfClass("Humanoid").Health <= 0
		or (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude > 195
	then
		if a.rig then
			clear(a)
			rig.stop(a.rig)
			a.rig = nil
		end
		return
	end
	if a.rig and c ~= a.rig.c then
		clear(a)
		rig.stop(a.rig)
		a.rig = nil
	end
	if not a.rig then
		a.rig = rig.start(c, world.world)
	end
	local s = a.state
	local tip = rig.step(a.rig, s, dt, player == Players.LocalPlayer)
	if not tip or not s.cast or not s.rod or s.phase == "Ready" or s.phase == "Charge" then
		return
	end
	if not a.float then
		line(a)
	end
	local age = s.age + math.max(0, now - s.at)
	local bob = s.cast + V(0, 0.12 + 0.077 * math.sin(now * 3), 0)
	local speed = 1
	if s.phase == "Flight" then
		a.launch = a.launch or tip
		bob = lake.arc(a.launch, s.cast, age / s.duration, (a.launch - s.cast).Magnitude, Vector3.yAxis)
	elseif s.phase == "Inspect" then
		bob += V(0.12 * math.sin(age * 16), -0.16 * math.abs(math.sin(age * 8)), 0)
	elseif s.phase == "Bite" then
		bob -= V(0, 0.74 + 0.21 * math.sin(age * 16), 0)
	elseif s.phase == "Fight" then
		local dir = (s.cast - root.Position).Unit
		a.struggle = (a.struggle or 0) + (s.dir - (a.struggle or 0)) * math.min(dt * 3, 1)
		local finish = V(root.Position.X, 0, root.Position.Z) + V(dir.X, 0, dir.Z) * 6
		bob = bob:Lerp(finish, s.progress)
			+ dir:Cross(Vector3.yAxis) * a.struggle * (if s.run == 1 then 5 else 2.3)
		if lake.height(bob.X, -bob.Z) > -0.9 then
			bob = a.good or s.cast
		else
			a.good = bob
		end
		speed = if s.run == 1 then 2.6 else 1.5
		if s.run == 1 and (a.splash or 0) < now then
			weather.ring(bob, 3.7)
			a.splash = now + 0.39
		end
	elseif s.phase == "Catch" then
		local goal = root.Position + root.CFrame.LookVector * 2.7 + V(0, 1.45, 0)
		a.land = a.land or a.lastPos or s.cast
		bob = lake.arc(a.land, goal, math.min(1, age * 1.65), 5, Vector3.yAxis)
		speed = 2
	end
	a.float:PivotTo(CF(bob) * A(0.11 * math.sin(now * 3), 0, math.sin(now * 2) * 0.08))
	a.ends[1].WorldCFrame = CF(tip) * A(0, 0, -math.pi * 0.5)
	a.ends[2].WorldCFrame = CF(bob) * A(0, 0, math.pi * 0.5)
	local sag = if s.phase == "Flight"
		then 0.3
		elseif s.phase == "Fight" then 0.5 * (1 - math.min(s.tension, 1))
		else math.min(3, (bob - tip).Magnitude * 0.066)
	a.line.CurveSize0 = sag
	a.line.CurveSize1 = sag
	if s.kind and s.phase ~= "Wait" then
		if not a.fish then
			a.fish = Models.make(s.kind, CF(), if s.phase == "Catch" then 0.94 else 0.76, world.world)
		end
		local fishPos = bob - V(0, 0.62, 0)
		if s.phase == "Inspect" then
			fishPos += V(math.max(0, 1.3 - age) * 4, 0, math.sin(age * 3) * 0.64)
		end
		local move = if a.prev then fishPos - a.prev else Vector3.xAxis
		a.prev = fishPos
		if s.phase == "Catch" then
			a.fish:PivotTo(
				CF(fishPos)
					* root.CFrame.Rotation
					* A(0, 0.32 * math.sin(age * 4), -0.4 + 0.11 * math.cos(age * 13))
			)
		else
			local h = if move.Magnitude > 0.005 then move.Unit else Vector3.xAxis
			local v = V(h.X, 0, h.Z)
			a.direction = (a.direction or Vector3.xAxis):Lerp(v, math.min(1, dt * 7))
			if a.direction.Magnitude > 0.01 then
				a.fish:PivotTo(transform(fishPos, a.direction, 0.18 * math.sin(age * 9 * speed)))
			end
		end
	end
	a.lastPos = bob
end
local cooldown = 0
function life.update(dt, now)
	for id, a in life.actors do
		if a.state then
			step(a, id, dt, now)
		end
	end
	if now < cooldown then
		return
	end
	cooldown = now + 1 / ({ 9, 13, 18, 23 })[world.quality]
	for i, s in species do
		Models.flex(s.id, math.sin((now % 1000) * s.speed * 6 + i))
	end
	for i, k in natives do
		local t = now % 7200
		local near = (k.home - workspace.CurrentCamera.CFrame.Position).Magnitude
			< ({ 68, 94, 132, 175 })[world.quality]
		if not near or (k.luna and not (weather.now and weather.now.lunar)) then
			if k.ob then
				k.ob:Destroy()
				k.ob = nil
			end
			continue
		end
		if not k.ob then
			k.ob = Models.make(k.spec.id, CF(k.home), k.size, world.world)
		end
		local phase = t * 0.18 * k.spec.speed + i + math.sin(t * 0.84 + i) * 0.17
		local p = k.home + V(8 * math.cos(phase), 0.31 * math.cos(i + t * 1.8), 6 * math.sin(phase))
		k.ob:PivotTo(
			transform(
				p,
				V(-8 * math.sin(phase), 0, 6 * math.cos(phase)),
				math.sin(i + t * 6 * k.spec.speed) * 0.13
			)
		)
		if math.sin(t * 0.83 + i) > 0.992 and (k.next or 0) < now then
			weather.ring(p, 1.8)
			k.next = now + 6
		end
	end
end
function life.init()
	for _, s in species do
		Models.load(s.id)
	end
	for i = 1, 62 do
		local a = math.floor(i / 3) * math.pi / 10
		local p = V(173 * math.cos(a) + (i % 3) * 2, -1.1 - (i % 4) * 0.35, 143 * math.sin(a) + i % 3 * 2)
		if i <= 5 then
			p = V(-15 + i * 5, -0.9 - i * 0.14, 125 - i * 0.7)
		end
		local moon = i == 61
		if moon then
			p = V(-12, -1.15, -140)
		end
		if lake.height(p.X, -p.Z) < -5 then
			table.insert(
				natives,
				{ home = p, luna = moon, spec = species[if moon then 5 else i % 4 + 1], size = 0.48
					+ 0.12 * (i % 4) }
			)
		end
	end
end
return life
