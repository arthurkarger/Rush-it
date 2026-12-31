local I = {}
function I.read(data)
	local d = if type(data) == "table" then data else {}
	return { coins = d.coins or 0, bag = d.bag or {}, records = d.records or {}, bait = d.bait or 1, serial = d.serial
		or 0 }
end
function I.add(p, kind, kg)
	if #p.bag >= 80 then
		return false
	end
	p.serial += 1
	table.insert(p.bag, { kind = kind, kg = kg, id = p.serial })
	local key = tostring(kind)
	local best = p.records[key] or 0
	p.records[key] = math.max(best, kg)
	return true, kg > best
end
return I
