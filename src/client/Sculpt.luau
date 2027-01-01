-- Geometry from Blender, already shaded and tiled. This representation also works
-- on clients without editable image/mesh permission or texture downloads.
local atlas = require(script.Parent.Reliefs)
require(script.Parent.Serpent)(atlas)
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local colors = {}
for i, hex in atlas.Palette do
    colors[i] =
        Color3.fromRGB(bit32.rshift(hex, 16), bit32.band(bit32.rshift(hex, 8), 255), bit32.band(hex, 255))
end
local Sculpt = {}
local function part()
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.CastShadow = false
    p.Material = Enum.Material.SmoothPlastic
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    return p
end
function Sculpt.control(parent, name)
    local p = part()
    p.Name = name
    p.Transparency = 1
    p.Size = V(0.1, 0.1, 0.1)
    p.Parent = parent
    return p
end
function Sculpt.make(name, bone, parent, echo)
    local model = Instance.new("Model")
    model.Name = bone
    local blocks = {}
    for _, v in atlas[name][bone] do
        if echo and v[11] == 0 then
            continue
        end
        local p = part()
        p.Name = "Cell"
        p.Color = colors[v[1]]
        if v[12] then
            p.Shape = Enum.PartType.Cylinder
        end
        if echo then
            p.Material = Enum.Material.Neon
        end
        p.Size = V(v[5], v[6], v[7]) / 24
        p.CFrame = CF(v[2] / 24, v[3] / 24, v[4] / 24) * A(math.rad(v[8]), math.rad(v[9]), math.rad(v[10]))
        p.Parent = model
        table.insert(blocks, p)
    end
    if echo then
        local shell = part()
        shell.Name = "Arm silhouette"
        shell.Size = V(1, 1.12, 1)
        shell.CFrame = CF(0, 0.44, 0)
        shell.Color = colors[atlas.Bases[name][bone]]
        shell.Material = Enum.Material.Neon
        shell.Parent = model
        table.insert(blocks, shell)
    end
    model.WorldPivot = CF()
    model.Parent = parent
    return { model = model, blocks = blocks }
end
function Sculpt.place(piece, cf, opacity)
    if piece.opacity ~= opacity then
        for _, block in piece.blocks do
            block.Transparency = 1 - opacity
        end
        piece.opacity = opacity
    end
    if opacity > 0 then
        piece.model:PivotTo(cf)
    end
end
-- The same Roblox R6 instance as StarterCharacter, including the stock head
-- mesh, body dimensions and all six Motor6Ds. Only the root is anchored.
local follow = { Hair = "Head", Scarf = "Torso", Sash = "Torso" }
local function weld(a, b, localFrame)
    local w = Instance.new("Weld")
    w.Part0, w.Part1, w.C0 = a, b, localFrame
    w.Parent = b
    return w
end
function Sculpt.attach(s)
    local rig = s.model
    local costume = s.light and "Chariot Core" or s.kind
    s.blade = {}
    local humanoid = rig.Humanoid
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    humanoid.EvaluateStateMachine = false
    humanoid.BreakJointsOnDeath = false
    humanoid.AutoRotate = false
    s.joints, s.drapes, s.skin = {}, {}, {}
    s.root = rig.HumanoidRootPart
    s.root.Anchored = true
    s.root.Transparency = 1
    for _, item in rig:GetDescendants() do
        if item:IsA("Motor6D") then
            table.insert(s.joints, item)
        elseif item:IsA("BasePart") then
            item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
            item.Anchored = item == s.root
            item.Massless = item ~= s.root
        elseif
            item:IsA("Decal")
            or item:IsA("BodyColors")
            or item:IsA("Clothing")
            or item:IsA("CharacterMesh")
            or item:IsA("BaseScript")
            or item:IsA("Animator")
        then
            item:Destroy()
        end
    end
    for bone, tint in atlas.Bases[costume] do
        local limb = rig[bone]
        limb.Material = Enum.Material.SmoothPlastic
        limb.Color = colors[tint]
        s.parts[bone] = limb
        table.insert(s.skin, limb)
    end
    -- Weld the relief once. Only three cloth/hair offsets on Star Platinum
    -- change over time, regardless of how many texels are on the outfit.
    for bone in atlas[costume] do
        local target = s.parts[follow[bone] or bone]
        local layer = Sculpt.make(costume, bone, rig)
        layer.model.Name = bone .. " • relief"
        if follow[bone] then
            local pivot = Sculpt.control(layer.model, "Seam")
            pivot.Massless, pivot.Anchored = true, false
            s.drapes[bone] = weld(target, pivot, CF())
            target = pivot
        end
        for _, cell in layer.blocks do
            cell.Anchored, cell.Massless = false, true
            weld(target, cell, cell.CFrame)
            table.insert(s.skin, cell)
            if s.kind == "Silver Chariot" and bone == "Right Arm" and cell.CFrame.Position.Y < -1.72 then
                table.insert(s.blade, cell)
            end
        end
    end
end
function Sculpt.paint(s, poses, visible, now)
    local wave, drag = math.sin(now * 3.6), s.travel or 0
    if s.drapes.Hair then
        s.drapes.Hair.C0 = A(-0.045 * wave - 0.11 * drag, 0, 0.028 * wave)
        s.drapes.Scarf.C0 = CF(0, 0.9, -0.1)
            * A(0.09 * wave + 0.21 * drag, math.cos(now * 4) * 0.13, 0)
            * CF(0, -0.9, 0.1)
        s.drapes.Sash.C0 = CF(0, -0.75, 0)
            * A(0.047 * wave + 0.14 * drag, 0, math.cos(now * 3) * 0.062)
            * CF(0, 0.75, 0)
    end
    s.root.CFrame = poses.HumanoidRootPart
    for _, motor in s.joints do
        local a, b = poses[motor.Part0.Name], poses[motor.Part1.Name]
        motor.C0 = a:ToObjectSpace(b) * motor.C1
    end
    if s.opacity ~= visible or s.bladeHidden ~= s.disarmed then
        for _, p in s.skin do
            p.Transparency = 1 - visible
        end
        if s.disarmed then
            for _, p in s.blade do
                p.Transparency = 1
            end
        end
        s.bladeHidden = s.disarmed
        s.opacity = visible
    end
end
return Sculpt
