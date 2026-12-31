local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local me = game:GetService("Players").LocalPlayer
local Party = RS:WaitForChild("Party")
local D = RS:WaitForChild("Disco")
local R = require(D:WaitForChild("Rules"))
local cf, v = CFrame.new, Vector3.new
local hud = require(script.Parent:WaitForChild("Hud"))
local audio = require(script.Parent:WaitForChild("Audio"))
local Moves = require(script.Parent:WaitForChild("Moves"))
local scene = require(script.Parent:WaitForChild("Scene"))
local controls
task.spawn(function()
	local mod = me:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 12)
	if mod then
		pcall(function()
			controls = require(mod):GetControls()
		end)
	end
end)
local quality = UIS.TouchEnabled and 2 or 3
local function options()
	scene.quality = quality
	hud.options(quality, audio.muted)
end
function hud.changeQuality()
	quality = quality % 4 + 1
	options()
end
function hud.sound()
	audio.stop()
	audio.muted = not audio.muted
	options()
end
options()
local state = { phase = "Lobby", ids = {}, count = 0 }
local idx, seat, tap, lastSent = nil, nil, nil, 0
local oldPhase, controlled, focus
local function handle(kind, a, b, c, d)
	if kind == "me" then
		hud.profile(a, b, c, d)
	elseif kind == "shop" then
		hud.open(a)
	elseif kind == "rank" then
		local lines = { "TOP  •  VITÓRIAS" }
		for i = 1, math.min(5, #a) do
			table.insert(lines, i .. ".  " .. a[i].name .. "   " .. a[i].wins)
		end
		scene.board.Text = table.concat(lines, "\n")
	elseif kind == "state" then
		local prev = state
		state = a
		idx = table.find(a.ids, me.UserId)
		local old = seat
		seat = nil
		for _, chair in ipairs(a.seats or {}) do
			if chair.id == me.UserId then
				seat = chair
			end
		end
		if prev.phase ~= a.phase or prev.start ~= a.start then
			audio.stop()
			tap = nil
			if a.phase == "Result" and idx and not seat then
				audio.cue("Out")
				hud.spectate = true
			elseif a.phase == "Rush" or a.phase == "Win" or a.phase == "Ready" then
				audio.cue(a.phase)
			end
		end
		if seat and not old then
			audio.cue("Got")
		end
		hud.change(a)
		scene.update(a)
	end
end
Party.OnClientEvent:Connect(handle)
scene.update(state)
Moves.connect(function()
	return state
end)
Party:FireServer("hello")
local function point(pos)
	if state.phase ~= "Rush" or not idx or seat then
		return
	end
	local ray = workspace.CurrentCamera:ScreenPointToRay(pos.X, pos.Y)
	if ray.Direction.Y >= -0.05 then
		return
	end
	local x = ray.Origin + ray.Direction * ((1.7 - ray.Origin.Y) / ray.Direction.Y)
	tap = v(x.X, 0, x.Z)
end
UIS.TouchTap:Connect(function(touches, processed)
	if not processed and touches[1] then
		point(touches[1])
	end
end)
UIS.InputBegan:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
		point(input.Position)
	end
end)
local function direction(root, hum)
	local move = controls and controls:GetMoveVector() or hum.MoveDirection
	move = v(move.X, 0, move.Z)
	if move.Magnitude > 0.07 then
		tap = nil
		return move.Magnitude > 1 and move.Unit or move
	end
	if tap then
		local d = tap - v(root.Position.X, 0, root.Position.Z)
		if d.Magnitude > 0.6 then
			return d.Unit
		end
		tap = nil
	end
	return Vector3.zero
end
local function frame(cam, root, hum, t, dt, watch)
	local s = state
	local win = s.phase == "Win"
	if not watch then
		if controlled or cam.CameraSubject ~= hum then
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = hum
			cam.FieldOfView = 70
			if controlled then
				cam.CFrame = cf(root.Position + v(0, 6, 13), root.Position)
			end
		end
		controlled = false
		focus = nil
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	local target, offset
	local portrait = cam.ViewportSize.X < cam.ViewportSize.Y
	if win then
		target = v(0, 5, 0)
		offset = v(2 * math.sin(t), 4, portrait and 32 or 20)
	elseif not idx then
		target = v(0, 1, 0)
		offset = v(0, 56, 37) * (portrait and 1.55 or 1)
	elseif #s.ids == 2 then
		target = v(0, 2, 0)
		offset = v(0, 24, 17) * (portrait and 1.36 or 1)
	else
		local pos = root.Position
		if s.phase == "Dance" or s.phase == "Ready" then
			local x, z = R.orbit(s, idx, s.phase == "Dance" and t or 0)
			pos = v(x, 3, z)
		end
		target = v(pos.X * 0.76, 1.1, pos.Z * 0.76)
		offset = v(0, 24, 17) * (portrait and 1.32 or 1)
		if s.phase == "Ready" then
			local f = math.max(0, 1 - t / ((s.finish - s.start) * 0.9))
			offset += v(0, 16 * f, 15 * f)
		end
	end
	focus = focus and focus:Lerp(target, 1 - math.exp(-dt * 11)) or target
	local to = cf(focus + offset, focus)
	local snap = not controlled or oldPhase ~= s.phase and (win or s.phase == "Rush" or s.phase == "Ready")
	cam.CFrame = if snap then to else cam.CFrame:Lerp(to, 1 - math.exp(-dt * 18))
	cam.FieldOfView = win and 53 or 63
	controlled = true
end
Run:BindToRenderStep("DiscoCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local now = workspace:GetServerTimeNow()
	local t = math.max(0, now - (state.start or 0))
	local watch = (idx ~= nil or hud.spectate) and state.phase ~= "Lobby"
	local model = me.Character
	local cam = workspace.CurrentCamera
	local root = model and model.PrimaryPart
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if state.phase == "Dance" then
		audio.play(state, t)
	end
	if cam and root and hum then
		frame(cam, root, hum, t, dt, watch)
		if state.phase == "Rush" and idx and not seat and now - lastSent >= 0.045 then
			lastSent = now
			local dir = direction(root, hum)
			Party:FireServer("move", dir.X, dir.Z)
		end
	end
	oldPhase = state.phase
	scene.step(state, t, dt, watch)
	hud.step(now, idx ~= nil, seat ~= nil, dt)
end)
