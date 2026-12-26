--!strict
-- The light for each time of day, and the few real lamps that follow you at night.
-- Most of the glow at night is only bright paint, which costs phones nothing.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Types =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Maps"):WaitForChild("Types"))

type Look = Types.Lighting & { Bloom: number, BloomFrom: number, Rays: number, SunColor: Color3 }

local rgb = Color3.fromRGB
local STREET_LIGHTS = 10 -- real lights on at once
local LAMP_COLOR = rgb(255, 214, 150)
local MOVE_SECONDS = 0.3

local lights: { { spot: Attachment, light: PointLight } } = {}
local lastMoved = 0

local Mood = {}

local function getLook(map: Types.Map): Look
	local look = table.clone(map.Lighting) :: any
	look.Bloom, look.BloomFrom, look.Rays = 0.35, 1.6, 0.05
	look.SunColor = rgb(0, 0, 0)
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
		look.ClockTime = 18.75 -- just after dark, while the sky is still deep blue
		look.Latitude = 10
		look.Brightness = 1.2
		look.Ambient = rgb(92, 102, 150)
		look.OutdoorAmbient = rgb(112, 126, 186)
		look.HazeColor = rgb(80, 92, 160)
		look.HazeDensity = 0.32
		look.Tint = rgb(220, 228, 255)
		look.Saturation = 0.22
		look.Contrast = 0.14
		look.Bloom, look.BloomFrom, look.Rays = 0.45, 1.7, 0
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

function Mood.set(map: Types.Map)
	local look = getLook(map)
	Lighting.ClockTime = look.ClockTime
	Lighting.GeographicLatitude = look.Latitude
	Lighting.Brightness = look.Brightness
	Lighting.Ambient = look.Ambient
	Lighting.OutdoorAmbient = look.OutdoorAmbient
	Lighting.ColorShift_Top = look.SunColor
	Lighting.EnvironmentSpecularScale = 0.15 -- a hint of shine without glaring roads

	-- The place comes with its own effects, which would double up with these.
	for _, effect in Lighting:GetChildren() do
		if effect:IsA("PostEffect") and not string.find(effect.Name, "^Map") then
			effect.Enabled = false
		end
	end

	local haze = getEffect("Atmosphere") :: Atmosphere
	haze.Color = look.HazeColor
	haze.Decay = look.HazeColor
	haze.Density = look.HazeDensity
	haze.Haze = 1.2
	haze.Glare = if map.Time == "Sunset" then 0.35 else 0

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
		light.Brightness = 0.6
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
		slot.light.Enabled = lamp ~= nil
		if lamp then
			slot.spot.WorldPosition = lamp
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
