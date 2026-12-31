local D = game.ReplicatedStorage:WaitForChild("Disco")
local B = require(D.Build)
local R = require(D.Rules)
local cf, rot, v, hex = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromHex
local pi = math.pi
local root = Instance.new("Folder")
root.Name = "Cenário"
root.Parent = workspace
local Scene = { quality = 2 }
local seats, tiles, glow, beams, stacks, bits = {}, {}, {}, {}, {}, {}
local palette = { "463083", "3445B9", "4C2FCB", "7B3AC4", "267FCA", "A42C96", "4E42D2" }
local neon = { "FF3078", "24EEEA", "FFB615", "914CFF" }
local function text(part, msg, color, w, h)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(w, h)
	g.LightInfluence = 0
	g.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.98, 0.92)
	t.Position = UDim2.fromScale(0.01, 0.04)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.TextColor3 = hex(color)
	t.Text = msg
	t.RichText = true
	t.Font = Enum.Font.GothamBlack
	t.Parent = g
	return t
end
local function panel(frame, w, h, heading)
	local p = B.part(root, "b", v(w, h, 0.6), frame, "191537")
	B.part(root, "b", v(w + 0.65, h + 0.65, 0.55), frame * cf(0, 0, 0.22), "24EEEA", "N")
	return text(p, heading, "FFFFFF", w * 52, h * 52)
end
B.make("Base", cf(), root)
B.make("Deck", cf(), root)
local mirror = B.make("Mirror", cf(0, 23, 0), root)
local sign = B.make("Sign", cf(0, 17, -42) * rot(0, pi, 0), root)
text(sign["3"], 'MUSICAL\n<font color="#FFCA33">CHAIRS!</font>', "FFFFFF", 1200, 398)
local screens = {}
for _, x in ipairs({ -1, 1 }) do
	local f = cf(34 * x, 15, -28) * rot(0, pi - x * 0.72, 0)
	table.insert(screens, panel(f, 14, 7, "DISCO\nDOME"))
	for j = 1, 3 do
		B.part(root, "b", v(9, 1.8, 29), cf(x * (40 + 3 * j), 0.3 + j * 1.65, 3), "463083")
		B.part(root, "b", v(0.25, 0.24, 29), cf(x * (35.5 + 3 * j), 1.1 + j * 1.65, 3), neon[j], "N")
	end
end
for i, x in ipairs({ -23, 0, 23 }) do
	local arch = B.make("Arch", cf(x, 6, 59), root)
	text(arch["6"], ({ "CADEIRAS", "TREINO", "DANÇAS" })[i], "FFFFFF", 620, 126)
	B.make("Seat" .. ({ 5, 2, 10 })[i], cf(x, 6.31, 57) * rot(0, 0.32, 0), root)
end
Scene.board = panel(cf(12, 11, 63), 10, 7, "TOP VITÓRIAS")
panel(cf(-12, 11, 63), 10, 7, "COMO JOGAR\nDance em círculo.\nQuando parar, corra!\nSentar é automático.")
for k = 0, 23 do
	local f = rot(0, pi * k / 12, 0)
	B.make("Wall", f * cf(0, 0, 65), root)
	if k % 3 == 0 then
		local here = f * cf(0, 0, 47)
		if k ~= 0 then
			B.make("Truss", here, root)
		end
		local pole = B.part(root, "b", v(0.3, 0.3, 0.3), here * cf(0, 26, 0), neon[k % 4 + 1], "N")
		local a = Instance.new("Attachment")
		a.Parent = pole
		local b = Instance.new("Attachment")
		b.Parent = pole
		local beam = Instance.new("Beam")
		beam.Attachment0 = a
		beam.Attachment1 = b
		beam.Width0 = 0.38
		beam.Width1 = 8
		beam.LightEmission = 1
		beam.FaceCamera = true
		beam.Transparency = NumberSequence.new(0.82, 0.98)
		beam.Color = ColorSequence.new(pole.Color)
		beam.Parent = pole
		table.insert(beams, { beam, b, k })
	end
	if (k % 3 == 1 or k == 11) and k ~= 1 and k ~= 22 then
		local stack = B.make("Stack", f * cf(0, 0, 41), root)
		for _, j in ipairs({ "9", "15" }) do
			local part = stack[j]
			table.insert(stacks, { part, part.CFrame })
		end
	end
end
for x = -8, 8 do
	for z = -8, 8 do
		local d = x * x + z * z
		if d <= 72 then
			local p = B.part(
				root,
				"b",
				v(3.87, 0.082, 3.87),
				cf(x * 4, 0.036, z * 4),
				palette[math.floor(math.sqrt(d) * 2) % 7 + 1]
			)
			table.insert(tiles, { p, math.floor(math.sqrt(d) * 2), x + z })
		end
	end
end
for k = 1, 32 do
	local f = rot(0, pi * k / 16, 0) * cf(0, 0.15, 32)
	table.insert(glow, B.part(root, "b", v(5.45, 0.1, 0.37), f, neon[k % 2 + 1], "N"))
end
local podium = B.make("Podium", cf(0, -10, 0), root)
for i = 1, 88 do
	local p = B.part(root, "b", v(0.31, 0.61, 0.09), cf(0, -30, 0), neon[i % 4 + 1], "N")
	bits[i] = { p, math.random() * 2 * pi, math.random() * 18, math.random() * 5, math.random() * 8 }
end
local smoke = {}
for _, x in ipairs({ -27, 27 }) do
	local p = B.part(root, "b", v(2, 0.1, 2), cf(x, 0.12, -20), "24EEEA", "N")
	local jet = Instance.new("ParticleEmitter")
	jet.Enabled = false
	jet.Lifetime = NumberRange.new(0.45, 1)
	jet.Speed = NumberRange.new(10, 23)
	jet.SpreadAngle = Vector2.new(15, 15)
	jet.Rate = 0
	jet.LightEmission = 0.42
	jet.Texture = "rbxasset://textures/particles/smoke_main.dds"
	jet.Transparency = NumberSequence.new(0.56, 1)
	jet.Size = NumberSequence.new(1, 5)
	jet.Parent = p
	table.insert(smoke, jet)
end
local function chairs(s, phase)
	local count = phase == "Lobby" and 10 or s.total or 0
	for i = #seats, count + 1, -1 do
		seats[i].model:Destroy()
		seats[i].ring:Destroy()
		seats[i] = nil
	end
	for i = 1, count do
		local seat = s.seats and s.seats[i]
		local skin = seat and seat.skin or 1
		local old = seats[i]
		local ring = old and old.ring or B.part(root, "c", v(0.07, 4.2, 4.2), cf(0, -5, 0), "24EEEA", "N")
		if not old or old.skin ~= skin then
			if old then
				old.model:Destroy()
			end
			seats[i] = { model = B.make("Seat" .. skin, cf(0, -6, 0), root), ring = ring, skin = skin }
		end
		ring.Transparency = if seat and seat.id then 0.98 elseif s.event == 3 or phase == "Rush" then 0.08 else 0.62
		ring.Color = hex(phase == "Rush" and "37FFAA" or "24EEEA")
	end
end
local lastPhase, prevStart, beat, acc = nil, 0, -1, 0
function Scene.update(s)
	local new = lastPhase ~= s.phase or prevStart ~= s.start
	lastPhase = s.phase
	prevStart = s.start
	chairs(s, s.phase)
	if not new then
		return
	end
	beat = -1
	local win = s.phase == "Win"
	podium:PivotTo(cf(0, win and 0 or -10, 0))
	if win or s.phase == "Rush" then
		for _, jet in ipairs(smoke) do
			jet:Emit(Scene.quality * 4)
		end
	end
	for _, board in ipairs(screens) do
		board.Text = win and "CAMPEÃO!\n" .. s.winner
			or s.phase == "Lobby" and "DISCO\nDOME"
			or s.phase == "Rush" and "SIT DOWN!"
			or #s.ids .. " EM JOGO\n" .. s.total .. " LUGARES"
	end
	if not win then
		for _, info in ipairs(bits) do
			info[1].Transparency = 1
		end
	end
end
local hidden = false
function Scene.step(s, t, dt, watch)
	local q = Scene.quality
	if watch ~= hidden then
		hidden = watch
		for _, p in ipairs(mirror:GetChildren()) do
			p.LocalTransparencyModifier = watch and 1 or 0
		end
	end
	local dance = s.phase == "Dance"
	local win = s.phase == "Win"
	local ready = s.phase == "Ready"
	local b = t * (s.bpm or 120) / 60
	acc += dt
	if acc < 1 / ({ 24, 30, 45, 60 })[q] then
		return
	end
	acc = 0
	local dark = dance and s.event == 3
	if beat ~= math.floor(b) then
		beat = math.floor(b)
		for i, g in ipairs(glow) do
			g.Color = hex(s.phase == "Rush" and "36FF9F" or neon[(i + beat) % 4 + 1])
		end
		local shift = if q > 1 then math.floor(b / 2) else 0
		for _, tile in ipairs(tiles) do
			local c = if dark
				then "211642"
				elseif s.event == 10 then neon[(tile[3] + shift) % 4 + 1]
				else palette[(tile[2] + shift) % 7 + 1]
			tile[1].Color = hex(c)
		end
		for _, info in ipairs(beams) do
			info[1].Enabled = not dark and q > 1
		end
		game.Lighting.Ambient = hex(dark and "483868" or "A094C6")
		game.Lighting.OutdoorAmbient = hex(dark and "49386A" or "9089BD")
	end
	if not watch then
		mirror:PivotTo(cf(0, 23, 0) * rot(0, t * 0.6, 0.14))
	end
	for _, a in ipairs(beams) do
		a[2].Position = v(13 * math.sin(t + a[3]), -26, -27 + 10 * math.sin(t * 0.85 + a[3]))
	end
	if q > 1 then
		for _, a in ipairs(stacks) do
			a[1].CFrame = a[2] * cf(0, 0, -0.26 * math.sin(b * pi * 2))
		end
	end
	for i, seat in ipairs(seats) do
		local x, z, yaw, h
		if s.phase == "Lobby" then
			local a = i * pi / 5 + t * 0.17
			x, z, yaw, h = math.sin(a) * 13, math.cos(a) * 13, a + pi, 0
		elseif s.seats[i] then
			local target = s.seats[i]
			x, z, yaw, h = target.x, target.z, target.a, 0
		else
			x, z, yaw, h = R.seat(s, i, dance and t or 0)
		end
		if ready then
			h += math.max(0, 1 - t * 3) ^ 2 * 3.2
		end
		local f = cf(x, 0.12 + h, z) * rot(0, yaw, 0)
		if seat.frame ~= f then
			seat.frame = f
			seat.model:PivotTo(f)
			seat.ring.CFrame = cf(x, 0.137, z) * rot(0, 0, pi / 2)
		end
	end
	if win then
		for i = 1, math.min(q * 25, #bits) do
			local a = bits[i]
			local p = a[1]
			p.Transparency = 0
			p.CFrame = cf(math.sin(a[2]) * a[3], 27 - (t * 9 + a[4] * 5) % 27, math.cos(a[2]) * a[3])
				* rot(t * a[4], a[5] * t, t * 5)
		end
	end
end
return Scene
