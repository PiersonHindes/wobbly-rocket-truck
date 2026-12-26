--!strict
-- The light for each time of day, and the few real lamps that follow you at night.
-- Most of the glow at night is only bright paint, which costs phones nothing.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Types =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Maps"):WaitForChild("Types"))

type Look = Types.Lighting & {
	Bloom: number,
	BloomFrom: number,
	Rays: number,
	SunColor: Color3,
	Fog: Color3,
	Haze: number,
}

local rgb = Color3.fromRGB
local STREET_LIGHTS = 14 -- real lights on at once
local LIGHT_REACH = 185 -- a real light fades in from this far away, so none ever pops on
local LAMP_BRIGHTNESS = 0.75
local LAMP_COLOR = rgb(255, 214, 150)
local MOVE_SECONDS = 0.05

local NIGHT_HAZE = rgb(74, 82, 134)

local lights: { { spot: Attachment, light: PointLight } } = {}
local lastMoved = 0
local clouds: Clouds? = nil
local atmosphere: Atmosphere? = nil

local latestMap: Types.Map? = nil
local isIndoors = false

local Mood = {}

-- Rain turns the sky grey and hides the sun, but it stays light enough to see everything.
local function dull(look: any, time: Types.Time)
	look.SunColor = rgb(0, 0, 0)
	look.Rays = 0
	look.Bloom *= 0.6
	look.Saturation -= 0.22
	look.Tint = look.Tint:Lerp(rgb(214, 224, 240), 0.7)
	if time == "Night" then
		look.Brightness = 1.5
		look.Fog = rgb(66, 72, 96)
	else
		look.Brightness *= 0.4
		look.HazeColor = look.HazeColor:Lerp(rgb(146, 154, 166), 0.9)
		look.HazeDensity += 0.16
		look.Haze = 3.2
	end
end

local function getLook(map: Types.Map): Look
	local look = table.clone(map.Lighting) :: any
	look.Bloom, look.BloomFrom, look.Rays = 0.35, 1.6, 0.05
	look.SunColor = rgb(0, 0, 0)
	look.Fog, look.Haze = NIGHT_HAZE, 1.2
	if map.Time == "Sunset" then
		look.ClockTime = 17.6
		look.Latitude = 12
		look.Brightness = 3.4
		look.Ambient = rgb(158, 126, 146)
		look.OutdoorAmbient = rgb(196, 158, 168)
		look.HazeColor = rgb(255, 190, 160)
		look.HazeDensity = 0.34
		look.Tint = rgb(255, 240, 228)
		look.Saturation = 0.1
		look.Contrast = 0.08
		look.Bloom, look.BloomFrom, look.Rays = 0.4, 1.6, 0.14
		look.SunColor = rgb(110, 55, 20)
	elseif map.Time == "Night" then
		-- Bright moonlight: blue, but light enough to see everything.
		look.ClockTime = 21.5
		look.Latitude = 25
		look.Brightness = 1.9
		look.Ambient = rgb(98, 106, 152)
		look.OutdoorAmbient = rgb(116, 126, 182)
		look.HazeColor = NIGHT_HAZE
		look.HazeDensity = 0
		look.Tint = rgb(236, 238, 255)
		look.Saturation = 0
		look.Contrast = 0.05
		look.Bloom, look.BloomFrom, look.Rays = 0.5, 1.35, 0
		look.SunColor = rgb(24, 34, 66)
	end
	if map.IsRaining then
		dull(look, map.Time)
	end
	return look
end

local function getEffect(className: string): any
	local name = `Map{className}`
	local effect = Lighting:FindFirstChild(name)
	if effect then
		return effect
	end
	local created = Instance.new(className :: any) :: Instance
	created.Name = name
	created.Parent = Lighting
	return created
end

-- Even, bright light for the lobby's garage, whatever time it is outside.
local function getIndoorLook(map: Types.Map): Look
	local look = table.clone(map.Lighting) :: any
	look.ClockTime = 10.2
	look.Latitude = 28
	look.Brightness = 1.6
	look.Ambient = rgb(104, 103, 113)
	look.OutdoorAmbient = rgb(104, 103, 113)
	look.HazeColor = rgb(230, 226, 218)
	look.HazeDensity = 0
	look.Tint = rgb(255, 250, 242)
	look.Saturation = 0.08
	look.Contrast = 0.05
	look.Bloom, look.BloomFrom, look.Rays = 0.2, 2.2, 0
	look.SunColor = rgb(0, 0, 0)
	look.Fog, look.Haze = NIGHT_HAZE, 1.2
	return look
end

local function apply(map: Types.Map)
	local look = if isIndoors then getIndoorLook(map) else getLook(map)
	Lighting.ClockTime = look.ClockTime
	Lighting.GeographicLatitude = look.Latitude
	Lighting.Brightness = look.Brightness
	Lighting.Ambient = look.Ambient
	Lighting.OutdoorAmbient = look.OutdoorAmbient
	Lighting.ColorShift_Top = look.SunColor
	Lighting.EnvironmentSpecularScale = 0.15 -- a hint of shine without glaring roads
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3

	-- The place comes with its own effects, which would double up with these.
	for _, effect in Lighting:GetChildren() do
		if effect:IsA("PostEffect") and not string.find(effect.Name, "^Map") then
			effect.Enabled = false
		end
	end

	local haze = atmosphere or (getEffect("Atmosphere") :: Atmosphere)
	haze.Color = look.HazeColor
	haze.Decay = look.HazeColor
	haze.Density = look.HazeDensity
	haze.Haze = look.Haze
	local isLowSun = map.Time == "Sunset" and not map.IsRaining and not isIndoors
	haze.Glare = if isLowSun then 0.35 else 0
	-- After dark Roblox's own haze turns black, so plain blue fog takes over.
	local isNight = map.Time == "Night" and not isIndoors
	haze.Parent = if isNight then nil else Lighting
	atmosphere = haze
	Lighting.FogColor = look.Fog
	Lighting.FogStart = if isNight then 220 else 0
	Lighting.FogEnd = if isNight then 1900 else 100000

	-- A lid of grey cloud. At night the painted sky covers it anyway.
	if clouds then
		clouds:Destroy()
		clouds = nil
	end
	if map.IsRaining and not isNight and not isIndoors then
		local lid = Instance.new("Clouds")
		lid.Cover = 1
		lid.Density = 0.9
		lid.Color = rgb(120, 126, 138)
		lid.Parent = Workspace.Terrain
		clouds = lid
	end

	local color = getEffect("ColorCorrectionEffect") :: ColorCorrectionEffect
	color.TintColor = look.Tint
	color.Saturation = look.Saturation
	color.Contrast = look.Contrast

	local bloom = getEffect("BloomEffect") :: BloomEffect
	bloom.Intensity = look.Bloom
	bloom.Threshold = look.BloomFrom
	bloom.Size = 26

	local rays = getEffect("SunRaysEffect") :: SunRaysEffect
	rays.Intensity = look.Rays
	rays.Spread = 0.7
end

function Mood.set(map: Types.Map)
	latestMap = map
	apply(map)
end

-- The lobby has its own light. The map's comes back when you leave.
function Mood.setIndoors(indoors: boolean)
	isIndoors = indoors
	if latestMap then
		apply(latestMap)
	end
end

function Mood.isIndoors(): boolean
	return isIndoors
end

-- Moves the real lights to the street lamps nearest this spot. Lamps is every lamp in view.
function Mood.lightStreet(isDark: boolean, lamps: { Vector3 }, near: Vector3)
	if os.clock() - lastMoved < MOVE_SECONDS then
		return
	end
	lastMoved = os.clock()
	if not isDark then
		for _, slot in lights do
			slot.light.Enabled = false
		end
		return
	end
	while #lights < STREET_LIGHTS do
		local spot = Instance.new("Attachment")
		spot.Name = "StreetLight"
		local light = Instance.new("PointLight")
		light.Color = LAMP_COLOR
		light.Range = 40
		light.Brightness = 0
		light.Shadows = false
		light.Parent = spot
		spot.Parent = Workspace.Terrain
		table.insert(lights, { spot = spot, light = light })
	end
	local nearest = table.clone(lamps)
	table.sort(nearest, function(a, b)
		return (a - near).Magnitude < (b - near).Magnitude
	end)
	for index, slot in lights do
		local lamp = nearest[index]
		local share = if lamp then 1 - (lamp - near).Magnitude / LIGHT_REACH else 0
		slot.light.Enabled = share > 0
		if lamp and share > 0 then
			slot.spot.WorldPosition = lamp
			slot.light.Brightness = LAMP_BRIGHTNESS * math.min(1, share * 1.8)
		end
	end
end

-- Headlights for one vehicle, shining forwards. They only come on after sunset.
function Mood.addHeadlights(part: BasePart, ahead: number, isDark: boolean)
	if not isDark then
		return
	end
	local spot = Instance.new("Attachment")
	spot.Name = "HeadlightSpot"
	spot.CFrame = CFrame.new(0, 3, -ahead) * CFrame.Angles(-0.12, 0, 0)
	spot.Parent = part
	local beam = Instance.new("SpotLight")
	beam.Color = rgb(255, 240, 205)
	beam.Face = Enum.NormalId.Front
	beam.Angle = 75
	beam.Range = 60
	beam.Brightness = 1.2
	beam.Shadows = false
	beam.Parent = spot
end

return Mood
