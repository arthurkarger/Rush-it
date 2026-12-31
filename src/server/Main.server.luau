local Players = game:GetService("Players")
Players.CharacterAutoLoads = false
local S = game.ReplicatedStorage.Lake
local E = game.ReplicatedStorage.Angling
local Lake = require(S.Lake)
local climate = require(S.Climate)
local species = require(S.Species)
local fishing = require(script.Parent.Fishing)
local choose = require(script.Parent.Ecology)
local bag = require(script.Parent.Inventory)
local economy = require(script.Parent.Economy)
local db = require(script.Parent.Persistence)
local now = os.clock
local V = Vector3.new
local epoch = workspace:GetServerTimeNow()
workspace:SetAttribute("LakeStart", epoch)
local sessions, loading = {}, {}
local rng = Random.new()
local function roll()
	return rng:NextNumber()
end
local function root(p)
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if c and h and h.Health > 0 then
		return c:FindFirstChild("HumanoidRootPart")
	end
end
local function closeToShop(p)
	local r = root(p)
	return r and (r.Position - V(-20, 8.64, 192.6)).Magnitude < 12.5
end
local function profile(p, s)
	E:FireClient(p, "Bag", s.data, s.temp == true)
end
local function area(p, s, action)
	local f = s.f
	local r = root(p)
	local state = {
		phase = f.phase,
		seq = f.seq,
		age = f.age,
		duration = f.duration,
		dir = f.dir or 0,
		run = f.run or 0,
		progress = f.progress or 0,
		tension = f.tension or 0,
		cast = s.point,
		rod = s.rod,
		kind = if f.species
				and (f.phase == "Inspect" or f.phase == "Bite" or f.phase == "Fight" or f.phase == "Catch")
			then f.species.id
			else nil,
		msg = f.message,
		weight = if f.phase == "Catch" then f.kg else nil,
		record = s.record,
		at = workspace:GetServerTimeNow(),
	}
	for _, other in Players:GetPlayers() do
		local o = root(other)
		if other == p or action or (o and r and (r.Position - o.Position).Magnitude < 180) then
			E:FireClient(other, "State", p.UserId, state)
		end
	end
	s.sent = now()
	s.seq = f.seq
	f.message = nil
end
local function reset(p, s, reason, unequip)
	if unequip then
		s.rod = false
	end
	s.point = nil
	s.origin = nil
	fishing.abort(s.f, reason)
	area(p, s, true)
end
local ready = false
local function spawnPlayer(p, s)
	if not p.Parent or s.leaving then
		return
	end
	local ok = pcall(function()
		p:LoadCharacterAsync()
	end)
	if not ok or not p.Parent then
		return
	end
	local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed = 13
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.Died:Once(function()
			reset(p, s, nil, true)
			task.delay(3, spawnPlayer, p, s)
		end)
	end
end
local function join(p)
	if loading[p] or sessions[p] then
		return
	end
	loading[p] = true
	local s = db.open(p.UserId)
	loading[p] = nil
	if not s then
		p:Kick("Seu diário ainda está ocupado. Entre novamente em alguns instantes.")
		return
	end
	if not p.Parent then
		db.save(s, true)
		return
	end
	s.f = fishing.new()
	s.rod = false
	s.last = 0
	s.sent = 0
	s.tokens = 16
	sessions[p] = s
	repeat
		task.wait(0.2)
	until ready or not p.Parent
	if p.Parent then
		spawnPlayer(p, s)
	end
end
local function leave(p)
	local s = sessions[p]
	if not s or s.leaving then
		return
	end
	s.leaving = true
	reset(p, s, nil, true)
	db.save(s, true)
	sessions[p] = nil
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }
E.OnServerEvent:Connect(function(p, op, arg, z)
	local s = sessions[p]
	if not s or s.leaving or s.lost then
		return
	end
	local t = now()
	s.tokens = math.min(16, s.tokens + (t - s.last) * 9)
	s.last = t
	if s.tokens < 1 then
		return
	end
	s.tokens -= 1
	local f, r = s.f, root(p)
	if op == "Hello" then
		profile(p, s)
		area(p, s, false)
		for other, v in sessions do
			if other ~= p and v.rod then
				area(other, v, false)
			end
		end
		return
	end
	if not r or not ready then
		return
	end
	local h = p.Character:FindFirstChildOfClass("Humanoid")
	if op == "Rod" then
		s.rod = not s.rod
		reset(p, s, nil, false)
	elseif op == "Cancel" then
		reset(p, s, nil, false)
	elseif op == "Sprint" then
		h.WalkSpeed = if arg == true and f.phase == "Ready" then 21 else 13
	elseif op == "Bait" and f.phase == "Ready" and (arg == 1 or arg == 2 or arg == 3) then
		s.data.bait = arg
		profile(p, s)
	elseif
		op == "Sell"
		and closeToShop(p)
		and f.phase == "Ready"
		and type(arg) == "number"
		and (arg == 0 or species[arg])
	then
		local coins, n = economy.sell(s.data, species, arg)
		profile(p, s)
		E:FireClient(
			p,
			"Toast",
			if n > 0 then n .. " vendidos  ·  +" .. coins .. " moedas" else "Sem peixes para vender"
		)
	elseif op == "Down" and s.rod then
		if f.phase == "Ready" then
			if #s.data.bag >= 80 then
				E:FireClient(p, "Toast", "Cesto cheio • procure Elias na cabana")
				return
			end
			if h:GetState() == Enum.HumanoidStateType.Swimming then
				E:FireClient(p, "Toast", "Volte à margem")
				return
			end
			fishing.charge(f)
			s.charge = t
			s.record = false
			s.point = nil
			s.origin = r.Position
			h.WalkSpeed = 13
			area(p, s, true)
		elseif f.phase == "Bite" then
			fishing.hook(f)
			area(p, s, true)
		elseif f.phase == "Fight" then
			f.hold = true
		end
	elseif op == "Up" and s.rod then
		if f.phase == "Charge" then
			local tx, ty, dist = Lake.cast(r.Position.X, -r.Position.Z, arg, z, t - s.charge)
			local hit = tx and workspace:Raycast(V(tx, 40, -ty), V(0, -110, 0), params)
			if not hit or hit.Material ~= Enum.Material.Water or r.Position.Y < 1.6 or r.Position.Y > 19 then
				reset(p, s, "Mire na água livre", false)
				return
			end
			s.point = V(tx, 0, -ty)
			s.origin = r.Position
			fishing.cast(f, dist, roll)
			area(p, s, true)
		else
			fishing.release(f)
		end
	end
end)
local residual = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	residual += math.min(dt, 0.25)
	while residual >= 0.05 do
		residual -= 0.05
		for p, s in sessions do
			if s.leaving then
				continue
			end
			local f = s.f
			if f.phase == "Ready" then
				continue
			end
			local r = root(p)
			if not r or (s.origin and (r.Position - s.origin).Magnitude > 9) then
				reset(p, s, "Pesca interrompida", false)
				continue
			end
			local fish, kg = fishing.step(f, 0.05, roll, function()
				local point = s.point
				return choose(
					species,
					point.X,
					-point.Z,
					-Lake.height(point.X, -point.Z),
					climate.at(workspace:GetServerTimeNow() - epoch),
					s.data.bait,
					roll
				)
			end)
			if fish then
				local ok, best = bag.add(s.data, table.find(species, fish), kg)
				s.record = best
				if ok then
					profile(p, s)
				end
			end
			local changed = s.seq ~= f.seq
			if changed or now() - s.sent > (if f.phase == "Fight" then 0.11 else 0.65) then
				area(p, s, changed)
			end
		end
	end
end)
game:BindToClose(function()
	for p in sessions do
		task.spawn(leave, p)
	end
	local endAt = now() + 25
	while (next(sessions) or next(loading)) and now() < endAt do
		task.wait(0.15)
	end
end)
task.spawn(function()
	while task.wait(48) do
		for p, s in sessions do
			if not s.leaving then
				task.spawn(function()
					if not db.save(s, false) and (s.lost or os.time() + 50 >= s.expires) then
						p:Kick("Não foi possível renovar o diário. Reconecte para proteger seu progresso.")
					end
				end)
			end
		end
	end
end)
local prompt = require(script.Parent.World)()
prompt.Triggered:Connect(function(p)
	local s = sessions[p]
	if s and closeToShop(p) then
		reset(p, s, nil, true)
		profile(p, s)
		E:FireClient(p, "Shop")
	end
end)
ready = true
