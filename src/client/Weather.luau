local L = game:GetService("Lighting")
local S = require(script.Parent.Scenery)
local Climate = require(game.ReplicatedStorage.Lake.Climate)
local V, C = Vector3.new, Color3.fromHex
local W = { inside = false }
local function create(name, parent, props)
	local obj = Instance.new(name)
	for k, v in props do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end
local at = create("Atmosphere", L, { Density = 0.32, Haze = 1.3, Glare = 0.19, Offset = 0.07 })
local color = create("ColorCorrectionEffect", L, { Contrast = 0.055, Saturation = -0.05 })
create("BloomEffect", L, { Intensity = 0.22, Size = 25, Threshold = 1.38 })
local sun = create("SunRaysEffect", L, { Intensity = 0.053, Spread = 0.67 })
local anchor = create(
	"Part",
	S.world,
	{ Size = V(49, 1, 49), CanCollide = false, CanTouch = false, CanQuery = false, Anchored = true, Transparency = 1 }
)
local function particles(texture, life, speed, size, opacity)
	return create(
		"ParticleEmitter",
		anchor,
		{
			Texture = "rbxasset://textures/particles/" .. texture .. ".dds",
			Lifetime = NumberRange.new(life),
			Rate = 0,
			Speed = NumberRange.new(speed),
			Size = NumberSequence.new(size),
			Transparency = NumberSequence.new(opacity),
			EmissionDirection = Enum.NormalId.Bottom,
			LightInfluence = 0.64,
		}
	)
end
local rain = particles("sparkles_main", 0.86, 65, 0.13, 0.31)
rain.Squash = NumberSequence.new(-2.5)
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.Color = ColorSequence.new(C("bfd3df"))
rain.Acceleration = V(12, -12, 0)
local leaves = particles("smoke_main", 9, 3, 0.39, 0.15)
leaves.Color = ColorSequence.new(C("a68341"))
leaves.RotSpeed = NumberRange.new(-120, 100)
leaves.Acceleration = V(1.3, -0.47, -0.45)
local mist = particles("smoke_main", 6, 1, 6, 0.95)
mist.Color = ColorSequence.new(C("bfced7"))
mist.EmissionDirection = Enum.NormalId.Top
local rings = {}
for i = 1, 20 do
	local r = create(
		"Part",
		S.world,
		{
			Name = "Ondas",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 1,
		}
	)
	local g = create(
		"SurfaceGui",
		r,
		{ CanvasSize = Vector2.new(120, 120), Face = Enum.NormalId.Top, LightInfluence = 0.35 }
	)
	local f = create(
		"Frame",
		g,
		{ Size = UDim2.fromScale(0.92, 0.92), Position = UDim2.fromScale(0.04, 0.04), BackgroundTransparency = 1 }
	)
	create("UICorner", f, { CornerRadius = UDim.new(1, 0) })
	local line = create("UIStroke", f, { Thickness = 2.35, Color = C("c8e8e6"), Transparency = 1 })
	rings[i] = { part = r, line = line, age = 2 }
end
local idx = 0
function W.ring(p, size)
	idx = idx % #rings + 1
	local r = rings[idx]
	r.part.Position = V(p.X, 0.115, p.Z)
	r.scale = size
	r.age = 0
end
local aurora = {}
for i = 1, 4 do
	local function node(x)
		return create("Attachment", workspace.Terrain, { Position = V(x, 104 + i * 9, -246 + i * 22) })
	end
	local a, b = node(-233), node(230)
	local beam = create(
		"Beam",
		S.world,
		{
			Attachment0 = a,
			Attachment1 = b,
			Width0 = 16 + i * 6,
			Width1 = 9 + i * 5,
			FaceCamera = true,
			Segments = 31,
			CurveSize0 = 200,
			CurveSize1 = 196,
			LightEmission = 0.88,
			Color = ColorSequence.new(C("43b496"), C("5867cf")),
			Enabled = false,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.48, 0.81),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}
	)
	aurora[i] = beam
end
local moon = create(
	"Part",
	S.world,
	{
		Name = "Enseada da Lua",
		Position = V(-12, 0.23, -145),
		Size = V(4, 0.2, 4),
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		Anchored = true,
		Transparency = 1,
	}
)
local light = create("PointLight", moon, { Range = 22, Brightness = 0, Color = C("85d9fa") })
local motes = create(
	"ParticleEmitter",
	moon,
	{
		Rate = 0,
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		LightEmission = 0.85,
		Speed = NumberRange.new(0.45, 1.8),
		Lifetime = NumberRange.new(4, 7),
		Size = NumberSequence.new(0.2),
		SpreadAngle = Vector2.new(54, 54),
		Color = ColorSequence.new(C("c8eefc")),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.31, 0.16),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}
)
local rng = Random.new()
local timer, nextWeather = 0, 0
local sky = 0
function W.update(dt, loc)
	timer += dt
	local t = workspace:GetServerTimeNow()
		- (workspace:GetAttribute("LakeStart") or workspace:GetServerTimeNow())
	if timer >= nextWeather then
		nextWeather = timer + 0.15
		local c = Climate.at(t)
		W.now = c
		sky += (if c.rain then 1 - sky else -sky) * 0.06
		W.inside = math.abs(loc.X + 20) < 11 and math.abs(loc.Z - 197) < 9 and loc.Y < 15
		local day = math.clamp(math.sin((c.time - 6) * math.pi / 12) * 3 + 0.48, 0, 1)
		local glow = math.max(0, 1 - math.abs(c.time - 17.65) / 2.2) * (1 - sky)
		local dawn = math.max(0, 1 - math.abs(c.time - 6) / 2)
		L.ClockTime = c.time
		L.Brightness = (0.88 + day * 1.65 + glow * 0.81) * (1 - 0.48 * sky)
		L.Ambient = C("38415d"):Lerp(C("817770"), day)
		L.OutdoorAmbient = C("475678"):Lerp(C("a9a294"), day):Lerp(C("878f98"), sky)
		L.ColorShift_Top = C("a2bcf5"):Lerp(C("ffddba"), day):Lerp(C("ffae64"), glow)
		at.Color = C("758eba"):Lerp(C("d5dfe1"), day):Lerp(C("ffcd88"), glow):Lerp(C("b0bfc8"), sky)
		at.Decay = C("394762"):Lerp(C("847865"), day)
		at.Density = 0.288 + 0.091 * sky + 0.045 * dawn + 0.021 * math.sin(t * 0.08)
		at.Haze = 1.38 + sky * 1.62 + dawn
		at.Glare = 0.1 + glow * 0.33
		color.TintColor = C("b4ccff"):Lerp(C("fff5e4"), day):Lerp(C("b3cce8"), dawn):Lerp(C("d3e3ef"), sky)
		sun.Intensity = if S.quality >= 2 then (0.033 + 0.063 * glow) * (1 - sky) else 0
		workspace.GlobalWind = V(9 + 3 * math.sin(timer) + sky * 12, 0, 3.5)
		anchor.Position = loc + V(0, 22, 0)
		rain.Rate = if W.inside then 0 else sky * S.quality * 83
		leaves.Rate = if W.inside or loc.Y < 1 then 0 else S.quality * 0.46
		mist.Rate = if W.inside then 0 else sky * 1.4
		local magical = c.lunar and (moon.Position - loc).Magnitude < 152
		light.Brightness = if magical then 2.1 + math.sin(t * 1.7) * 0.6 else 0
		motes.Rate = if magical then 2.3 * S.quality else 0
		if magical and rng:NextNumber() < 0.08 then
			W.ring(moon.Position, 7)
		end
		S.wet(c.rain)
		for i, b in aurora do
			b.Enabled = c.aurora and S.quality >= 2
			b.CurveSize0 = 130 + 68 * math.sin(t * 0.19 + i * 0.42)
			b.CurveSize1 = 168 + 68 * math.cos(t * 0.21 + i * 0.28)
		end
		if not W.inside and c.rain then
			for i = 1, S.quality do
				local p = loc + V(rng:NextNumber(-24, 24), 0, rng:NextNumber(-24, 24))
				if require(game.ReplicatedStorage.Lake.Lake).height(p.X, -p.Z) < -1 then
					W.ring(p, 1.1)
				end
			end
		end
	end
	for _, r in rings do
		if r.age < 1 then
			r.age = math.min(1, r.age + dt)
			local w = (0.1 + r.age) * r.scale
			r.part.Size = V(w, 0.015, w)
			r.line.Transparency = 0.39 + 0.61 * r.age
		end
	end
	S.wind(timer, loc)
end
return W
