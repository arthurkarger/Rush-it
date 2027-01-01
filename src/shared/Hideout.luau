-- The two intersecting crags use different local axes. Every cut in the
-- deeper crag stays inside the neighbouring solid, including the back corner.
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local C, M, pi = Color3.fromRGB, Enum.Material, math.pi
local Hideout = {}
local sill, ceiling = 44, 57
local entryZ, halfWidth, height = -14.9, 3.1, 8.4
local roomWidth, roomDepth = 15.4, 22.5
local axes = CF(405, 0, -87) * A(0, -0.24, 0)
local room = axes * CF(1.25, sill, entryZ) * A(0, pi / 2, 0)
Hideout.disc = room * V(0, 2.82, -8.35)
local function fill(k, cf, tint)
    return function(x0, x1, z0, z1, lo, hi)
        lo, hi = lo or sill, hi or ceiling
        return k:part(
            "Escarpa",
            V(x1 - x0, hi - lo, z1 - z0),
            cf * CF((x0 + x1) / 2, (hi + lo) / 2, (z0 + z1) / 2),
            tint,
            M.Slate,
            true
        )
    end
end

function Hideout.rock(k, cf, w, d, top, tint, outer)
    if k.decor then
        return
    end
    local x, z = w / 2, d / 2
    local block = fill(k, cf, tint)
    local edge = outer and x - 0.09 or x
    block(-x, edge, -z, z, -10, sill)
    block(-x, edge, -z, z, ceiling, top)
    if not outer then
        block(-x, 7.55, -z, z)
        block(7.55, x, 13, z)
        block(7.55, 17, -z, -9.2)
        block(17, x, -z, -8.1)
        return
    end
    local left, right = entryZ - roomWidth / 2, entryZ + roomWidth / 2
    block(-x, -10, -z, z)
    block(-10, edge, -z, left)
    block(-10, edge, right, z)
    block(12.5, edge, left, entryZ - halfWidth)
    block(12.5, edge, entryZ + halfWidth, right)
    block(12.5, edge, entryZ - halfWidth, entryZ + halfWidth, sill + height, ceiling)

    -- One unbroken face, with the original colour, orientation and outer plane.
    -- Replicate with the cliff so the opening is never exposed during scenery load.
    local face = block(edge, x, -z, z, -10, top)
    face.Name = "Ardósia"
    face.CanCollide = false
    face.CanQuery = false
end

-- Only an interior observer needs to see through the skin. Otherwise a
-- third-person camera would keep showing the cliff after crossing the wall.
function Hideout.inside(pos)
    local p = room:PointToObjectSpace(pos)
    if p.Y < 0 or p.Y > ceiling - sill or p.Z < -roomDepth / 2 then
        return false
    end
    if p.Z <= roomDepth / 2 then
        return math.abs(p.X) <= roomWidth / 2
    end
    return p.Y <= height and p.Z <= 15.25 and math.abs(p.X) <= halfWidth
end

local stone = C(74, 73, 84)
local coal = C(42, 40, 52)
local frame = C(46, 54, 64)
local iron = C(79, 87, 96)
local brass = C(174, 135, 75)
local tarnish = C(109, 86, 66)
local purple = C(68, 48, 86)
local pale = C(184, 174, 153)
local dusty = C(122, 119, 119)
local function furnish(k)
    -- In room space the corridor runs along +Z. Keep the centre aisle free.
    local function piece(name, at, w, h, d, tint, material, solid, shape)
        return k:part(name, V(w, h, d), room * at, tint, material, solid, shape)
    end
    local function box(name, x, y, z, w, h, d, tint, material, solid)
        return piece(name, CF(x, y, z), w, h, d, tint, material, solid)
    end
    local function line(name, a, b, w, tint, material)
        return k:beam(name, room * a, room * b, w, tint, material)
    end
    -- Cap the narrow overlap with the grass shelf. No seam or raised step outdoors.
    box("Laje", 0, 0, 0, roomWidth, 0.14, roomDepth, stone, M.Concrete, true)
    box("Laje", 0, 0, 13.19, 6.2, 0.14, 3.88, stone, M.Concrete, true)
    box("Fundo", 0, 6.5, -11.1, 15.4, 13, 0.3, coal, M.Concrete, true)
    box("Forro", 0, 12.88, 0, 15.4, 0.24, 22.5, frame, M.CorrodedMetal, true)
    for _, s in { -1, 1 } do
        box("Alvenaria", 7.59 * s, 6.5, 0, 0.22, 13, 22.5, stone, M.Concrete, true)
        for _, z in { -9.8, -3.1, 3.65, 10.4 } do
            box("Nervura", 7.25 * s, 6.25, z, 0.54, 12.5, 0.64, frame, M.Metal, true)
        end
    end
    box("Bancada", 0, 1.31, -8.44, 6.65, 2.5, 2.25, purple, M.Wood, true)
    box("Tampo", 0, 2.67, -8.44, 7.18, 0.3, 2.61, dusty, M.Marble, true)
    for _, s in { -1, 1 } do
        box("Arquivo", 6.43 * s, 3.63, -6.45, 1.94, 7.12, 5.62, frame, M.Metal, true)
    end
    box("Armário tombado", -6.04, 0.93, 5.99, 2.78, 1.73, 5.45, iron, M.CorrodedMetal, true)
    box("Mesa", 6.04, 1.43, 0.48, 2.6, 2.72, 5.52, frame, M.Wood, true)
    if not k.decor then
        return
    end

    -- Recessed sanctuary, stepped stone arches and worn brass inlay.
    box("Nicho", 0, 5.41, -10.9, 7.82, 10.2, 0.12, purple, M.Fabric)
    for _, s in { -1, 1 } do
        box("Pilastra", s * 4.64, 3.95, -10.42, 0.8, 7.9, 0.99, stone, M.Marble)
        box("Base", s * 4.64, 0.69, -10.31, 1.38, 1.3, 1.22, iron, M.Slate)
        box("Capitel", s * 4.64, 7.77, -10.33, 1.31, 0.47, 1.16, brass, M.Metal)
        box("Friso", s * 3.67, 4.14, -10.77, 0.13, 7.49, 0.14, brass, M.Metal)
        for i = 0, 4 do
            local a = pi * i / 10
            local b = pi * (i + 1) / 10
            local function arch(r, angle, z)
                return V(s * r * math.cos(angle), 7.9 + r * math.sin(angle) * 0.86, z)
            end
            line(
                "Arco",
                arch(4.64, a, -10.46),
                arch(4.64, b, -10.46),
                0.72,
                i == 2 and iron or stone,
                M.Marble
            )
            local start = arch(3.67, a, -10.71)
            local finish = arch(3.67, b, -10.71)
            if s == 1 and i == 1 then
                finish = start + V(-0.28, -0.96, 0.28)
            end
            line("Filete", start, finish, 0.13, brass, M.Metal)
        end
        for _, z in { -9.8, -3.1, 3.65, 10.4 } do
            line("Mão francesa", V(7.11 * s, 10.18, z), V(4.6 * s, 12.49, z), 0.39, iron, M.CorrodedMetal)
        end
        box("Rodapé", 7.39 * s, 0.46, 0, 0.25, 0.75, 22.34, coal, M.Slate)
        box("Metal", s * 2.74, 1.37, -7.28, 0.13, 2.23, 0.13, brass, M.Metal)
        for i = 0, 4 do
            local y = 0.94 + i * 1.28
            box("Gaveta", s * 5.37, y, -6.45, 0.22, 1.13, 5.25, i % 3 == 1 and iron or stone, M.Metal)
            box("Alça", s * 5.2, y + 0.14, -6.45, 0.17, 0.12, 1.41, tarnish, M.Metal)
        end
    end
    local function cross(y, z, scale)
        box("Cruz", 0, y, z, 0.46 * scale, 6.39 * scale, 0.25 * scale, brass, M.Metal)
        box("Travessa", 0, y + 1.09 * scale, z, 3.84 * scale, 0.48 * scale, 0.25 * scale, brass, M.Metal)
        piece(
            "Centro",
            CF(0, y + 1.09 * scale, z + 0.17 * scale) * A(0, 0, pi / 4),
            0.81 * scale,
            0.81 * scale,
            0.18 * scale,
            pale,
            M.Marble
        )
    end
    cross(7.14, -10.36, 1)
    cross(1.37, -7.22, 0.3)
    -- Half-open storage trays and an old, unpowered terminal.
    box("Gaveta aberta", -4.65, 3.38, -6.45, 1.49, 0.18, 5.24, iron, M.Metal)
    box("Frente", -3.91, 3.81, -6.45, 0.19, 1.01, 5.24, frame, M.Metal)
    box("Alça", -3.74, 3.82, -6.45, 0.2, 0.13, 1.39, tarnish, M.Metal)
    for i = 0, 7 do
        piece(
            "Divisória",
            CF(-4.66, 3.89, -8.5 + i * 0.56) * A(-0.22 + 0.13 * (i % 3), 0, 0),
            1.25,
            0.92,
            0.12,
            i % 3 == 0 and purple or dusty,
            M.Fabric
        )
    end
    box("Tampo", 6.01, 2.86, 0.48, 2.99, 0.22, 5.84, tarnish, M.Wood)
    local crt = CF(6.13, 4.05, 0) * A(0, -1.23, 0)
    piece("Monitor", crt, 2.47, 2.16, 1.87, dusty, M.Metal)
    piece("Borda", crt * CF(0, 0.13, 0.98), 2.24, 1.64, 0.19, frame, M.Metal)
    piece("Tela apagada", crt * CF(0, 0.13, 1.09), 1.98, 1.4, 0.07, C(15, 26, 31), M.Glass)
    for i = 0, 3 do
        piece("Respiro", crt * CF(-0.59 + i * 0.31, -0.85, 0.96), 0.21, 0.07, 0.06, coal, M.Metal)
    end
    for i = 0, 1 do
        box("Unidade", 6.03, 3.21 + 0.46 * i, 2.21, 2, 0.43, 1.48, iron, M.Metal)
        box("Fenda", 5, 3.26 + 0.46 * i, 2.21, 0.06, 0.08, 1.14, coal)
    end
    -- Inert discs, with dark hubs. No pickups, prompts or labels.
    local function disc(x, y, z, tint)
        local p = room * V(x, y, z)
        k:disc("Disco", p, 1.18, 0.04, tint, M.Metal)
        k:disc("Miolo", p + V(0, 0.025, 0), 0.33, 0.04, coal, M.Metal)
    end
    disc(-1.77, 2.85, -8.19, C(128, 162, 175))
    disc(1.51, 2.85, -8.5, C(157, 136, 179))
    disc(-3.14, 0.11, 3.22, dusty)
    for i = 0, 2 do
        box("Painel", -6.04, 1.86, 4.24 + 1.75 * i, 2.51, 0.16, 1.63, i == 1 and coal or frame, M.Metal)
        box("Puxador", -5.98, 2, 4.24 + 1.75 * i, 1.08, 0.16, 0.19, tarnish, M.Metal)
    end
    -- Dusty strands in the corner above the open drawers.
    local function web(a, b)
        line("Teia", a, b, 0.028, dusty, M.Fabric).Transparency = 0.44
    end
    local corner = V(-7, 12.22, -3.04)
    local ends = { V(-2.43, 12.22, -3.04), V(-3.76, 10.28, -3.04), V(-5.38, 7.19, -3.75), V(-7, 7.19, -3.75) }
    for i, tip in ends do
        web(corner, tip)
        if i > 1 then
            for _, t in { 0.54, 0.92 } do
                web(corner:Lerp(ends[i - 1], t), corner:Lerp(tip, t))
            end
        end
    end

    -- A few damaged tiles, trailing cables and loose masonry.
    for _, x in { -4.93, -2.47, 0, 2.47, 4.93 } do
        box("Junta", x, 0.075, 0, 0.04, 0.025, 22.35, coal, M.Concrete)
    end
    for i = -4, 4 do
        box("Junta", 0, 0.076, i * 2.47, 14.93, 0.027, 0.04, coal, M.Concrete)
    end
    for _, x in { -2.29, 2.29 } do
        box("Faixa", x, 0.09, -2.57, 0.09, 0.03, 9.04, tarnish, M.Metal)
    end
    for i = 1, 12 do
        local x = (i % 2 == 0 and -1 or 1) * (2.9 + 1.24 * math.cos(i * 1.32))
        local z = (i % 3 == 0 and -3.87 or 4.82) + 2.38 * math.sin(i * 2.36)
        piece(
            "Fragmento",
            CF(x, 0.16, z) * A(i * 0.023, i * 2.29, 0.09),
            0.39 + 0.24 * (i % 3),
            0.17,
            0.45 + 0.12 * (i % 4),
            i % 2 == 0 and dusty or iron,
            M.Slate
        )
    end
    for i = 0, 6 do
        local function crack(n)
            return V(-5.4 + 0.39 * n, 0.107, 1 + 0.74 * n + 0.37 * math.cos(4.1 * n))
        end
        line("Fissura", crack(i), crack(i + 1), 0.043, coal, M.Slate)
    end
    for _, z in { -9.8, -3.1, 3.65, 10.4 } do
        box("Viga", 0, 12.55, z, 14.59, 0.51, 0.68, iron, M.CorrodedMetal)
    end
    for _, x in { -5.52, -4.92 } do
        box("Tubo", x, 12.12, 0, 0.33, 0.33, 22.34, iron, M.Metal)
    end
    for i = 1, 2 do
        local prev = V(4 + i * 0.75, 12.43, 3.65)
        for j = 1, 6 do
            local nextPoint = V(
                4 + i * 0.75 - 0.34 * j,
                12.43 - (i + 0.83) * math.sin(j * pi / 7) - j * 0.28,
                3.65 - 0.21 * j
            )
            line("Cabo", prev, nextPoint, 0.067, coal, M.Rubber)
            prev = nextPoint
        end
    end
    for _, z in { -5.8, 3.45 } do
        local broken = z > 0
        local base = CF(0, 11.38, z) * A(0, 0, broken and -0.24 or 0)
        for _, side in { -1, 1 } do
            local lower = base * V(1.51 * side, 0, 0)
            box("Haste", lower.X, (lower.Y + 12.8) / 2, z, 0.08, 12.8 - lower.Y, 0.08, frame, M.Metal)
        end
        piece("Calha", base, 3.55, 0.29, 0.69, iron, M.CorrodedMetal)
        piece(
            "Lâmpada",
            base * CF(0, -0.19, 0),
            3.23,
            0.14,
            0.41,
            broken and dusty or C(250, 222, 171),
            broken and M.Glass or M.Neon
        )
    end
    local function light(pos, color, radius, strength)
        local lamp = box("Luz", pos.X, pos.Y, pos.Z, 0.06, 0.06, 0.06, coal)
        lamp.Transparency = 1
        local point = Instance.new("PointLight")
        point.Color, point.Range, point.Brightness, point.Shadows = color, radius, strength, true
        point.Parent = lamp
    end
    light(V(0, 10.95, -5.8), C(255, 213, 156), 13.6, 2.45)
    light(V(2.5, 6.4, 2.25), C(160, 181, 221), 9.5, 1.28)
end
Hideout.furnish = furnish
return Hideout
