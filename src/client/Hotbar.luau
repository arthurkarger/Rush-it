local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local draw = require(script.Parent.Emblems)
local px, rel = UDim2.fromOffset, UDim2.fromScale
local rgb = Color3.fromRGB
local ink, white = rgb(11, 8, 24), rgb(255, 249, 255)
local function ui(class, parent, props)
    local obj = Instance.new(class)
    for key, value in props do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end
local function label(parent, text, position, size)
    local l = ui("TextLabel", parent, {
        Name = "Label",
        Text = text,
        Font = Enum.Font.GothamBold,
        TextScaled = true,
        TextColor3 = white,
        Position = position,
        Size = size,
        BackgroundTransparency = 1,
        ZIndex = 4,
    })
    ui("UIStroke", l, { Color = ink, Thickness = 1.45 })
    return l
end
local function slot(row, i, title, key, tint, shade)
    local b = ui("TextButton", row, {
        Name = title,
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
        BackgroundColor3 = white,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = px(47 + 106 * (i - 1), 47),
        Size = px(94, 94),
    })
    ui("UICorner", b, { CornerRadius = UDim.new(0, 11) })
    ui("UIStroke", b, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = ink, Thickness = 3.3 })
    ui("UIGradient", b, {
        Rotation = 58,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, ink),
            ColorSequenceKeypoint.new(0.55, shade),
            ColorSequenceKeypoint.new(1, ink),
        }),
    })
    local border = ui(
        "Frame",
        b,
        { Name = "Rim", BackgroundTransparency = 1, Position = px(2, 2), Size = px(90, 90), ZIndex = 2 }
    )
    ui("UICorner", border, { CornerRadius = UDim.new(0, 9) })
    local rim = ui("UIStroke", border, { Color = tint, Thickness = 1.7 })
    ui("UIGradient", rim, { Rotation = 72, Color = ColorSequence.new(white, rgb(139, 123, 173)) })
    for _, x in { 7, 87 } do
        ui(
            "Frame",
            b,
            {
                BorderSizePixel = 0,
                BackgroundColor3 = tint,
                Rotation = 45,
                Position = px(x - 2, 69),
                Size = px(4, 4),
                ZIndex = 3,
            }
        )
    end
    draw(b, i)
    local text = label(b, title, px(7, 71), px(80, 16))
    if UIS.KeyboardEnabled then
        local cap = label(b, key, px(5, 5), px(18, 18))
        cap.BackgroundColor3 = ink
        cap.BackgroundTransparency = 0.09
        ui("UICorner", cap, { CornerRadius = UDim.new(0, 4) })
    end
    local scale = ui("UIScale", b, {})
    return b,
        text,
        function(on)
            rim.Color = on and white or tint
            rim.Thickness = on and 3.1 or 1.7
        end,
        function(held)
            scale.Scale = 0.89
            if not held then
                Tween:Create(scale, TweenInfo.new(0.24, Enum.EasingStyle.Back), { Scale = 1 }):Play()
            end
        end
end
local Hotbar = {}
function Hotbar.new(send)
    local gui = ui(
        "ScreenGui",
        player:WaitForChild("PlayerGui"),
        { Name = "StandBar", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }
    )
    local row = ui("Frame", gui, {
        Name = "Hotbar",
        Size = px(200, 94),
        AnchorPoint = Vector2.new(0.5, 1),
        Position = rel(0.5, 0.951),
        BackgroundTransparency = 1,
    })
    local scale = ui("UIScale", row, {})
    local function resize()
        local size = gui.AbsoluteSize
        scale.Scale = math.min(1.18, size.X / 280, math.clamp(size.Y / 522, 0.63, 1.18))
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    local q, caption, litQ, pressQ = slot(row, 1, "Stand", "Q", rgb(202, 149, 255), rgb(69, 32, 119))
    local e, _, litE, pressE = slot(row, 2, "Barragem", "E", rgb(255, 189, 76), rgb(119, 51, 28))
    local holding
    local unlocked = false
    local function toggle()
        pressQ(false)
        send("toggle")
    end
    local function begin(input)
        if holding or not unlocked then
            return
        end
        holding = input
        pressE(true)
        send("press")
        -- Keep a held cast alive without trusting a permanent latch on the server.
        task.spawn(function()
            while holding == input do
                task.wait(0.48)
                if holding == input then
                    send("held")
                end
            end
        end)
    end
    local function stop()
        if not holding then
            return
        end
        holding = nil
        pressE(false)
        send("release")
    end
    q.Activated:Connect(toggle)
    local Kind = Enum.UserInputType
    e.InputBegan:Connect(function(input)
        if input.UserInputType == Kind.Touch or input.UserInputType == Kind.MouseButton1 then
            begin(input)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if
            holding
            and (
                holding == input
                or (input.KeyCode == Enum.KeyCode.E and holding.KeyCode == Enum.KeyCode.E)
                or (input.UserInputType == Kind.MouseButton1 and holding.UserInputType == Kind.MouseButton1)
            )
        then
            stop()
        end
    end)
    UIS.WindowFocusReleased:Connect(stop)
    local function inside(p)
        local a, b = row.AbsolutePosition, row.AbsoluteSize
        return p.X >= a.X - 5 and p.X <= a.X + b.X + 5 and p.Y >= a.Y - 6 and p.Y <= a.Y + b.Y + 6
    end
    UIS.InputBegan:Connect(function(input, processed)
        if processed or UIS:GetFocusedTextBox() then
            return
        end
        if input.KeyCode == Enum.KeyCode.Q then
            toggle()
        elseif input.KeyCode == Enum.KeyCode.E then
            begin(input)
        elseif input.UserInputType == Kind.MouseButton1 and not inside(input.Position) then
            send("punch")
        end
    end)
    -- Roblox's tap recognizer rejects pans and pinch zooms. Also reserve the thumbstick
    -- and jump areas, including the invisible part of the dynamic movement pad.
    UIS.TouchTapInWorld:Connect(function(p, processed)
        if processed or holding or inside(p) or UIS:GetFocusedTextBox() then
            return
        end
        local v = workspace.CurrentCamera.ViewportSize
        if p.Y > v.Y * 0.51 and (p.X < v.X * 0.34 or p.X > v.X * 0.80) then
            return
        end
        send("punch")
    end)
    return function(mode)
        unlocked = mode ~= "empty" and mode ~= "carry" and mode ~= "awakening"
        row.Visible = unlocked or mode == "carry"
        q.Position = px(unlocked and 47 or 100, 47)
        caption.Text = unlocked and "Stand" or "Usar flecha"
        e.Visible = unlocked
        litQ(mode ~= "off" and mode ~= "hide" and unlocked)
        litE(mode == "rush" or mode == "finish")
        if not unlocked or mode == "off" or mode == "hide" or mode == "finish" then
            stop()
        end
    end
end
return Hotbar
