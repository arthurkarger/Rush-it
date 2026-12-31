local Http = game:GetService("HttpService")
local db = game:GetService("DataStoreService"):GetDataStore("ForgottenLake_v1")
local inventory = require(script.Parent.Inventory)
local P = {}
local function update(s, opening, closing)
	for i = 1, 3 do
		local ok, data = pcall(function()
			return db:UpdateAsync("angler/" .. s.id, function(old)
				old = old or {}
				if opening then
					if old.owner and old.owner ~= s.token and (old.expiry or 0) > os.time() then
						return nil
					end
				elseif old.owner ~= s.token then
					return nil
				else
					old.data = s.data
				end
				if closing then
					old.owner = nil
					old.expiry = nil
				else
					old.owner = s.token
					old.expiry = os.time() + 150
				end
				return old
			end)
		end)
		if ok and data then
			s.expires = os.time() + 150
			return data
		end
		if ok and not opening then
			s.lost = true
			break
		end
		if i < 3 then
			task.wait(i * 1.5)
		end
	end
end
function P.open(id)
	local s = { id = id, token = Http:GenerateGUID(false) }
	local stored = update(s, true, false)
	if not stored then
		if not game:GetService("RunService"):IsStudio() then
			return nil
		end
		s.temp = true
	end
	s.data = inventory.read(stored and stored.data)
	return s
end
function P.save(s, closing)
	if s.temp or s.closed then
		return true
	end
	while s.busy do
		task.wait(0.08)
	end
	if s.closed then
		return true
	end
	s.busy = true
	local success = update(s, false, closing) ~= nil
	s.closed = closing and success
	s.busy = false
	if not success then
		warn("Lake save failed", s.id)
	end
	return success
end
return P
