-- Local conversations: every visitor can ask their own questions.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local me = Players.LocalPlayer
local keys = Enum.KeyCode
local rgb, px = Color3.fromRGB, UDim2.fromOffset
local ink, ivory, gold = rgb(24, 19, 40), rgb(251, 247, 255), rgb(255, 207, 106)
local pages = {
    start = {
        "Fala baixo. Um pastor esquisito me ameaçou ontem. Eu peguei ele escondendo uns CDs aqui entre as pedras.",
        { "O que ele disse?", "threat" },
        { "Que CDs?", "discs" },
    },
    threat = {
        "Ele me prendeu contra essa parede e falou bem no meu ouvido… “Se você abrir a boca, eu tiro até a lembrança de que você me viu.”",
        { "E os CDs?", "discs" },
    },
    discs = {
        "Eram prateados, com nomes escritos à mão. Ele virou um deles pra mim. Tinha o meu nome.",
        { "O que tinha nele?", "voice" },
        { "Onde ele guardou?", "hiding" },
    },
    hiding = {
        "Numa fenda atrás dos pinheiros, virada pro mar. Voltei lá de manhã. Só achei uma caixinha vazia.",
        { "E o CD com seu nome?", "voice" },
    },
    voice = {
        "Eu ouvi minha mãe me chamando pra jantar. Até a torneira da cozinha pingando, igualzinho a quando eu era criança.",
        { "Você tá bem?", "endScene" },
    },
    endScene = {
        "Desde ontem eu tento lembrar da voz dela. Só consigo ouvir a torneira. Se achar um desses CDs… não encosta.",
        { "Vou tomar cuidado." },
    },
}

local function box(parent, class, name, pos, size, color, radius)
    local o = Instance.new(class)
    o.Name, o.Position, o.Size = name, pos, size
    o.BorderSizePixel = 0
    o.BackgroundColor3 = color or ink
    o.BackgroundTransparency = color and 0 or 1
    if radius then
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, radius)
        corner.Parent = o
    end
    o.Parent = parent
    return o
end
local function text(parent, name, pos, size, value, limit, fill)
    local label = box(parent, fill and "TextButton" or "TextLabel", name, pos, size, fill, fill and 9)
    label.Text, label.TextColor3 = value, ivory
    label.Font = Enum.Font.GothamBold
    label.TextWrapped, label.TextScaled = true, true
    local scale = Instance.new("UITextSizeConstraint")
    scale.MinTextSize, scale.MaxTextSize = 10, limit
    scale.Parent = label
    return label
end

return function(lock, suspend)
    local anchor = workspace:WaitForChild("CliffWitness"):WaitForChild("TalkPoint")
    local prompt = anchor:WaitForChild("Speak")
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.DisplayOrder, gui.ResetOnSpawn, gui.Enabled = "CliffConversation", 12, false, false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = me:WaitForChild("PlayerGui")
    local panel =
        box(gui, "Frame", "Dialogue", UDim2.new(0.5, 0, 0.96, 0), UDim2.new(0.91, 0, 0, 204), ink, 16)
    panel.AnchorPoint = Vector2.new(0.5, 1)
    panel.Active = true
    local limit = Instance.new("UISizeConstraint")
    limit.MaxSize, limit.Parent = Vector2.new(548, 204), panel
    local rim = Instance.new("UIStroke")
    rim.Color, rim.Thickness, rim.Parent = rgb(149, 122, 204), 1.7, panel
    local disc = box(panel, "Frame", "CD", px(18, 15), px(24, 24), gold, 12)
    box(disc, "Frame", "Ring", px(6, 6), px(12, 12), ink, 6)
    box(disc, "Frame", "Center", px(9, 9), px(6, 6), gold, 3)
    local title = text(panel, "Speaker", px(52, 12), UDim2.new(1, -106, 0, 30), prompt.ObjectText, 20)
    title.TextColor3, title.TextXAlignment = gold, Enum.TextXAlignment.Left
    local quit = text(panel, "Close", UDim2.new(1, -49, 0, 5), px(44, 44), "×", 28, rgb(49, 39, 73))
    local body = text(panel, "Line", px(18, 51), UDim2.new(1, -36, 0, 83), "", 18)
    body.Font, body.TextXAlignment = Enum.Font.GothamMedium, Enum.TextXAlignment.Left
    local first = text(panel, "Reply1", px(14, 144), UDim2.new(0.5, -19, 0, 46), "", 16, rgb(102, 66, 166))
    local second =
        text(panel, "Reply2", UDim2.new(0.5, 5, 0, 144), UDim2.new(0.5, -19, 0, 46), "", 16, rgb(62, 49, 94))
    local current, talk
    if UIS.TouchEnabled then
        -- Screen-space interaction stays reachable even when the cliff occludes the camera.
        local overlay = Instance.new("ScreenGui")
        overlay.Name, overlay.DisplayOrder, overlay.ResetOnSpawn = "WitnessTouch", 11, false
        overlay.Parent = gui.Parent
        talk = text(overlay, "Talk", UDim2.fromScale(0.5, 0.21), px(190, 50), "Conversar", 19, ink)
        talk.AnchorPoint = Vector2.new(0.5, 0.5)
        talk.Visible = false
        talk.Active = true
        talk.TextColor3 = gold
        local edge = Instance.new("UIStroke")
        edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        edge.Color, edge.Thickness, edge.Parent = gold, 2, talk
        prompt.Style = Enum.ProximityPromptStyle.Custom
    end
    local function close()
        if not current then
            return
        end
        current = nil
        gui.Enabled = false
        lock.talking = false
        suspend(false)
        prompt.Enabled = true
    end
    local function show(id)
        current = pages[id]
        local keyboard = UIS.KeyboardEnabled and not UIS.TouchEnabled
        body.Text = current[1]
        first.Text = (keyboard and "1   " or "") .. current[2][1]
        first.Size = current[3] and UDim2.new(0.5, -19, 0, 46) or UDim2.new(1, -28, 0, 46)
        second.Visible = current[3] ~= nil
        second.Text = current[3] and (keyboard and "2   " or "") .. current[3][1] or ""
    end
    local function choose(index)
        local reply = current and current[index + 1]
        if not reply then
            return
        end
        if reply[2] then
            show(reply[2])
        else
            close()
        end
    end
    first.Activated:Connect(function()
        choose(1)
    end)
    second.Activated:Connect(function()
        choose(2)
    end)
    quit.Activated:Connect(close)
    me.CharacterRemoving:Connect(close)
    UIS.InputBegan:Connect(function(input, processed)
        if not current or processed or UIS:GetFocusedTextBox() then
            return
        end
        local key = input.KeyCode
        if key == keys.One or key == keys.Return or key == keys.ButtonX then
            choose(1)
        elseif key == keys.Two or key == keys.ButtonY then
            choose(2)
        elseif key == keys.Backspace or key == keys.ButtonB then
            close()
        end
    end)
    local function nearby()
        local char = me.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        return root
            and hum
            and hum.Health > 0
            and not char:GetAttribute("Staggered")
            and not char:GetAttribute("FrozenAt")
            and workspace.CurrentCamera
            and workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable
            and (root.Position - anchor.Position).Magnitude <= prompt.MaxActivationDistance + 1
    end
    local function open()
        if current or not nearby() then return end
        if talk then talk.Visible = false end
        prompt.Enabled = false
        lock.talking = true
        suspend(true)
        show("start")
        gui.Enabled = true
    end
    if talk then talk.Activated:Connect(open) end
    prompt.Triggered:Connect(function(player)
        if player == me then open() end
    end)
    local elapsed = 0
    Run.Heartbeat:Connect(function(dt)
        if current then
            if not nearby() then close() end
        elseif talk then
            elapsed += dt
            if elapsed >= 0.1 then
                elapsed = 0
                talk.Visible = nearby() == true
            end
        end
    end)
end
