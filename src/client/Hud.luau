local Players = game:GetService("Players")
local me = Players.LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local D = RS.Disco
local S = require(D.Store)
local R = require(D.Rules)
local B = require(D.Build)
local Rig = require(D.Rig)
local Moves = require(script.Parent.Moves)
local tween = game:GetService("TweenService")
local U, H = UDim2.fromOffset, Color3.fromHex
local ink, purple, pink, gold, aqua = "191537", "6437DE", "FF3078", "FFCA33", "24EEEA"
local ui = Instance.new("ScreenGui")
ui.Name = "Musical Chairs!"
ui.ResetOnSpawn = false
ui.DisplayOrder = 8
ui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ui.Parent = me:WaitForChild("PlayerGui")
local function node(parent, cls, w, h, x, y, color)
	local f = Instance.new(cls)
	f.Size = U(w, h)
	f.Position = U(x, y)
	f.BackgroundTransparency = color and 0 or 1
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = H(color)
		local a = Instance.new("UICorner")
		a.CornerRadius = UDim.new(0, math.min(14, h / 3))
		a.Parent = f
	end
	f.Parent = parent
	return f
end
local function txt(f, t, sz, c)
	f.Text = t
	f.Font = Enum.Font.GothamBold
	f.TextSize = sz
	f.TextColor3 = H(c or "FFFFFF")
	f.TextWrapped = true
	return f
end
local function label(parent, t, w, h, x, y, sz, c, bg)
	return txt(node(parent, "TextLabel", w, h, x, y, bg), t, sz, c)
end
local function button(parent, t, w, h, x, y, bg, callback)
	local b = txt(node(parent, "TextButton", w, h, x, y, bg), t, 15, bg == gold and ink or nil)
	b.Activated:Connect(callback)
	return b
end
local scaled = {}
local function group(w, h, x, y, ox, oy, bg)
	local f = node(ui, "Frame", w, h, 0, 0, bg)
	f.AnchorPoint = Vector2.new(x, y)
	f.Position = UDim2.new(x, ox, y, oy)
	local scale = Instance.new("UIScale")
	scale.Parent = f
	table.insert(scaled, scale)
	return f
end
local function size()
	local v = ui.AbsoluteSize
	for _, sc in ipairs(scaled) do
		sc.Scale = math.clamp(math.min(v.X / 705, v.Y / 365), 0.55, 1.18)
	end
end
size()
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
local top = group(316, 46, 0.5, 0, 0, 5, ink)
local status = label(top, "Abrindo a pista…", 304, 46, 6, 0, 16)
local alert = group(306, 49, 0.5, 0, 0, 62, pink)
local banner = label(alert, "", 306, 49, 0, 0, 24)
banner.Font = Enum.Font.GothamBlack
local coin = group(146, 51, 0, 0, 8, 6, ink)
local balance = label(coin, "DC   —", 146, 29, 0, 0, 18, gold)
local stats = label(coin, "", 146, 18, 0, 27, 12, aqua)
local bar = group(506, 44, 0.5, 1, 0, -10)
local sub = group(320, 34, 0.5, 1, 0, -63, ink)
local hint = label(sub, "", 314, 34, 3, 0, 14, aqua)
local opt = group(139, 38, 1, 0, -8, 7)
local toast = group(324, 38, 0.5, 0, 0, 119, ink)
local note = label(toast, "", 324, 38, 0, 0, 16, gold)
toast.Visible = false
local hud = { spectate = false, afk = false, data = S.blank(), state = { phase = "Lobby", ids = {} } }
local noticeUntil = 0
function hud.notice(message)
	note.Text = message
	noticeUntil = os.clock() + 2.65
	toast.Visible = true
	tween:Create(note, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
end
local function request(...)
	RS.Party:FireServer(...)
end
local modal = group(426, 282, 0.5, 0.5, 0, 0, ink)
modal.Visible = false
local title = label(modal, "", 320, 45, 11, 0, 21, gold)
local preview = node(modal, "ViewportFrame", 178, 197, 14, 55, "372770")
preview.Ambient = Color3.new(0.83, 0.78, 1)
preview.LightColor = Color3.new(1, 0.92, 0.76)
local camera = Instance.new("Camera")
camera.Parent = preview
preview.CurrentCamera = camera
camera.FieldOfView = 36
local world = Instance.new("WorldModel")
world.Parent = preview
local itemName = label(modal, "", 205, 53, 203, 71, 21)
local details = label(modal, "", 196, 49, 208, 128, 14, aqua)
local cat, item, model = "chairs", 1, nil
local function close()
	modal.Visible = false
	world:ClearAllChildren()
	model = nil
end
button(modal, "X", 37, 35, 380, 7, pink, close)
local buy = button(modal, "", 197, 46, 206, 198, gold, function()
	request("item", cat, item)
end)
local function draw()
	local p = hud.data
	title.Text = (cat == "chairs" and "CADEIRAS" or "DANÇAS") .. "   " .. item .. " / " .. #S[cat]
	itemName.Text = S[cat][item]
	details.Text = cat == "chairs" and "Aparece quando você senta." or "Seu passo durante a música."
	buy.Text = if p[cat] == item
		then "Equipado"
		elseif p.owned[cat][tostring(item)] then "Equipar"
		else "Comprar  •  " .. S.cost[cat][item] .. " DC"
	world:ClearAllChildren()
	if cat == "chairs" then
		model = B.make("Seat" .. item, CFrame.new(), world)
	else
		model = Rig.dummy(1)
		model.Parent = world
		model:PivotTo(CFrame.new(0, 3, 0))
	end
end
button(modal, "<", 38, 40, 16, 134, purple, function()
	item = (item - 2) % #S[cat] + 1
	draw()
end)
button(modal, ">", 38, 40, 154, 134, purple, function()
	item = item % #S[cat] + 1
	draw()
end)
function hud.open(k)
	if hud.state.phase ~= "Lobby" and k == "train" then
		hud.notice("Aguarde o fim desta partida")
		return
	end
	if k == "train" then
		if hud.state.finish then
			hud.notice("Já tem gente na fila!")
		else
			request("train")
		end
		return
	end
	cat = k
	item = hud.data[k]
	modal.Visible = true
	draw()
end
function hud.profile(data, afk, saved, msg)
	hud.data = data
	hud.afk = afk
	balance.Text = "DC   " .. data.coins
	stats.Text = "Nv. " .. (1 + math.floor(data.xp / 250)) .. "   •   " .. data.streak .. " seguidas"
	if not saved then
		stats.Text = "Sessão sem salvar"
	end
	if modal.Visible then
		draw()
	end
	if msg then
		hud.notice(msg)
	end
end
local afkButton, watchButton, practice
button(bar, "Cadeiras", 103, 44, 0, 0, pink, function()
	hud.open("chairs")
end)
button(bar, "Danças", 98, 44, 108, 0, purple, function()
	hud.open("dances")
end)
watchButton = button(bar, "Assistir", 101, 44, 211, 0, ink, function()
	if hud.state.phase == "Lobby" then
		hud.notice("A partida ainda não começou")
	else
		hud.spectate = not hud.spectate
	end
end)
practice = button(bar, "Treino", 98, 44, 317, 0, ink, function()
	if hud.state.practice then
		request("exit")
	else
		hud.open("train")
	end
end)
afkButton = button(bar, "AFK", 86, 44, 420, 0, ink, function()
	request("afk")
end)
local mode = button(opt, "Médio", 79, 38, 0, 0, ink, function()
	hud.changeQuality()
end)
local audio = button(opt, "Som", 55, 38, 84, 0, ink, function()
	hud.sound()
end)
function hud.options(n, mute)
	mode.Text = ({ "Leve", "Médio", "Alto", "Ultra" })[n]
	audio.Text = mute and "Mudo" or "Som"
end
local admin = string.lower(me.Name) == "hindraa3"
local tools = group(142, 192, 1, 0.5, -9, 0)
local devbar = node(tools, "Frame", 142, 147, 0, 42, ink)
devbar.Visible = false
local index = 1
button(tools, "DEV", 63, 36, 79, 0, purple, function()
	devbar.Visible = not devbar.Visible
end)
button(devbar, "20 • Bots", 126, 30, 8, 7, pink, function()
	request("start")
end)
local option
option = button(devbar, "Cadeiras móveis", 126, 31, 8, 42, purple, function()
	request("event", index)
	index = index % 10 + 1
	option.Text = R.events[index]
end)
option.TextSize = 13
button(devbar, "Pular", 60, 29, 8, 77, purple, function()
	request("skip")
end)
button(devbar, "Final", 60, 29, 74, 77, purple, function()
	request("final")
end)
button(devbar, "Encerrar", 126, 29, 8, 110, pink, function()
	request("exit")
end)
tools.Visible = admin
local leave = group(89, 40, 1, 0, -8, 55)
button(leave, "Sair", 89, 40, 0, 0, ink, function()
	request("exit")
end)
local mark = Instance.new("BillboardGui")
mark.Size = U(70, 25)
mark.AlwaysOnTop = true
mark.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
mark.Parent = ui
label(mark, "VOCÊ", 70, 25, 0, 0, 14, ink, gold)
local lastText
function hud.change(s)
	hud.state = s
	if s.phase == "Lobby" then
		hud.spectate = false
	elseif table.find(s.ids, me.UserId) or s.phase == "Win" then
		close()
	end
	if s.phase == "Win" then
		hud.spectate = true
	end
end
function hud.step(now, playing, seated, dt)
	local s = hud.state
	local lobby = s.phase == "Lobby"
	local ready = s.phase == "Ready"
	local dance = s.phase == "Dance"
	local rush = s.phase == "Rush"
	local win = s.phase == "Win"
	local remain = math.max(0, math.ceil((s.finish or now) - now))
	local text
	local showMenu = lobby or (not playing and not win)
	coin.Visible = showMenu
	bar.Visible = showMenu and not modal.Visible
	leave.Visible = s.practice == true and playing
	afkButton.Text = hud.afk and "Voltar" or "AFK"
	watchButton.Text = hud.spectate and "Lobby" or "Assistir"
	practice.Text = s.practice and "Sair" or "Treino"
	if lobby then
		status.Text = s.finish and ("COMEÇA EM   " .. remain .. " s     •     " .. s.count .. "/20")
			or "AGUARDANDO   " .. (s.count or 0) .. "/2"
		hint.Text = hud.afk and "Você está fora da fila"
			or s.finish and "Entre na pista quando a música parar"
			or "Jogue sozinho em Treino"
	elseif win then
		status.Text = "CAMPEÃO"
		text = s.winner
		hint.Text = "Próxima partida em " .. remain .. " s"
	else
		local free = s.total
		for _, c in ipairs(s.seats) do
			if c.id then
				free -= 1
			end
		end
		status.Text = (#s.ids == 2 and "FINAL" or "RODADA  " .. s.round)
			.. "   •   "
			.. #s.ids
			.. " jogando   •   "
			.. free
			.. " livre"
			.. (free ~= 1 and "s" or "")
		if ready then
			text = remain > 0 and tostring(remain) or "VAI!"
		elseif rush then
			text = seated and "SENTOU!" or "SIT DOWN!"
		elseif s.phase == "Result" then
			text = seated and "GARANTIU!" or (s.out[1] .. " saiu!")
		elseif dance and #s.ids == 2 then
			text = "DUELO FINAL"
		end
		local msg = R.events[s.event] or "Dance até a música parar"
		if rush and not seated and playing then
			msg = (
				game:GetService("UserInputService").TouchEnabled and "Toque na cadeira ou corra"
				or "Clique na cadeira ou use WASD"
			)
				.. "  •  "
				.. remain
				.. " s"
		elseif rush and seated then
			msg = "Lugar garantido"
		elseif not playing then
			msg = "A próxima partida já é sua"
		elseif s.practice then
			msg = "TREINO   •   " .. msg
		end
		hint.Text = msg
	end
	if toast.Visible and os.clock() > noticeUntil then
		toast.Visible = false
		note.TextTransparency = 1
	end
	sub.Visible = not modal.Visible
	alert.Visible = text ~= nil and not modal.Visible
	if text and text ~= lastText then
		banner.Text = text
		banner.TextSize = 18
		tween
			:Create(
				banner,
				TweenInfo.new(0.21, Enum.EasingStyle.Back),
				{ TextSize = math.min(27, math.floor(420 / #text)) }
			)
			:Play()
		alert.BackgroundColor3 = H(seated and "147F72" or ready and purple or pink)
	end
	lastText = text
	mark.Enabled = playing and not win
	if me.Character then
		mark.Adornee = me.Character:FindFirstChild("Head")
	end
	if model and modal.Visible then
		local a = 0.61 + math.sin(now * 0.97) * 0.83
		camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 11, 5.2, -math.cos(a) * 11), Vector3.new(0, 2.62, 0))
		if cat == "dances" then
			Moves.pose(model, "Dance", now * 2, item, dt)
			for _, j in ipairs(model:GetDescendants()) do
				if j:IsA("Motor6D") then
					j.Part1.CFrame = j.Part0.CFrame * j.C0 * j.Transform * j.C1:Inverse()
				end
			end
		end
	end
end
return hud
