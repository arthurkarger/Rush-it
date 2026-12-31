local R = require("../src/shared/Rules")
local Match = require("../src/shared/Match")(R)
math.randomseed(3621)
local rng = {}
function rng:NextNumber(a, b)
	if a then
		return a + math.random() * (b - a)
	else
		return math.random()
	end
end
function rng:NextInteger(a, b)
	return math.random(a, b)
end
local function players(n)
	local us = {}
	for i = 1, n do
		table.insert(us, { id = i, bot = true, name = "P" .. i, skin = 1 })
	end
	return us
end
local P = {}
local E = {}
for n = 2, 20 do
	for e = 0, 10 do
		local ids = {}
		for i = 1, n do
			table.insert(ids, i)
		end
		local s = R.round(ids, 3, 0, rng, e)
		assert(s.total == n - ((n >= 4 and e == 8) and 2 or 1))
		for t = 1, 12 do
			local seats = R.targets(s, t)
			for i, c in ipairs(seats) do
				assert(c.x ^ 2 + c.z ^ 2 < 25 ^ 2)
				for j, d in ipairs(seats) do
					if i ~= j then
						assert((c.x - d.x) ^ 2 + (c.z - d.z) ^ 2 >= 4.4 ^ 2)
					end
				end
			end
		end
	end
end
local a = { x = 0, z = 0, id = 1, order = 2 }
local b = { x = 0, z = 0, id = 2, order = 1 }
local chairs = { { x = 1, z = 0 } }
assert(#R.resolve({ a, b }, chairs) == 1 and chairs[1].id == 2 and not a.seat)
assert(#R.resolve({ a, b }, chairs) == 0)
assert(not R.input(0 / 0, 1) and not R.input({}, 0) and not R.input(math.huge, 1))
local sum = 0
local function simulate(n, drop, force)
	local pay, got = {}, {}
	local hooks = {
		pose = function() end,
		out = function() end,
		publish = function(s)
			if s.phase == "Dance" then
				assert(s.finish == nil)
				E[s.event] = true
			end
			local occupied = {}
			for _, c in ipairs(s.seats or {}) do
				if c.id then
					assert(not occupied[c.id])
					occupied[c.id] = true
				end
			end
		end,
		award = function(u, k, i)
			assert(not pay[u.id] and not got[i])
			pay[u.id] = i
			got[i] = true
		end,
	}
	local pool = players(n)
	local m = Match.new(pool, false, rng, hooks, 0)
	if force then
		m.forced = force
		m:prepare(0, false, true)
	end
	for i = 1, 12000 do
		if drop and m.s.phase == drop then
			pool[1].left = true
			drop = nil
		end
		if m:tick(i / 30) then
			assert(got[1] and #m.active == 1)
			assert(not pool[1].left or not pay[1])
			for _, u in ipairs(pool) do
				assert(u.left or pay[u.id])
			end
			return i / 30
		end
	end
	error("Partida travada")
end
for i = 1, 30 do
	sum += simulate(20, nil, i % 11)
end
for _, phase in ipairs({ "Ready", "Rush", "Dance" }) do
	simulate(10, phase)
	simulate(2, phase)
end
for e = 0, 10 do
	assert(E[e])
end
print(
	"30 partidas com 20 jogadores simulados, média (s)",
	math.floor(sum / 30),
	"+ seis desconexões, todos modificadores e empates OK"
)
local g = Match.new(
	players(3),
	true,
	rng,
	{ publish = function() end, pose = function() end, award = function() end, out = function() end },
	0
)
g:dev("final", 0, 1)
assert(#g.active == 2 and g.s.total == 1)
for _, u in ipairs(g.active) do
	u.bot = false
end
for i = 1, 750 do
	g:tick(i / 30)
end
assert(#g.active == 2 and next(g.paid) == nil)
g:dev("skip", 0, 26)
g:tick(26)
print("Final, inatividade, desempate OK")
