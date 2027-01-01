-- Called after Roblox's camera and before the local combat camera.
local UIS = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local player = game:GetService("Players").LocalPlayer
local V, px, rel = Vector3.new, UDim2.fromOffset, UDim2.fromScale
local ink, ice, white =
    Color3.fromRGB(21, 16, 37), Color3.fromRGB(116, 230, 255), Color3.fromRGB(250, 246, 255)
local Lock = { active = false }
local recent, expires
-- A short correction on touch follows only someone the server says we hit.
-- No target search, automatic camera rotation or tracking through cover.
function Lock.contact(target)
    recent, expires = target, workspace:GetServerTimeNow() + 0.64
end
function Lock.target(cam, root)
    if not recent then
        return
    end
    if not recent.Parent or workspace:GetServerTimeNow() > expires then
        recent = nil
        return
    end
    if not UIS.TouchEnabled or UIS:GetLastInputType() ~= Enum.UserInputType.Touch then
        return
    end
    local target = recent:FindFirstChild("HumanoidRootPart")
    local hum = recent:FindFirstChildOfClass("Humanoid")
    if
        not target
        or not hum
        or hum.Health <= 0
        or recent:GetAttribute("Downed")
        or recent:GetAttribute("Erased")
    then
        recent = nil
        return
    end
    local d = target.Position - root.Position
    local flat = V(d.X, 0, d.Z)
    local forward = cam.CFrame.LookVector
    local view = V(forward.X, 0, forward.Z)
    if
        d.Magnitude > 14
        or flat.Magnitude < 0.6
        or view.Magnitude < 0.1
        or view.Unit:Dot(flat.Unit) < 0.90
        or root.CFrame.LookVector:Dot(flat.Unit) < 0.65
    then
        return
    end
    if Lock.surfaces and workspace:Raycast(root.Position, d, Lock.surfaces) then
        return
    end
    return target
end
local function tile(parent, kind, name, pos, size, color, corner)
    local node = Instance.new(kind)
    node.Name = name
    node.AnchorPoint = Vector2.new(0.5, 0.5)
    node.Position, node.Size = pos, size
    node.BackgroundColor3, node.BorderSizePixel = color, 0
    local round = Instance.new("UICorner")
    round.CornerRadius = UDim.new(corner, 0)
    round.Parent = node
    node.Parent = parent
    return node
end
local screen = Instance.new("ScreenGui")
screen.Name = "ShoulderAim"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.ScreenInsets = Enum.ScreenInsets.None
screen.DisplayOrder = 3
screen.Parent = player:WaitForChild("PlayerGui")
local sight = tile(screen, "Frame", "Reticle", rel(0.5, 0.5), px(8, 8), ink, 1)
sight.BackgroundTransparency = 0.28
sight.Visible = false
tile(sight, "Frame", "Dot", rel(0.5, 0.5), px(4, 4), white, 1)
local button, edge, loop
local enabled, focused, weight = false, true, 0
local function toggle()
    enabled = not enabled
    if button then
        button.BackgroundColor3 = enabled and Color3.fromRGB(30, 92, 129) or ink
        edge.Color = enabled and ice or white
        loop.Rotation = enabled and 0 or -24
        loop.Position = rel(enabled and 0.5 or 0.42, enabled and 0.4 or 0.35)
    end
end
if UIS.TouchEnabled then
    button = tile(screen, "TextButton", "ShiftLock", UDim2.new(0.73, 0, 0, 82), px(44, 44), ink, 1)
    button.Text = ""
    button.BackgroundTransparency = 0.18
    edge = Instance.new("UIStroke")
    edge.Color, edge.Thickness, edge.Parent = white, 1.5, button
    edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    loop = tile(button, "Frame", "Shackle", rel(0.42, 0.35), px(14, 17), white, 1)
    loop.Rotation = -24
    tile(loop, "Frame", "Gap", rel(0.5, 0.55), px(8, 12), ink, 1)
    local plate = tile(button, "Frame", "Lock", rel(0.5, 0.61), px(20, 14), white, 0.15)
    tile(plate, "Frame", "Key", rel(0.5, 0.5), px(4, 7), ink, 1)
    button.Activated:Connect(toggle)
end
local saved, owner
local function release()
    if saved then
        UIS.MouseBehavior = saved.behavior
        UIS.MouseIconEnabled = saved.icon
        saved = nil
    end
    if owner then
        if owner.Parent and not owner.Parent:GetAttribute("FacingLocked") then
            owner.AutoRotate = true
        end
        owner = nil
    end
end
UIS.InputBegan:Connect(function(input, processed)
    if
        not processed
        and not Lock.talking
        and not UIS:GetFocusedTextBox()
        and (input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift)
    then
        toggle()
    end
end)
UIS.WindowFocusReleased:Connect(function()
    focused = false
    release()
end)
UIS.WindowFocused:Connect(function()
    focused = true
end)
player.CharacterRemoving:Connect(function()
    release()
    recent = nil
    weight, Lock.active, sight.Visible = 0, false, false
end)
local cast = RaycastParams.new()
cast.FilterType = Enum.RaycastFilterType.Exclude
cast.RespectCanCollide = true
function Lock.update(cam, dt, mode, actor)
    local char = player.Character
    local h = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local c = actor and actor.cast
    local cut = mode == "awakening"
        or cam.CameraType == Enum.CameraType.Scriptable
        or c and (c.id == "Roller" or c.id == "Beatdown" and c.target)
    local available = focused
        and not Lock.talking
        and not Gui.MenuIsOpen
        and not UIS:GetFocusedTextBox()
        and not cut
        and h
        and h.Health > 0
        and root ~= nil
    if button then
        button.Visible = available == true
    end
    Lock.active = available == true and enabled
    sight.Visible = Lock.active
    if not Lock.active then
        release()
    end
    if not available then
        weight = 0
        return
    end
    local movingSide = char:GetAttribute("SideDash")
    local target = Lock.active and (movingSide and 0.80 or 1) or 0
    weight = target + (weight - target) * math.exp(-dt * 17)
    if Lock.active then
        if UIS.MouseEnabled and UIS:GetLastInputType() ~= Enum.UserInputType.Touch then
            if not saved then
                saved = { behavior = UIS.MouseBehavior, icon = UIS.MouseIconEnabled }
            end
            UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
            UIS.MouseIconEnabled = false
        elseif saved then
            release()
        end
        local look = cam.CFrame.LookVector
        local dir = V(look.X, 0, look.Z)
        local follow = (mode == "jab" or mode == "idle" or mode == "rush") and Lock.target(cam, root)
        if follow then
            local d = follow.Position - root.Position
            dir = dir:Lerp(V(d.X, 0, d.Z).Unit * dir.Magnitude, 0.34)
        end
        if
            not root.Anchored
            and not h.Sit
            and not h.PlatformStand
            and (not char:GetAttribute("FacingLocked") or movingSide)
            and not char:GetAttribute("FrozenAt")
            and not char:GetAttribute("Staggered")
            and not c
            and dir.Magnitude > 0.001
        then
            if h.AutoRotate then
                owner = h
                h.AutoRotate = false
            end
            local to = CFrame.lookAt(root.Position, root.Position + dir.Unit)
            root.CFrame = root.CFrame:Lerp(to, 1 - math.exp(-dt * (movingSide and 42 or 34)))
        end
    end
    if weight < 0.001 then
        return
    end
    local offset = cam.CFrame.RightVector * (1.88 * weight)
    cast.FilterDescendantsInstances = { char }
    local wall = workspace:Raycast(cam.CFrame.Position, offset.Unit * (offset.Magnitude + 0.34), cast)
    if wall then
        offset = offset.Unit * math.max(0, wall.Distance - 0.34)
    end
    cam.CFrame += offset
    cam.Focus += offset
end
return Lock
