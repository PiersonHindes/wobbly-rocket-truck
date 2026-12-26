--!strict
-- Draws the road, finish line, scenery and light for the current map, on this device only.
-- The server names the map; everything here comes from its description in src/shared/Maps.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Maps"))
local Props = require(script.Parent:WaitForChild("Props"))
local Road = require(Shared:WaitForChild("Road"))
local Types = require(Shared.Maps:WaitForChild("Types"))

local BEND_STEP = 10 -- bends are made of flat slabs this long
local ROAD_BEFORE, ROAD_AFTER = 30, 70 -- the road carries on past both ends
local DASH_GAP = 20
local DASH = Vector3.new(0.8, 0.1, 8)
local TILE = 4 -- squares on the finish line
-- Only the stretch of road around the camera is drawn, so long maps stay smooth on a phone.
local CHUNK = 120 -- studs of road built at a time
local SEE_BEHIND, SEE_AHEAD = 260, 900
local HOTEL_GAP = 20 -- scenery keeps this far from Puppy Hotels

type Chunk = { folder: Folder, tall: { Props.Tall } }

local folder: Folder? = nil
local shownMap: Maps.Map? = nil
local chunks: { [number]: Chunk } = {}
local snowCloud: Part? = nil
local tallProps: { Props.Tall } = {}

local MapView = {}

-- Paint only: bulldozers drive on the flat ground underneath, so nothing can snag.
local function paint(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
	return part
end

-- A ribbon that follows the road. Straight stretches become one long slab.
local function paintStrip(
	map: Maps.Map,
	parent: Instance,
	name: string,
	sideways: number,
	width: number,
	thickness: number,
	color: Color3,
	from: number,
	finish: number
)
	local function pointAt(distance: number): Vector3
		return Road.getCFrame(map, distance, sideways).Position
	end
	while from < finish do
		local look = Road.getCFrame(map, from).LookVector
		local to = math.min(from + BEND_STEP, finish)
		while to < finish do
			local further = math.min(to + BEND_STEP, finish)
			if Road.getCFrame(map, further).LookVector:Dot(look) < 0.99999 then
				break
			end
			to = further
		end
		local a, b = pointAt(from), pointAt(to)
		-- Overlap the slabs on a bend, so no gap opens on the outside.
		local turn = look:Angle(Road.getCFrame(map, to).LookVector)
		local size = Vector3.new(width, thickness, (b - a).Magnitude + turn * width)
		local cframe = CFrame.lookAt((a + b) / 2, b) + Vector3.new(0, thickness / 2, 0)
		paint(parent, name, size, cframe, color)
		from = to
	end
end

local function paintFinish(map: Maps.Map, parent: Instance)
	local columns = map.Road.Width // TILE
	for column = 0, columns - 1 do
		for row = 0, 1 do
			local color = if (column + row) % 2 == 0
				then Color3.new(1, 1, 1)
				else Color3.new(0, 0, 0)
			local sideways = (column - (columns - 1) / 2) * TILE
			local spot = Road.getCFrame(map, map.FinishAt + 6 + row * TILE, sideways)
			paint(
				parent,
				"Finish",
				Vector3.new(TILE, 0.1, TILE),
				spot * CFrame.new(0, 0.12, 0),
				color
			)
		end
	end
end

-- Two striped posts and a banner, high enough for every truck to pass under.
local function buildFinishArch(map: Maps.Map, parent: Instance)
	local base = Road.getCFrame(map, map.FinishAt + 8)
	local reach = map.Road.Width / 2 + 3
	for _, side in { -1, 1 } do
		for level = 0, 5 do
			local color = if level % 2 == 0
				then Color3.fromRGB(235, 70, 65)
				else Color3.new(1, 1, 1)
			local spot = base * CFrame.new(side * reach, 2 + level * 4, 0)
			paint(parent, "Post", Vector3.new(2, 4, 2), spot, color)
		end
	end
	local size = Vector3.new(reach * 2 + 4, 6, 1.4)
	local banner =
		paint(parent, "Banner", size, base * CFrame.new(0, 24, 0), Color3.fromRGB(40, 42, 56))
	for column = 0, 15 do
		for row = 0, 1 do
			local width = size.X / 16
			local spot = base * CFrame.new((column - 7.5) * width, 28 + row * 1.5, 0)
			local color = if (column + row) % 2 == 0
				then Color3.new(1, 1, 1)
				else Color3.new(0, 0, 0)
			paint(parent, "Check", Vector3.new(width, 1.5, 1.4), spot, color)
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 14
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = "FINISH"
	label.TextColor3 = Color3.fromRGB(255, 214, 80)
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = banner
end

local function paintRoad(map: Maps.Map, parent: Instance, from: number, to: number)
	local road = map.Road
	paintStrip(map, parent, "Road", 0, road.Width, 0.1, road.Color, from, to)
	for _, side in { -1, 1 } do
		local pavement = side * (road.Width + road.PavementWidth) / 2
		local width = road.PavementWidth
		paintStrip(map, parent, "Pavement", pavement, width, 0.2, road.PavementColor, from, to)
		local kerb = side * (road.Width / 2 + 0.6)
		paintStrip(map, parent, "Kerb", kerb, 1.2, 0.35, road.KerbColor, from, to)
	end
	for distance = DASH_GAP / 2, to - 0.01, DASH_GAP do
		if distance >= from then
			local spot = Road.getCFrame(map, distance) * CFrame.new(0, 0.1, 0)
			paint(parent, "Dash", DASH, spot, road.LineColor)
		end
	end
	if map.FinishAt >= from and map.FinishAt < to then
		paintFinish(map, parent)
		buildFinishArch(map, parent)
	end
end

local function isByHotel(map: Maps.Map, distance: number, side: number): boolean
	for _, spot in map.Buildings do
		local isHotel = math.abs(spot.Side) > map.Road.Width / 2
		if isHotel and spot.Side * side > 0 and math.abs(spot.At - distance) < HOTEL_GAP then
			return true
		end
	end
	return false
end

local function placeProp(
	map: Maps.Map,
	parent: Instance,
	tall: { Props.Tall },
	rule: Types.SceneryRule,
	random: Random,
	distance: number,
	side: number
)
	local edge = map.Road.Width / 2 + map.Road.PavementWidth
	local out = edge + rule.Out + random:NextNumber(0, rule.Spread or 0)
	local spot = Road.getCFrame(map, distance, side * out)
	-- On the inside of a bend, this could land on another part of the road.
	local _, away = Road.getNearest(map, spot.Position)
	if distance >= 0 and distance <= Road.getLength(map) and away < out - 1 then
		return
	end
	if out < edge + 24 and isByHotel(map, distance, side) then
		return
	end
	local scale = if rule.Scale then random:NextNumber(rule.Scale.Min, rule.Scale.Max) else 1
	local color = if rule.Colors then rule.Colors[random:NextInteger(1, #rule.Colors)] else nil
	-- Turn to face the road.
	local facing = spot * CFrame.Angles(0, side * math.pi / 2, 0)
	local look = { scale = scale, color = color, random = random }
	local prop = Props.build(rule.Prop, facing, look, parent)
	if prop then
		table.insert(tall, prop)
	end
end

local function placeScenery(
	map: Maps.Map,
	parent: Instance,
	tall: { Props.Tall },
	from: number,
	to: number
)
	for ruleIndex, rule in map.Scenery do
		local first = rule.Offset or 0
		local start = math.max(0, math.ceil((from - first) / rule.Every))
		for index = start, math.floor((to - 0.01 - first) / rule.Every) do
			local distance = first + index * rule.Every
			-- The same every time, so friends see the same trees.
			local random = Random.new(ruleIndex * 10007 + index)
			local sides = rule.Sides or "Both"
			local isLeft = index % 2 == 0
			if sides ~= "Right" and (sides ~= "Alternate" or isLeft) then
				placeProp(map, parent, tall, rule, random, distance, -1)
			end
			if sides ~= "Left" and (sides ~= "Alternate" or not isLeft) then
				placeProp(map, parent, tall, rule, random, distance, 1)
			end
		end
	end
end

local function getEffect(className: string): any
	local name = `Map{className}`
	local effect = Lighting:FindFirstChild(name)
	if not effect then
		local created = Instance.new(className :: any) :: Instance
		created.Name = name
		created.Parent = Lighting
		return created
	end
	return effect
end

local function setLight(map: Maps.Map)
	local light = map.Lighting
	Lighting.ClockTime = light.ClockTime
	Lighting.GeographicLatitude = light.Latitude
	Lighting.Brightness = light.Brightness
	Lighting.Ambient = light.Ambient
	Lighting.OutdoorAmbient = light.OutdoorAmbient
	Lighting.EnvironmentSpecularScale = 0 -- stops flat roads glaring in the sun

	local haze = getEffect("Atmosphere") :: Atmosphere
	haze.Color = light.HazeColor
	haze.Decay = light.HazeColor
	haze.Density = light.HazeDensity
	haze.Haze = 1

	local color = getEffect("ColorCorrectionEffect") :: ColorCorrectionEffect
	color.TintColor = light.Tint
	color.Saturation = light.Saturation
	color.Contrast = light.Contrast
end

-- Snow falls around the camera, so a few flakes look like a whole sky full.
local function setWeather(map: Maps.Map)
	local isSnowing = map.Weather == "Snow"
	if isSnowing and not snowCloud then
		local cloud = Instance.new("Part")
		cloud.Name = "SnowCloud"
		cloud.Anchored = true
		cloud.CanCollide = false
		cloud.CanTouch = false
		cloud.CanQuery = false
		cloud.Transparency = 1
		cloud.Size = Vector3.new(130, 1, 130)
		local snow = Instance.new("ParticleEmitter")
		snow.Texture = "rbxasset://textures/particles/smoke_main.dds"
		snow.EmissionDirection = Enum.NormalId.Bottom
		snow.Rate = 60
		snow.Lifetime = NumberRange.new(3, 4)
		snow.Speed = NumberRange.new(14, 20)
		snow.SpreadAngle = Vector2.new(15, 15)
		snow.Size = NumberSequence.new(0.9)
		snow.Transparency = NumberSequence.new(0.15)
		snow.LightInfluence = 0.3
		snow.Parent = cloud
		cloud.Parent = Workspace
		snowCloud = cloud
	elseif not isSnowing and snowCloud then
		snowCloud:Destroy()
		snowCloud = nil
	end
end

-- Collects the tall scenery from every chunk that is up, for the camera.
local function listTallProps()
	table.clear(tallProps)
	for _, chunk in chunks do
		table.move(chunk.tall, 1, #chunk.tall, #tallProps + 1, tallProps)
	end
end

local function buildChunk(map: Maps.Map, parent: Instance, index: number)
	local from = index * CHUNK
	local to = math.min(from + CHUNK, Road.getLength(map) + ROAD_AFTER)
	local created = Instance.new("Folder")
	created.Name = `Chunk{index}`
	local tall: { Props.Tall } = {}
	paintRoad(map, created, math.max(from, -ROAD_BEFORE), to)
	placeScenery(map, created, tall, from, to)
	created.Parent = parent
	chunks[index] = { folder = created, tall = tall }
end

-- Builds at most one missing chunk, nearest first, and drops any that are far away.
local function updateChunks(map: Maps.Map, parent: Instance, at: number)
	local last = math.ceil((Road.getLength(map) + ROAD_AFTER) / CHUNK) - 1
	local low = math.max(-1, (at - SEE_BEHIND) // CHUNK)
	local high = math.min(last, (at + SEE_AHEAD) // CHUNK)
	local hasChanged = false
	for index, chunk in chunks do
		if index < low or index > high then
			chunk.folder:Destroy()
			chunks[index] = nil
			hasChanged = true
		end
	end
	local best: number? = nil
	for index = low, high do
		local middle = (index + 0.5) * CHUNK
		if
			not chunks[index]
			and (not best or math.abs(middle - at) < math.abs((best + 0.5) * CHUNK - at))
		then
			best = index
		end
	end
	if best then
		buildChunk(map, parent, best)
		hasChanged = true
	end
	if hasChanged then
		listTallProps()
	end
end

local function show(map: Maps.Map)
	if folder then
		folder:Destroy()
	end
	table.clear(chunks)
	table.clear(tallProps)
	local created = Instance.new("Folder")
	created.Name = "Map"
	created:SetAttribute("Id", map.Id)
	folder = created
	shownMap = map
	setLight(map)
	setWeather(map)
	created.Parent = Workspace
end

-- Scenery tall enough to hide a bulldozer, for the camera to fade.
function MapView.getTallProps(): { Props.Tall }
	return tallProps
end

function MapView.start()
	local status = ReplicatedStorage:WaitForChild("Round")
	local shownId: string? = nil
	local function update()
		local id = status:GetAttribute("Map")
		if type(id) == "string" and id ~= shownId then
			shownId = id
			show(Maps.get(id))
		end
	end
	RunService.PreRender:Connect(function()
		local camera = Workspace.CurrentCamera
		if camera and shownMap and folder then
			local at = Road.getNearest(shownMap, camera.CFrame.Position)
			updateChunks(shownMap, folder, at)
		end
		if snowCloud and camera then
			local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1) * 60
			snowCloud.Position = camera.CFrame.Position + look + Vector3.new(0, 14, 0)
		end
	end)
	status:GetAttributeChangedSignal("Map"):Connect(update)
	task.spawn(update)
end

return MapView
