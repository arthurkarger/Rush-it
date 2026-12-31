local L = {}
local sin, cos, exp = math.sin, math.cos, math.exp
function L.shore(x, y)
	local a = math.atan2(y / 179, x / 210)
	local d = (math.sqrt((x / 210) ^ 2 + (y / 179) ^ 2) - 1) * 179
	return d
		+ (8 * sin(5 * a + 0.7) + 5 * sin(9 * a - 1) + 4 * cos(13 * a + 1) + 3 * sin(x / 13 + y / 18))
			* math.min(1, math.abs(x) / 46 + math.max(0, (y + 140) / 80))
end
function L.height(x, y)
	local d = L.shore(x, y)
	local k = sin(x * 0.066 + y * 0.035) + 0.5 * cos(y * 0.124 - x * 0.049) + 0.25 * sin(x * 0.223 + y * 0.15)
	local h = math.max(
		-46,
		if d < 0
			then d * 0.35
			else 3.3 * (1 - exp(-d / 6))
				+ d * 0.083
				+ math.min(d / 21, 1) * k * 2.7
				+ math.max(0, d - 63) * (0.23 + 0.12 * k)
	)
	local t = math.clamp((25 - math.max(math.abs(x + 20), math.abs(y + 197))) / 9, 0, 1)
	return h + (4 - h) * t
end
function L.path(x, y)
	return y < -187 and math.abs(x + math.min(13, math.max(0, (-y - 194) * 0.4)) + 1.8 * sin(y * 0.17)) < 3.6
		or x > -27 and x < 1 and math.abs(y + 213 + 0.8 * sin(x * 0.6)) < 3.1
end
function L.cast(x, y, dx, dy, power)
	if type(dx) ~= "number" or type(dy) ~= "number" then
		return
	end
	local d = math.sqrt(dx ^ 2 + dy ^ 2)
	if not (d > 0.001 and d < 2) then
		return
	end
	local range = 13 + 57 * math.clamp(power / 1.45, 0, 1)
	local tx, ty = x + dx / d * range, y + dy / d * range
	if
		L.height(tx, ty) > -3.4
		or (math.abs(tx) < 5.6 and ty < -135)
		or (tx > -24 and tx < 94 and math.abs(ty + 7) < 18)
	then
		return
	end
	for i = 1, 7 do
		local f = i / 8
		if L.height(x + (tx - x) * f, y + (ty - y) * f) > 8 + 18 * 4 * f * (1 - f) then
			return
		end
	end
	return tx, ty, range
end
function L.arc(start, finish, t, range, up)
	t = math.clamp(t, 0, 1)
	return start + (finish - start) * t + up * (4 * t * (1 - t) * (range * 0.18 + 3))
end
return L
