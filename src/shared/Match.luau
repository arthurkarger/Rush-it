-- One deterministic match. The server injects its own clock, RNG and side effects.
local function factory(R)
	local Match = {}
	Match.__index = Match
	function Match.new(players, training, rng, callbacks, time)
		local self = setmetatable(
			{
				active = table.clone(players),
				training = training,
				rng = rng,
				cb = callbacks,
				rounds = 0,
				progress = {},
				ranks = {},
				paid = {},
				last = time,
			},
			Match
		)
		for _, u in ipairs(players) do
			self.progress[u.id] = 0
		end
		self:prepare(time, true)
		return self
	end
	function Match:phase(name, time, delay)
		local s = self.s
		s.phase = name
		s.start = time
		s.practice = self.training
		self.deadline = time + delay
		if name ~= "Dance" then
			s.finish = self.deadline
		else
			s.finish = nil
		end
		self.cb.publish(s)
	end
	function Match:award(u, place)
		if self.paid[u.id] then
			return
		end
		self.paid[u.id] = true
		self.ranks[place] = u
		self.cb.award(u, self.progress[u.id], place, self.training)
	end
	function Match:win(time)
		local u = self.active[1]
		if u then
			self:award(u, 1)
		end
		self.s = { winner = u and u.name or "Sem vencedor", ids = {}, round = self.rounds, podium = {} }
		for i = 1, 3 do
			local w = self.ranks[i]
			if w and not w.left then
				self.s.podium[tostring(i)] = w.name
				table.insert(self.s.ids, w.id)
				self.cb.pose(w, "Win", ({ 0, -6, 6 })[i], ({ 6.62, 5.1, 4.3 })[i], 0, math.pi)
			end
		end
		self:phase("Win", time, 6)
	end
	function Match:prepare(time, intro, retry)
		if #self.active < 2 then
			self:win(time)
			return
		end
		if not retry then
			self.rounds += 1
		end
		local ids = {}
		local map = {}
		for _, u in ipairs(self.active) do
			table.insert(ids, u.id)
			map[u.id] = u
		end
		self.s = R.round(ids, self.rounds, self.s and self.s.event or 0, self.rng, self.forced)
		self.forced = nil
		self.pawns = {}
		for i, id in ipairs(self.s.ids) do
			local u = map[id]
			local x, z, a = R.orbit(self.s, i, 0)
			local p = {
				user = u,
				id = id,
				order = i,
				x = x,
				z = z,
				a = a,
				reaction = self.rng:NextNumber(0.43, 1.19),
				speed = self.rng:NextNumber(0.57, 0.91),
			}
			table.insert(self.pawns, p)
			u.dx = 0
			u.dz = 0
			self.cb.pose(u, "Ready", x, 3, z, a)
		end
		self:phase("Ready", time, if intro or #ids == 2 then 3 else 1.05)
	end
	function Match:rush(time)
		local s = self.s
		local t = time - s.start
		s.seats = R.targets(s, t)
		for i, p in ipairs(self.pawns) do
			p.x, p.z, p.a = R.orbit(s, i, t)
			self.cb.pose(p.user, "Run", p.x, 3, p.z, p.a)
		end
		self:phase("Rush", time, 5)
	end
	function Match:finish(time)
		local alive = {}
		local out = {}
		for _, p in ipairs(self.pawns) do
			if p.seat then
				table.insert(alive, p.user)
			else
				table.insert(out, p)
			end
		end
		if #alive == 0 then
			self:prepare(time, false, true)
			return
		end
		table.sort(out, function(a, b)
			local _, da = R.closest(a, self.s.seats)
			local _, db = R.closest(b, self.s.seats)
			if da == db then
				return a.order < b.order
			end
			return da < db
		end)
		self.s.out = {}
		for i, p in ipairs(out) do
			self:award(p.user, #alive + i)
			table.insert(self.s.out, p.user.name)
			self.cb.out(p.user)
		end
		for _, u in ipairs(alive) do
			self.progress[u.id] += 1
		end
		self.active = alive
		self:phase("Result", time, 1.85)
	end
	function Match:tick(time)
		local dt = math.clamp(time - self.last, 0, 0.12)
		self.last = time
		local s = self.s
		local elapsed = time - s.start
		if s.phase == "Win" then
			return time >= self.deadline
		end
		local changed = false
		for i = #self.active, 1, -1 do
			if self.active[i].left then
				table.remove(self.active, i)
				changed = true
			end
		end
		if changed then
			if #self.active < 2 then
				self:win(time)
			else
				self:prepare(time, false, s.phase ~= "Result")
			end
			return false
		end
		if s.phase == "Ready" then
			if time >= self.deadline then
				self:phase("Dance", time, self.rng:NextNumber(5, 12))
			end
		elseif s.phase == "Dance" then
			if time >= self.deadline then
				self:rush(time)
				return false
			end
			for i, p in ipairs(self.pawns) do
				local x, z, a = R.orbit(s, i, elapsed)
				self.cb.pose(p.user, "Dance", x, 3, z, a)
			end
		elseif s.phase == "Rush" then
			for _, p in ipairs(self.pawns) do
				if p.seat then
					continue
				end
				local u = p.user
				local x, z = 0, 0
				if u.bot then
					if elapsed > p.reaction then
						local i, d = R.closest(p, s.seats)
						if i and d > 0.001 then
							local target = s.seats[i]
							x = (target.x - p.x) / d * p.speed
							z = (target.z - p.z) / d * p.speed
						end
					end
				elseif time - (u.moveTime or 0) < 0.26 then
					x = u.dx
					z = u.dz
				end
				R.advance(p, x, z, dt, s.event == 6)
				self.cb.pose(u, "Run", p.x, 3, p.z, p.a)
			end
			local got = R.resolve(self.pawns, s.seats)
			for _, p in ipairs(got) do
				local c = s.seats[p.seat]
				c.skin = p.user.skin
				self.cb.pose(p.user, "Sit", c.x, 2.91, c.z, c.a)
			end
			if #got > 0 then
				self.cb.publish(s)
			end
			local complete = true
			for _, c in ipairs(s.seats) do
				if not c.id then
					complete = false
					break
				end
			end
			if complete or time >= self.deadline then
				self:finish(time)
			end
		elseif s.phase == "Result" and time >= self.deadline then
			self:prepare(time, false)
		end
		return false
	end
	function Match:dev(cmd, index, t)
		if not self.training or self.s.phase == "Win" then
			return
		end
		if cmd == "skip" then
			self.deadline = t
		elseif cmd == "final" then
			while #self.active > 2 do
				local u = table.remove(self.active)
				self.cb.out(u)
			end
			self:prepare(t, false, true)
		elseif cmd == "event" and type(index) == "number" and index >= 0 and index <= 10 and index % 1 == 0 then
			self.forced = index
			self:prepare(t, false, true)
		end
	end
	return Match
end
return factory
