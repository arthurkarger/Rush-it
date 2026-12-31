return function(species, x, y, depth, climate, bait, rng)
	local c = climate
	local cool = c.time < 9 or c.time >= 17 or c.rain
	local weights = {
		(if cool then 35 else 20) * (if bait == 1 then 1.8 else 1),
		(if depth < 8 then 44 else 12) * (if bait == 2 then 2.2 else 1),
		(if depth >= 5 and depth < 15 then 24 else 12) * (if c.time > 16 and c.time < 20 then 1.5 else 1),
		(if depth > 11 then 8 else 1) * (if c.rain then 1.9 else 1) * (if bait == 3 then 2 else 1),
		if c.lunar and y > 95 and math.abs(x) < 98 then (if bait == 3 then 43 else 13) else 0,
	}
	local total = 0
	for _, n in weights do
		total += n
	end
	local choice = rng() * total
	for i, w in weights do
		choice -= w
		if choice < 0 then
			local sp = species[i]
			return sp, math.round((sp.min + (sp.max - sp.min) * rng() ^ 1.55) * 100) / 100
		end
	end
end
