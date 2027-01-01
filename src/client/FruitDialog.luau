-- This dialog asks for consent only. The server owns the item, range and expiration.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local rgb = Color3.fromRGB
return function(remote, lock, suspend)
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = "Rokakaka", false, 16, false
    gui.Parent = me:WaitForChild("PlayerGui")
    local function box(class, parent, pos, size, color)
        local b = Instance.new(class)
        b.Position, b.Size, b.BackgroundColor3, b.BorderSizePixel = pos, size, color, 0
        local corner = Instance.new("UICorner")
        corner.CornerRadius, corner.Parent = UDim.new(0, 12), b
        if class ~= "Frame" then
            b.Font, b.TextSize, b.TextWrapped, b.TextColor3 =
                Enum.Font.GothamBold, 16, true, rgb(255, 250, 255)
        end
        b.Parent = parent
        return b
    end
    local ink = rgb(27, 21, 46)
    local panel = box("Frame", gui, UDim2.fromScale(0.5, 0.5), UDim2.new(0.89, 0, 0, 170), ink)
    panel.AnchorPoint, panel.Active = Vector2.new(0.5, 0.5), true
    local limit = Instance.new("UISizeConstraint")
    limit.MaxSize, limit.Parent = Vector2.new(426, 170), panel
    local title = box("TextLabel", panel, UDim2.fromOffset(14, 10), UDim2.new(1, -28, 0, 28), ink)
    title.Text, title.TextSize, title.TextColor3 = "Usar Rokakaka?", 21, rgb(255, 139, 165)
    local body = box("TextLabel", panel, UDim2.fromOffset(14, 40), UDim2.new(1, -28, 0, 60), ink)
    local no =
        box("TextButton", panel, UDim2.fromOffset(12, 110), UDim2.new(0.5, -18, 0, 48), rgb(69, 57, 99))
    local yes =
        box("TextButton", panel, UDim2.new(0.5, 6, 0, 110), UDim2.new(0.5, -18, 0, 48), rgb(180, 39, 81))
    no.Text, yes.Text = "Cancelar", "Remover Stand"
    local token, expires, origin, character
    local function close(accept)
        if not token then
            return
        end
        remote:FireServer(accept and "eat" or "decline", token)
        token, gui.Enabled, lock.talking = nil, false, false
        suspend(false)
    end
    yes.Activated:Connect(function()
        close(true)
    end)
    no.Activated:Connect(function()
        close(false)
    end)
    UIS.InputBegan:Connect(function(input)
        if token and input.KeyCode == Enum.KeyCode.Escape then
            close(false)
        end
    end)
    Run.Heartbeat:Connect(function()
        if not token then
            return
        end
        local root = character:FindFirstChild("HumanoidRootPart")
        local h = character:FindFirstChildOfClass("Humanoid")
        if
            me.Character ~= character
            or not root
            or not h
            or h.Health <= 0
            or character:GetAttribute("Staggered")
            or os.clock() > expires
            or (root.Position - origin).Magnitude > 8.6
        then
            close(false)
        end
    end)
    return function(char, serial, kind, spot)
        if char ~= me.Character or lock.talking then
            return
        end
        token, expires, origin, character = serial, os.clock() + 9.8, spot + Vector3.new(0, 1, 0), char
        body.Text = "Você perderá " .. kind .. " e toda a energia especial. Essa ação é permanente."
        lock.talking = true
        suspend(true)
        gui.Enabled = true
    end
end
