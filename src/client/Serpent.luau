-- R6 relief, in 1/24 stud units like Reliefs. Repeated bands and lettering
-- share the same shapes on both sides. Only broad shapes go on arm echoes.
return function(atlas)
    if atlas.Whitesnake then
        return
    end
    local function ink(rgb)
        table.insert(atlas.Palette, rgb)
        return #atlas.Palette
    end
    local night, black, violet, gloss = ink(0x100e20), ink(0x221c39), ink(0x453865), ink(0x8574ae)
    local skin, light, deep, mid = ink(0xd7d3ef), ink(0xf4f4ff), ink(0x76699c), ink(0xafa4d8)
    local gilt, sun, mint, dna = ink(0xebad45), ink(0xffeb94), ink(0xa1ffe7), ink(0x357e83)
    local body = { Head = {}, Torso = {} }
    atlas.Whitesnake = body
    local bases = { Head = mid, Torso = mid }
    atlas.Bases.Whitesnake = bases
    local target = body.Head
    local function tile(t, x, y, z, w, h, d, rx, ry, rz, echo, round)
        table.insert(target, { t, x, y, z, w, h, d, rx or 0, ry or 0, rz or 0, echo and 1 or 0, round })
    end
    -- Recessed jaw, narrow split visor and five tapered points. The tallest
    -- tine is centred, with the two outer ones swept back over the temples.
    tile(skin, 0, -5, -8.7, 19, 12, 10)
    tile(mid, 0, -10, -9, 14, 4, 10, 9)
    tile(black, 0, 5, 0, 27, 16, 26)
    tile(night, 0, 5, -12.8, 23, 14, 3.7)
    tile(violet, 0, 6, 13, 22, 12, 2)
    tile(black, 0, 6, 14, 20, 10, 1)
    tile(deep, 0, 1, 14.5, 18, 1, 1)
    tile(black, 0, 5, -15, 7, 7, 1, 0, 0, 45)
    tile(gloss, -1, 7, -15.6, 2, 4, 1, 0, 0, -24)
    tile(black, 0, -1, -14.7, 3, 6, 2)
    tile(light, 0, -4.5, -14.6, 2, 3, 1.5, -16)
    tile(deep, 0, -7, -14, 8, 1, 1.5)
    tile(light, 0, -9, -14.3, 5, 1, 1)
    for i = -2, 2 do
        local n = math.abs(i)
        local x, z = i * 5.64, -10 + n * n * 1.5
        local h = 18 - n * 1.7
        tile(night, x, 12 + h * 0.36, z, 4.8, h * 0.91, 8, 7, 0, -i * 3)
        tile(black, x + i * 0.36, 12 + h * 0.79, z + 1.4, 3.7, h * 0.56, 5.5, 8, 0, -i * 3)
        tile(violet, x - 0.65, 12 + h * 0.39, z - 4, 2, h * 0.74, 1.1, 7, 0, -i * 3)
        tile(gloss, x - 0.88, 12 + h * 0.52, z - 4.48, 1, h * 0.34, 0.64, 7, 0, -i * 3)
        tile(black, x + i * 0.55, 12 + h * 1.1, z + 2.1, 2.4, 4, 3.4, 9, 0, -i * 3)
    end
    for _, s in { -1, 1 } do
        tile(violet, 12 * s, 4, -11, 4, 13, 6, 0, -s * 29)
        tile(black, s * 10, -1, -12, 5, 6, 4, 0, 0, -s * 26)
        tile(gloss, s * 6, 0.9, -14.9, 8, 2.7, 1, 0, 0, 13 * s)
        tile(light, s * 6, 1, -15.5, 6.3, 1.6, 0.8, 0, 0, 13 * s)
        tile(mint, s * 5.7, 1.1, -16.1, 1.6, 1.45, 0.6)
        tile(violet, s * 7, 3, -14.8, 8, 0.85, 1, 0, 0, 15 * s)
        tile(deep, s * 8, -6, -14, 1.3, 7, 1, 0, 0, -25 * s)
        tile(black, 13 * s, 0, 1, 3, 9, 9, 45)
        tile(gloss, 14.5 * s, 0, 1, 1.1, 4, 4, 45)
    end
    -- Small relief glyphs in the pale bands. Keep them legible from the
    -- front and repeat on the back where the owner usually sees the Stand.
    local letters = {
        A = { { -1.4, 0, 0.75, 4, -16 }, { 1.4, 0, 0.75, 4, 16 }, { 0, -0.45, 2.4, 0.74 } },
        C = { { -1.35, 0, 0.8, 4 }, { 0, 1.68, 3.4, 0.78 }, { 0, -1.68, 3.4, 0.78 } },
        G = { { -1.5, 0, 0.78, 4 }, { 0, 1.68, 3.5, 0.78 }, { 0, -1.68, 3.5, 0.78 }, { 1.4, -0.8, 0.8, 2.1 }, {
            0.8,
            0,
            1.8,
            0.7,
        } },
        T = { { 0, 0, 0.8, 4 }, { 0, 1.68, 3.7, 0.8 } },
    }
    local function code(text, x, y, z)
        local side = z < 0 and -1 or 1
        for i = 1, #text do
            local at = x + side * (i - (#text + 1) * 0.5) * 5.6
            for _, r in letters[text:sub(i, i)] do
                tile(dna, at + r[1] * side, y + r[2], z, r[3], r[4], 0.64, 0, 0, (r[5] or 0) * side)
            end
        end
    end
    target = body.Torso
    tile(black, 0, 20, 0, 49, 9, 27)
    tile(violet, 0, 23, 0, 42, 5, 29)
    tile(night, 0, 25, 0, 33, 4, 26)
    tile(night, 0, 0, -14, 9, 42, 5)
    tile(violet, -3.6, 1, -16.8, 1.3, 32, 1)
    tile(black, 0, 0, 12.8, 8, 38, 2)
    tile(night, 0, -20, 0, 49, 9, 26)
    tile(black, 0, -16, 0, 50, 6, 29)
    tile(violet, 0, -13, 0, 49, 1.5, 29)
    tile(gilt, 0, -16, -15, 5, 4, 1.6, 0, 0, 45)
    for _, s in { -1, 1 } do
        tile(deep, s * 14, 8, -12, 19, 16, 5, 0, 0, 7 * s)
        tile(skin, s * 14, 9, -13, 18, 14, 5, 0, 0, 7 * s)
        tile(light, s * 14, 10, -15.7, 17, 5.2, 1)
        code(s == 1 and "AT" or "GC", 14 * s, 10, -16.5)
        tile(skin, s * 14, 10, 12.8, 17, 14, 2)
        code(s == 1 and "GT" or "AC", 14 * s, 10, 14.2)
        tile(violet, s * 13, 17.7, -15.4, 23, 6, 3, 0, 0, s * 14)
        tile(night, s * 13, 16.4, -16.7, 23, 5, 2, 0, 0, s * 14)
        for i = 0, 2 do
            local x = (6.5 + i * 6.4) * s
            tile(gilt, x, 15 + i * 1.6, -18, 2.4, 2.4, 1.5, 0, 0, 45)
            tile(gilt, x, -16, -14.7, 2.6, 2.6, 1.6, 0, 0, 45)
            tile(gilt, x, -16, 14.7, 2.6, 2.6, 1.6, 0, 0, 45)
            tile(sun, x, 24, -14.6, 2.7, 3.8, 2, 0, 0, 45)
            tile(gilt, x, 20, 14, 2.1, 2.1, 1.6, 0, 0, 45)
        end
        for i = 0, 1 do
            tile(i == 0 and skin or mid, s * 10, -2 - i * 7, -12.8, 10, 6.6, 4, 0, 0, -8 * s)
            tile(light, s * 10, -0.3 - i * 7, -15, 9, 1, 1, 0, 0, -8 * s)
            tile(skin, s * 19, -3 - i * 7, -11.8, 7, 6, 3, 0, 0, s * 22)
            tile(skin, s * 14, -2 - i * 7, 12.4, 17, 5, 1.6, 0, 0, -s * 12)
        end
    end
    for _, s in { -1, 1 } do
        for _, leg in { false, true } do
            local name = (s == 1 and "Right" or "Left") .. (leg and " Leg" or " Arm")
            target = {}
            body[name] = target
            bases[name] = skin
            local y = leg and 13 or 16
            tile(mid, s * 1, y, 0, 24.35, leg and 18 or 17, 25, 0, 0, 0, true)
            tile(light, s * 1, y + 5, -12.8, 21, 4.4, 1)
            -- Alternating bands wrap around, including the outward face.
            for i = 0, 1 do
                local at = y - i * 10
                tile(deep, s * 0.65, at - 0.7, 0, 25, 7, 26)
                tile(skin, s * 0.65, at, 0, 25.4, 5.7, 26.5)
                if i == 0 then
                    code(leg and "GTA" or "ACT", 0, at, -13.6)
                    code(leg and "AC" or "TG", 0, at, 13.6)
                else
                    code("TC", 0, at, -13.6)
                end
                tile(dna, s * 13.7, at, 0, 0.8, 4, 1)
                tile(dna, s * 13.7, at + 1.6, 0, 0.8, 0.8, 4)
            end
            if leg then
                tile(black, 0, 20, 0, 24.8, 9, 27, 0, 0, -s * 4)
                tile(violet, s * 12, 20, 0, 1.5, 8.4, 23)
                tile(night, s * 5, -1, -12, 7, 7, 4, 0, 0, 45)
                tile(black, 0, -15, 0, 24.45, 17, 25)
                tile(violet, 0, -8, 0, 25, 5, 26)
                tile(black, 0, -20.2, -4, 24.75, 8, 32)
                tile(night, 0, -23, -4, 25.15, 3.1, 33)
                tile(gloss, 0, -16, -16, 15, 1.1, 7)
                tile(mid, 0, -12, -13, 9, 9, 1.3)
                for i = 0, 2 do
                    tile(gilt, 0, -8 - i * 5, i == 2 and -20.7 or -14, 3, 3, 1.6, 0, 0, 45)
                end
            else
                tile(black, 0, -10, 0, 24.6, 14, 25, 0, 0, 0, true)
                tile(violet, 0, -4, 0, 25.4, 2.8, 26, 0, 0, 0, true)
                tile(gloss, s * 10, -10, -12.8, 1.4, 9, 1)
                tile(night, 0, -16, 0, 25.2, 2.6, 26)
                tile(mid, 0, -21, 0, 24.2, 7.2, 24.2, 0, 0, 0, true)
                for i = -1.5, 1.5 do
                    tile(skin, i * 5.5, -21, -12.5, 5, 6, 2)
                    tile(sun, i * 5.5, -20, -14, 2.6, 3, 1.3, 0, 0, 45)
                end
            end
        end
    end
    -- Shared iridescent prop for the ritual and projectile.
    target = {}
    atlas.DISC = { Relic = target }
    tile(violet, 0, 0, 0, 1.6, 33, 33, 0, 0, 90, false, true)
    for _, s in { -1, 1 } do
        tile(light, 0, s * 0.9, 0, 0.65, 31.4, 31.4, 0, 0, 90, false, true)
        tile(black, 0, s * 1.3, 0, 0.65, 17, 17, 0, 0, 90, false, true)
        tile(mint, 0, s * 1.7, 0, 0.65, 11, 11, 0, 0, 90, false, true)
        tile(night, 0, s * 2.1, 0, 0.65, 6, 6, 0, 0, 90, false, true)
        for i = 1, 6 do
            tile(
                i % 2 == 0 and mint or mid,
                12 * math.sin(i * math.pi / 3),
                s * 1.5,
                12 * math.cos(i * math.pi / 3),
                2,
                0.8,
                6,
                0,
                i * 60
            )
        end
    end
end
