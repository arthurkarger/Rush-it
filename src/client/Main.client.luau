local players = game:GetService("Players")
local me = players.LocalPlayer
local UIS = game:GetService("UserInputService")
local run = game:GetService("RunService")
local remote = game.ReplicatedStorage:WaitForChild("Angling")
local H = require(script.Parent.HUD)
local world = require(script.Parent.Scenery)
local Models = require(script.Parent.Models)
local weather = require(script.Parent.Weather)
local camera = require(script.Parent.Camera)
local audio = require(script.Parent.Audio)
local life = require(script.Parent.Waterlife)
local state = { phase = "Ready", rod = false, dir = 0, seq = 0, age = 0 }
local press, started, sprint = nil, 0, false
local connect = true
local function up()
	if not press then
		return
	end
	press = nil
	local dir = workspace.CurrentCamera.CFrame.LookVector
	remote:FireServer("Up", dir.X, -dir.Z)
end
function H.command(op)
	if not H.enabled then
		return
	end
	if op == "Sprint" then
		sprint = not sprint
		H.run.Text = if sprint then "Andar" else "Correr"
		remote:FireServer("Sprint", sprint)
	else
		press = nil
		remote:FireServer(op)
	end
end
local function down(input, button)
	if press or H.open or not H.enabled then
		return
	end
	if not state.rod then
		if button then
			H.command("Rod")
		end
		return
	end
	if state.phase == "Wait" or state.phase == "Flight" or state.phase == "Inspect" then
		if button then
			H.command("Cancel")
		end
		return
	end
	if state.phase == "Catch" then
		return
	end
	press = input
	started = time()
	sprint = false
	H.run.Text = "Correr"
	remote:FireServer("Down")
end
H.action.InputBegan:Connect(function(input)
	if
		input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1
	then
		down(input, true)
	end
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed or not H.enabled or UIS:GetFocusedTextBox() then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.B or key == Enum.KeyCode.J then
		local panel = if key == Enum.KeyCode.J then "Diário" else "Cesto"
		if H.open == panel then
			H.close()
		else
			H.show(panel)
		end
	elseif key == Enum.KeyCode.Q then
		if H.open then
			H.close()
		else
			H.command("Cancel")
		end
	elseif not H.open then
		if key == Enum.KeyCode.One or key == Enum.KeyCode.F then
			H.command("Rod")
		elseif key == Enum.KeyCode.LeftShift and not sprint then
			H.command("Sprint")
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			down(input, false)
		end
	end
end)
UIS.InputEnded:Connect(function(input)
	if
		press
		and (
			input == press
			or input.UserInputType == Enum.UserInputType.MouseButton1
				and press.UserInputType == input.UserInputType
		)
	then
		up()
	end
	if input.KeyCode == Enum.KeyCode.LeftShift and sprint then
		H.command("Sprint")
	end
end)
UIS.WindowFocusReleased:Connect(function()
	if press then
		press = nil
		H.command("Cancel")
	end
end)
local pending = {}
remote.OnClientEvent:Connect(function(op, id, s)
	if op == "Bag" then
		H.bag(id)
		if connect and s then
			H.toast("Studio • diário temporário")
		end
		connect = false
	elseif op == "Toast" then
		H.toast(id)
	elseif op == "Shop" then
		H.show("Shop")
	elseif op == "State" then
		if id == me.UserId then
			if s.seq < state.seq then
				return
			end
			state = s
			if s.phase == "Catch" or s.phase == "Ready" and s.msg then
				press = nil
			end
			H.set(s)
		end
		if H.enabled then
			life.state(id, s)
		else
			pending[id] = s
		end
	end
end)
players.PlayerRemoving:Connect(function(p)
	life.remove(p.UserId)
	pending[p.UserId] = nil
end)
me.CharacterRemoving:Connect(function()
	H.close()
	press = nil
	sprint = false
	life.remove(me.UserId)
end)
local function root()
	return me.Character and me.Character:FindFirstChild("HumanoidRootPart")
end
local last = 0
run:BindToRenderStep("LakeFocus", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local r = root()
	if r and H.enabled then
		camera.update(dt, r, state)
		weather.update(dt, r.Position)
		if time() > last then
			audio.update(weather, r, state, press ~= nil)
			last = time() + 0.1
			if H.open == "Shop" and (r.Position - Vector3.new(-20, 8.64, 192.6)).Magnitude > 13 then
				H.close()
			end
		end
	end
	H.update(state, weather.now, press ~= nil, started, time())
end)
task.spawn(function()
	repeat
		remote:FireServer("Hello")
		task.wait(1.5)
	until not connect
end)
while not workspace:GetAttribute("BasinReady") or not root() do
	task.wait(0.1)
end
local controls
pcall(function()
	controls = require(me.PlayerScripts:WaitForChild("PlayerModule", 3)):GetControls()
	controls:Disable()
end)
local ok, err = pcall(function()
	world.start()
	Models.load("Mantle")
	life.init()
end)
if controls then
	controls:Enable()
end
if not ok then
	warn("Lake startup", err)
	H.toast("Falha ao carregar o cenário")
	return
end
H.enabled = true
for id, s in pending do
	life.state(id, s)
end
table.clear(pending)
remote:FireServer("Hello")
run.PreSimulation:Connect(function(dt)
	local r = root()
	if r and state.phase == "Charge" then
		local d = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if d.Magnitude > 0.05 then
			r.CFrame = r.CFrame:Lerp(CFrame.lookAt(r.Position, r.Position + d), math.min(1, dt * 14))
		end
	end
	life.update(dt, workspace:GetServerTimeNow())
end)
