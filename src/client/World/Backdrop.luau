--!strict
-- Fills the horizon, so the world never seems to stop. Two rows of big, simple shapes stand all
-- the way round the map. At night, a glowing band of sky and a moon stand behind them.
-- It is all built once per map from a few hundred parts that never move, so it costs very little.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Maps"))
local Road = require(Shared:WaitForChild("Road"))
local SideStreets = require(script.Parent:WaitForChild("SideStreets"))

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

type Row = { out: number, spread: number, gap: number, scale: number }
-- The far row is bigger, and fills the gaps in the near one.
local ROWS: { Row } = {
	{ out = 290, spread = 50, gap = 120, scale = 1 },
	{ out = 590, spread = 90, gap = 170, scale = 1.75 },
}
local SHAPE_REACH, STREET_REACH = 165, 40 -- half as wide as the biggest near shape, and as a side street
local PUSH, PUSHES = 45, 5 -- shapes that would cover a side street move back this far, this many times
local ENDS = 5 -- shapes round each end of the road, in each row

local SKY_SIDES = 14
local SKY_RADIUS = 1450
-- From the ground up: the top of each band, and its colour.
local SKY_BANDS = {
	{ top = 70, color = rgb(96, 102, 150) },
	{ top = 130, color = rgb(80, 87, 138) },
	{ top = 200, color = rgb(64, 71, 122) },
	{ top = 290, color = rgb(49, 56, 103) },
	{ top = 410, color = rgb(35, 41, 82) },
	{ top = 620, color = rgb(23, 27, 60) },
}
local MOON = rgb(255, 246, 214)

type Add = (
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	shape: ("Ball" | "Cylinder" | "Wedge")?,
	material: Enum.Material?
) -> BasePart

local skyParts: { BasePart } = {}
local skyOffsets: { CFrame } = {}
local skyAt = Vector3.new(math.huge, 0, 0)

-- The hills on this map, so scenery can stand on them instead of inside them.
type Hill = { x: number, y: number, z: number, radius: number }
local hills: { Hill } = {}

local Backdrop = {}

local function makeAdd(parent: Instance): Add
	return function(size, cframe, color, shape, material)
		local part: BasePart
		if shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local plain = Instance.new("Part")
			if shape then
				plain.Shape = (Enum.PartType :: any)[shape]
			end
			part = plain
		end
		part.Name = "Backdrop"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = material or Enum.Material.SmoothPlastic
		part.Color = color
		part.Size = size
		part.CFrame = cframe
		part.Parent = parent
		return part
	end
end

type Shape = (
	add: Add,
	spot: CFrame,
	scale: number,
	color: Color3,
	random: Random,
	isDark: boolean
) -> ()

local SHAPES: { [string]: Shape } = {}

-- The top of a huge ball, mostly underground, makes a smooth hill.
function SHAPES.Hills(add, spot, scale, color, random)
	local wide = random:NextNumber(330, 430) * scale
	local rise = random:NextNumber(46, 74) * scale
	local ball = spot * CFrame.new(0, rise - wide / 2, 0)
	-- The grass texture darkens its colour, so start a little lighter.
	local green = color:Lerp(WHITE, 0.14)
	add(Vector3.one * wide, ball, green, "Ball", Enum.Material.Grass)
	table.insert(hills, { x = ball.X, y = ball.Y, z = ball.Z, radius = wide / 2 })
	-- A few round trees along the top
	for _ = 1, if scale < 1.5 then 4 else 0 do
		local x = random:NextNumber(-60, 60)
		local z = random:NextNumber(-70, 10)
		local radius = wide / 2
		local y = rise - radius + math.sqrt(radius * radius - x * x - z * z)
		local size = random:NextNumber(18, 30)
		add(
			Vector3.one * size,
			spot * CFrame.new(x, y + size * 0.3, z),
			color:Lerp(BLACK, 0.18),
			"Ball",
			Enum.Material.Grass
		)
	end
end

-- A block of flats or offices, with bands of windows that light up after sunset.
function SHAPES.Towers(add, spot, scale, color, random, isDark)
	for index = -1, 1 do
		local width = random:NextNumber(46, 66)
		local height = random:NextNumber(70, 170) * (if scale > 1 then 1.55 else 1)
		local base = spot * CFrame.new(index * 74, 0, random:NextNumber(-20, 20))
		local wall = color:Lerp(if index == 0 then WHITE else BLACK, 0.1)
		add(Vector3.new(width, height, width), base * CFrame.new(0, height / 2, 0), wall)
		add(
			Vector3.new(width * 0.6, 14, width * 0.6),
			base * CFrame.new(0, height + 7, 0),
			wall:Lerp(BLACK, 0.2)
		)
		local lit = if isDark then rgb(168, 120, 66) else wall:Lerp(rgb(190, 225, 245), 0.6)
		local rows = 4
		for row = 1, rows do
			-- Some floors have gone to bed.
			if not isDark or random:NextNumber() < 0.75 then
				local share = if isDark then random:NextNumber(0.35, 0.92) else 0.9
				local y = height * (row - 0.3) / rows
				add(
					Vector3.new(width * share, height / rows * 0.32, 1),
					base * CFrame.new(0, y, -width / 2),
					lit,
					nil,
					if isDark then Enum.Material.Neon else nil
				)
			end
		end
	end
end

-- Flat-topped rock in stripes.
function SHAPES.Mesas(add, spot, scale, color, random)
	local wide = random:NextNumber(130, 210) * scale
	local level = random:NextNumber(20, 30) * scale
	for index = 0, 3 do
		local shade = color:Lerp(if index % 2 == 0 then BLACK else WHITE, 0.1)
		local across = wide * (1 - index * 0.13)
		add(
			Vector3.new(level, across, across * 0.8),
			spot * CFrame.new(0, level * (index + 0.5), 0) * UPRIGHT,
			shade,
			"Cylinder",
			Enum.Material.Sandstone
		)
	end
end

-- Sharp ridges with snow on top.
function SHAPES.Mountains(add, spot, scale, color, random)
	for index = 0, 1 do
		local high = random:NextNumber(90, 150) * scale
		local wide = random:NextNumber(150, 220) * scale
		local deep = high * 0.95
		local turn = CFrame.Angles(0, random:NextNumber(-0.5, 0.5), 0)
		local base = spot * CFrame.new((index - 0.5) * 130 * scale, 0, index * 40) * turn
		for _, side in { 0, math.pi } do
			local face = base * CFrame.Angles(0, side, 0)
			-- Wedges slope up towards +Z, so two of them back to back make a ridge.
			add(
				Vector3.new(wide, high, deep),
				face * CFrame.new(0, high / 2, -deep / 2),
				color,
				"Wedge",
				Enum.Material.Slate
			)
			local cap = 0.42
			add(
				Vector3.new(wide + 2, high * cap, deep * cap),
				face * CFrame.new(0, high * (1 - cap / 2) + 2, -deep * cap / 2 - 0.5),
				rgb(244, 249, 255),
				"Wedge"
			)
		end
	end
end

local function buildSky(add: Add, map: Maps.Map)
	table.clear(skyParts)
	table.clear(skyOffsets)
	local width = 2 * SKY_RADIUS * math.tan(math.pi / SKY_SIDES) + 8
	local function keep(part: BasePart, offset: CFrame)
		table.insert(skyParts, part)
		table.insert(skyOffsets, offset)
	end
	local low = -20
	for index, band in SKY_BANDS do
		for side = 1, SKY_SIDES do
			local offset = CFrame.Angles(0, side * math.pi * 2 / SKY_SIDES, 0)
				* CFrame.new(0, (low + band.top) / 2, -SKY_RADIUS - index)
			local size = Vector3.new(width, band.top - low, 2)
			keep(add(size, offset, band.color, nil, Enum.Material.Neon), offset)
		end
		low = band.top
	end
	-- A low, full moon to one side of the way you are heading.
	local heading = Road.getCFrame(map, Road.getLength(map) / 2).Rotation
	local moon = heading * CFrame.Angles(0, -0.42, 0) * CFrame.new(0, 215, -SKY_RADIUS + 60)
	keep(add(Vector3.one * 130, moon, MOON, "Ball", Enum.Material.Neon), moon)
	skyAt = Vector3.new(math.huge, 0, 0)
end

-- Builds the whole horizon for this map.
function Backdrop.build(map: Maps.Map, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Backdrop"
	table.clear(hills)
	local add = makeAdd(folder)
	local shape = SHAPES[map.Backdrop.Shape]
	local colors = map.Backdrop.Colors
	local random = Random.new(map.Seed)
	local isDark = map.Time ~= "Day"
	local length = Road.getLength(map)

	local function place(spot: CFrame, middle: Vector3, row: Row)
		-- Face the road.
		local flat = Vector3.new(middle.X, spot.Position.Y, middle.Z)
		local color = colors[random:NextInteger(1, #colors)]
		shape(add, CFrame.lookAt(spot.Position, flat), row.scale, color, random, isDark)
	end

	local streets = SideStreets.getSpots(map)
	local function isOverStreet(position: Vector3, scale: number): boolean
		return SideStreets.isNear(streets, position, SHAPE_REACH * scale + STREET_REACH)
	end

	for _, row in ROWS do
		for distance = 0, length, row.gap do
			for _, side in { -1, 1 } do
				local out = row.out + random:NextNumber(0, row.spread)
				local spot = Road.getCFrame(map, distance, side * out)
				-- Move back until no side street is underneath.
				for _ = 1, PUSHES do
					if not isOverStreet(spot.Position, row.scale) then
						break
					end
					out += PUSH
					spot = Road.getCFrame(map, distance, side * out)
				end
				local middle = Road.getCFrame(map, distance)
				-- On the inside of a bend this could come too close to another stretch of road.
				local _, away = Road.getNearest(map, spot.Position)
				if away > row.out * 0.8 and not isOverStreet(spot.Position, row.scale) then
					place(spot, middle.Position, row)
				end
			end
		end
		for _, finish in { 0, length } do
			local middle = Road.getCFrame(map, finish)
			local way = if finish == 0 then math.pi else 0
			for step = 0, ENDS - 1 do
				local angle = way + (step / (ENDS - 1) - 0.5) * math.pi * 0.9
				local out = row.out + random:NextNumber(0, row.spread)
				local spot = middle * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -out)
				local _, away = Road.getNearest(map, spot.Position)
				if away > row.out * 0.8 and not isOverStreet(spot.Position, row.scale) then
					place(spot, middle.Position, row)
				end
			end
		end
	end

	if map.Time == "Night" then
		buildSky(add, map)
	else
		table.clear(skyParts)
		table.clear(skyOffsets)
	end
	folder.Parent = parent
end

-- How high the ground is here: 0 on the flat, more on a hill.
function Backdrop.getHeight(position: Vector3): number
	local best = 0
	for _, hill in hills do
		local x, z = position.X - hill.x, position.Z - hill.z
		local left = hill.radius * hill.radius - x * x - z * z
		if left > 0 then
			best = math.max(best, hill.y + math.sqrt(left))
		end
	end
	return best
end

-- The night sky travels with the camera, so nobody can ever reach it.
function Backdrop.follow(eye: Vector3)
	local flat = eye * Vector3.new(1, 0, 1)
	if #skyParts == 0 or (flat - skyAt).Magnitude < 12 then
		return
	end
	skyAt = flat
	local places = table.create(#skyParts)
	for index, offset in skyOffsets do
		places[index] = offset + flat
	end
	Workspace:BulkMoveTo(skyParts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return Backdrop
