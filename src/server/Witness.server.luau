-- The grassy ledge on the east face of the mountain, next to the first pine.
-- This script runs independently of player spawns and the combat roster.
local Players = game:GetService("Players")
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local username = "Hindraa3"
local feet = V(418.45, 33, -66)
local facing = CFrame.lookAt(feet, feet + V(1, 0, 0.54))
local witness = Instance.new("Folder")
witness.Name = "CliffWitness"

local function part(parent, name, size, offset, tint)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame = name, size, facing * CF(offset)
    p.Color, p.Material = tint, Enum.Material.SmoothPlastic
    p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
    p.Parent = parent
    return p
end

-- A local block avatar keeps the encounter available during avatar-service outages.
local function standIn()
    local model = Instance.new("Model")
    model.Name = username
    local skin, shirt, jeans = rgb(237, 183, 127), rgb(68, 55, 112), rgb(38, 36, 59)
    part(model, "Torso", V(2, 2, 1), V(0, 3, 0), shirt)
    part(model, "Gola", V(2.1, 0.32, 1.13), V(0, 3.91, 0), rgb(245, 177, 66))
    for _, s in { -1, 1 } do
        part(model, "Manga", V(1, 1.48, 1), V(1.5 * s, 3.26, 0), shirt)
        part(model, "Mão", V(1, 0.52, 1), V(1.5 * s, 2.26, 0), skin)
        part(model, "Perna", V(1, 2, 1), V(0.5 * s, 1, 0), jeans)
    end
    local head = part(model, "Head", V(1.24, 1.14, 1.15), V(0, 4.59, 0), skin)
    part(model, "Cabelo", V(1.36, 0.37, 1.28), V(0, 5.05, 0), jeans)
    local face = Instance.new("Decal")
    face.Face, face.Texture, face.Parent = Enum.NormalId.Front, "rbxasset://textures/face.png", head
    model.Parent = witness
    return model
end

-- Keep the prompt separate from the appearance so swapping the model can't
-- cut off a conversation or break an existing client's event connection.
local anchor = part(witness, "TalkPoint", V(0.2, 0.2, 0.2), V(0, 3.8, 0), rgb(0, 0, 0))
anchor.Transparency = 1
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "Speak"
prompt.ObjectText = username
prompt.ActionText = "Conversar"
prompt.KeyboardKeyCode = Enum.KeyCode.V
prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
prompt.ClickablePrompt = true
prompt.MaxActivationDistance = 15
prompt.RequiresLineOfSight = false
prompt.HoldDuration = 0
prompt.UIOffset = Vector2.new(0, -48)
prompt.Parent = anchor
local fallback = standIn()
witness.Parent = workspace

local userId
local function loadAppearance()
    userId = userId or Players:GetUserIdFromNameAsync(username)
    local model = Players:CreateHumanoidModelFromUserIdAsync(userId)
    local root = model:FindFirstChild("HumanoidRootPart")
    local human = model:FindFirstChildOfClass("Humanoid")
    if not root or not human then
        model:Destroy()
        return false
    end
    model.Name = username
    human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    human.AutoRotate = false
    human.EvaluateStateMachine = false
    root.Anchored = true
    for _, item in model:GetDescendants() do
        if item:IsA("BasePart") then
            item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
        elseif item:IsA("BaseScript") or item:IsA("Tool") then
            item:Destroy()
        end
    end
    local leg = model:FindFirstChild("Left Leg")
    local height = 0.5 * root.Size.Y + human.HipHeight + (leg and leg.Size.Y or 0)
    model:PivotTo(facing * CF(0, height, 0) * root.CFrame:ToObjectSpace(model:GetPivot()))
    model:SetAttribute("AvatarUserId", userId)
    model.Parent = witness
    fallback:Destroy()
    return true
end
for _, delay in { 0, 4, 20 } do
    if delay > 0 then
        task.wait(delay)
    end
    local ok, loaded = pcall(loadAppearance)
    if ok and loaded then
        return
    end
end
warn("Hindraa3 avatar unavailable. Using the local witness model.")
