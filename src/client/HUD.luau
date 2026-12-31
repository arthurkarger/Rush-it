local players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local remote = game.ReplicatedStorage.Angling
local models = require(script.Parent.Models)
local scenery = require(script.Parent.Scenery)
local list = require(game.ReplicatedStorage.Lake.Species)
local CF, V = CFrame.new, Vector3.new
local U, C = UDim2.fromOffset, Color3.fromHex
local H = { open = false, selected = 1, enabled = false }
local ink, panel, gold, pale, dim, teal =
	C("111d21"), C("243439"), C("e5c388"), C("f3efe2"), C("b9cdc6"), C("6eb6ab")
local root = Instance.new("ScreenGui")
root.Name = "Esquecido"
root.ResetOnSpawn = false
root.DisplayOrder = 5
root.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
root.Parent = players.LocalPlayer:WaitForChild("PlayerGui")
local function rect(parent, x, y, w, h, bg, corner, class)
	local f = Instance.new(class or "Frame")
	f.Size = U(w, h)
	f.Position = U(x, y)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = bg or ink
	f.BackgroundTransparency = if bg then 0.055 else 1
	f.Parent = parent
	if corner then
		local k = Instance.new("UICorner")
		k.CornerRadius = UDim.new(0, corner)
		k.Parent = f
	end
	return f
end
local function style(t, s, n, c, font)
	t.Text = s
	t.TextSize = n
	t.Font = font or Enum.Font.GothamMedium
	t.TextColor3 = c or pale
	t.TextWrapped = true
	return t
end
local function label(parent, s, x, y, w, h, n, c, font)
	return style(rect(parent, x, y, w, h, nil, nil, "TextLabel"), s, n, c, font)
end
local function btn(parent, s, x, y, w, h, fn)
	local o = style(rect(parent, x, y, w, h, panel, 7, "TextButton"), s, 15, gold)
	if fn then
		o.Activated:Connect(fn)
	end
	return o
end
local function center(o, x, y, dx, dy)
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Position = UDim2.new(x, dx, y, dy)
end
local function scaleAt(item)
	local k = Instance.new("UIScale")
	k.Parent = item
	return k
end
local top = rect(root, 0, 0, 342, 42, ink, 9)
top.AnchorPoint = Vector2.new(0.5, 0)
top.Position = UDim2.new(0.5, 0, 0, 4)
local ts = scaleAt(top)
local function toggle(mode)
	if H.open == mode then
		H.close()
	else
		H.show(mode)
	end
end
btn(top, "Cesto", 5, 4, 72, 34, function()
	toggle("Cesto")
end)
btn(top, "Diário", 81, 4, 74, 34, function()
	toggle("Diário")
end)
local hour = label(top, "", 157, 4, 95, 35, 14, pale)
local profiles = { "Baixo", "Médio", "Alto", "Ultra" }
local quality = btn(top, profiles[scenery.quality], 254, 4, 83, 34, nil)
quality.Activated:Connect(function()
	scenery.quality = scenery.quality % 4 + 1
	quality.Text = profiles[scenery.quality]
	H.toast("Detalhes  ·  " .. quality.Text)
end)
local deck = rect(root, 0, 0, 267, 80, ink, 9)
center(deck, 0.5, 1, 0, -53)
local ds = scaleAt(deck)
local stateText = label(deck, "", 9, 5, 249, 32, 18, pale, Enum.Font.Antique)
local info = label(deck, "", 5, 34, 257, 21, 13, gold)
local function meter(y, c)
	local back = rect(deck, 14, y, 239, 5, C("405155"), 3)
	local f = rect(back, 0, 0, 20, 5, c, 3)
	return function(n, color)
		back.Visible = n ~= nil
		if n then
			f.Size = UDim2.fromScale(math.clamp(n, 0, 1), 1)
			f.BackgroundColor3 = color or c
		end
	end
end
local strength, catch = meter(58, gold), meter(68, teal)
local hook = rect(deck, 6, 12, 12, 12, nil, 6)
local edge = Instance.new("UIStroke")
edge.Thickness = 1.4
edge.Color = gold
edge.Parent = hook
rect(deck, 16, 5, 2, 14, gold, 1)
rect(deck, 7, 9, 7, 7, ink)
local hand = rect(root, 0, 0, 147, 119, nil)
hand.AnchorPoint = Vector2.new(1, 1)
hand.Position = UDim2.new(1, -10, 1, -117)
local hs = scaleAt(hand)
H.rod = btn(hand, "Vara", 0, 0, 71, 42, function()
	H.command("Rod")
end)
H.run = btn(hand, "Correr", 75, 0, 72, 42, function()
	H.command("Sprint")
end)
H.action = btn(hand, "Lançar", 0, 48, 147, 61, nil)
H.action.TextSize = 18
H.action.BackgroundColor3 = ink
local outline = Instance.new("UIStroke")
outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
outline.Color = gold
outline.Transparency = 0.41
outline.Parent = H.action
local focus = label(root, "·", 0, 0, 26, 26, 32, pale)
center(focus, 0.5, 0.5, 0, 0)
focus.TextStrokeTransparency = 0.58
local note = label(root, "", 0, 0, 325, 39, 15, gold)
note.BackgroundColor3 = ink
note.BackgroundTransparency = 0.13
center(note, 0.5, 0.23, 0, 0)
note.Visible = false
local notify = 0
function H.toast(s)
	notify += 1
	local key = notify
	note.Text = s
	note.Visible = true
	task.delay(3.25, function()
		if key == notify then
			note.Visible = false
		end
	end)
end
local page = rect(root, 0, 0, 432, 379, ink, 13)
center(page, 0.5, 0.5, 0, 4)
page.Visible = false
local ui = scaleAt(page)
local content = rect(page, 0, 0, 432, 379, nil)
local function resize()
	local w, h = root.AbsoluteSize.X, root.AbsoluteSize.Y
	ui.Scale = math.min(1.18, (w - 16) / 432, (h - 18) / 379)
	ts.Scale = math.clamp((w - 12) / 370, 0.79, 1.1)
	hs.Scale = math.clamp(h / 420, 0.8, 1.07)
	ds.Scale = math.clamp((w - 262) / 282, 0.68, 1)
	hand.Position = UDim2.new(1, -10, 1, -math.clamp(h * 0.29, 92, 145))
	if w < 525 then
		hand.Position = UDim2.new(1, -12, 1, -165)
		top.Position = UDim2.new(0.5, 0, 0, 3)
	end
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local baits = { "Minhoca", "Milho", "Colher" }
local function title(s)
	label(content, s, 21, 8, 324, 40, 25, pale, Enum.Font.Antique).TextXAlignment = Enum.TextXAlignment.Left
	btn(content, "×", 370, 10, 48, 37, H.close).TextSize = 23
	rect(content, 20, 54, 392, 1, C("405155"))
end
function H.close()
	H.open = false
	page.Visible = false
	content:ClearAllChildren()
	H.preview = nil
end
local function renderBook(p)
	title("Diário de pesca")
	local i = H.selected
	local sp = list[i]
	local weight = p.records[tostring(i)]
	local found = 0
	for _ in p.records do
		found += 1
	end
	label(content, found .. " / 5", 284, 12, 80, 34, 15, gold)
	if weight then
		local vp = rect(content, 66, 57, 300, 108, nil, nil, "ViewportFrame")
		vp.Ambient = C("c0c7c9")
		vp.LightColor = C("ffdea6")
		vp.LightDirection = V(0.2, -0.7, -0.66)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 31
		cam.CFrame = CFrame.lookAt(V(0.14, 0.45, 2.9), Vector3.zero)
		cam.Parent = vp
		vp.CurrentCamera = cam
		H.preview = models.make(sp.id, CF(), 1, vp)
		label(content, sp.name .. "   ·   " .. sp.tier, 12, 164, 408, 26, 21, pale, Enum.Font.Antique)
		label(content, string.format("RECORDE   %.2f kg", weight), 20, 194, 392, 21, 14, gold)
		label(content, sp.desc, 24, 220, 384, 52, 15, dim)
	else
		label(content, "?", 0, 74, 432, 85, 63, gold, Enum.Font.Antique)
		label(content, "Espécie desconhecida", 12, 164, 408, 30, 21, pale, Enum.Font.Antique)
		label(
			content,
			if i == 5 then "Há um reflexo prateado na enseada norte perto da meia-noite." else sp.desc,
			28,
			205,
			376,
			64,
			15,
			dim
		)
	end
	for j, kind in list do
		local button = btn(
			content,
			if p.records[tostring(j)] then kind.name else "?",
			17 + 80 * (j - 1),
			282,
			76,
			46,
			function()
				H.selected = j
				H.show("Diário")
			end
		)
		if j == i then
			button.BackgroundColor3 = C("544731")
		end
	end
	label(
		content,
		"Cesto   " .. #p.bag .. " / 80       •       " .. p.coins .. " moedas",
		15,
		335,
		402,
		32,
		15,
		dim
	)
end
local function renderBag(p, shop)
	title(if shop then "Elias  ·  Pescador" else "Cesto   " .. #p.bag .. " / 80")
	label(
		content,
		if shop
			then "Venda por espécie ou entregue o cesto inteiro."
			else "Vara de aveleira    ·    " .. baits[p.bait],
		15,
		59,
		402,
		25,
		15,
		dim
	)
	local counts, weights = {}, {}
	for _, v in p.bag do
		counts[v.kind] = (counts[v.kind] or 0) + 1
		weights[v.kind] = (weights[v.kind] or 0) + v.kg
	end
	for j, sp in list do
		local y = 87 + (j - 1) * 41
		local name = if p.records[tostring(j)] then sp.name else "—"
		label(content, name, 20, y, 146, 38, 16, pale).TextXAlignment = Enum.TextXAlignment.Left
		label(
			content,
			string.format("%d   ·   %.2f kg", counts[j] or 0, weights[j] or 0),
			153,
			y,
			146,
			38,
			14,
			dim
		)
		if shop and counts[j] then
			btn(content, "Vender", 313, y, 100, 37, function()
				remote:FireServer("Sell", j)
			end)
		elseif not shop then
			btn(content, "Ver", 319, y, 93, 37, function()
				H.selected = j
				H.show("Diário")
			end)
		end
	end
	if shop then
		btn(content, "Vender tudo", 21, 298, 390, 41, function()
			remote:FireServer("Sell", 0)
		end)
	else
		for i, b in baits do
			local key = btn(content, b, 20 + (i - 1) * 132, 298, 126, 41, function()
				remote:FireServer("Bait", i)
			end)
			if i == p.bait then
				key.BackgroundColor3 = C("544731")
			end
		end
	end
	label(content, p.coins .. " moedas", 18, 342, 396, 31, 15, gold)
end
function H.show(mode)
	if not H.data or not H.enabled then
		return
	end
	if H.state and H.state.phase ~= "Ready" and mode ~= "Shop" then
		H.toast("Conclua o lance ou guarde a vara")
		return
	end
	H.open = mode
	H.preview = nil
	content:ClearAllChildren()
	if mode == "Diário" then
		renderBook(H.data)
	else
		renderBag(H.data, mode == "Shop")
	end
	if not page.Visible then
		page.BackgroundTransparency = 0.54
		Tween:Create(page, TweenInfo.new(0.18), { BackgroundTransparency = 0.04 }):Play()
	end
	page.Visible = true
end
function H.bag(p)
	H.data = p
	if H.open then
		H.show(H.open)
	end
end
function H.set(s)
	H.state = s
	if s.msg then
		H.toast(s.msg)
	end
end
local touch = UIS.TouchEnabled
function H.update(s, weather, held, start, clock)
	local p = s.phase
	deck.Visible = not H.open
	hand.Visible = not H.open and H.enabled
	top.Visible = not H.open
	focus.Visible = not H.open and s.rod and (p == "Ready" or p == "Charge")
	if H.preview then
		H.preview:PivotTo(CF() * CFrame.Angles(0, 0.4 * math.sin(clock * 1.2), 0))
	end
	if weather then
		hour.Text = string.format(
			"%02d:%02d  %s",
			math.floor(weather.time),
			math.floor(weather.time % 1 * 60),
			if weather.rain
				then "Chuva"
				elseif weather.aurora then "Luz"
				elseif weather.night then "Lua"
				else "Sol"
		)
	end
	H.rod.Text = if s.rod then "Guardar" else "Vara"
	H.action.Text = if not s.rod
		then "Equipar"
		elseif p == "Ready" then "Lançar"
		elseif p == "Charge" then "Soltar"
		elseif p == "Bite" then "Fisgar"
		elseif p == "Fight" then (if held then "Aliviar" else "Recolher")
		elseif p == "Catch" then "Captura"
		else "Cancelar"
	H.action.Visible = touch or s.rod
	local first, second =
		"O Lago Esquecido",
		if touch then "Toque em Equipar para pescar" else "1   Vara      B   Cesto      J   Diário"
	local a, b = nil, nil
	if not H.enabled then
		first = "O Lago Esquecido"
		second = "Preparando a margem…"
	elseif s.rod and p == "Ready" then
		first = "Segure para lançar"
		second = (if touch then "Mire pela câmera" else "Botão esquerdo")
			.. "   ·   "
			.. baits[if H.data then H.data.bait else 1]
	elseif p == "Charge" then
		first = "Solte para lançar"
		second = "FORÇA"
		a = math.clamp((time() - start) / 1.45, 0, 1)
	elseif p == "Flight" then
		first = "Arremesso"
		second = ""
	elseif p == "Wait" or p == "Inspect" then
		first = if p == "Inspect" then "Algo se aproxima" else "Observe a boia"
		second = "Espere a boia afundar"
	elseif p == "Bite" then
		first = "Fisgue agora!"
		second = if touch then "TOQUE EM FISGAR" else "CLIQUE"
	elseif p == "Fight" then
		first = if s.run == 1 or s.tension > 0.76 then "Alivie a linha" else "Segure para recolher"
		second = string.format(
			"TENSÃO  %d%%      CAPTURA  %d%%",
			math.floor(s.tension * 100),
			math.floor(s.progress * 100)
		)
		a = s.tension
		b = s.progress
	elseif p == "Catch" then
		for _, fish in list do
			if fish.id == s.kind then
				first = string.format("%s  ·  %.2f kg", fish.name, s.weight or 0)
				second = fish.tier .. (if s.record then "   •   NOVO RECORDE" else "   •   No cesto")
			end
		end
	end
	stateText.Text = first
	info.Text = second
	strength(a, if b and a > 0.73 then C("e28363") else gold)
	catch(b)
	if not s.rod and H.enabled and time() > 15 then
		deck.Visible = false
	end
end
return H
