local F = require("../src/server/Fishing")
local L = require("../src/shared/Lake")
local species = require("../src/shared/Species")
math.randomseed(146)
local function roll()
	return math.random()
end
local x, y, d = L.cast(0, -138, 0, 1, 2)
assert(d == 70 and x == 0 and y == -68)
assert(not L.cast(0, -138, 0, -1, 1))
assert(not L.cast(0, -138, 0 / 0, 1, 1))
assert(not L.cast(0, -138, 1e90, 1, 1))
assert(L.arc(2, 0, 0.5, d, 1) > 12 and L.arc(2, 0, 1, d, 1) == 0)
for _, fish in species do
	for _, mode in { "win", "break", "miss", "abort" } do
		for n = 1, 50 do
			local a = F.new()
			assert(F.charge(a) and not F.charge(a))
			assert(F.cast(a, d, roll) and not F.cast(a, d, roll))
			local function choose()
				return fish, fish.min + (fish.max - fish.min) * roll()
			end
			local awards = 0
			for i = 1, 2300 do
				if a.phase == "Bite" and mode ~= "miss" then
					assert(F.hook(a) and not F.hook(a))
				end
				if a.phase == "Fight" then
					if mode == "abort" then
						F.abort(a, "cancel")
					elseif mode == "win" then
						a.hold = a.run == 0 and a.tension < 0.78
					end
				end
				local won, weight = F.step(a, 0.05, roll, choose)
				if won then
					assert(won == fish and weight > 0)
					awards += 1
				end
				if a.phase == "Ready" then
					break
				end
			end
			assert(a.phase == "Ready")
			assert(
				awards == (if mode == "win" then 1 else 0),
				fish.id .. " " .. mode .. " " .. tostring(a.message)
			)
			if mode == "break" then
				assert(a.message == "A linha arrebentou")
			end
		end
	end
	print(fish.name, "200 trials passed")
end
