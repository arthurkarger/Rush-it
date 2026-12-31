local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local remote = Storage:WaitForChild("Combat")
Storage:WaitForChild("Stands"):WaitForChild("Flow")
local Ritual = require(script.Parent.Awakening)
local Display = require(script.Parent.Display)
local FX = require(script.Parent.Effects)
local Hotbar = require(script.Parent.Hotbar)
local me = Players.LocalPlayer
local live = {}
local magnitude = 0
local mode = "empty"
local hud = Hotbar.new(function(command)
    if mode == "carry" then
        if command == "toggle" or command == "punch" then
            remote:FireServer("use")
        end
        return
    end
    if mode == "empty" or mode == "awakening" then
        return
    end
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
    mode = "empty"
    Ritual.ground(true)
    hud(mode)
end
me.CharacterRemoving:Connect(function(char)
    clear(char)
    Ritual.stop(char)
    reset()
end)
me.CharacterAdded:Connect(reset)
reset()
remote.OnClientEvent:Connect(function(action, char, a, b, c, d, kind)
    if not char or not char.Parent then
        return
    end
    if action == "hit" then
        if workspace.CurrentCamera and (a - workspace.CurrentCamera.CFrame.Position).Magnitude < 150 then
            FX.hit(a, b, c)
        end
        return
    end
    local s = live[char]
    if s and d <= s.seq then
        return
    end
    Ritual.state(char, a, b, kind)
    if char == me.Character then
        mode = a
        hud(mode)
    end
    if a == "off" or a == "carry" then
        clear(char)
        return
    end
    if not s then
        s = Display.new(char, kind)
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
    Ritual.draw(now)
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
            -- Distant rigs need fewer joint updates. Always use the server clock
            -- for contacts and draw the local player's Stand at render rate.
            local far = char ~= me.Character and (cam.CFrame.Position - root.Position).Magnitude > 52
            s.elapsed = (s.elapsed or 0) + dt
            if far and s.elapsed < 1 / 24 then
                continue
            end
            s.distant = far
            local shake = Display.draw(s, root, now, s.elapsed)
            s.elapsed = 0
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
remote:FireServer("sync")
