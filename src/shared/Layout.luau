local Lake = require(script.Parent.Lake)
local Layout = { trees = {}, rocks = {}, grass = {}, lights = {} }
local rng = Random.new(17961)
local function r(a, b)
	return rng:NextNumber(a, b)
end
local function add(list, name, x, y, h, scale, angle)
	table.insert(list, { name = name, pos = Vector3.new(x, h, -y), size = scale, yaw = angle or r(0, 6.283) })
end
local function open(x, y)
	return not (x > -36 and x < 11 and y < -166 and y > -228) and not Lake.path(x, y)
end
for gx = -15, 15 do
	for gy = -15, 15 do
		local x, y = gx * 22 + r(-10, 10), gy * 22 + r(-10, 10)
		local h, d = Lake.height(x, y), Lake.shore(x, y)
		if d < 7 or not open(x, y) or math.abs(Lake.height(x + 5, y) - h) > 4.7 then
			continue
		end
		local grove = math.noise(x * 0.018, y * 0.018, 1.24)
		if grove + r(0, 0.75) < 0.22 or d < 28 and grove < 0.16 then
			continue
		end
		add(
			Layout.trees,
			if d < 48 and r(0, 1) < 0.48 then "Alder" else "Fir" .. rng:NextInteger(0, 2),
			x,
			y,
			h - 0.42,
			r(0.65, 1.38)
		)
	end
end
for _, p in { { -38, -200 }, { -44, -211 }, { 21, -206 }, { 29, -214 }, { 41, -188 }, { 18, -215 } } do
	add(Layout.trees, "Fir1", p[1], p[2], Lake.height(p[1], p[2]) - 0.45, 1)
end
for i = 1, 3900 do
	local x, y = r(-330, 330), r(-321, 321)
	if i <= 870 then
		x, y = r(-76, 75), r(-245, -153)
	end
	local h, d = Lake.height(x, y), Lake.shore(x, y)
	if
		d < -4
		or d > 93
		or Lake.path(x, y)
		or x > -33 and x < -7 and y > -211 and y < -186
		or math.abs(x) < 6 and y < -130 and y > -212
	then
		continue
	end
	if math.abs(Lake.height(x, y + 3) - h) > 2.2 then
		continue
	end
	local noise = math.noise(x / 18, y / 17, 3)
	if i % 12 == 0 and (math.abs(x) > 11 or y > 0) then
		add(Layout.rocks, "Karst" .. (math.floor(i / 12) % 3), x, y, h - 0.3, r(0.55, 1.85))
	elseif d < 3 then
		if noise > -0.18 then
			add(Layout.grass, "Reeds", x, y, h - 0.1, r(0.72, 1.34))
		end
	elseif noise > -0.22 then
		add(Layout.grass, if i % 6 == 0 then "Fern" else "Sedge" .. (i % 3), x, y, h - 0.12, r(0.68, 1.25))
	end
end
for i = 1, 290 do
	local a = r(0, math.pi * 2)
	local d = r(0.965, 1.04)
	local x, y = 210 * math.cos(a) * d, 179 * math.sin(a) * d
	if math.abs(x) < 9 and y < 0 then
		continue
	end
	local h = Lake.height(x, y)
	if h > -1.4 and h < 2.6 then
		add(Layout.grass, "Reeds", x, y, h - 0.16, r(0.81, 1.27))
	end
end
for _, x in { -4.45, 4.45 } do
	for _, y in { 190, 160, 140 } do
		table.insert(Layout.lights, Vector3.new(x, 6.64, y))
	end
end
for _, x in { -29.73, -23.12, -16.88, -10.27 } do
	table.insert(Layout.lights, Vector3.new(x, 9.83, 207.55))
end
table.insert(Layout.lights, Vector3.new(-24, 8.12, 195))
return Layout
