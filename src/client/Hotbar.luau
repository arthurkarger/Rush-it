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
local function slot(row, i, title: string, key, tint, shade, icon)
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
        ui("Frame", b, {
            BorderSizePixel = 0,
            BackgroundColor3 = tint,
            Rotation = 45,
            Position = px(x - 2, 69),
            Size = px(4, 4),
            ZIndex = 3,
        })
    end
    local emblem = draw(b, icon or i, tint)
    local long = #title > 11 and icon ~= nil
    local caption = if not long then title else title:gsub(" ", "\n", 1)
    if long and emblem then
        emblem.Position = px(11, 0)
        ui("UIScale", emblem, { Scale = 0.88 })
    end
    local text = label(b, caption, px(5, long and 60 or 69), px(84, long and 29 or 19))
    if UIS.KeyboardEnabled or key ~= "" then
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
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local Hotbar = {}
function Hotbar.new(send)
    local gui = ui(
        "ScreenGui",
        player:WaitForChild("PlayerGui"),
        { Name = "StandBar", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }
    )
    local row = ui("Frame", gui, {
        Name = "Hotbar",
        Size = px(518, 94),
        AnchorPoint = Vector2.new(0.5, 1),
        Position = rel(0.5, 0.957),
        BackgroundTransparency = 1,
    })
    local meter = ui("Frame", row, {
        Name = "Special",
        Position = px(110, -36),
        Size = px(298, 22),
        BorderSizePixel = 0,
        BackgroundColor3 = ink,
    })
    local energyFill =
        ui("Frame", meter, { Size = rel(0, 1), BorderSizePixel = 0, BackgroundColor3 = rgb(140, 84, 213) })
    for _, part in { meter, energyFill } do
        ui("UICorner", part, { CornerRadius = UDim.new(0, 6) })
    end
    local meterLabel = label(meter, "", px(2, 1), px(294, 19))
    local message = label(row, "", px(106, -89), px(306, 43))
    message.Visible = false
    local untilTime = 0
    local function hint(text, span)
        message.Text, message.Visible = text, true
        untilTime = workspace:GetServerTimeNow() + (span or 1.65)
    end
    local scale = ui("UIScale", row, {})
    local q, caption, litQ, pressQ = slot(row, 1, "Stand", "Q", rgb(202, 149, 255), rgb(69, 32, 119))
    local shield, _, litF, pressF = slot(row, 2, "Defesa", "F", rgb(140, 230, 255), rgb(18, 76, 113), "Guard")
    local rail = ui("Frame", shield, {
        Name = "GuardMeter",
        Position = px(5, 98),
        Size = px(84, 5),
        BackgroundColor3 = ink,
        BorderSizePixel = 0,
        Visible = false,
    })
    local fill =
        ui("Frame", rail, { Size = rel(1, 1), BackgroundColor3 = rgb(140, 230, 255), BorderSizePixel = 0 })
    local result = label(gui, "", rel(0.055, 0.385), px(160, 28))
    result.Visible = false
    local counter, total, deadline, target = 0, 0, 0, nil
    local function confirm(victim, damage, heavy)
        local now = workspace:GetServerTimeNow()
        if victim ~= target or now > deadline then
            counter, total = 0, 0
        end
        target, deadline = victim, now + 1.25
        counter, total = counter + 1, total + damage
        result.Text = string.format("%d×   %d DANO", counter, math.round(total))
        result.TextColor3 = heavy and rgb(255, 206, 91) or white
        result.Visible = true
    end
    local fist
    if UIS.TouchEnabled then
        fist = ui("TextButton", gui, {
            Name = "M1",
            Text = "",
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = ink,
            BackgroundTransparency = 0.19,
            BorderSizePixel = 0,
            Visible = false,
        })
        ui("UICorner", fist, { CornerRadius = UDim.new(1, 0) })
        ui(
            "UIStroke",
            fist,
            { Thickness = 2, Color = rgb(255, 210, 129), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
        )
        local icon = ui("Frame", fist, { BackgroundTransparency = 1, Size = rel(1, 1), Rotation = -20 })
        local function shape(x, y, w, h)
            local p = ui(
                "Frame",
                icon,
                { Position = rel(x, y), Size = rel(w, h), BackgroundColor3 = white, BorderSizePixel = 0 }
            )
            ui("UICorner", p, { CornerRadius = UDim.new(0.2, 0) })
        end
        shape(0.32, 0.45, 0.46, 0.23)
        shape(0.37, 0.64, 0.34, 0.14)
        for j = 0, 3 do
            shape(0.31 + 0.12 * j, 0.21 + math.abs(j - 1) * 0.038, 0.099, 0.215 - math.abs(j - 1) * 0.03)
        end
        shape(0.18, 0.41, 0.115, 0.205)
    end
    local upper
    if fist then
        upper = ui("TextButton", gui, {
            Name = "Uppercut",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Text = "↑",
            TextSize = 30,
            Font = Enum.Font.GothamBold,
            TextColor3 = white,
            BackgroundColor3 = ink,
            BackgroundTransparency = 0.19,
            BorderSizePixel = 0,
            Visible = false,
        })
        ui("UICorner", upper, { CornerRadius = UDim.new(1, 0) })
        ui(
            "UIStroke",
            upper,
            { Thickness = 1.6, Color = rgb(133, 226, 255), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
        )
    end
    local abilities, ends = {}, {}
    local active, kind, blocking, striking, current
    local repeatAt = 0
    local compact = false
    local function resize()
        local size = gui.AbsoluteSize
        compact = size.X < 720 or size.Y < 440
        local narrow = size.X < size.Y
        scale.Scale = math.min(
            1.08,
            size.X / (compact and (narrow and 572 or 840) or 850),
            math.max(0.56, size.Y / 577)
        )
        q.Position = if not kind or not active
            then px(259, 47)
            elseif compact then px(47, -63)
            else px(-66, 47)
        shield.Position = if compact then px(471, -63) else px(584, 47)
        row.Position = rel(0.5, narrow and 0.86 or 0.954)
        result.Size = px(math.clamp(size.X * 0.22, 100, 172), math.clamp(size.Y * 0.045, 19, 32))
        if fist then
            local small = math.min(size.X, size.Y) <= 520
            local d = small and 52 or 64
            fist.Size = px(d, d)
            if narrow then
                fist.Position = UDim2.new(1, -d - 57, 0.86, -210 * scale.Scale - d * 0.66)
            else
                fist.Position = UDim2.new(1, small and -61 or -94, 1, small and -210 or -305)
            end
            upper.Size = px(d - 6, d - 6)
            upper.Position = fist.Position - px(d + 6, 0)
        end
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    -- A thin ring points to moves enhanced by the current target mark.
    local linked = {
        Knives = { T = true },
        Pressure = { R = true },
        Shard = { T = true, R = true },
        Melt = { E = true },
        Blindside = { R = true, Y = true },
        Snare = { R = true, T = true },
        Pierce = { E = true, G = true },
    }
    local linkKeys, linkUntil = nil, 0
    local function indicate(id, expires)
        linkKeys, linkUntil = linked[id], expires or 0
    end
    local suspended = false
    local function toggle()
        if suspended then
            return
        end
        pressQ(false)
        send("toggle")
    end
    local function stop(which)
        if which == "F" and blocking then
            blocking = nil
            pressF(false)
            send("unblock")
        end
    end
    local function begin(key, input)
        if suspended or not active or not kind or (ends[key] or 0) > workspace:GetServerTimeNow() then
            return
        end
        if blocking then
            return
        end
        if key ~= "F" then
            if player.Character and player.Character:GetAttribute("DiscSeal") then
                hint("DISC extraído • esquive ou defenda")
                return
            end
            abilities[key].press(false)
            if
                key == "G"
                and (not player.Character or (player.Character:GetAttribute("SpecialEnergy") or 0) < 100)
            then
                hint("Encha a barra especial")
                return
            end
            send(key == "E" and "press" or key)
            return
        end
        blocking = input
        pressF(true)
        send("block")
        task.spawn(function()
            while blocking == input do
                task.wait(0.46)
                if blocking == input then
                    send("blocking")
                end
            end
        end)
    end
    local Kind = Enum.UserInputType
    local route = "punch"
    local function startPunch(input, lift)
        if suspended or blocking or striking then
            return
        end
        if current == "idle" or current == "jab" then
            route = lift and "upper" or "punch"
            striking = input
            repeatAt = workspace:GetServerTimeNow() + 0.17
        end
        send(lift and "upper" or "punch")
    end
    if fist then
        upper.InputBegan:Connect(function(input)
            if input.UserInputType == Kind.Touch or input.UserInputType == Kind.MouseButton1 then
                startPunch(input, true)
            end
        end)
        fist.InputBegan:Connect(function(input)
            if input.UserInputType == Kind.Touch or input.UserInputType == Kind.MouseButton1 then
                startPunch(input)
            end
        end)
    end
    local function bind(button, key)
        button.InputBegan:Connect(function(input)
            if input.UserInputType == Kind.Touch or input.UserInputType == Kind.MouseButton1 then
                begin(key, input)
            end
        end)
    end
    bind(shield, "F")
    q.Activated:Connect(toggle)
    local function build(name)
        for _, v in abilities do
            v.button:Destroy()
        end
        table.clear(abilities)
        kind = name
        resize()
        if not kind then
            return
        end
        local set = Moves.sets[kind]
        local tint = Color3.fromHex(string.format("%06x", set.color))
        for i, key in Moves.keys do
            local m = set[key]
            local b, _, lit, press = slot(row, i, m.title, key, tint, ink:Lerp(tint, 0.47), m.id)
            local cover = ui("Frame", b, {
                BackgroundColor3 = ink,
                BackgroundTransparency = 0.21,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0, 1),
                Position = px(3, 91),
                Size = px(88, 88),
                ZIndex = 3,
                Visible = false,
            })
            ui("UICorner", cover, { CornerRadius = UDim.new(0, 8) })
            local counter = label(b, "", px(12, 23), px(70, 37))
            counter.ZIndex = 6
            local guide = ui("Frame", b, {
                Name = "FollowUp",
                Position = px(-2, -2),
                Size = px(98, 98),
                BackgroundTransparency = 1,
                Visible = false,
                ZIndex = 5,
            })
            ui("UICorner", guide, { CornerRadius = UDim.new(0, 13) })
            local edge = ui("UIStroke", guide, { Color = rgb(255, 228, 137), Thickness = 2.4 })
            abilities[key] = {
                guide = guide,
                edge = edge,
                button = b,
                lit = lit,
                press = press,
                cover = cover,
                counter = counter,
                move = m,
            }
            bind(b, key)
        end
    end
    UIS.InputEnded:Connect(function(input)
        local function ended(old)
            return old
                and (
                    old == input
                    or (input.UserInputType == Kind.Keyboard and input.KeyCode == old.KeyCode)
                    or (input.UserInputType == Kind.MouseButton1 and old.UserInputType == Kind.MouseButton1)
                )
        end
        if ended(striking) then
            striking = nil
        end
        if ended(blocking) then
            stop("F")
        end
    end)
    UIS.WindowFocusReleased:Connect(function()
        striking = nil
        stop("F")
    end)
    local function inside(p)
        if not row.Visible then
            return false
        end
        for _, b in { row, q, shield, fist, upper } do
            local a, v = b.AbsolutePosition, b.AbsoluteSize
            if
                b.Visible
                and p.X >= a.X - 5
                and p.X <= a.X + v.X + 5
                and p.Y >= a.Y - 6
                and p.Y <= a.Y + v.Y + 6
            then
                return true
            end
        end
        return false
    end
    UIS.InputBegan:Connect(function(input, processed)
        if suspended or processed or UIS:GetFocusedTextBox() then
            return
        end
        if input.KeyCode == Enum.KeyCode.Q then
            toggle()
        elseif input.KeyCode == Enum.KeyCode.X then
            startPunch(input, true)
        elseif input.KeyCode == Enum.KeyCode.F then
            begin("F", input)
        elseif input.UserInputType == Kind.MouseButton1 and not inside(input.Position) then
            startPunch(input)
        else
            for i, key in Moves.keys do
                if
                    input.KeyCode == Enum.KeyCode[key]
                    or input.KeyCode
                        and input.KeyCode.Name == ({ "One", "Two", "Three", "Four", "Five" })[i]
                then
                    begin(key, input)
                    return
                end
            end
        end
    end)
    UIS.TouchTapInWorld:Connect(function(p, processed)
        if suspended or processed or blocking or inside(p) or UIS:GetFocusedTextBox() then
            return
        end
        local v = workspace.CurrentCamera.ViewportSize
        if p.Y > v.Y * 0.51 and (p.X < v.X * 0.34 or p.X > v.X * 0.80) then
            return
        end
        send("punch")
    end)
    local function status(mode, name, cast)
        active = mode == "idle" or mode == "rush" or mode == "jab" or mode == "finish" or mode == "skill"
        if current == "awakening" and mode == "idle" then
            hint(if UIS.TouchEnabled then "3º soco com ↑ lança no ar" else "X no 3º soco lança no ar")
            untilTime += 1.6
        end
        current = mode
        if mode ~= "idle" and mode ~= "jab" then
            striking = nil
        end
        if fist then
            fist.Visible = active
            upper.Visible = active
        end
        if mode == "empty" then
            result.Visible, target, deadline = false, nil, 0
            table.clear(ends)
            indicate(nil)
        end
        if not active then
            stop("F")
        end
        if name ~= kind then
            build(name)
        end
        row.Visible = mode ~= "empty" and mode ~= "awakening"
        meter.Visible = active
        shield.Visible = active
        caption.Text = mode == "carry" and "Usar flecha" or "Stand"
        litQ(active)
        resize()
        if not active then
            q.Position = px(259, 47)
        end
        for key, v in abilities do
            v.button.Visible = active
            v.lit(key == "E" and (mode == "rush" or mode == "finish") or cast ~= nil and cast.id == v.move.id)
        end
    end
    local previousEnergy, previousKind, previousReady
    local function update(t)
        if t > untilTime then
            message.Visible = false
        end
        local char = player.Character
        local energy = char and char:GetAttribute("SpecialEnergy") or 0
        local ready = energy >= 100 and (ends.G or 0) <= t
        if
            active
            and kind
            and (previousEnergy ~= energy or previousKind ~= kind or previousReady ~= ready)
        then
            previousEnergy, previousKind, previousReady = energy, kind, ready
            energyFill.Size = rel(energy / 100, 1)
            energyFill.BackgroundColor3 = Color3.fromHex(string.format("%06x", Moves.sets[kind].color))
                :Lerp(ink, ready and 0.08 or 0.43)
            meterLabel.Text = ready and (UIS.TouchEnabled and "ESPECIAL PRONTO" or "ESPECIAL PRONTO   G / 5")
                or ("ESPECIAL   " .. energy .. "%")
        end
        local guarding = char and char:GetAttribute("Guard")
        litF(guarding == true)
        local hp = char and char:GetAttribute("GuardHP") or Flow.guardMax
        rail.Visible = guarding == true or hp < Flow.guardMax
        if rail.Visible then
            fill.Size = rel(hp / Flow.guardMax, 1)
            fill.BackgroundColor3 = hp < 13 and rgb(255, 108, 86) or rgb(140, 230, 255)
        end
        if t > deadline then
            result.Visible, target = false, nil
        end
        if striking and t >= repeatAt and not blocking then
            if UIS:GetFocusedTextBox() then
                striking = nil
            else
                repeatAt = t + 0.125
                send(route)
            end
        end
        local seal = char and char:GetAttribute("DiscSeal")
        for key, v in abilities do
            local left = math.max(0, (ends[key] or 0) - t)
            v.guide.Visible = active
                and not seal
                and left == 0
                and t < linkUntil
                and linkKeys ~= nil
                and linkKeys[key] == true
                and (key ~= "G" or ready)
            if v.guide.Visible then
                v.edge.Transparency = 0.24 + 0.2 * math.sin(t * 13)
            end
            v.cover.Visible = left > 0 or (key == "G" and energy < 100)
            if key == "G" and left == 0 then
                v.cover.Size = px(88, 88 * (1 - energy / 100))
            end
            v.counter.Text = if left == 0
                then ""
                elseif left < 1 then string.format("%.1f", math.ceil(left * 10) / 10)
                else tostring(math.ceil(left))
            if seal then
                v.cover.Visible = true
                v.cover.Size = px(88, 88)
                v.counter.Text = "CD"
            elseif left > 0 then
                v.cover.Size = px(88, 88 * math.clamp(left / v.move.cd, 0, 1))
            end
        end
    end
    local function suspend(value)
        suspended = value
        gui.Enabled = not value
        if value then
            striking = nil
            stop("F")
        end
    end
    return status, update, ends, hint, confirm, suspend, indicate
end
return Hotbar
