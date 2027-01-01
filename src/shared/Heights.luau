-- A separate island. All stations and bends share the same table of
-- elevations. The flagstones are visual only, with smooth slopes beneath.
local Hideout = require(script.Parent:WaitForChild("Hideout"))
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local C, M, pi = Color3.fromRGB, Enum.Material, math.pi
local basalt = C(79, 92, 103)
local ash = C(117, 128, 131)
local rock = C(106, 118, 125)
local moss = C(98, 149, 83)
local dirt = C(182, 157, 118)
local path = C(212, 189, 153)
local sea = C(57, 157, 188)
local tide = C(114, 205, 209)
local colors = { rock, ash, basalt, C(108, 121, 118), C(130, 140, 139) }
local function coast(k)
    if not k.decor then
        return
    end
    k:zone("Baía")
    -- The ocean is below the playable route and never catches grapples.
    for _, x in { -810, 990 } do
        for _, z in { -950, 850 } do
            k:box("Mar", x, -7.6, z, 1800, 2, 1800, sea, M.SmoothPlastic)
        end
    end
    for i = 1, 130 do
        local theta = i * 2.4
        local r = 263 + math.sin(i * 5.31) * 98 + ((i * 7) % 11) * 14
        local x, z = math.cos(theta) * r, math.sin(theta) * r
        if (math.abs(x) > 178 or math.abs(z) > 178) and not (x > 222 and z < 94 and z > -231) then
            k:box(
                "Marola",
                x,
                -6.55,
                z,
                4 + (i % 11) * 0.91,
                0.12,
                0.29 + (i % 4) * 0.23,
                i % 3 == 0 and tide or C(80, 178, 197)
            )
        end
    end
    for i = 0, 3 do
        local cf = A(0, i * pi / 2, 0)
        for j = -6, 6 do
            local d = 2.1 + math.sin(j * 1.76 + i) * 1.1
            k:part("Espuma", V(26.5, 0.32, d), cf * CF(j * 26.45, -6.49, 171.84 + d * 0.5), tide)
        end
    end
    for i = 1, 14 do
        local x, z = 100 + math.sin(i * 2.4) * 603, -42 + math.cos(i * 2.4) * 574
        for j = -1, 1 do
            local y = 29 + 14 * math.cos(i * 7) + 13 * (j + 1)
            k:box(
                "Ilhota",
                x + j * 37,
                y / 2 - 9,
                z + math.sin(i * 3 + j) * 21,
                64,
                y,
                51,
                C(97, 134, 144),
                M.Slate,
                false,
                j * 0.39
            )
            k:box(
                "Topo",
                x + j * 37,
                y - 7,
                z + math.sin(i * 3 + j) * 21,
                65,
                5,
                52,
                C(106, 162, 128),
                M.Grass,
                false,
                j * 0.39
            )
        end
    end
end
local function bridge(k)
    k:zone("Ponte Vermelha")
    local p = k.palette
    k:box("Tabuleiro", 204, -0.65, 56, 64, 1.94, 26, p.wood, M.WoodPlanks, true)
    for n = 1, 15 do
        k:box("Junta", 172 + 4 * n, 0.334, 56, 0.13, 0.046, 25.85, p.oak)
    end
    for _, d in { -1, 1 } do
        local z = 56 + 12.3 * d
        k:box("Viga", 204, -1.42, z, 65, 2.56, 1.56, p.red, M.Wood, true)
        k:box("Guarda", 204, 1.57, z, 64, 2.5, 0.78, p.red, M.Wood, true)
        k:box("Corrimão", 204, 2.92, z, 64.5, 0.33, 1.16, p.ink, M.Wood)
        k:box("Friso", 204, 1.7, z - d * 0.405, 64, 0.14, 0.13, p.gold)
        for i = 0, 4 do
            local x = 172 + 16 * i
            k:box("Pilar", x, 0.35, z, 1.51, 7.65, 1.53, p.red, M.Wood, true)
            k:box("Chapéu", x, 4.22, z, 1.8, 0.36, 1.79, p.ink, M.Metal)
            k:box("Ponteira", x, 4.6, z, 0.95, 0.53, 0.97, p.gold, M.Metal)
            if i % 2 == 1 then
                k:box("Pilar de pedra", x, -5, z, 4.4, 7, 3.4, basalt, M.Slate, true)
                k:box("Pé", x, -6.46, z, 5.9, 0.34, 4.8, tide)
            end
        end
    end
    k:box("Placa", 168, 3.8, 38, 0.6, 7.6, 0.6, p.metal, M.Metal, true)
    k:sign(CF(167.6, 6.4, 38) * A(0, pi / 2, 0), 10.5, 2.62, "PICO  ↑", p.red, p.chalk)
end
local function mesa(k, x, z, w, d, y, turn, n, plant)
    local cf = CF(x, 0, z) * A(0, turn, 0)
    local h = y + 10
    local grass = n % 4 == 0 and k.palette.grass or moss
    local tint = colors[1 + n % 5]
    if x == 405 and z == -87 then
        Hideout.rock(k, cf, w, d, y - 1, tint, true)
        Hideout.furnish(k)
    elseif x == 388 and z == -100 then
        Hideout.rock(k, cf, w, d, y - 1, tint, false)
    else
        k:part("Escarpa", V(w, h - 1, d), cf * CF(0, y - h / 2 - 0.5, 0), tint, M.Slate, true)
    end
    k:part("Cume", V(w + 0.42, 1.33, d + 0.42), cf * CF(0, y - 0.665, 0), grass, M.Grass, true)
    if y > 19 then
        k:part("Estrato", V(w + 0.38, 1.6 + n % 4, d + 0.4), cf * CF(0, y - 6 - n % 6, 0), basalt, M.Rock)
    end
    if plant then
        k:tree(x, y, z, plant, "pine")
    end
end
local function lantern(k, x, y, z)
    local p = k.palette
    k:box("Lanterna", x, y + 2, z, 1.1, 4, 1.1, basalt, M.Slate, true)
    k:box("Luz", x, y + 4.54, z, 1.96, 1.54, 1.96, p.light, M.Neon)
    k:box("Telha", x, y + 5.43, z, 2.9, 0.46, 2.9, p.ink, M.Slate)
    k:box("Topo", x, y + 5.89, z, 1.64, 0.55, 1.64, basalt, M.Slate)
end
local function turn(k, x, z, w, d, y)
    k:box("Patamar", x, (y - 10.25) / 2, z, w, y + 9.75, d, rock, M.Slate, true)
    k:box("Caminho", x, y - 0.15, z, w + 0.2, 0.31, d + 0.2, path, M.Sandstone, true)
    for _, s in { -1, 1 } do
        k:box("Margem", x + s * (w / 2 - 0.87), y + 0.04, z, 1.72, 0.13, d, dirt, M.Ground)
    end
end
local function climb(k, n, x1, x2, z, low, high)
    local a, b = V(x1, low, z), V(x2, high, z)
    local f = CFrame.lookAt((a + b) / 2, b)
    local len = (b - a).Magnitude
    local p = k.palette
    local sections = math.ceil(math.abs(x1 - x2) / 11)
    for i = 1, sections do
        local v = (i - 0.5) / sections
        local w = math.abs(x1 - x2) / sections
        local x = x1 * (1 - v) + x2 * v
        local y = low + (i - 1) * (high - low) / sections
        local wide = 28 + math.sin(i * 2.71) * 2.3
        -- Continue the bank behind the path up to the next switchback.
        -- The exposed edge still varies, but there is no slot between runs.
        local back = n == 4 and 15.3 or 23.5
        local depth, mid = wide / 2 + back, z + (wide / 2 - back) / 2
        k:box(
            "Rocha",
            x,
            (y - 10.6) / 2,
            mid,
            w + 0.15,
            y + 9.4,
            depth,
            colors[1 + (i + n) % 5],
            M.Slate,
            true
        )
        if n == 1 or n == 3 then
            k:box("Camada", x, y - 2.3, mid, w + 0.2, 1.2, depth + 0.56, basalt, M.Rock)
        end
    end
    local extra = n == 4 and 2.3 or 10.5
    local bank = f * CF(-math.sign(x2 - x1) * extra / 2, 0, 0)
    k:part("Vertente", V(26.3 + extra, 6.6, len), bank * CF(0, -3.83, 0), rock, M.Slate, true)
    k:part("Relva", V(26.5 + extra, 0.76, len), bank * CF(0, -0.6, 0), moss, M.Grass, true)
    k:part("Trilha", V(16, 0.65, len + 0.12), f * CF(0, -0.325, 0), path, M.Sandstone, true)
    -- Break up the long faces with irregular ledges above the lower path.
    if n > 1 then
        for i = 1, 3 do
            local t = 0.26 + i * 0.18
            local ledge = a:Lerp(b, t)
            local y = ledge.Y - 11 - i % 2 * 6
            local depth = 7.6 + 1.1 * math.sin(i + n)
            local width = 12 + 4 * math.cos(i * 4 + n)
            local x = ledge.X
            k:box("Saliência", x, y - 4.1, z + 14, width, 8.2, depth, ash, M.Slate, true)
            k:box("Musgo", x, y - 0.02, z + 14, width + 0.2, 1.25, depth + 0.23, moss, M.Grass, true)
            k:box("Moita", x + 1, y + 1.12, z + 16, 4, 1.75, 2.8, p.leaf, M.Grass, false, n)
            k:box("Moita", x - 2, y + 0.96, z + 16, 3.23, 1.42, 2.62, p.grass, M.Grass, false, i)
        end
    end
    for j = 1, math.floor(len / 5.8) - 1 do
        local t = j * 5.8 - len / 2
        k:part(
            "Pedra",
            V(7 + j % 3, 0.06, 1.11),
            f * CF(math.sin(j * 1.8) * 2.72, 0.012, t) * A(0, math.sin(j) * 0.053, 0),
            dirt,
            M.Sandstone
        )
    end
    for _, s in { -1, 1 } do
        k:part("Terra", V(1.4, 0.11, len), f * CF(s * 8.35, -0.04, 0), dirt, M.Ground)
    end
    for i = 1, 5 do
        local pt = a:Lerp(b, i / 6)
        local sign = i % 2 == 0 and -1 or 1
        if i % 2 == 1 then
            k:box("Marco", pt.X, pt.Y + 0.7, pt.Z + 10.8 * sign, 1.16, 2.8, 1.16, p.red, M.Wood, true)
            k:box("Ponta", pt.X, pt.Y + 2.2, pt.Z + 10.8 * sign, 1.29, 0.31, 1.29, p.chalk)
        else
            k:box(
                "Arbusto",
                pt.X,
                pt.Y + 0.67,
                pt.Z + 10.5 * sign,
                4.48,
                2.27,
                3.35,
                p.leaf,
                M.Grass,
                false,
                i * 0.24
            )
        end
    end
end
local function skyline(k)
    -- Offset crags taper away from the route. Leave the west face open for
    -- the view across the channel and the south face clear for the climb.
    local groups = {
        { 244, 21, 14, 29, 14, 0.09, 0.93 },
        { 239, -7, 21, 32, 35, -0.11, 1.28 },
        { 243, -29, 28, 27, 59, 0.11, 1.6 },
        { 231, -57, 35, 41, 78, 0.2, 1.08 },
        { 244, -83, 35, 44, 118, 0.03, 1.24 },
        { 229, -99, 30, 45, 66, -0.13, 1.57 },
        { 236, -135, 36, 45, 109, -0.09, 1.45 },
        { 245, -159, 41, 31, 144, 0.36, 1.1 },
        { 262, -175, 43, 31, 175, 0.22, 1.27 },
        { 291, -179, 44, 37, 187, -0.1, 1.55 },
        { 321, -188, 37, 44, 210, 0.23, 1.25 },
        { 338, -181, 37, 39, 198, -0.21 },
        { 366, -161, 44, 39, 184, 0.28, 1.12 },
        { 395, -142, 39, 53, 155, -0.31, 1.43 },
        { 388, -100, 44, 37, 137, 0.18, 1.23 },
        { 405, -87, 33, 51, 96, -0.24, 1.42 },
        { 392, -73, 43, 34, 144, 0.11, 0.91 },
        { 399, -30, 33, 38, 104, -0.06, 1.48 },
        { 399, -3, 28, 27, 71, 0.04, 1.21 },
        { 415, 25, 24, 56, 47, 0.05, 1.28 },
        { 403, 72, 37, 14, 29, 0.1, 1.34 },
        { 381, 78, 32, 23, 21, 0.06, 0.88 },
        { 353, 77, 34, 19, 18, -0.07, 1.39 },
        { 325, 78, 29, 22, 13, 0.09, 1.13 },
        { 295, 75, 32, 17, 6, -0.08, 0.92 },
        { 262, 77, 33, 14, 3, 0.09, 1.07 },
        { 279, -197, 37, 32, 122, 0.22, 1.56 },
        { 374, -195, 43, 39, 91, -0.13, 1.41 },
        { 432, -108, 28, 34, 44, 0.06, 1.25 },
        { 432, -66, 29, 28, 33, 0.34, 1.03 },
        { 231, -184, 28, 28, 63, 0.3, 1.12 },
        { 218, -146, 23, 32, 32, 0.16, 1.14 },
        { 245, -119, 25, 27, 143, 0.19, 1.27 },
        { 246, -48, 23, 30, 110, 0.03, 1.04 },
        { 320, -154, 22, 18, 172, 0.14, 1.37 },
    }
    for i, v in groups do
        mesa(k, v[1], v[2], v[3], v[4], v[5], v[6], i, v[7])
    end
end
local function peak(k)
    k:zone("Pico do Sol")
    local p = k.palette
    k:box("Falésia", 315, 78, -111, 120, 178, 108, rock, M.Slate, true)
    k:box("Topo", 315, 167.5, -111, 121, 1, 109, moss, M.Grass, true)
    k:box("Entrada", 272, 167.94, -83, 17, 0.17, 45, path, M.Sandstone)
    k:box("Entrada", 289, 167.95, -104, 40, 0.18, 16, path, M.Sandstone)
    local center = V(316, 168, -108)
    for j, t in
        { { 78, dirt }, { 75, path }, { 64, basalt }, { 62, p.chalk }, { 58, C(192, 189, 177) }, { 18, p.chalk }, {
            16,
            C(192, 189, 177),
        } }
    do
        k:disc("Mirante", center + V(0, 0.04 + j * 0.026, 0), t[1], 0.085, t[2], M.Sandstone)
    end
    for n = 0, 7 do
        k:part(
            "Rosa dos ventos",
            V(2.26, 0.078, 2.26),
            CF(center) * A(0, n * pi / 4, 0) * CF(0, 0.22, 24) * A(0, pi / 4, 0),
            p.chalk
        )
    end
    -- A vermilion gate frames the approach to the plateau.
    for _, s in { -1, 1 } do
        local x = 272 + 10 * s
        k:box("Portal", x, 178, -71, 2.35, 20, 2.35, p.red, M.Wood, true)
        k:box("Sapata", x, 169.8, -71, 2.67, 3.6, 2.67, p.ink, M.Slate, true)
        k:box("Anel", x, 185.3, -71, 3, 0.72, 3, p.ink, M.Metal)
        k:box("Aba", 272 + 16.65 * s, 188.83, -71, 6.1, 1.54, 4.81, p.ink, M.Wood, false)
        lantern(k, 272 + s * 9, 168, -84)
    end
    k:box("Travessa", 272, 182.2, -71, 29, 1.57, 1.64, p.red, M.Wood, true)
    k:box("Travessa", 272, 187, -71, 33.5, 2.2, 3.5, p.red, M.Wood, true)
    k:box("Telhado", 272, 188.43, -71, 34, 1.32, 4.89, p.ink, M.Wood, true)
    k:box("Selo", 272, 184.88, -71, 3.08, 4.97, 2.19, p.gold, M.Metal)
    for _, v in
        {
            { 267, -137, 1.32 },
            { 263, -154, 1.06 },
            { 293, -152, 1.5 },
            { 367, -124, 1.34 },
            { 367, -82, 1.17 },
            { 342, -62, 1.04 },
            { 304, -65, 0.88 },
        }
    do
        k:tree(v[1], 168, v[2], v[3], "pine")
    end
    k:tree(354, 168, -138, 1.89, "pink")
    k:bench(263, 168, -112, pi / 2)
    for _, a in { { 352, -88 }, { 331, -147 }, { 282, -127 } } do
        lantern(k, a[1], 168, a[2])
    end
end
return function(k)
    coast(k)
    bridge(k)
    k:zone("Serra")
    -- Fill the ends of the bends with terraces. Open water outside
    -- the cliffs has no hidden floor that could trap a fallen player.
    mesa(k, 249, 38, 22, 12, 0.19, 0, 2)
    mesa(k, 387, 6, 18, 14, 43.8, 0, 3)
    mesa(k, 268, -26, 27, 13, 85.7, 0, 4)
    mesa(k, 367, -56, 24, 7, 126.9, 0, 1)
    mesa(k, 246, 23, 21, 14, 48, -0.08, 3, 1.09)
    mesa(k, 247, 11, 15, 17, 68, -0.18, 1, 0.85)
    skyline(k)
    k:zone("Trilha do Sol")
    turn(k, 248, 56, 24, 28, 0.32)
    turn(k, 390, 39, 24, 56, 44)
    turn(k, 263, 6, 24, 54, 86)
    turn(k, 369, -26.5, 24, 55, 127)
    turn(k, 272, -47, 24, 30, 168)
    climb(k, 1, 260, 378, 56, 0.32, 44)
    climb(k, 2, 378, 275, 22, 44, 86)
    climb(k, 3, 275, 357, -10, 86, 127)
    climb(k, 4, 357, 284, -43, 127, 168)
    for _, mark in
        {
            { 239, 0.32, 46 },
            { 398, 44, 59 },
            { 398, 44, 18 },
            { 254, 86, 25 },
            { 254, 86, -13 },
            { 378, 127, -5 },
            { 378, 127, -46 },
            { 263, 168, -35 },
        }
    do
        lantern(k, mark[1], mark[2], mark[3])
    end
    peak(k)
end
