-- Optional owner-approved 40 second recording. Default uses only built-in Roblox sounds.
local SoundService = game:GetService("SoundService")
local lake = require(game.ReplicatedStorage.Lake.Lake)
local audio = {}
local bank = script:GetAttribute("RecordingId")
local cues = {
	Water = { 0, 7.9 },
	Bird = { 8, 15.9 },
	Night = { 16, 23.9 },
	Rain = { 24, 31.9 },
	Flight = { 32, 33.95 },
	Wait = { 34, 35.97 },
	Reel = { 36, 37.96 },
	Catch = { 38, 39.97 },
}
local list = {}
local function sound(k, file, speed, loop, volume)
	local a = Instance.new("Sound")
	a.Name = k
	a.PlaybackSpeed = speed
	a.Looped = loop
	a.Volume = volume or 0
	if bank and cues[k] then
		a.SoundId = "rbxassetid://" .. bank
		a.PlaybackRegionsEnabled = true
		a.PlaybackSpeed = 1
		a.PlaybackRegion = NumberRange.new(table.unpack(cues[k]))
		a.LoopRegion = a.PlaybackRegion
	else
		a.SoundId = "rbxasset://sounds/" .. file .. ".mp3"
	end
	a.Parent = SoundService
	list[k] = a
	if loop then
		a:Play()
	end
	return a
end
sound("Wind", "action_falling", 0.62, true)
sound("Water", "action_swim", 0.42, true)
sound("Rain", "action_falling", 1.9, true)
sound("Bird", "action_swim", 2.68, bank ~= nil, 0.021)
sound("Night", "action_swim", 3.35, bank ~= nil, 0.014)
sound("Flight", "action_get_up", 1.42, false, 0.18)
sound("Wait", "impact_water", 1.76, false, 0.24)
sound("Bite", "impact_water", 1.33, false, 0.38)
sound("Reel", "action_footsteps_plastic", 2.17, true)
sound("Strain", "action_get_up", 0.54, false, 0.086)
sound("Catch", "impact_water", 0.84, false, 0.4)
sound("Stone", "action_footsteps_plastic", 1.28, true)
sound("Soil", "action_footsteps_plastic", 0.77, true)
sound("Wood", "action_footsteps_plastic", 0.96, true)
local group = Instance.new("SoundGroup")
group.Name = "Bosque"
group.Parent = SoundService
local filter = Instance.new("EqualizerSoundEffect")
filter.Parent = group
for _, key in { "Water", "Wind", "Rain", "Bird", "Night" } do
	list[key].SoundGroup = group
end
for _, key in { "Bird", "Night", "Reel", "Rain" } do
	if not bank then
		local eq = Instance.new("EqualizerSoundEffect")
		eq.LowGain = -62
		eq.MidGain = -28
		eq.HighGain = 2
		eq.Parent = list[key]
	end
end
local echo = Instance.new("EchoSoundEffect")
echo.Delay = 0.23
echo.WetLevel = -12
echo.Feedback = 0.32
echo.Parent = list.Catch
function audio.play(name)
	local a = list[name]
	if a and not a.Looped then
		a:Play()
	end
end
local nextBird = 0
function audio.update(weather, root, f, pressed)
	local w = weather.now
	if not w then
		return
	end
	local p = root.Position
	local intensity = math.clamp(1 - lake.shore(p.X, -p.Z) / 45, 0, 1)
	filter.HighGain = if weather.inside then -26 else -2
	group.Volume = if weather.inside then 0.45 else 1
	list.Wind.Volume = if w.rain then 0.11 else 0.045
	list.Water.Volume = 0.018 + 0.067 * intensity
	list.Rain.Volume = if w.rain then 0.175 else 0
	list.Reel.Volume = if f.phase == "Fight" and pressed then 0.13 else 0
	if bank then
		list.Bird.Volume = if not w.night then 0.11 else 0
		list.Night.Volume = if w.night then 0.09 else 0
	elseif time() > nextBird then
		audio.play(if w.night then "Night" else "Bird")
		nextBird = time() + math.random(9, 18)
	end
	local humanoid = root.Parent:FindFirstChildOfClass("Humanoid")
	local moving = humanoid
		and humanoid.MoveDirection.Magnitude > 0.05
		and humanoid.FloorMaterial ~= Enum.Material.Air
	local base = root:FindFirstChild("Running")
	if base and base:IsA("Sound") then
		base.Volume = 0
	end
	local k = if weather.inside or math.abs(p.X) < 5 and p.Z > 136 and p.Z < 191
		then "Wood"
		elseif humanoid and humanoid.FloorMaterial == Enum.Material.Rock then "Stone"
		else "Soil"
	for _, key in { "Wood", "Soil", "Stone" } do
		list[key].Volume = if moving and k == key then 0.135 else 0
	end
end
return audio
