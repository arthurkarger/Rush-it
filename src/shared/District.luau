-- Baía do Sol. A training court on the two main axes and a waterside garden.
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local C, M = Color3.fromRGB, Enum.Material
local pi = math.pi
local sidewalk = C(196, 198, 199)
local ceramic = C(219, 215, 200)
local blue = C(75, 144, 173)
local dark = C(44, 74, 100)
local light = C(148, 211, 222)
local coral = C(231, 110, 81)
local jade = C(39, 147, 134)
local lilac = C(143, 132, 196)
local honey = C(233, 161, 56)
local function streets(k)
    local p = k.palette
    k:zone("Avenidas")
    for x = -1, 1 do
        for z = -1, 1 do
            if x ~= 0 or z ~= 0 then
                k:box("Quadra", 112 * x, 0.12, 112 * z, 84, 0.4, 84, sidewalk, M.Concrete, true)
                for _, d in { -1, 1 } do
                    k:box("Guia", 112 * x + d * 41.55, 0.354, 112 * z, 0.8, 0.08, 83.9, p.chalk, M.Concrete)
                    k:box("Guia", 112 * x, 0.355, 112 * z + d * 41.55, 82.1, 0.08, 0.8, p.chalk, M.Concrete)
                end
            end
        end
    end
    for i = 0, 3 do
        local rot = A(0, i * pi / 2, 0)
        k:part(
            "Calçadão",
            V(344, 0.4, 18),
            rot * CF(0, 0.121 + i * 0.002, -163),
            sidewalk,
            M.Concrete,
            true
        )
        for _, a in { -1, 1 } do
            local start = a == -1 and -170 or (i == 3 and 71 or 0)
            local finish = a == 1 and 170 or (i == 3 and 41 or 0)
            k:part(
                "Mureta",
                V(finish - start, 2.1, 2.3),
                rot * CF((finish + start) / 2, 1.25, -170.8),
                p.slate,
                M.Concrete,
                true
            )
            k:part(
                "Borda",
                V(finish - start, 0.26, 2.52),
                rot * CF((finish + start) / 2, 2.33, -170.8),
                ceramic
            )
        end
        for j = -2, 2 do
            local pos = rot * V(j * 63, 0, -162)
            if i ~= 3 or j ~= 1 then
                k:tree(pos.X, 0.32, pos.Z, 0.9 + 0.12 * math.sin(j * 7 + i), j == 0 and "pink" or "green")
            end
        end
    end
    for i = 0, 1 do
        local rot = A(0, i * pi / 2, 0)
        for _, z in { -56, 56 } do
            for n = -1, 1 do
                for _, d in { -1, 1 } do
                    k:part("Linha", V(83, 0.025, 0.32), rot * CF(n * 112, 0.023, z + 12.85 * d), p.white)
                end
                for j = -2, 2 do
                    k:part("Eixo", V(7, 0.027, 0.41), rot * CF(n * 112 + 13 * j, 0.025, z), p.light)
                end
            end
            for _, x in { -56, 56 } do
                for _, d in { -1, 1 } do
                    for j = -3, 3 do
                        k:part(
                            "Faixa",
                            V(5.2, 0.028, 1.62),
                            rot * CF(x + d * 17.7, 0.027, z + j * 3.45),
                            p.white
                        )
                    end
                    k:part("Pare", V(0.6, 0.03, 10), rot * CF(x + d * 22, 0.026, z - d * 6.5), p.chalk)
                end
            end
        end
    end
    for _, x in { -56, 56 } do
        for _, z in { -56, 56 } do
            for _, d in { -1, 1 } do
                local px, pz = x + d * 17, z + d * 17
                local base = CF(px, 0.3, pz) * A(0, d == -1 and pi or 0, 0)
                k:part("Semáforo", V(0.54, 13.4, 0.54), base * CF(0, 6.7, 0), p.metal, M.Metal, true)
                k:part("Haste", V(11, 0.42, 0.42), base * CF(-5.25, 13.1, 0), p.metal, M.Metal)
                k:part("Sinal", V(2.2, 5.6, 1.24), base * CF(-9.8, 10.54, 0), p.ink)
                for j, c in { C(238, 81, 62), C(200, 139, 60), C(90, 234, 175) } do
                    local lit = j == (d == 1 and 1 or 3)
                    k:part(
                        "Sinal",
                        V(1.24, 1.24, 0.22),
                        base * CF(-9.8, 13.65 - j * 1.56, 0.65),
                        lit and c or c:Lerp(p.ink, 0.74),
                        lit and M.Neon or M.SmoothPlastic
                    )
                end
            end
        end
    end
    for _, d in { -1, 1 } do
        for _, z in { -112, 0, 112 } do
            k:lamp(74 * d, 0.32, z + 10, d * pi / 2)
        end
        for _, x in { -112, 0, 112 } do
            k:lamp(x + 10, 0.32, 74 * d, d == 1 and 0 or pi)
        end
    end
end

local function tower(k, row)
    local x, z, turn, w, d, count, paint, trim, name, style, equip =
        row[1], row[2], row[3], row[4], row[5], row[6], row[7], row[8], row[9], row[10], row[11]
    local p = k.palette
    k:zone(name)
    local base = CF(x, 0.32, z) * A(0, turn * pi / 2, 0)
    local h = 11 + count * 9
    local function add(tag, cf, sx, sy, sz, col, mat, solid)
        return k:part(tag, V(sx, sy, sz), base * cf, col, mat, solid)
    end
    add("Edifício", CF(0, h * 0.5, 0), w, h, d, paint, M.Concrete, true)
    add("Rodapé", CF(0, 0.62, 0), w + 0.34, 1.24, d + 0.34, p.slate, M.Concrete)
    add("Platibanda", CF(0, h - 0.59, 0), w + 1, 1.24, d + 1, p.chalk, M.Concrete)
    add("Cobertura", CF(0, h + 0.04, 0), w - 1, 0.1, d - 1, p.stone, M.Concrete)
    add("Friso", CF(0, 10.3, 0), w + 0.85, 0.8, d + 0.85, trim)
    if k.decor then
        for side = 0, 3 do
            local width = side % 2 == 0 and w or d
            local offset = (side % 2 == 0 and d or w) / 2
            local face = A(0, side * pi / 2, 0) * CF(0, 0, -offset)
            local bays = math.max(3, math.floor(width / 8))
            local pitch = (width - 4) / bays
            for floor = 1, count do
                local y = 6 + 9 * floor
                local panel = face * CF(0, y, -0.1)
                local tint = (floor + side) % 3 == 1 and blue or C(72, 127, 155)
                if style == 1 then
                    add("Vidraça", panel, width - 4, 5.5, 0.22, tint, M.SmoothPlastic)
                    add("Reflexo", panel * CF(0, 1.85, -0.14), width - 4, 1.34, 0.13, light)
                    add("Peitoril", panel * CF(0, -2.85, -0.29), width - 2, 0.52, 0.98, p.chalk)
                else
                    for j = 1, bays do
                        local mid = (j - (bays + 1) * 0.5) * pitch
                        local bright = (j + floor * 3 + side) % 7 == 1
                        add(
                            "Janela",
                            panel * CF(mid, 0, 0),
                            pitch - 2,
                            5,
                            0.24,
                            bright and C(243, 204, 141) or tint
                        )
                    end
                    add(
                        "Moldura",
                        panel * CF(0, -2.65, -0.2),
                        width - 2,
                        0.44,
                        0.82,
                        style == 3 and trim or p.white
                    )
                    if side == 0 and style == 3 then
                        add(
                            "Sacada",
                            panel * CF(0, -1.84, -1.01),
                            width - 4.5,
                            1.68,
                            1.8,
                            p.chalk,
                            M.Concrete
                        )
                        add("Corrimão", panel * CF(0, -0.95, -1.76), width - 4.7, 0.18, 0.32, trim)
                    end
                end
            end
            if style == 1 then
                for j = 1, bays - 1 do
                    add(
                        "Perfil",
                        face * CF(-width / 2 + 2 + j * pitch, (h + 10) / 2, -0.31),
                        0.45,
                        h - 11,
                        0.48,
                        p.white
                    )
                end
            end
            if side == 0 or side == 1 then
                add("Vitrine", face * CF(0, 4.17, -0.18), width - 3, 7.28, 0.39, dark)
                for n = 1, bays do
                    add(
                        "Vidro",
                        face * CF((n - (bays + 1) / 2) * pitch, 4.42, -0.42),
                        pitch - 0.42,
                        5.72,
                        0.12,
                        side == 0 and n == 2 and dark or blue
                    )
                end
                add("Bandeira", face * CF(0, 6.29, -0.51), width - 3.8, 1.46, 0.12, light)
                if side == 0 then
                    local mid = (2 - (bays + 1) * 0.5) * pitch
                    add("Porta", face * CF(mid, 4, -0.63), pitch - 0.66, 7.23, 0.2, p.ink)
                    add("Vidro", face * CF(mid, 4.24, -0.77), pitch - 1.6, 5.86, 0.14, blue)
                    add("Maçaneta", face * CF(mid + 1.46, 3.5, -0.94), 0.21, 1.85, 0.23, p.chalk)
                    local bands = style == 1 and 1 or 11
                    for j = 1, bands do
                        local x0 = (j - (bands + 1) / 2) * (width - 1) / bands
                        add(
                            "Toldo",
                            face * CF(x0, 8.09, -1.92) * A(-0.26, 0, 0),
                            (width - 1) / bands,
                            0.57,
                            3.9,
                            j % 2 == 0 and p.chalk or trim
                        )
                    end
                    k:sign(base * face * CF(0, 10.45, -1.12), width - 3, 3.04, name, trim, p.white)
                end
            else
                -- Service entrances on the back streets, flush with the facade.
                local door = face * CF(-width * 0.21, 4.1, -0.19)
                add("Portão", door, 8.32, 8.1, 0.46, p.metal, M.Metal)
                add("Persiana", door * CF(0, -0.18, -0.26), 7.55, 7.27, 0.18, p.stone, M.Metal)
                for j = -2, 2 do
                    add("Ripa", door * CF(0, j * 1.22, -0.4), 7.51, 0.13, 0.15, p.slate, M.Metal)
                end
                add("Bandeira", face * CF(width * 0.2, 6.82, -0.22), width * 0.4, 2.47, 0.45, dark)
                add("Vidro", face * CF(width * 0.2, 6.82, -0.46), width * 0.4 - 0.63, 1.85, 0.15, blue)
            end
        end
    end
    if equip == "tower" then
        add("Casa de máquinas", CF(0, h + 2.5, 1), w * 0.67, 5, d * 0.57, ceramic, M.Concrete, true)
        local clock = h + 11
        add("Torre", CF(0, clock, 0), 12, 15, 12, paint, M.Concrete, true)
        add("Coroa", CF(0, clock + 7.5, 0), 14, 1.6, 14, trim, M.Metal)
        add("Antena", CF(0, clock + 12, 0), 0.64, 9, 0.64, p.metal, M.Metal)
        for side = 0, 3 do
            local cf = A(0, side * pi / 2, 0) * CF(0, clock + 1, -6.21)
            k:part(
                "Relógio",
                V(0.52, 9, 9),
                base * cf * A(0, pi / 2, 0),
                p.chalk,
                M.SmoothPlastic,
                false,
                Enum.PartType.Cylinder
            )
            add("Ponteiro", cf * CF(0, 1.34, -0.33), 0.59, 3.54, 0.27, p.ink)
            add("Ponteiro", cf * CF(-0.94, 0.54, -0.35) * A(0, 0, 1.01), 0.55, 2.89, 0.27, p.ink)
        end
    elseif equip == "stairs" then
        -- A continuous, climbable slope under shallow painted treads.
        local a = base * V(-w * 0.5 - 4, 0, -d * 0.5 + 1)
        local b = base * V(-w * 0.5 - 4, h, d * 0.5 - 6)
        local length = (b - a).Magnitude
        local run = CFrame.lookAt((a + b) / 2, b)
        k:part(
            "Acesso ao terraço",
            V(7.92, 1.2, length + 0.6),
            run * CF(0, -0.6, 0),
            p.slate,
            M.DiamondPlate,
            true
        )
        for n = -10, 10 do
            k:part("Degrau", V(7.95, 0.09, 0.37), run * CF(0, 0, -n * length / 22), p.stone, M.Metal)
        end
        add("Patamar", CF(-w * 0.5 - 4, h - 0.6, d * 0.5 - 3), 8, 1.2, 7, p.slate, M.Metal, true)
        for _, y in { 0.3, 1 } do
            add(
                "Suporte",
                CF(-w / 2 - 6.8, h * y / 2 - 0.45, y == 1 and d / 2 - 2 or -d / 4),
                1.1,
                h * y - 0.95,
                1.1,
                p.metal,
                M.Metal,
                true
            )
        end
    else
        local top = CF(-w * 0.21, h + 1.77, d * 0.19)
        add("Ventilação", top, 8, 3.5, 7, p.stone, M.Metal, true)
        for j = -1, 1 do
            add("Grelha", top * CF(0, j * 0.75, -3.55), 6.8, 0.28, 0.2, p.ink)
        end
        if equip == "tank" then
            local mid = base * V(w * 0.22, h + 3, -d * 0.15)
            k:disc("Caixa de água", mid, 8, 6, p.slate, M.Metal, true)
            for _, a in { -1, 1 } do
                k:disc("Cinta", mid + V(0, a * 2.6, 0), 8.22, 0.54, p.white, M.Metal)
            end
        end
    end
end

local function garden(k)
    local p = k.palette
    k:zone("Praça das Cerejeiras")
    local center = V(-112, 0.32, -112)
    local function disk(name, level, dia, hue, height, solid)
        k:disc(name, center + V(0, level, 0), dia, height, hue, M.SmoothPlastic, solid)
    end
    disk("Calçada", 0.03, 45, ceramic, 0.12)
    disk("Mosaico", 0.08, 38, p.slate, 0.08)
    disk("Mosaico", 0.12, 36, sidewalk, 0.08)
    disk("Mosaico", 0.15, 26, p.chalk, 0.08)
    disk("Fonte", 0.51, 20, p.stone, 1.04, true)
    disk("Borda", 1.14, 20.5, ceramic, 0.42, true)
    disk("Espelho d'água", 1.37, 18.3, C(86, 203, 220), 0.15)
    disk("Pedestal", 3.26, 3.4, p.slate, 4.6, true)
    disk("Taça", 5.57, 8.2, p.chalk, 0.52, true)
    disk("Água", 5.87, 7.6, p.water, 0.3)
    disk("Bico", 6.66, 1.64, p.gold, 1.71)
    for i = 0, 7 do
        local f = CF(center) * A(0, i * pi / 4, 0)
        local flow = k:part(
            "Queda d'água",
            V(0.62, 4.91, 0.53),
            f * CF(0, 3.56, -4.18) * A(0.16, 0, 0),
            light,
            M.SmoothPlastic
        )
        if flow then
            flow.Transparency = 0.24
        end
        k:disc("Espuma", f * V(0, 1.45, -4.6), 1.8, 0.18, p.white)
        k:part(
            "Rosácea",
            V(2.1, 0.11, 2.1),
            f * CF(0, 0.165, -15.3) * A(0, pi / 4, 0),
            i % 2 == 0 and coral or p.slate
        )
    end
    local finial =
        k:part("Cristal", V(2.53, 2.53, 2.53), CF(center + V(0, 9, 0)) * A(pi / 4, 0, 0.61), honey, M.Metal)
    if finial then
        finial.Reflectance = 0.12
    end
    for i = 0, 3 do
        local yaw = i * pi / 2
        local f = CF(center) * A(0, yaw, 0)
        local plot = f * CF(26, 0, 26)
        k:part("Canteiro", V(24, 0.83, 24), plot * CF(0, 0.42, 0), ceramic, M.Concrete, true)
        k:part("Grama", V(22.6, 0.3, 22.6), plot * CF(0, 0.86, 0), p.grass, M.Grass)
        local pos = plot * V(1.5, 1, -1.5)
        k:tree(pos.X, pos.Y, pos.Z, i == 2 and 1.63 or 1.33, "pink")
        for _, offset in { V(8, 1.76, -1), V(-1, 1.76, 8) } do
            k:part(
                "Sebe",
                V(offset.X == 8 and 3 or 17, 1.75, offset.X == 8 and 17 or 3),
                plot * CF(offset),
                p.leaf,
                M.Grass
            )
        end
        for j = 0, 5 do
            local side = j % 2 == 0
            k:part(
                "Flores",
                V(1.26, 0.73, 1.45),
                plot * CF(side and 8 or j * 2.4 - 6, 2.68, side and j * 2.4 - 6 or 8) * A(0, j, 0),
                j % 3 == 0 and p.light or C(254, 152, 163)
            )
        end
        local seat = f * V(11, 0, 27)
        k:bench(seat.X, seat.Y, seat.Z, yaw + pi / 2)
        local post = f * V(11, 0, 18)
        k:lamp(post.X, post.Y, post.Z, yaw + pi / 2)
    end
end
local function court(k)
    k:zone("Pátio de treino")
    local p = k.palette
    k:box("Piso", 0, -0.08, 0, 84, 0.2, 84, C(177, 184, 192), M.Concrete)
    for n = -5, 5 do
        for i = 0, 1 do
            k:part("Junta", V(0.058, 0.018, 83.9), A(0, pi / 2 * i, 0) * CF(8 * n, 0.027, 0), p.stone)
        end
    end
    for i = 0, 3 do
        local face = A(0, i * pi / 2, 0)
        k:part("Guia", V(84, 0.1, 0.8), face * CF(0, 0.05, 41.55), p.chalk)
        local plot = face * CF(31, 0, 24)
        k:part("Jardineira", V(9, 1.35, 18), plot * CF(0, 0.675, 0), ceramic, M.Concrete, true)
        k:part("Grama", V(8, 0.25, 17), plot * CF(0, 1.37, 0), p.grass, M.Grass)
        local pos = plot * V(0, 1.48, 1.7)
        k:tree(pos.X, pos.Y, pos.Z, 1.12, "green")
        local seat = plot * V(-6, 0, 1.5)
        k:bench(seat.X, seat.Y, seat.Z, i * pi / 2 + pi / 2)
    end
    for i = -1, 1 do
        k:disc("Treino", V(i * 15, 0.053, -19), 10.3, 0.051, p.slate)
        k:disc("Treino", V(i * 15, 0.078, -19), 9.6, 0.04, i == -1 and blue or i == 1 and coral or ceramic)
        k:disc("Treino", V(i * 15, 0.104, -19), 8.8, 0.03, sidewalk)
    end
    k:disc("Flecha", V(1, 0.048, -6), 4.8, 0.04, p.chalk)
    k:disc("Flecha", V(1, 0.078, -6), 4.4, 0.04, p.ink)
    for _, d in { -1, 1 } do
        local f = CF(31 * d, 0, -8 * d) * A(0, 3 * pi / 4, 0)
        k:part("Placa", V(0.5, 8.7, 0.5), f * CF(0, 4.35, 0), p.metal, M.Metal, true)
        for _, r in { 0, pi } do
            local s = f * A(0, r, 0)
            k:sign(s * CF(0, 7.91, -0.32), 10, 2.18, r == 0 and "←  PRAÇA" or "PRAÇA  →", jade, p.white)
            k:sign(s * CF(0, 5.55, -0.32), 10, 2.18, r == 0 and "PICO  →" or "←  PICO", p.red, p.white)
        end
    end
end

local function market(k)
    local p = k.palette
    -- Footprints leave through alleys between every pair of shops.
    for _, row in
        {
            { -113, -22, -1, 31, 45, 3, C(246, 206, 151), coral, "RAMEN", 2, "tank" },
            { -113, 21, -1, 29, 42, 2, C(159, 202, 188), jade, "CHÁ", 1, "stairs" },
            { -20, -114, 2, 30, 47, 2, C(190, 209, 223), blue, "LIVROS", 3, "stairs" },
            { 21, -116, 2, 30, 48, 4, C(244, 199, 164), p.red, "ESTAÇÃO", 1, "tower" },
            { 112, -131, 2, 57, 26, 2, C(171, 205, 206), jade, "MERCADO", 1 },
            { 116, -93, 2, 48, 24, 1, C(238, 213, 170), honey, "PADARIA", 2, "tank" },
            { 113, -21, 1, 29, 43, 3, C(189, 181, 219), lilac, "ARCADE", 3 },
            { 115, 21, 1, 29, 42, 1, C(179, 213, 229), blue, "MARÉ", 1, "tank" },
            { -133, 112, 0, 26, 46, 4, C(201, 210, 228), blue, "HOTEL", 1 },
            { -92, 113, 0, 30, 46, 1, C(232, 174, 141), p.red, "CAFÉ", 2, "stairs" },
            { 0, 107, 0, 58, 34, 2, C(239, 216, 166), coral, "CINEMA", 3 },
            { 92, 114, 0, 27, 48, 2, C(179, 203, 197), jade, "FLORA", 2 },
            { 133, 112, 0, 28, 43, 3, C(191, 199, 222), blue, "RÁDIO", 1, "tank" },
        }
    do
        tower(k, row)
    end
    k:zone("Alamedas")
    for _, a in
        {
            { -80, -27 },
            { -80, 27 },
            { -31, -79 },
            { 31, -79 },
            { 80, -25 },
            { 80, 27 },
            { -139, 79 },
            { -86, 79 },
            { -34, 82 },
            { 34, 82 },
            { 94, 79 },
            { 134, 79 },
            { -121, 143 },
            { 80, -135 },
            { 144, -95 },
            { -140, -30 },
            { -140, 20 },
            { 86, 140 },
            { 141, 144 },
        }
    do
        local x, z = a[1], a[2]
        k:box("Canteiro", x, 0.66, z, 6, 0.67, 6, p.chalk, M.Concrete, true)
        k:box("Folhagem", x, 1, z, 5.4, 0.36, 5.4, p.leaf, M.Grass)
        k:tree(x, 1.14, z, 0.81 + 0.11 * math.cos(z), z > 130 and "pink" or "green")
    end
end
return function(k)
    streets(k)
    garden(k)
    court(k)
    market(k)
end
