-- A single deterministic layout. Only walkable, blocking geometry replicates.
-- Cosmetic pieces are built locally in batches and never intercept a ray.
local district = require(script.Parent:WaitForChild("District"))
local heights = require(script.Parent:WaitForChild("Heights"))
local V, CF, A, pi = Vector3.new, CFrame.new, CFrame.Angles, math.pi
local M, C = Enum.Material, Color3.fromRGB
local Kit = {}
Kit.__index = Kit
Kit.palette = {
    ink = C(42, 53, 72),
    stone = C(159, 172, 180),
    chalk = C(248, 242, 215),
    white = C(245, 246, 239),
    red = C(198, 57, 47),
    light = C(255, 221, 143),
    metal = C(66, 80, 91),
    gold = C(247, 169, 72),
    wood = C(143, 81, 53),
    oak = C(194, 124, 69),
    grass = C(119, 178, 95),
    leaf = C(59, 136, 88),
    water = C(59, 172, 200),
    slate = C(79, 93, 113),
    sea = C(60, 155, 187),
}
function Kit:zone(name)
    local m = Instance.new("Model")
    m.Name = name
    m.Parent = self.root
    self.group = m
end
function Kit:part(name, size, cf, color, material, solid, shape)
    if self.decor == (solid == true) then
        return nil
    end
    local p = Instance.new("Part")
    p.Name = name
    p.Size, p.CFrame, p.Anchored = size, cf, true
    p.Color, p.Material = color, material or M.SmoothPlastic
    p.CanCollide = not self.decor
    p.CanQuery = not self.decor
    p.CanTouch = false
    p.CastShadow = not self.decor or size.Y > 1.8 and size.X > 2 and size.Z > 2
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    if shape then
        p.Shape = shape
    end
    p.Parent = self.group
    self.count += 1
    if self.pause and self.count % 150 == 0 then
        self.pause()
    end
    return p
end
function Kit:box(name, x, y, z, w, h, d, c, m, solid, yaw)
    return self:part(name, V(w, h, d), CF(x, y, z) * A(0, yaw or 0, 0), c, m, solid)
end
function Kit:disc(name, pos, dia, height, c, m, solid)
    return self:part(
        name,
        V(height, dia, dia),
        CF(pos) * A(0, 0, pi / 2),
        c,
        m,
        solid,
        Enum.PartType.Cylinder
    )
end
function Kit:beam(name, a, b, w, c, m, solid)
    return self:part(name, V(w, w, (a - b).Magnitude), CFrame.lookAt((a + b) * 0.5, b), c, m, solid)
end
-- Sign faces local -Z. Primarily storefronts and a few physical wayfinders.
function Kit:sign(frame, w, h, message, bg, fg)
    if not self.decor then
        return
    end
    local p = self:part("Letreiro", V(w, h, 0.32), frame, bg)
    local gui = Instance.new("SurfaceGui")
    gui.Name = "Fachada"
    gui.Face = Enum.NormalId.Front
    gui.CanvasSize = Vector2.new(math.floor(90 * w / h), 90)
    gui.LightInfluence = 0.25
    gui.MaxDistance = 130
    gui.Parent = p
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(0.9, 0.76)
    label.Position = UDim2.fromScale(0.05, 0.12)
    label.BackgroundTransparency = 1
    label.TextScaled = true
    label.TextColor3 = fg
    label.Text = message
    label.Font = Enum.Font.GothamBold
    label.Parent = gui
end
local trees = {
    pink = { C(211, 99, 144), C(246, 147, 176), C(255, 186, 203) },
    green = { C(44, 122, 82), C(77, 163, 91), C(121, 187, 93) },
    pine = { C(33, 85, 76), C(43, 113, 87), C(66, 142, 94) },
}
function Kit:tree(x, y, z, s, kind)
    local p = self.palette
    local t = trees[kind]
    local turn = math.sin(x * 3 + z) * pi
    local frame = CF(x, y, z) * A(0, turn, 0)
    self:box("Tronco", x, y + 4.1 * s, z, 1.58 * s, 8.2 * s, 1.58 * s, p.wood, M.Wood, true, turn)
    if not self.decor then
        return
    end
    local function crown(i, ox, oy, oz, w, h, d, angle)
        self:part("Copa", V(w, h, d) * s, frame * CF(V(ox, oy, oz) * s) * A(0, angle, 0), t[i], M.Grass)
    end
    if kind == "pine" then
        for j = 0, 2 do
            crown(j + 1, 0, 7.5 + 3.35 * j, 0, 10.4 - j * 2.9, 4.7, 10.4 - j * 2.9, j * 0.45)
        end
        crown(3, 0, 17, 0, 2.25, 2.6, 2.25, 0.15)
    else
        for _, u in { -1, 1 } do
            self:beam("Galho", frame * V(0, 4 * s, 0), frame * (V(3.45 * u, 8.3, u) * s), s, p.wood, M.Wood)
        end
        crown(1, 0, 8.5, 0, 10.5, 3.15, 9.3, 0)
        crown(2, -3.4, 10.5, 0, 7.2, 4.9, 9.5, 0.17)
        crown(2, 3.2, 10, 0.44, 7, 4.8, 8.9, -0.16)
        crown(3, 0.4, 13, -0.6, 8.6, 3.35, 7.85, 0.13)
        crown(3, -1.9, 11.8, 3.9, 5.2, 2.72, 4.8, 0.18)
    end
end
function Kit:bench(x, y, z, yaw)
    local p = self.palette
    local base = CF(x, y, z) * A(0, yaw, 0)
    for _, dx in { -2.55, 2.55 } do
        self:part("Pé", V(0.4, 1.45, 2), base * CF(dx, 0.73, 0), p.metal, M.Metal)
    end
    self:part("Banco", V(7, 0.45, 2.1), base * CF(0, 1.52, 0), p.oak, M.Wood, true)
    for i = 0, 1 do
        self:part(
            "Encosto",
            V(7, 0.65, 0.31),
            base * CF(0, 2.22 + i * 0.81, 0.94) * A(0.095, 0, 0),
            p.wood,
            M.Wood
        )
    end
end
function Kit:lamp(x, y, z, yaw)
    local p = self.palette
    local base = CF(x, y, z) * A(0, yaw, 0)
    self:part("Poste", V(0.48, 13.5, 0.48), base * CF(0, 6.75, 0), p.metal, M.Metal, true)
    self:part("Base", V(0.95, 2, 0.95), base * CF(0, 1, 0), p.ink, M.Metal)
    self:part("Braço", V(0.54, 0.42, 4.55), base * CF(0, 13.35, -1.98), p.metal, M.Metal)
    self:part("Luz", V(1.24, 0.25, 2.84), base * CF(0, 13, -3.21), p.light, M.Neon)
end
function Kit.build(world, decor, pause)
    local root = Instance.new("Folder")
    root.Name = decor and "Paisagem" or "BaiaDoSol"
    local self = setmetatable({ root = root, count = 0, decor = decor, pause = pause }, Kit)
    if decor then
        root.Parent = world
    end
    district(self)
    heights(self)
    root.Parent = world
    return root
end
return Kit
