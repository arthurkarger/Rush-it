local lake = require("../src/shared/Lake")
local species = require("../src/shared/Species")
local climate = require("../src/shared/Climate")
local fishing = require("../src/server/Fishing")
local inventory = require("../src/server/Inventory")
local sell = require("../src/server/Economy")
local choose = require("../src/server/Ecology")
local clips = require("../src/shared/Clips")
math.randomseed(183)
local function rand()
	return math.random()
end
local p = inventory.read()
local a, b = fishing.new(), fishing.new()
local x, y, dist = lake.cast(0, -141, 0, 1, 0.96)
assert(x and y and dist)
for _, f in { a, b } do
	assert(fishing.charge(f))
	fishing.cast(f, dist, rand)
end
fishing.abort(b, "Saiu")
local caught
for k = 1, 1400 do
	local kind, w = fishing.step(a, 0.05, rand, function()
		return choose(species, x, y, -lake.height(x, y), climate.at(73), 3, rand)
	end)
	if a.phase == "Bite" then
		fishing.hook(a)
	end
	if a.phase == "Fight" then
		a.hold = a.run == 0 and a.tension < 0.77
	end
	if kind then
		assert(not caught)
		caught = table.find(species, kind)
		assert(inventory.add(p, caught, w))
	end
end
assert(b.phase == "Ready" and a.phase == "Ready" and #p.bag == 1)
local best = p.records[tostring(caught)]
local expected = sell.price(species[caught], best)
assert(sell.sell(p, species, caught) == expected)
assert(sell.sell(p, species, 0) == 0 and p.coins == expected and best == p.records[tostring(caught)])
local p2 = inventory.read(p)
assert(#p2.bag == 0 and p2.coins == p.coins and p2.records[tostring(caught)] == best)
for i = 1, 80 do
	assert(inventory.add(p2, 2, 2.1))
end
assert(not inventory.add(p2, 3, 1))
assert(sell.sell(p2, species, 0) == 80 * sell.price(species[2], 2.1))
print("cast, hook, catch, sell, duplicate sell, basket limit, concurrent abort and journal passed")
local count = 0
for i = 1, 6000 do
	local weather = climate.at(i)
	local fish = choose(species, 1, 132, 12, weather, 3, rand)
	if fish == species[5] then
		assert(weather.lunar)
		count += 1
	end
	assert(choose(species, 1, 0, 12, weather, 3, rand) ~= species[5])
end
assert(count > 0)
print("12000 ecology choices passed, lunar hits", count)
for _, key in { "Equip", "Charge", "Flight", "Wait", "Bite", "Fight", "Strain", "Catch", "Stow", "Inspect" } do
	local clip = clips[key]
	assert(#clip > 5 and #clip[1] == 5)
	for j = 2, #clip do
		for i, n in clip[j] do
			assert(math.abs(n - clip[j - 1][i]) < 20)
		end
	end
end
print("10 Blender clips passed")
local f = fishing.new()
fishing.charge(f)
for _ = 1, 255 do
	fishing.step(f, 0.05, rand)
end
assert(f.phase == "Ready")
for i = 1, 50 do
	fishing.charge(f)
	fishing.cast(f, dist, rand)
	fishing.abort(f, nil)
	assert(not fishing.hook(f))
end
print("charge timeout and 50 cancellations passed")
local t = os.clock()
for k = 1, 100000 do
	lake.height(k % 720 - 360, k % 667 - 330)
end
print("100000 height samples, CLI ms", math.floor((os.clock() - t) * 1000))
