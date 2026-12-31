-- Deterministic geometry. Only the server knows when the music will stop.
local R = {}
local tau = math.pi * 2
R.events = {
	"Cadeiras móveis",
	"Inversão",
	"Apagão",
	"Pista giratória",
	"Acelerado",
	"Piso de gelo",
	"Pausa falsa",
	"Dose dupla",
	"Pula-pula",
	"Arco-íris",
}
R.bpms = { 120, 112, 128, 144, 136 }
R.speed = 19
R.radius = 3.35
function R.event(n, k, previous, rng, forced)
	if n == 2 then
		return 0
	end
	if forced and forced >= 0 and forced <= 10 and (forced ~= 8 or n >= 4) then
		return forced
	end
	if k < 3 or rng:NextNumber() > math.min(0.6, 0.35 + (k - 3) * 0.025) then
		return 0
	end
	local opts = {}
	for i = 1, 10 do
		if i ~= previous and (i ~= 8 or n >= 4) then
			table.insert(opts, i)
		end
	end
	return opts[rng:NextInteger(1, #opts)]
end
function R.round(ids, num, prev, rng, forced)
	local n = #ids
	assert(n >= 2 and n <= 20)
	local e = R.event(n, num, prev, rng, forced)
	local count = n - (e == 8 and 2 or 1)
	local slots = table.clone(ids)
	for k = n, 2, -1 do
		local j = rng:NextInteger(1, k)
		slots[k], slots[j] = slots[j], slots[k]
	end
	local rad = count == 1 and 0 or math.max(count * 1.05, 4)
	local track = if n == 2 then 5 elseif e == 5 then 4 else rng:NextInteger(1, 4)
	return {
		ids = slots,
		round = num,
		event = e,
		total = count,
		rad = rad,
		lane = rad + (n == 2 and 11 or 8.6),
		track = track,
		bpm = R.bpms[track],
		dir = rng:NextInteger(0, 1) * 2 - 1,
		seed = rng:NextNumber(0, tau),
		fake = e == 7 and rng:NextNumber(1.8, 3.6) or 0,
		seats = {},
	}
end
function R.orbit(s, i, t)
	local reverse = s.event == 2 and t > 2.6
	local dt = reverse and (5.2 - t) or t
	local v = s.event == 5 and 16 or 10.5
	local a = (i - 1) * tau / #s.ids + s.seed + s.dir * v * dt / s.lane
	return math.sin(a) * s.lane, math.cos(a) * s.lane, a - s.dir * (reverse and -1 or 1) * math.pi / 2
end
function R.seat(s, i, t)
	local e = s.event
	local a = tau * (i - 1) / s.total
	if e == 4 then
		a -= s.dir * t * 7.5 / (s.rad + 2)
	end
	local radius = s.rad
	if e == 1 then
		radius += math.sin(a * 2 + t * 2) * 1.65
	end
	local h = e == 9 and math.abs(math.sin(t * 3 + a)) * 1.65 or 0
	return math.sin(a) * radius, math.cos(a) * radius, a + math.pi, h
end
function R.targets(s, t)
	local seats = {}
	for i = 1, s.total do
		local x, z, a = R.seat(s, i, t)
		seats[i] = { x = x, z = z, a = a }
	end
	return seats
end
function R.closest(p, seats)
	local d, slot = math.huge, nil
	for i, c in ipairs(seats) do
		if not c.id then
			local dd = (c.x - p.x) ^ 2 + (c.z - p.z) ^ 2
			if dd < d then
				d = dd
				slot = i
			end
		end
	end
	return slot, math.sqrt(d)
end
function R.advance(p, x, z, dt, ice)
	local len = math.max(1, math.sqrt(x * x + z * z))
	local q = ice and 1 - math.exp(-dt * 5.4) or 1
	p.vx = (p.vx or 0) * (1 - q) + x * R.speed * q / len
	p.vz = (p.vz or 0) * (1 - q) + z * R.speed * q / len
	p.x += p.vx * dt
	p.z += p.vz * dt
	local k = math.max(1, math.sqrt(p.x ^ 2 + p.z ^ 2) / 34)
	p.x /= k
	p.z /= k
	if p.vx ^ 2 + p.vz ^ 2 > 1 then
		p.a = math.atan2(-p.vx, -p.vz)
	end
end
-- Resolve the entire simulation tick. A stale nearest-chair request cannot steal an occupied seat.
function R.resolve(pawns, seats)
	local claims = {}
	for _, p in ipairs(pawns) do
		if not p.seat then
			for i, c in ipairs(seats) do
				local d = (c.x - p.x) ^ 2 + (c.z - p.z) ^ 2
				if not c.id and d <= R.radius ^ 2 then
					table.insert(claims, { p = p, c = c, d = d, i = i })
				end
			end
		end
	end
	table.sort(claims, function(a, b)
		if a.d == b.d then
			return a.p.order < b.p.order
		end
		return a.d < b.d
	end)
	local new = {}
	for _, v in ipairs(claims) do
		if not v.c.id and not v.p.seat then
			v.c.id = v.p.id
			v.p.seat = v.i
			table.insert(new, v.p)
		end
	end
	return new
end
function R.input(x, z)
	return type(x) == "number" and type(z) == "number" and math.abs(x) <= 1.01 and math.abs(z) <= 1.01
end
return R
