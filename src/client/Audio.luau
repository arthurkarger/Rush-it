local sound = game:GetService("SoundService")
local score = require(game.ReplicatedStorage.Disco.Score)
local A = { muted = false }
local fade = game:GetService("TweenService")
local fading = {}
local pool = {}
local function make(id)
	local s = Instance.new("Sound")
	s.Name = "Disco"
	s.SoundId = id
	s.Parent = sound
	return s
end
for _, f in ipairs({
	"volume_slider.ogg",
	"action_jump_land.mp3",
	"action_footsteps_plastic.mp3",
	"action_jump.mp3",
	"action_get_up.mp3",
}) do
	local list = {}
	for i = 1, 4 do
		list[i] = make("rbxasset://sounds/" .. f)
	end
	table.insert(pool, list)
end
local idx = { 0, 0, 0, 0, 0 }
local function hit(i, rate, v)
	if A.muted then
		return
	end
	idx[i] = idx[i] % 4 + 1
	local s = pool[i][idx[i]]
	if fading[s] then
		fading[s]:Cancel()
		fading[s] = nil
	end
	s:Stop()
	s.PlaybackSpeed = rate
	s.Volume = v
	s:Play()
	if i == 1 then
		local envelope = fade:Create(
			s,
			TweenInfo.new(rate < 0.65 and 0.39 or 0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Volume = 0 }
		)
		fading[s] = envelope
		envelope:Play()
	end
end
function A.stop()
	for _, list in ipairs(pool) do
		for _, s in ipairs(list) do
			s:Stop()
		end
	end
	A.beat = nil
end
local function key(n, v)
	hit(1, 440 * 2 ^ ((n - 69) / 12) / 391, v)
end
function A.cue(c)
	if c == "Win" then
		key(67, 0.55)
		key(71, 0.48)
		key(74, 0.44)
		hit(4, 1.45, 0.6)
	elseif c == "Out" then
		hit(5, 0.74, 0.72)
	elseif c == "Got" then
		key(79, 0.46)
		hit(2, 1.4, 0.35)
	elseif c == "Rush" then
		hit(3, 0.75, 0.42)
	else
		key(62, 0.33)
	end
end
function A.play(s, t)
	if A.muted then
		return
	end
	local k = math.floor(t * s.bpm / 30)
	if s.fake > 0 and t >= s.fake and t < s.fake + 0.49 then
		if A.beat then
			A.stop()
		end
		return
	end
	if A.beat == k then
		return
	end
	A.beat = k
	local i = s.track
	local n = score[i][k % 64 + 1]
	if k % 2 == 0 then
		hit(2, 0.67, 0.68)
		key(n[1], 0.63)
		if k % 4 == 2 then
			hit(3, 1.57, 0.42)
		end
	else
		hit(3, 2.66, 0.16)
	end
	if i == 5 then
		key(n[2] - 12, 0.34)
	elseif k % 2 == 1 or n[3] > 0 then
		key(n[2], 0.29)
	end
	if i == 4 and k % 2 == 1 then
		hit(4, 2.4, 0.24)
	end
end
return A
