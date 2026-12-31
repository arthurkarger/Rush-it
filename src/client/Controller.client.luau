local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local remote = Storage:WaitForChild("Combat")
Storage:WaitForChild("Stands"):WaitForChild("Flow")
local Display = require(script.Parent.Display)
local FX = require(script.Parent.Effects)
local Hotbar = require(script.Parent.Hotbar)
local me = Players.LocalPlayer
local live = {}
local magnitude = 0
local mode = "off"
local hud = Hotbar.new(function(command)
    if command == "punch" and mode ~= "idle" and mode ~= "jab" then
        return
    end
    remote:FireServer(command)
end)
local function clear(char)
    local s = live[char]
    if s then
        s.model:Destroy()
    end
    live[char] = nil
end
local function reset()
    magnitude = 0
    mode = "off"
    hud(mode)
end
me.CharacterRemoving:Connect(function(char)
    clear(char)
    reset()
end)
me.CharacterAdded:Connect(reset)
remote.OnClientEvent:Connect(function(action, char, a, b, c, d)
    if not char or not char.Parent then
        return
    end
    if action == "hit" then
        if workspace.CurrentCamera and (a - workspace.CurrentCamera.CFrame.Position).Magnitude < 150 then
            FX.hit(a, b)
        end
        return
    end
    local s = live[char]
    if s and d <= s.seq then
        return
    end
    if char == me.Character then
        mode = a
        hud(mode)
    end
    if a == "off" then
        clear(char)
        return
    end
    if not s then
        s = Display.new(char)
        if not s then
            return
        end
        live[char] = s
    end
    Display.change(s, a, b, c, d)
end)
Run:BindToRenderStep("StandDisplay", Enum.RenderPriority.Camera.Value + 1, function(dt)
    local now = workspace:GetServerTimeNow()
    local cam = workspace.CurrentCamera
    if not cam then
        return
    end
    for char, s in live do
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not char.Parent or not root or not hum or hum.Health <= 0 then
            clear(char)
            if char == me.Character then
                reset()
            end
        elseif (cam.CFrame.Position - root.Position).Magnitude > 155 then
            s.model.Parent = nil
        else
            local shake = Display.draw(s, root, now, dt)
            if char == me.Character then
                magnitude = math.max(magnitude, shake)
            end
        end
    end
    if magnitude > 0.001 then
        cam.CFrame *= CFrame.new(math.sin(now * 92) * magnitude, math.cos(now * 107) * magnitude * 0.7, 0) * CFrame.Angles(
            0,
            0,
            math.sin(now * 86) * magnitude * 0.042
        )
        magnitude *= math.exp(-dt * 21)
    end
end)
local template = Storage:WaitForChild("Dummy")
for _, part in { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" } do
    template:WaitForChild(part)
end
remote:FireServer("sync")
