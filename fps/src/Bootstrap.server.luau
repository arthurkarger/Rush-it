--!strict
-- Scaffold only: no gameplay or persistence yet.
local targetPlace = 77891325947092
if not game:GetService('RunService'):IsStudio() and game.PlaceId ~= targetPlace then
	warn('[FPS] Wrong PlaceId; bootstrap stopped')
	return
end
print('[FPS] Bootstrap ready')
