local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local keys = Enum.KeyCode
local function button()
    local gui = Instance.new("ScreenGui")
    gui.Name = "GroundControls"
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")
    local tap = Instance.new("TextButton")
    tap.Name = "Dash"
    tap.AnchorPoint = Vector2.new(0.5, 0.5)
    tap.Text = ""
    tap.BackgroundColor3 = Color3.fromRGB(19, 15, 37)
    tap.BackgroundTransparency = 0.23
    tap.AutoButtonColor = true
    tap.Parent = gui
    local circle = Instance.new("UICorner")
    circle.CornerRadius = UDim.new(1, 0)
    circle.Parent = tap
    local edge = Instance.new("UIStroke")
    edge.Thickness = 1.8
    edge.Color = Color3.fromRGB(218, 206, 255)
    edge.Transparency = 0.19
    edge.Parent = tap
    local icon = Instance.new("Frame")
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.fromScale(1, 1)
    icon.Parent = tap
    for _, x in { 0.39, 0.61 } do
        for _, side in { -1, 1 } do
            local part = Instance.new("Frame")
            part.AnchorPoint = Vector2.new(0.5, 0.5)
            part.Size = UDim2.fromScale(0.33, 0.089)
            part.Position = UDim2.fromScale(x, 0.50 + side * 0.107)
            part.Rotation = -side * 46
            part.BackgroundColor3 = Color3.fromRGB(249, 246, 255)
            part.BorderSizePixel = 0
            part.Parent = icon
        end
    end
    local timer = Instance.new("TextLabel")
    timer.BackgroundTransparency = 1
    timer.Size = UDim2.fromScale(1, 0.5)
    timer.Position = UDim2.fromScale(0, 0.25)
    timer.TextColor3 = edge.Color
    timer.TextScaled = true
    timer.Font = Enum.Font.GothamBold
    timer.Visible = false
    timer.Parent = tap
    local function layout()
        local view = gui.AbsoluteSize
        local compact = math.min(view.X, view.Y) <= 520
        local size = compact and 46 or 58
        tap.Size = UDim2.fromOffset(size, size)
        -- Above the stock Roblox jump button, outside the Stand hotbar.
        if view.X < view.Y then
            local barScale = math.min(1.08, view.X / 572, math.max(0.56, view.Y / 577))
            tap.Position = UDim2.new(1, -size, 0.86, -210 * barScale - size * 0.7)
        else
            tap.Position = UDim2.new(1, compact and -61 or -94, 1, compact and -151 or -232)
        end
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    layout()
    return tap, icon, timer
end
return function(remote, lock)
    local held, touchTime, running, refresh = {}, 0, false, 0
    local tap, icon, timer
    local function sprint(on)
        if on ~= running or (on and refresh <= 0) then
            running = on
            refresh = 0.78
            remote:FireServer(on and "sprint" or "walk")
        end
    end
    local function stop()
        table.clear(held)
        touchTime = 0
        sprint(false)
    end
    local function delayLeft(char)
        local key = char:GetAttribute("Downed") and "EscapeReadyAt" or "DashReadyAt"
        return (char:GetAttribute(key) or 0) - workspace:GetServerTimeNow()
    end
    local function dash()
        if lock and lock.talking then
            return
        end
        local char = player.Character
        local h = char and char:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 and delayLeft(char) <= 0 then
            remote:FireServer("dash", h.MoveDirection)
        end
    end
    if UIS.TouchEnabled then
        tap, icon, timer = button()
        tap.Activated:Connect(dash)
    end
    UIS.InputBegan:Connect(function(input, processed)
        if processed or UIS:GetFocusedTextBox() then
            return
        end
        local k = input.KeyCode
        if k == keys.LeftControl or k == keys.RightControl or k == keys.ButtonL3 then
            held[k] = true
        elseif k == keys.C or k == keys.ButtonB then
            dash()
        end
    end)
    UIS.InputEnded:Connect(function(input)
        held[input.KeyCode] = nil
    end)
    UIS.WindowFocusReleased:Connect(stop)
    UIS.TextBoxFocused:Connect(stop)
    player.CharacterRemoving:Connect(stop)
    Run.Heartbeat:Connect(function(dt)
        local char = player.Character
        local h = char and char:FindFirstChildOfClass("Humanoid")
        local active = not (lock and lock.talking) and h and h.Health > 0 and not UIS:GetFocusedTextBox()
        refresh -= dt
        local touch = UIS.TouchEnabled and UIS:GetLastInputType() == Enum.UserInputType.Touch
        if active and touch and h.MoveDirection.Magnitude > (running and 0.78 or 0.93) then
            touchTime += dt
        else
            touchTime = 0
        end
        sprint(active and (next(held) ~= nil or touchTime >= 0.32) or false)
        if tap then
            tap.Visible = active == true and not char:GetAttribute("FrozenAt")
            if tap.Visible then
                local left = delayLeft(char)
                tap.BackgroundColor3 = char:GetAttribute("Downed")
                        and left <= 0
                        and Color3.fromRGB(33, 132, 141)
                    or Color3.fromRGB(19, 15, 37)
                icon.Visible = left <= 0
                timer.Visible = left > 0
                if left > 0 then
                    timer.Text = string.format("%.1f", math.ceil(left * 10) / 10)
                end
            end
        end
    end)
end
