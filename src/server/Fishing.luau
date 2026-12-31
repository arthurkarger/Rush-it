-- Simulation is independent of rendering, remotes and wall clock.
local F = {}
function F.new()
	return { phase = "Ready", age = 0, seq = 0 }
end
local function enter(f, nextState)
	f.phase = nextState
	f.age = 0
	f.seq += 1
end
function F.charge(f)
	if f.phase ~= "Ready" then
		return false
	end
	enter(f, "Charge")
	return true
end
function F.cast(f, distance, roll)
	if f.phase ~= "Charge" then
		return false
	end
	f.duration = 0.48 + distance / 90
	f.progress = 0
	f.tension = 0
	f.danger = 0
	f.hold = false
	f.run = 0
	f.dir = 0
	f.away = 0
	f.attempts = 0
	f.seed = roll() * 6.28
	f.wait = 2.3 + roll() ^ 1.4 * 7.2
	enter(f, "Flight")
	return true
end
function F.hook(f)
	if f.phase ~= "Bite" then
		return false
	end
	enter(f, "Fight")
	f.hold = true
	f.tension = 0.23
	f.burst = 0.45
	f.turn = 0.3
	return true
end
function F.release(f)
	f.hold = false
end
function F.abort(f, reason)
	f.message = reason
	f.hold = false
	f.run = 0
	f.dir = 0
	enter(f, "Ready")
end
function F.step(f, dt, roll, selectFish)
	f.age += dt
	local p = f.phase
	if p == "Charge" and f.age > 12 then
		F.abort(f, "Lance cancelado")
	elseif p == "Flight" and f.age >= f.duration then
		enter(f, "Wait")
	elseif p == "Wait" and f.age >= f.wait then
		f.species, f.kg = selectFish()
		if not f.species then
			f.wait += 2
			return
		end
		enter(f, "Inspect")
	elseif p == "Inspect" and f.age > 1.3 then
		if f.attempts < 2 and roll() < 0.27 then
			f.attempts += 1
			f.wait = 1.4 + 4 * roll()
			enter(f, "Wait")
		else
			enter(f, "Bite")
		end
	elseif p == "Bite" and f.age > 2.05 then
		F.abort(f, "A isca escapou")
	elseif p == "Fight" then
		local fish = f.species
		local effort = fish.fight * (0.82 + 0.32 * f.kg / fish.max)
		f.turn -= dt
		if f.turn <= 0 then
			f.dir = (if roll() < 0.5 then -1 else 1) * (0.33 + 0.67 * roll())
			f.turn = (0.65 + 1.7 * roll()) / fish.speed
		end
		if f.age >= f.burst then
			f.run = 1 - f.run
			f.burst = f.age + (if f.run == 1 then (0.73 + roll() * 0.84) * effort else 1.6 + roll() * 1.7)
		end
		local force = f.run * effort * (1 + 0.15 * math.sin(7 * f.age + f.seed))
		f.tension = math.clamp(
			f.tension + dt * (if f.hold then 0.215 + 0.072 * effort + 0.58 * force else -0.58 + 0.19 * force),
			0,
			1.12
		)
		f.danger = if f.tension >= 1 then f.danger + dt else math.max(0, f.danger - 2 * dt)
		f.progress = math.clamp(
			f.progress + dt * (if f.hold then (0.206 - 0.15 * f.run) / effort else -0.008 - 0.019 * force),
			0,
			1
		)
		if f.danger >= 0.55 then
			F.abort(f, "A linha arrebentou")
		elseif f.age > 65 then
			F.abort(f, "O peixe fugiu")
		elseif f.progress >= 1 then
			enter(f, "Catch")
			f.hold = false
			return f.species, f.kg
		end
	elseif p == "Catch" and f.age > 2.5 then
		F.abort(f, nil)
	end
end
return F
