-- Geometry from Blender, already shaded and tiled. This representation also works
-- on clients without editable image/mesh permission or texture downloads.
local atlas = require(script.Parent.Reliefs)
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
        if echo then
            p.Material = Enum.Material.Neon
        end
        p.Size = V(v[5], v[6], v[7]) / 24
        p.CFrame = CF(v[2] / 24, v[3] / 24, v[4] / 24) * A(math.rad(v[8]), math.rad(v[9]), math.rad(v[10]))
        p.Parent = model
        table.insert(blocks, p)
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
function Sculpt.attach(s)
    s.segments = {}
    for bone in atlas[s.kind] do
        s.segments[bone] = Sculpt.make(s.kind, bone, s.model)
        if bone == "Torso" or string.find(bone, "Arm") then
            s.parts[bone] = Sculpt.control(s.model, bone .. " pivot")
        end
    end
end
function Sculpt.paint(s, poses, visible, now)
    local wave = math.sin(now * 3.6)
    local drag = s.travel or 0
    poses.Hair = poses.Head * A(-0.045 * wave - 0.11 * drag, 0, 0.028 * wave)
    poses.Scarf = poses.Torso
        * CF(0, 0.9, -0.1)
        * A(0.09 * wave + 0.21 * drag, math.cos(now * 4) * 0.13, 0)
        * CF(0, -0.9, 0.1)
    poses.Sash = poses.Torso
        * CF(0, -0.75, 0)
        * A(0.047 * wave + 0.14 * drag, 0, math.cos(now * 3) * 0.062)
        * CF(0, 0.75, 0)
    for name, p in s.parts do
        p.CFrame = poses[name]
    end
    for name, segment in s.segments do
        Sculpt.place(segment, poses[name], visible)
    end
end
return Sculpt
