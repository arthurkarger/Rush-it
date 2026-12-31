local C = {}
function C.at(elapsed)
	local time = (16.65 + elapsed / 45) % 24
	local night = time >= 19.25 or time < 5.4
	local day = math.floor((16.65 + elapsed / 45 - 6) / 24)
	local period = math.floor(elapsed / 135)
	local rain = period % 5 == 2 or period % 9 == 6
	local aurora = night and not rain and day % 3 == 1
	return { time = time, night = night, rain = rain, aurora = aurora, lunar = night
		and (aurora or time >= 22.5 or time < 1.75) }
end
return C
