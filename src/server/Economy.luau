local E = {}
function E.price(sp, kg)
	return math.max(1, math.floor(sp.value * (0.55 + kg) + 0.5))
end
function E.sell(p, species, id)
	local value, count = 0, 0
	local keep = {}
	for _, item in p.bag do
		local sp = species[item.kind]
		if sp and (id == 0 or item.kind == id) then
			value += E.price(sp, item.kg)
			count += 1
		else
			table.insert(keep, item)
		end
	end
	p.coins += value
	p.bag = keep
	return value, count
end
return E
