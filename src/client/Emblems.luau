-- Original two-tone insignia. Scan lines keep the silhouettes crisp at small sizes
-- on mobile without network requests or writable image permissions.
-- stylua: ignore
local art={
    {
        {"5D28B4",5,62,18,45,9,47,22,26,19,16,36,25,51,4,61,17,77,12,74,32,92,41,83,49,96,70,51,89,8,73},
        {"9C50FF",9,64,30,37,23,38,25,27,44,36,60,14,61,30,77,21,72,39,87,42,75,53,94,62,70,81,50,94,24,80},
        {"DCABFF",13,61,31,40,27,55,53,25,49,40,70,27,65,44,85,44,79,51,61,66,34,65},
        {"271747",18,68,37,54,42,48,35,34,38,18,48,13,61,16,66,28,59,48,63,54,83,64,89,81,60,95,33,90,12,79},
        {"FBECFF",38,27,42,19,52,17,60,21,62,30,59,40,54,48,48,46,40,36},
        {"9262D9",51,26,60,23,61,34,55,45,51,46},
        {"412766",39,31,51,34,62,29,60,35,53,40,48,39},
        {"FFDF82",40,32,49,35,48,37,44,36},
        {"FFDF82",53,35,60,32,57,36,53,37},
        {"C6A2FF",44,48,53,54,58,49,61,59,53,69,39,58},
        {"ECE2FF",19,69,37,57,48,70,35,66,20,81,14,78},
        {"A17BEA",62,58,81,66,85,78,72,71,56,73},
        {"7751BD",24,81,34,68,49,74,49,89},
        {"8C69D1",54,76,71,73,68,84,54,91},
        {"FFF3C0",80,8,83,17,91,20,83,23,80,32,77,23,69,20,77,17},
        {"FFFFFF",18,39,20,45,26,47,20,49,18,55,16,49,10,47,16,45},
    },
    {
        {"B14A10",1,65,36,35,20,36,60,16,88,17,94,52,59,86,10,93,34,72},
        {"FA8518",1,57,51,22,22,48,64,36,84,54,33,91,42,74,6,84,37,57},
        {"FFF599",6,50,51,21,34,38},
        {"FFF599",3,78,34,51,43,58},
        {"FFF599",23,88,64,58,53,76},
        {"512044",30,48,41,25,63,11,85,14,96,30,95,55,76,69,57,71,39,64},
        {"FFE884",33,48,45,26,56,20,54,38,44,51},
        {"FFF3AC",56,38,59,19,68,15,70,34,65,45},
        {"FFCE43",73,34,71,15,81,17,86,34,82,45},
        {"FF9F2E",87,25,93,31,93,47,87,44},
        {"F2861B",34,52,53,40,62,47,47,59},
        {"FFFFFF",34,49,44,28,53,23,46,36},
        {"FFFEDE",40,53,56,45,67,50,80,47,92,51,81,60,62,65,53,62},
        {"FFAE22",54,56,69,52,80,53,72,60,59,64},
        {"FFF797",63,84,85,64,77,77},
        {"FFFFFF",23,12,25,19,33,21,25,23,23,30,21,23,14,21,21,19},
    }
}
-- Rasterize purpose-built silhouettes in the original pixel grid. Six inks:
-- shadow, metal, ability color, specular, hot core and a dark cutout.
local function symbol(id, accent)
    local list = {}
    local function add(c, ...)
        table.insert(list, { c, ... })
    end
    local paper, light, dark, metal = "FFFDF4", "CDEFFF", "1B122F", "74729B"
    local function orb(c, x, y, r)
        local shape = { c }
        for i = 1, 12 do
            table.insert(shape, x + math.cos(i * math.pi / 6) * r)
            table.insert(shape, y + math.sin(i * math.pi / 6) * r)
        end
        table.insert(list, shape)
    end
    local function flash(x, y, r, c)
        add(c, x - r, y, x - 3, y - 4, x, y - r, x + 3, y - 4, x + r, y, x + 4, y + 3, x, y + r, x - 3, y + 4)
    end
    local function sword(x, y, z)
        add(light, x, y - 5, x + z - 12, y - z, x + z, y - z - 3, x + z - 4, y - z + 10, x + 4, y + 3)
        add(metal, x + 2, y, x + z, y - z - 3, x + z - 4, y - z + 10, x + 4, y + 3)
        add(accent, x - 10, y - 7, x - 5, y - 11, x + 11, y + 6, x + 6, y + 12)
        add(paper, x - 13, y + 10, x, y - 3, x + 4, y + 3, x - 9, y + 16)
    end
    local function emerald(x, y, r)
        add(accent, x, y - r, x + r * 0.68, y - 2, x, y + r, x - r * 0.68, y - 2)
        add("B8FFDB", x, y - r, x - 3, y, x - r * 0.68, y - 2)
        add("087562", x + r * 0.68, y - 2, x, y + r, x - 3, y)
        add(paper, x, y - r, x + 4, y, x - 3, y)
    end
    local function fist(x, y, c)
        add(
            c,
            x - 23,
            y - 15,
            x - 13,
            y - 21,
            x + 17,
            y - 21,
            x + 25,
            y - 12,
            x + 22,
            y + 8,
            x + 10,
            y + 23,
            x - 12,
            y + 21,
            x - 24,
            y + 5
        )
        for i = -2, 1 do
            local l = x + 10 * i
            add(light, l, y - 14, l + 4, y - 18, l + 9, y - 16, l + 9, y - 2, l, y - 3)
        end
        add(dark, x - 15, y, x + 12, y, x + 17, y + 10, x + 5, y + 5, x - 9, y + 10)
        add(paper, x - 21, y, x - 9, y + 3, x, y + 11, x - 10, y + 15, x - 21, y + 6)
    end
    add(
        accent,
        7,
        75,
        35,
        41,
        19,
        44,
        55,
        12,
        50,
        28,
        89,
        7,
        73,
        38,
        97,
        33,
        71,
        72,
        79,
        89,
        39,
        79,
        20,
        95,
        25,
        74
    )
    orb(dark, 53, 53, 36)
    local function disc(x, y, r)
        orb(accent, x, y, r + 2)
        orb(paper, x, y, r)
        add("8DFFE0", x - r, y, x - 0.67 * r, y - 0.65 * r, x + r, y, x + 0.64 * r, y + 0.66 * r)
        add("C6AFFC", x, y - r, x + 0.65 * r, y - 0.66 * r, x, y + r, x - 0.68 * r, y + 0.63 * r)
        orb(dark, x, y, r * 0.44)
        orb(paper, x, y, r * 0.22)
    end
    if id == "Extract" then
        add(accent, 12, 78, 28, 57, 26, 35, 43, 16, 70, 19, 83, 46, 69, 51, 67, 71, 48, 71, 42, 87)
        add(dark, 41, 33, 92, 25, 88, 42, 39, 49)
        disc(70, 32, 22)
        add(paper, 21, 86, 33, 64, 63, 55, 47, 75)
        flash(87, 15, 10, paper)
    elseif id == "Melt" then
        add("8DFFE0", 3, 79, 26, 68, 55, 66, 85, 72, 98, 80, 62, 89, 31, 87)
        add(accent, 50, 7, 83, 48, 80, 65, 65, 79, 36, 79, 22, 67, 18, 52)
        add(dark, 26, 54, 48, 43, 74, 54, 51, 67)
        orb("8DFFE0", 50, 54, 10)
        orb(dark, 50, 54, 5)
        flash(34, 37, 10, paper)
        orb(light, 83, 28, 7)
        orb(light, 14, 39, 5)
    elseif id == "DiscArc" then
        add(accent, 5, 53, 21, 23, 58, 9, 86, 17, 61, 21, 26, 36, 20, 53)
        add(paper, 4, 46, 32, 34, 14, 66)
        add("8DFFE0", 94, 61, 77, 87, 49, 93, 19, 81, 50, 84, 73, 70)
        disc(57, 48, 26)
        flash(80, 34, 14, paper)
    elseif id == "Mirage" then
        for i = 0, 2 do
            local x = 23 + i * 20
            local col = i == 0 and metal or i == 1 and accent or "8DFFE0"
            add(col, x - 18, 86, x - 8, 40, x + 14, 48, x + 4, 76, x + 17, 89)
            orb(col, x + 7, 28, 13)
            add(dark, x - 9, 24, x + 19, 31, x + 17, 38, x - 10, 30)
        end
        flash(77, 32, 12, paper)
    elseif id == "TwinDISC" then
        add(accent, 14, 10, 31, 23, 49, 4, 63, 24, 87, 11, 77, 46, 20, 46)
        disc(67, 44, 25)
        disc(35, 62, 28)
        flash(63, 71, 19, "8DFFE0")
    elseif id == "Guard" then
        add(accent, 51, 11, 82, 25, 78, 63, 51, 91, 24, 63, 20, 25)
        add(paper, 51, 18, 73, 31, 70, 58, 51, 79)
    elseif id == "Snare" then
        for i = 0, 2 do
            local x = 12 + i * 24
            add(accent, x, 69, x + 18, 27, x + 10, 69, x + 28, 24, x + 17, 75)
        end
        add(paper, 7, 65, 48, 76, 93, 61, 53, 89)
        emerald(51, 40, 21)
        emerald(22, 53, 12)
        emerald(80, 53, 12)
    elseif id == "Blindside" then
        for i = 0, 2 do
            local x = i * 18
            add(i == 2 and paper or accent, 10 + x, 23, 40 + x, 48, 11 + x, 83, 26 + x, 47)
        end
        add(paper, 8, 73, 86, 24, 76, 38, 15, 77)
        flash(77, 51, 17, light)
    elseif id == "Clutch" or id == "Breaker" or id == "Restore" then
        if id == "Clutch" then
            add(light, 12, 52, 30, 17, 52, 9, 42, 25, 30, 59, 53, 83, 37, 88)
            fist(59, 47, accent)
            flash(75, 71, 18, paper)
        elseif id == "Breaker" then
            flash(53, 56, 46, paper)
            fist(51, 47, accent)
            add(light, 8, 82, 25, 59, 30, 73, 46, 70, 35, 84)
        else
            add(accent, 12, 40, 24, 23, 41, 23, 51, 32, 65, 22, 80, 25, 91, 41, 87, 56, 51, 89, 16, 57)
            add(
                paper,
                45,
                34,
                57,
                34,
                57,
                47,
                71,
                47,
                71,
                58,
                57,
                58,
                57,
                71,
                45,
                71,
                45,
                58,
                31,
                58,
                31,
                47,
                45,
                47
            )
            flash(23, 26, 13, light)
        end
    elseif id == "Recall" then
        add(light, 8, 65, 27, 41, 27, 55, 54, 55, 74, 41, 65, 22, 88, 38, 85, 57, 62, 70, 26, 70, 26, 82)
        add(accent, 27, 34, 46, 10, 65, 34, 46, 54)
        add(paper, 27, 34, 46, 10, 43, 34)
        flash(76, 71, 16, paper)
    elseif id == "Prison" then
        for i = 0, 3 do
            local x = 13 + i * 19
            local y = 21 + math.abs(1.5 - i) * 13
            add(metal, x, 81, x - 3, y + 8, x + 7, y, x + 15, y + 6, x + 17, 81)
            add(light, x - 3, y + 8, x + 7, y, x + 9, 58)
        end
        add(accent, 6, 69, 94, 45, 74, 59, 51, 62, 39, 77)
        flash(54, 53, 20, paper)
    elseif id == "StarStop" or id == "WorldStop" then
        orb(accent, 53, 51, 37)
        orb(dark, 53, 51, 31)
        for i = 1, 12 do
            orb(light, 53 + 26 * math.sin(i * math.pi / 6), 51 + 26 * math.cos(i * math.pi / 6), 2.1)
        end
        add(paper, 49, 26, 56, 26, 56, 49, 73, 56, 69, 63, 49, 54)
        flash(id == "StarStop" and 26 or 79, 29, 19, accent)
        if id == "WorldStop" then
            add("CEFE59", 45, 72, 49, 65, 54, 68, 60, 65, 64, 72, 54, 82)
        end
    elseif id == "Roller" then
        add(accent, 16, 47, 34, 47, 36, 17, 84, 17, 84, 66, 16, 66)
        add(dark, 41, 24, 77, 24, 77, 43, 41, 43)
        for _, x in { 30, 72 } do
            orb(metal, x, 68, 17)
            orb(dark, x, 68, 12)
            orb(accent, x, 68, 7)
        end
        add(paper, 13, 48, 85, 48, 85, 54, 13, 54)
    elseif id == "Web" or id == "Splash" then
        if id == "Web" then
            for i = 1, 4 do
                add(accent, 5, 15 * i, 85, 88, 90, 86, 7, 15 * i - 4)
                add(accent, 12, 82, 16 * i + 22, 14, 16 * i + 19, 11, 9, 78)
            end
        else
            emerald(24, 65, 19)
            emerald(79, 38, 20)
        end
        if id == "Web" then
            orb(accent, 51, 49, 32)
            orb(dark, 51, 49, 26)
            emerald(51, 49, 19)
        else
            emerald(51, 49, 30)
        end
    elseif id == "Bind" or id == "Grapple" then
        for i = 1, 3 do
            local x = i * 14
            add(
                i == 2 and light or accent,
                x,
                89,
                x + 25,
                65,
                x + 1,
                39,
                x + 21,
                12,
                x + 40,
                19,
                x + 24,
                21,
                x + 10,
                38,
                x + 34,
                62,
                x + 30,
                74
            )
        end
        if id == "Bind" then
            add(paper, 15, 54, 79, 43, 81, 51, 19, 63)
            for _, x in { 19, 51, 83 } do
                emerald(x, 50, 11)
            end
        else
            add(paper, 25, 80, 68, 10, 84, 36, 69, 30, 49, 73)
            flash(74, 18, 19, paper)
        end
    elseif id == "Armor" then
        add(metal, 18, 24, 37, 18, 51, 32, 69, 18, 86, 25, 68, 82, 35, 82)
        add(light, 19, 26, 38, 21, 48, 36, 42, 58, 24, 46)
        add(paper, 82, 26, 64, 22, 54, 35, 59, 58, 78, 46)
        add(accent, 64, 5, 43, 50, 55, 49, 34, 97, 68, 38, 54, 39)
    elseif id == "Epitaph" or id == "Erase" then
        add(paper, 10, 50, 32, 32, 56, 29, 81, 39, 94, 52, 70, 66, 43, 71, 22, 64)
        orb(dark, 52, 50, 19)
        orb("ABFF64", 52, 50, 14)
        orb(dark, 52, 50, 7)
        orb(paper, 57, 44, 4)
        if id == "Erase" then
            for i = 1, 3 do
                local y = 13 + 20 * i
                add(accent, 6, y + 11, 91, y - 6, 93, y, 13, y + 15)
            end
        else
            add(accent, 8, 27, 15, 9, 22, 19, 43, 13, 18, 32)
            add(accent, 91, 72, 84, 92, 76, 82, 55, 87, 82, 69)
        end
    elseif id == "Skip" then
        orb(accent, 29, 36, 21)
        orb(dark, 29, 36, 17)
        add(paper, 26, 21, 31, 21, 31, 35, 41, 40, 38, 44, 26, 38)
        add(accent, 8, 78, 37, 17, 56, 15, 67, 37, 56, 45, 49, 66, 88, 48, 95, 61, 54, 90)
        add(paper, 32, 71, 42, 51, 55, 57, 79, 47, 82, 53, 52, 74)
        flash(83, 35, 18, light)
    elseif id == "Finger" then
        fist(35, 67, accent)
        for j = 0, 1 do
            add(
                light,
                34 + j * 11,
                53 + j * 7,
                74 + j * 11,
                9 + j * 7,
                82 + j * 11,
                16 + j * 7,
                44 + j * 11,
                60 + j * 7
            )
        end
    elseif id == "Muda" then
        -- Sweeping boot with a contrasting sole.
        add(
            light,
            6,
            60,
            28,
            39,
            58,
            38,
            85,
            46,
            52,
            44,
            30,
            49,
            16,
            61,
            41,
            74,
            63,
            75,
            85,
            65,
            71,
            80,
            37,
            83,
            11,
            72
        )
        add(dark, 21, 22, 49, 14, 63, 41, 82, 43, 94, 54, 89, 64, 62, 68, 35, 61)
        add(accent, 25, 23, 47, 19, 58, 43, 80, 47, 88, 54, 68, 58, 39, 55)
        add(paper, 32, 28, 46, 25, 52, 38, 37, 41)
        add(metal, 39, 57, 68, 61, 90, 55, 86, 61, 63, 65, 40, 60)
        flash(82, 38, 14, paper)
    elseif id == "Knives" then
        for i = -1, 1 do
            local x = 50 + i * 24
            local y = 67 + math.abs(i) * 11
            add(
                light,
                x - 7,
                y - 12,
                x + i * 9 - 6,
                y - 46,
                x + i * 14,
                y - 58,
                x + i * 9 + 6,
                y - 46,
                x + 7,
                y - 12
            )
            add(metal, x, y - 12, x + i * 14, y - 58, x + i * 9 + 6, y - 46, x + 7, y - 12)
            add(accent, x - 10, y - 14, x + 10, y - 14, x + 10, y - 8, x - 10, y - 8)
            add(paper, x - 3, y - 7, x + 3, y - 7, x + 3, y + 10, x - 3, y + 10)
        end
    elseif id == "Fleche" then
        add(accent, 6, 81, 42, 74, 64, 54, 79, 18, 82, 46, 65, 75, 37, 87)
        sword(29, 64, 51)
        flash(75, 19, 16, paper)
    elseif id == "Blade" or id == "Pierce" or id == "Slash" then
        if id == "Slash" then
            for i = 0, 2 do
                local x = 9 + i * 16
                add(i == 1 and paper or light, x, 89, x + 11, 46, x + 46, 9, x + 21, 51)
            end
        else
            sword(32, 72, 55)
        end
        if id == "Blade" then
            add(accent, 6, 75, 44, 58, 38, 69, 12, 83)
        elseif id == "Pierce" then
            flash(78, 22, 17, paper)
        end
    elseif id == "Chop" or id == "Impale" then
        add(light, 12, 77, 40, 36, 91, 19, 74, 47, 54, 71, 30, 88)
        for i = 1, 3 do
            add(metal, 28, 72 - i * 7, 89 - i * 3, 22, 35, 75 - i * 7)
        end
        if id == "Impale" then
            add(paper, 9, 89, 71, 25, 76, 31, 24, 84)
            flash(76, 32, 25, accent)
        else
            add(accent, 9, 94, 84, 13, 93, 11, 30, 86)
            add(paper, 13, 16, 34, 25, 86, 87, 71, 79)
        end
    else
        if id == "Beatdown" then
            fist(31, 32, metal)
            fist(73, 42, accent)
            fist(48, 68, accent)
        elseif id == "Crusher" then
            fist(52, 37, accent)
            flash(51, 77, 23, paper)
        else
            for i = 1, 3 do
                add(accent, 7, 28 + i * 17, 73, 23 + i * 14, 24, 32 + i * 18)
            end
            fist(59, 49, accent)
        end
    end
    return list
end
local function render(parent, index, tint)
    local frame = Instance.new("Frame")
    frame.Name = "Emblem"
    frame.BackgroundTransparency = 1
    frame.Size = UDim2.fromOffset(82, 68)
    frame.Position = UDim2.fromOffset(6, 3)
    local paths = art[index] or symbol(index, tint:ToHex())
    local colors = {}
    for _, row in paths do
        colors[row] = Color3.fromHex(row[1])
    end
    local function raster(y)
        local pixels = table.create(82)
        for _, row in paths do
            local xList = {}
            for i = 2, #row, 2 do
                local j = i + 2 > #row and 2 or i + 2
                local ay, by = row[i + 1], row[j + 1]
                if (ay <= y) ~= (by <= y) then
                    table.insert(
                        xList,
                        math.round((row[i] + (y - ay) / (by - ay) * (row[j] - row[i])) * 0.82)
                    )
                end
            end
            table.sort(xList)
            for i = 1, #xList, 2 do
                for x = xList[i] + 1, xList[i + 1] do
                    pixels[x] = colors[row]
                end
            end
        end
        return pixels
    end
    for y = 0, 67 do
        local pixels = raster((y + 0.5) * 100 / 68)
        local x = 1
        while x <= 82 do
            if not pixels[x] then
                x += 1
                continue
            end
            local first = x
            local changes = { x }
            repeat
                x += 1
                if pixels[x] and pixels[x] ~= pixels[x - 1] then
                    if #changes == 9 then
                        break
                    end
                    table.insert(changes, x)
                end
            until not pixels[x]
            local row = Instance.new("Frame")
            row.BorderSizePixel = 0
            row.Size = UDim2.fromOffset(x - first, 1)
            row.Position = UDim2.fromOffset(first - 1, y)
            row.BackgroundColor3 = pixels[first]
            if #changes > 1 then
                row.BackgroundColor3 = Color3.new(1, 1, 1)
                local keys = { ColorSequenceKeypoint.new(0, pixels[first]) }
                for k = 2, #changes do
                    local at = (changes[k] - first) / (x - first)
                    table.insert(keys, ColorSequenceKeypoint.new(at - 0.001, pixels[changes[k - 1]]))
                    table.insert(keys, ColorSequenceKeypoint.new(at, pixels[changes[k]]))
                end
                table.insert(keys, ColorSequenceKeypoint.new(1, pixels[x - 1]))
                local g = Instance.new("UIGradient")
                g.Color = ColorSequence.new(keys)
                g.Parent = row
            end
            row.Parent = frame
        end
    end
    frame.Parent = parent
    return frame
end
return render
