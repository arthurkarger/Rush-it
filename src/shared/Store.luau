local S = {}
S.chairs =
	{ "Escolar", "Piscina", "Gamer", "Poltrona", "Trono dourado", "Escritório", "Praia", "Nuvem", "Lava", "Cósmica" }
S.dances = { "Dois pra lá", "Robô", "Disco", "Moinho", "Pêndulo", "Surf", "Estrela", "Sapateado" }
S.cost = { chairs = { 0, 80, 240, 170, 450, 120, 180, 310, 380, 650 }, dances = { 0, 60, 90, 110, 150, 190, 265, 350 } }
function S.blank()
	return { coins = 0, xp = 0, wins = 0, streak = 0, day = 0, chairs = 1, dances = 1, owned = {
		chairs = { ["1"] = true },
		dances = { ["1"] = true },
	} }
end
function S.choose(p, cat, i)
	if (cat ~= "chairs" and cat ~= "dances") or type(i) ~= "number" or i % 1 ~= 0 or not S.cost[cat][i] then
		return false
	end
	local key = tostring(i)
	if not p.owned[cat][key] then
		local cost = S.cost[cat][i]
		if p.coins < cost then
			return false
		end
		p.coins -= cost
		p.owned[cat][key] = true
	end
	p[cat] = i
	return true
end
function S.daily(p, d)
	if p.day >= d then
		return false
	end
	p.day = d
	p.coins += 60
	return true
end
function S.award(p, rounds, place, training)
	if training then
		return 0
	end
	local reward = 10 + rounds * 5 + (({ 150, 75, 40 })[place] or 0)
	p.coins += reward
	p.xp += 15 + rounds * 10 + (place == 1 and 75 or 0)
	p.streak = place == 1 and p.streak + 1 or 0
	if place == 1 then
		p.wins += 1
	end
	return reward
end
return S
