local Players = game:GetService("Players")
Players.CharacterAutoLoads = false
local RS = game:GetService("ReplicatedStorage")
local Party = RS:WaitForChild("Party")
local D = RS.Disco
local R = require(D.Rules)
local S = require(D.Store)
local Match = require(D.Match)(R)
local Profiles = require(script.Parent.Profiles)
local W = require(script.Parent.World)
local rng = Random.new()
local users, field = {}, {}
local current, host, countdown = nil, nil, nil
local state = { phase = "Lobby", ids = {}, count = 0 }
local function now()
	return workspace:GetServerTimeNow()
end
local function dev(p)
	return string.lower(p.Name) == "hindraa3"
end
local function send(u, notice)
	if not u.plr.Parent then
		return
	end
	u.skin = u.data.chairs
	if u.model then
		u.model:SetAttribute("Dance", u.data.dances)
		u.model:SetAttribute("AFK", u.afk)
	end
	Party:FireClient(u.plr, "me", u.data, u.afk, u.saved, notice)
end
local function publish(s)
	state = s
	Party:FireAllClients("state", s)
end
local function rankings()
	local ranks = {}
	for p, u in pairs(users) do
		table.insert(ranks, { name = p.DisplayName, wins = u.data.wins, xp = u.data.xp })
	end
	table.sort(ranks, function(a, b)
		return a.wins > b.wins or (a.wins == b.wins and a.xp > b.xp)
	end)
	Party:FireAllClients("rank", ranks)
end
local function avatar(p, u)
	local m = W.spawn(p)
	if not m then
		return
	end
	u.model = m
	u.left = false
	send(u)
	m.Humanoid.Died:Connect(function()
		if users[p] ~= u or u.model ~= m then
			return
		end
		u.left = true
		task.delay(2, function()
			if users[p] == u then
				-- A reset is a forfeit, the new avatar waits for the next match.
				local replacement = table.clone(u)
				replacement.model = nil
				users[p] = replacement
				avatar(p, replacement)
			end
		end)
	end)
end
local function added(p)
	local data, saved, daily = Profiles.load(p)
	if not data or not p.Parent then
		return
	end
	local u =
		{ id = p.UserId, name = p.DisplayName, plr = p, data = data, afk = false, saved = saved, skin = data.chairs }
	users[p] = u
	send(u, daily and "+60 DC  •  Bônus diário" or nil)
	rankings()
	avatar(p, u)
end
Players.PlayerAdded:Connect(added)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(added, p)
end
Players.PlayerRemoving:Connect(function(p)
	local u = users[p]
	if u then
		u.left = true
		users[p] = nil
	end
	rankings()
	Profiles.flush(p, true)
end)
local hooks = {
	publish = publish,
	pose = function(u, ...)
		if not u.left and u.model and u.model.Parent then
			W.pose(u.model, ...)
		end
	end,
	out = function(u)
		W.out(u.model)
	end,
	award = function(u, rounds, rank, training)
		if u.bot or u.left or training then
			return
		end
		local n = S.award(u.data, rounds, rank, false)
		send(u, rank .. "º lugar  •  +" .. n .. " DC")
		rankings()
	end,
}
local function start(list, owner)
	host = owner
	field = list
	countdown = nil
	current = Match.new(list, owner ~= nil, rng, hooks, now())
end
local function clear()
	for _, u in ipairs(field) do
		if u.bot then
			u.model:Destroy()
		elseif not u.left and u.model and u.model.Parent then
			W.lobby(u.model)
		end
	end
	current = nil
	host = nil
	field = {}
	countdown = nil
	publish({ phase = "Lobby", ids = {}, count = 0 })
end
local function queue()
	local list = {}
	for _, u in pairs(users) do
		if u.model and u.model.Parent and not u.left and not u.afk then
			table.insert(list, u)
		end
	end
	table.sort(list, function(a, b)
		return (a.played or 0) < (b.played or 0)
	end)
	while #list > 20 do
		table.remove(list)
	end
	return list
end
local function practice(p, u, count)
	if current or u.left or not u.model or #queue() >= 2 then
		send(u, "Treino indisponível durante a partida")
		return
	end
	local list = { u }
	for i = 1, count - 1 do
		local bot = W.bot(i)
		bot:SetAttribute("Dance", i % 8 + 1)
		table.insert(list, { id = -9000 - i, bot = true, model = bot, name = bot.Name, skin = i % 10 + 1 })
	end
	start(list, p)
end
local flood = {}
Players.PlayerRemoving:Connect(function(p)
	flood[p] = nil
end)
Party.OnServerEvent:Connect(function(p, cmd, a, b)
	local t = now()
	local limit = flood[p]
	if not limit or t - limit.at >= 1 then
		limit = { at = t, n = 0 }
		flood[p] = limit
	end
	limit.n += 1
	if limit.n > 45 then
		return
	end
	local u = users[p]
	if cmd == "hello" and limit.n < 5 then
		Party:FireClient(p, "state", state)
		if u then
			send(u)
			rankings()
		end
		return
	end
	if not u or u.left then
		return
	end
	if cmd == "move" then
		if current and state.phase == "Rush" and R.input(a, b) and table.find(current.active, u) then
			u.dx = a
			u.dz = b
			u.moveTime = t
		end
		return
	end
	if t - (u.last or 0) < 0.12 then
		return
	end
	u.last = t
	if cmd == "afk" and (not current or not table.find(current.active, u)) then
		u.afk = not u.afk
		send(u)
	elseif cmd == "item" and (not current or not table.find(current.active, u)) then
		if S.choose(u.data, a, b) then
			send(u, "Equipado!")
		else
			send(u, "Saldo insuficiente")
		end
	elseif cmd == "train" then
		practice(p, u, 6)
	elseif cmd == "start" and dev(p) then
		practice(p, u, 20)
	elseif cmd == "exit" and p == host then
		clear()
	elseif p == host and dev(p) and current then
		current:dev(cmd, a, t)
	end
end)
local acc = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	acc += dt
	if acc < (current and 1 / 30 or 0.25) then
		return
	end
	acc = 0
	local t = now()
	if current then
		if host and (not users[host] or field[1].left or #queue() >= 2) then
			if users[host] and not field[1].left then
				send(users[host], "A fila abriu para uma partida real!")
			end
			clear()
			return
		end
		if current:tick(t) then
			clear()
		end
	else
		local list = queue()
		if #list < 2 then
			countdown = nil
		elseif not countdown then
			countdown = t + 15
		end
		if countdown and t >= countdown then
			for _, u in ipairs(list) do
				u.played = t
			end
			start(list, nil)
		elseif state.finish ~= countdown or state.count ~= #list then
			publish({ phase = "Lobby", finish = countdown, count = #list, ids = {} })
		end
	end
end)
