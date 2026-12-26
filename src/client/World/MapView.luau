--!strict
-- Draws the road, finish line, scenery and light for the current map, on this device only.
-- The server names the map; everything here comes from its description in src/shared/Maps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingKinds = require(Shared:WaitForChild("BuildingKinds"))
local Maps = require(Shared:WaitForChild("Maps"))
local Backdrop = require(script.Parent:WaitForChild("Backdrop"))
local Garage = require(script.Parent:WaitForChild("Garage"))
local Mood = require(script.Parent:WaitForChild("Mood"))
local Props = require(script.Parent:WaitForChild("Props"))
local Road = require(Shared:WaitForChild("Road"))
local SideStreets = require(script.Parent:WaitForChild("SideStreets"))
local TruckPath = require(Shared:WaitForChild("TruckPath"))
local Types = require(Shared.Maps:WaitForChild("Types"))

local BEND_STEP = 10 -- bends are made of flat slabs this long
local ROAD_BEFORE, ROAD_AFTER = 30, 70 -- the road carries on past both ends
local DASH_GAP = 20
local DASH = Vector3.new(0.8, 0.1, 8)
local TILE = 4 -- squares on the finish line
-- Only the stretch of road around the camera is drawn, so long maps stay smooth on a phone.
local CHUNK = 120 -- studs of road built at a time
local SIDE_STREET_GAP = 22 -- other scenery leaves this much room beside a side street
local MOVING_DISTANCE = 420 -- moving scenery further away than this keeps still
local SEE_BEHIND, SEE_AHEAD = 260, 1000
local BUILD_SECONDS = 0.0025 -- time spent on new scenery each frame, so nothing ever stutters
local HURRY_SECONDS = 0.02 -- and when something close by is still missing
local HURRY_DISTANCE = 450
local JOIN_AHEAD = 170 -- where someone who joins a race starts, ahead of the truck (see World.luau)

-- A wet road is darker and shines.
local WET_COLOR, WET_DARKER, WET_SHINE = Color3.fromRGB(34, 32, 32), 0.6, 0.16

local HILL_CORNERS = {
	Vector3.new(11, 0, 11),
	Vector3.new(11, 0, -11),
	Vector3.new(-11, 0, 11),
	Vector3.new(-11, 0, -11),
}

type Chunk = {
	folder: Folder,
	tall: { Props.Tall },
	lamps: { Vector3 },
	movers: { Props.Mover },
}

local folder: Folder? = nil
local shownMap: Maps.Map? = nil
local chunks: { [number]: Chunk } = {}
local snowCloud: Part? = nil
-- The chunk being built, a little each frame.
local builder: thread? = nil
local isUrgent = false
local buildUntil = 0 -- when to stop for this frame
local tallProps: { Props.Tall } = {}
local lamps: { Vector3 } = {}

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
	finish: number,
	shine: number?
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
		paint(parent, name, size, cframe, color).Reflectance = shine or 0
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
	BuildingKinds.write(banner, Enum.NormalId.Back, "FINISH", Color3.fromRGB(255, 214, 80))
end

local function getRoadColor(map: Maps.Map): Color3
	local color = map.Road.Color
	return if map.IsRaining then color:Lerp(WET_COLOR, WET_DARKER) else color
end

local function paintRoad(map: Maps.Map, parent: Instance, from: number, to: number)
	local road = map.Road
	local shine = if map.IsRaining then WET_SHINE else 0
	paintStrip(map, parent, "Road", 0, road.Width, 0.1, getRoadColor(map), from, to, shine)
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

-- Answers for this map, because every tree beside a side street asks again.
local roomAnswers: { [string]: boolean } = {}

-- Whether a side street has the space to run its whole length without meeting the road again.
local function hasRoom(map: Maps.Map, distance: number, side: number, length: number): boolean
	local key = `{distance} {side}`
	local known = roomAnswers[key]
	if known ~= nil then
		return known
	end
	local answer = true
	local edge = map.Road.Width / 2 + map.Road.PavementWidth
	for out = edge + 40, edge + length + 40, 40 do
		local _, away = Road.getNearest(map, Road.getCFrame(map, distance, side * out).Position)
		if away < math.min(out - 14, 110) then
			answer = false
			break
		end
	end
	roomAnswers[key] = answer
	return answer
end

local function isBySideStreet(map: Maps.Map, distance: number, side: number): boolean
	for _, rule in map.Scenery do
		if rule.Length then
			local index = math.round((distance - (rule.Offset or 0)) / rule.Every)
			local middle = (rule.Offset or 0) + index * rule.Every
			local isNear = math.abs(distance - middle) < SIDE_STREET_GAP
			if isNear and index >= 0 and SideStreets.isOnSide(rule, index, side) then
				return hasRoom(map, middle, side, rule.Length)
			end
		end
	end
	return false
end

local function placeProp(
	map: Maps.Map,
	parent: Instance,
	chunk: Chunk,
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
	if rule.Length then
		if not hasRoom(map, distance, side, rule.Length) then
			return
		end
	elseif rule.Out > 0 and isBySideStreet(map, distance, side) then
		return
	end
	-- Turn to face the road.
	local facing = spot * CFrame.Angles(0, side * math.pi / 2, 0)
	if not rule.Length then
		-- On a slope, sit as low as the lowest corner, so nothing hangs in the air.
		local ground = Backdrop.getHeight(spot.Position)
		if ground > 0 then
			for _, corner in HILL_CORNERS do
				ground = math.min(ground, Backdrop.getHeight(spot * corner))
			end
		end
		facing += Vector3.new(0, ground, 0)
	end
	local prop = Props.build(rule.Prop, facing, {
		scale = if rule.Scale then random:NextNumber(rule.Scale.Min, rule.Scale.Max) else 1,
		color = if rule.Colors then rule.Colors[random:NextInteger(1, #rule.Colors)] else nil,
		random = random,
		isDark = map.Time ~= "Day",
		road = getRoadColor(map),
		line = map.Road.LineColor,
	}, parent, chunk.lamps, chunk.movers)
	if prop and not rule.Length then
		table.insert(chunk.tall, prop)
	end
end

-- Waits for the next frame if this one has had enough scenery.
local function rest()
	if os.clock() > buildUntil then
		coroutine.yield()
	end
end

local function placeScenery(map: Maps.Map, parent: Instance, chunk: Chunk, from: number, to: number)
	for ruleIndex, rule in map.Scenery do
		local first = rule.Offset or 0
		local start = math.max(0, math.ceil((from - first) / rule.Every))
		for index = start, math.floor((to - 0.01 - first) / rule.Every) do
			local distance = first + index * rule.Every
			-- The same every time, so friends see the same trees.
			local random = Random.new(ruleIndex * 10007 + index)
			for _, side in { -1, 1 } do
				if SideStreets.isOnSide(rule, index, side) then
					placeProp(map, parent, chunk, rule, random, distance, side)
					rest()
				end
			end
		end
	end
end

type Air = {
	color: Color3,
	size: number,
	rate: number,
	speed: NumberRange,
	life: NumberRange,
	glow: number,
	stretch: number?, -- pulls each one out into a streak along the way it falls
	fade: number?, -- how see-through each one is
}

local AIR: { [string]: Air } = {
	Snow = {
		color = Color3.new(1, 1, 1),
		size = 0.9,
		rate = 60,
		speed = NumberRange.new(14, 20),
		life = NumberRange.new(3, 4),
		glow = 0,
	},
	Rain = {
		color = Color3.fromRGB(214, 228, 245),
		size = 1.4,
		rate = 600,
		speed = NumberRange.new(105, 125),
		life = NumberRange.new(0.65, 0.8),
		glow = 0,
		stretch = 3,
		fade = 0.15,
	},
	Leaves = {
		color = Color3.fromRGB(235, 160, 70),
		size = 0.8,
		rate = 12,
		speed = NumberRange.new(5, 9),
		life = NumberRange.new(4, 6),
		glow = 0,
	},
	Fireflies = {
		color = Color3.fromRGB(235, 255, 130),
		size = 0.55,
		rate = 16,
		speed = NumberRange.new(1, 4),
		life = NumberRange.new(3, 5),
		glow = 1,
	},
}

-- Whether what is in the air tonight is fireflies.
local function hasFireflies(map: Maps.Map): boolean
	return map.Time == "Night" and map.Weather ~= "Snow" and not map.IsRaining
end

-- Rain, snow, leaves or fireflies float around the camera, so a few look like a whole sky full.
local function setWeather(map: Maps.Map)
	if snowCloud then
		snowCloud:Destroy()
		snowCloud = nil
	end
	local name: string? = map.Weather
	if map.IsRaining then
		name = "Rain"
	elseif hasFireflies(map) then
		name = "Fireflies"
	end
	local air = if name then AIR[name] else nil
	if not air then
		return
	end
	local cloud = Instance.new("Part")
	cloud.Name = "AirCloud"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanTouch = false
	cloud.CanQuery = false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(130, 1, 130)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(air.color)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Rate = air.rate
	emitter.Lifetime = air.life
	emitter.Speed = air.speed
	emitter.SpreadAngle = if air.glow > 0 then Vector2.new(80, 80) else Vector2.new(15, 15)
	emitter.Size = NumberSequence.new(air.size)
	emitter.Transparency = NumberSequence.new(air.fade or 0.15)
	if air.stretch then
		emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
		emitter.Squash = NumberSequence.new(-air.stretch) -- below 0 is longer and thinner
		emitter.SpreadAngle = Vector2.new(3, 3)
	end
	emitter.LightEmission = air.glow
	emitter.LightInfluence = 0.3 * (1 - air.glow)
	emitter.Parent = cloud
	cloud.Parent = Workspace
	snowCloud = cloud
end

-- Collects the tall scenery from every chunk that is up, for the camera.
local function listTallProps()
	table.clear(tallProps)
	table.clear(lamps)
	for _, chunk in chunks do
		table.move(chunk.lamps, 1, #chunk.lamps, #lamps + 1, lamps)
		table.move(chunk.tall, 1, #chunk.tall, #tallProps + 1, tallProps)
	end
end

local function buildChunk(map: Maps.Map, parent: Instance, index: number)
	local from = index * CHUNK
	local to = math.min(from + CHUNK, Road.getLength(map) + ROAD_AFTER)
	local created = Instance.new("Folder")
	created.Name = `Chunk{index}`
	local chunk: Chunk = { folder = created, tall = {}, lamps = {}, movers = {} }
	paintRoad(map, created, math.max(from, -ROAD_BEFORE), to)
	placeScenery(map, created, chunk, from, to)
	created.Parent = parent
	chunks[index] = chunk
end

-- Works on one missing chunk at a time, nearest first, and drops any that are far away.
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
	if hasChanged then
		listTallProps()
	end
	if builder then
		return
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
		local index = best
		isUrgent = math.abs((index + 0.5) * CHUNK - at) < HURRY_DISTANCE
		builder = coroutine.create(function()
			buildChunk(map, parent, index)
			listTallProps()
		end)
	end
end

-- Carries on with the chunk being built, for a moment.
local function build()
	buildUntil = os.clock() + (if isUrgent then HURRY_SECONDS else BUILD_SECONDS)
	local current = builder
	if current then
		local ok, problem = coroutine.resume(current)
		if not ok then
			warn(`[MapView] Could not draw part of the map: {problem}`)
		end
		if coroutine.status(current) == "dead" then
			builder = nil
		end
	end
end

local function show(map: Maps.Map)
	if folder then
		folder:Destroy()
	end
	builder = nil
	table.clear(chunks)
	table.clear(roomAnswers)
	table.clear(tallProps)
	local created = Instance.new("Folder")
	created.Name = "Map"
	created:SetAttribute("Id", map.Id)
	folder = created
	shownMap = map
	Mood.set(map)
	setWeather(map)
	Backdrop.build(map, created)
	created.Parent = Workspace
end

-- Turns turbines, bobs balloons and so on, all in one go because that is much cheaper.
local function moveScenery(near: Vector3)
	local now = Workspace:GetServerTimeNow() % 10000
	local parts: { BasePart } = {}
	local places: { CFrame } = {}
	for _, chunk in chunks do
		for _, mover in chunk.movers do
			if (mover.base.Position - near).Magnitude < MOVING_DISTANCE then
				local base = mover.base * mover.motion(now)
				for index, part in mover.parts do
					table.insert(parts, part)
					table.insert(places, base * mover.offsets[index])
				end
			end
		end
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Where to draw the map from. That is the camera, except in the garage: then it is the spot where you
-- will start, so everything is ready before you leave.
function MapView.getViewpoint(camera: Camera): Vector3
	local map = shownMap
	if not map or not Garage.contains(camera.CFrame.Position) then
		return camera.CFrame.Position
	end
	local truck = Workspace:FindFirstChild("Truck")
	local driven = if truck then TruckPath.getDistance(truck) else 0
	local start = if driven > 0 then map.StartAt + driven + JOIN_AHEAD else 0
	return Road.getCFrame(map, math.min(start, map.FinishAt)).Position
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
			local at = Road.getNearest(shownMap, MapView.getViewpoint(camera))
			updateChunks(shownMap, folder, at)
			build()
			Backdrop.follow(camera.CFrame.Position)
			moveScenery(camera.CFrame.Position)
			Mood.lightStreet(shownMap.Time ~= "Day", lamps, camera.Focus.Position)
		end
		if snowCloud and camera then
			-- Fireflies stay low, and everything else falls from above.
			local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1) * 60
			local spot = camera.CFrame.Position + look
			local isLow = shownMap ~= nil and hasFireflies(shownMap)
			-- No snow or rain in the garage
			local emitter = snowCloud:FindFirstChildOfClass("ParticleEmitter")
			if emitter then
				emitter.Enabled = not Mood.isIndoors()
			end
			snowCloud.Position = Vector3.new(spot.X, if isLow then 12 else spot.Y + 14, spot.Z)
		end
	end)
	status:GetAttributeChangedSignal("Map"):Connect(update)
	task.spawn(update)
end

return MapView
