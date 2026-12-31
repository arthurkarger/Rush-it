local S = require(game.ReplicatedStorage.Disco.Store)
local ds = game:GetService("DataStoreService"):GetDataStore("MusicalChairs_01")
local P = {}
local sid = game:GetService("HttpService"):GenerateGUID(false)
local users = {}
local function copy(p)
	local c = table.clone(p)
	c.owned = { chairs = table.clone(p.owned.chairs), dances = table.clone(p.owned.dances) }
	return c
end
function P.load(plr)
	local key = "user_" .. plr.UserId
	local ok, v = pcall(function()
		return ds:UpdateAsync(key, function(last)
			if last and last.session ~= sid and (last.untilTime or 0) > os.time() then
				return nil
			end
			return { session = sid, untilTime = os.time() + 155, profile = last and last.profile or S.blank() }
		end)
	end)
	local saved = ok and v ~= nil
	local p = saved and v.profile or S.blank()
	local daily = S.daily(p, math.floor(os.time() / 86400))
	users[plr] = { p = p, saved = saved, key = key }
	if not plr.Parent then
		P.flush(plr, true)
		return
	end
	return p, saved, daily
end
function P.flush(plr, closing)
	local state = users[plr]
	if not state then
		return
	end
	if state.saving then
		if not closing then
			return
		end
		repeat
			task.wait(0.1)
		until not state.saving
		if users[plr] ~= state then
			return
		end
	end
	state.saving = true
	if state.saved then
		local snapshot = copy(state.p)
		for i = 1, 3 do
			local ok, v = pcall(function()
				return ds:UpdateAsync(state.key, function(prior)
					if not prior or prior.session ~= sid then
						return nil
					end
					return { session = closing and "" or sid, untilTime = closing and 0 or os.time() + 155, profile = snapshot }
				end)
			end)
			if ok and v then
				break
			end
			if i < 3 then
				task.wait(i)
			else
				warn("Falha ao salvar perfil", plr.UserId)
			end
		end
	end
	state.saving = false
	if closing then
		users[plr] = nil
	end
end
task.spawn(function()
	while task.wait(52) do
		for user in pairs(users) do
			task.spawn(P.flush, user, false)
		end
	end
end)
game:BindToClose(function()
	for user in pairs(users) do
		task.spawn(P.flush, user, true)
	end
	local untilTime = os.clock() + 24
	while next(users) and os.clock() < untilTime do
		task.wait(0.2)
	end
end)
return P
