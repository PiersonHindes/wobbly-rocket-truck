--!strict
-- Scenery made out of a few simple shapes each. Nothing here can be bumped into, so it can
-- never block a bulldozer or the truck. Props stand on Y = 0 and face -Z.
-- To add one: write a function below, then use its name in a map's Scenery list.

type Motion = (time: number) -> CFrame

type Look = {
	scale: number,
	color: Color3?,
	random: Random,
	isDark: boolean,
	road: Color3, -- for side streets
	line: Color3,
	-- Parts added after this call move together round pivot. Call it with nil to stop.
	move: (pivot: CFrame?, motion: Motion?) -> (),
}

-- Adds one part. Offset is from the prop's middle, at ground height.
type Add = (
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: ("Block" | "Ball" | "Cylinder" | "Wedge")?,
	material: Enum.Material?
) -> BasePart

local rgb = Color3.fromRGB
local at = CFrame.new
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- cylinders point along X until turned

local WOOD = rgb(134, 94, 62)
local LEAVES = Enum.Material.Grass -- soft, so trees never shine like plastic
local WHITE = rgb(248, 248, 244)
local DARK = rgb(60, 62, 70)
local SNOW = rgb(240, 246, 252)

local function pole(add: Add, height: number, width: number, x: number, z: number, color: Color3)
	add(Vector3.new(height, width, width), at(x, height / 2, z) * UPRIGHT, color, "Cylinder")
end

local Props: { [string]: (add: Add, look: Look) -> () } = {}

local WARM = rgb(240, 176, 92)
local SOFT_WARM = rgb(158, 112, 66)
local GLASS = rgb(185, 225, 242)
local UNLIT = rgb(52, 62, 96)

-- Something that shines at night and is ordinary by day.
local function glow(
	add: Add,
	look: Look,
	size: Vector3,
	offset: CFrame,
	day: Color3,
	shape: "Ball"?
)
	local material = if look.isDark then Enum.Material.Neon else Enum.Material.SmoothPlastic
	-- Big bright shapes would dazzle, so they glow more softly.
	local warm = if math.max(size.X, size.Z) > 8 then SOFT_WARM else WARM
	add(size, offset, if look.isDark then warm else day, shape, material)
end

-- Windows on houses in the distance. About two in three are lit at night.
local function window(add: Add, look: Look, size: Vector3, offset: CFrame)
	if look.isDark and look.random:NextNumber() < (if size.X > 20 then 0.62 else 0.33) then
		add(size, offset, UNLIT)
	else
		glow(add, look, size, offset, GLASS)
	end
end

-- Lets one prop be built inside another, moved to a new spot.
local function inside(add: Add, spot: CFrame): Add
	return function(size, offset, color, shape, material)
		return add(size, spot * offset, color, shape, material)
	end
end

function Props.Lamp(add, look)
	pole(add, 15, 0.7, 0, 0, DARK)
	pole(add, 1, 1.8, 0, 0, DARK)
	add(Vector3.new(0.6, 0.6, 5), at(0, 15.6, -2), DARK)
	add(Vector3.new(2.6, 0.6, 2.8), at(0, 15.5, -4.4), DARK)
	glow(add, look, Vector3.new(2, 0.5, 2.2), at(0, 15, -4.4), rgb(255, 250, 230))
end

function Props.Lantern(add, look)
	pole(add, 7, 0.6, 0, 0, WOOD)
	add(Vector3.new(0.4, 0.4, 2.4), at(0, 6.8, -1), WOOD)
	glow(add, look, Vector3.new(1.3, 1.6, 1.3), at(0, 5.6, -1.9), rgb(255, 235, 180))
	add(Vector3.new(1.7, 0.4, 1.7), at(0, 6.5, -1.9), DARK)
end

function Props.RoundTree(add, look)
	local green = look.color or rgb(92, 170, 84)
	pole(add, 7, 1.6, 0, 0, WOOD)
	add(Vector3.new(9, 9, 9), at(0, 10, 0), green, "Ball", LEAVES)
	local lighter = green:Lerp(WHITE, 0.12)
	add(Vector3.new(6.5, 6.5, 6.5), at(1.6, 14, 0.8), lighter, "Ball", LEAVES)
	add(Vector3.new(5.5, 5.5, 5.5), at(-2.8, 12, -1), green:Lerp(DARK, 0.08), "Ball", LEAVES)
end

-- Three tiers of branches. The top half of each is a second colour, for snow.
local function pine(add: Add, green: Color3, top: Color3, topMaterial: Enum.Material)
	pole(add, 4, 1.6, 0, 0, WOOD)
	for tier = 0, 2 do
		local width = 9.5 - tier * 2.4
		local y = 4 + tier * 3.6
		add(Vector3.new(1.8, width, width), at(0, y, 0) * UPRIGHT, green, "Cylinder", LEAVES)
		add(
			Vector3.new(1.6, width * 0.7, width * 0.7),
			at(0, y + 1.7, 0) * UPRIGHT,
			top,
			"Cylinder",
			topMaterial
		)
	end
	add(Vector3.new(2.4, 2.4, 2.4), at(0, 14, 0), top, "Ball", topMaterial)
end

function Props.PineTree(add, look)
	local green = look.color or rgb(70, 130, 85)
	pine(add, green, green:Lerp(WHITE, 0.1), LEAVES)
end

function Props.SnowPine(add, look)
	pine(add, look.color or rgb(70, 125, 110), SNOW, Enum.Material.Snow)
end

-- Only a few parts each, for filling the land far from the road.
function Props.FarTree(add, look)
	local green = look.color or rgb(92, 160, 80)
	pole(add, 8, 2, 0, 0, WOOD)
	add(Vector3.new(13, 13, 13), at(0, 11, 0), green, "Ball", LEAVES)
end

function Props.FarPine(add, look)
	local green = look.color or rgb(70, 125, 90)
	pole(add, 5, 2, 0, 0, WOOD)
	for tier = 0, 2 do
		local width = 13 - tier * 3.8
		add(
			Vector3.new(4.6, width, width),
			at(0, 6 + tier * 4.2, 0) * UPRIGHT,
			green:Lerp(WHITE, tier * 0.14),
			"Cylinder",
			LEAVES
		)
	end
end

function Props.FarHouse(add, look)
	local wall = look.color or WHITE
	local roof = wall:Lerp(DARK, 0.5)
	local height = look.random:NextNumber(12, 20)
	add(Vector3.new(24, height, 18), at(0, height / 2, 0), wall)
	add(Vector3.new(25, 8, 10), at(0, height + 4, -5), roof, "Wedge")
	add(Vector3.new(25, 8, 10), at(0, height + 4, 5) * CFrame.Angles(0, math.pi, 0), roof, "Wedge")
	for _, x in { -6, 6 } do
		window(add, look, Vector3.new(4.4, 4.4, 0.5), at(x, height * 0.6, -9))
	end
end

function Props.Bench(add)
	add(Vector3.new(6, 0.5, 2), at(0, 2, 0), WOOD)
	add(Vector3.new(6, 1.8, 0.4), at(0, 3.4, 1), WOOD)
	for _, x in { -2.4, 2.4 } do
		add(Vector3.new(0.5, 2, 1.8), at(x, 1, 0), DARK)
	end
end

function Props.PicketFence(add)
	add(Vector3.new(24, 0.5, 0.3), at(0, 1.2, 0), WHITE)
	add(Vector3.new(24, 0.5, 0.3), at(0, 2.4, 0), WHITE)
	for x = -10, 10, 5 do
		add(Vector3.new(1.4, 3.4, 0.4), at(x, 1.7, 0.1), WHITE)
	end
end

function Props.RailFence(add)
	add(Vector3.new(14, 0.6, 0.4), at(0, 1.4, 0), WOOD)
	add(Vector3.new(14, 0.6, 0.4), at(0, 2.9, 0), WOOD)
	add(Vector3.new(0.9, 4, 0.9), at(-6.5, 2, 0), WOOD:Lerp(DARK, 0.2))
end

function Props.ToyBlocks(add)
	add(Vector3.new(6, 6, 6), at(-3.4, 3, 0) * CFrame.Angles(0, 0.2, 0), rgb(235, 90, 80))
	add(Vector3.new(6, 6, 6), at(3.6, 3, 0.5) * CFrame.Angles(0, -0.3, 0), rgb(80, 150, 235))
	add(Vector3.new(6, 6, 6), at(0, 9, 0) * CFrame.Angles(0, 0.5, 0), rgb(250, 205, 70))
end

function Props.FlowerPatch(add, look)
	local colors = { rgb(250, 110, 120), rgb(255, 210, 80), rgb(250, 250, 250), rgb(190, 130, 240) }
	for _ = 1, 4 do
		local x, z = look.random:NextNumber(-3, 3), look.random:NextNumber(-3, 3)
		local color = colors[look.random:NextInteger(1, #colors)]
		add(Vector3.new(1.5, 1.5, 1.5), at(x, 0.7, z), color, "Ball")
	end
end

function Props.TownHouse(add, look)
	local wall = look.color or WHITE
	local roof = wall:Lerp(DARK, 0.5)
	local height = look.random:NextNumber(12, 19)
	add(Vector3.new(18, height, 14), at(0, height / 2, 0), wall)
	add(Vector3.new(18.4, 1, 14.4), at(0, 0.5, 0), wall:Lerp(DARK, 0.3))
	if look.random:NextNumber() < 0.65 then
		add(Vector3.new(19, 7, 8), at(0, height + 3.5, -4), roof, "Wedge")
		add(
			Vector3.new(19, 7, 8),
			at(0, height + 3.5, 4) * CFrame.Angles(0, math.pi, 0),
			roof,
			"Wedge"
		)
		add(Vector3.new(2, 6, 2), at(5, height + 5, 2), wall:Lerp(DARK, 0.2))
	else
		add(Vector3.new(20, 1.4, 16), at(0, height + 0.7, 0), roof)
	end
	for y = height - 4, 6, -7 do
		for _, x in { -5.5, 0, 5.5 } do
			if x ~= 0 or y > 9 then
				window(add, look, Vector3.new(3, 3.6, 0.4), at(x, y, -7.1))
			end
		end
	end
	add(Vector3.new(3.4, 6, 0.6), at(0, 3, -7), roof)
	add(Vector3.new(7, 2.4, 1.6), at(-5.4, 1.2, -9), rgb(95, 160, 85))
	add(Vector3.new(7, 2.4, 1.6), at(5.4, 1.2, -9), rgb(95, 160, 85))
end

function Props.Cloud(add)
	for index, x in { -9, 0, 9 } do
		local size = if index == 2 then 20 else 14
		add(Vector3.new(size, size, size), at(x, 110, 0), WHITE, "Ball")
	end
end

function Props.HayBale(add)
	add(Vector3.new(4.5, 5, 5), at(0, 2.5, 0), rgb(232, 196, 100), "Cylinder")
	add(Vector3.new(4.6, 3, 3), at(0, 2.5, 0), rgb(208, 170, 80), "Cylinder")
end

function Props.Sheep(add)
	add(Vector3.new(3.4, 3.4, 3.4), at(0, 3, 0.8), WHITE, "Ball")
	add(Vector3.new(3.2, 3.2, 3.2), at(0, 3, -0.8), WHITE, "Ball")
	add(Vector3.new(1.5, 1.7, 1.7), at(0, 3.8, -2.8), DARK)
	for _, x in { -0.8, 0.8 } do
		add(Vector3.new(0.6, 2, 3), at(x, 1, 0), DARK)
	end
end

function Props.CropField(add)
	add(Vector3.new(50, 0.2, 50), at(0, 0.1, 0), rgb(150, 110, 70))
	for x = -21, 21, 6 do
		add(Vector3.new(3, 2.4, 48), at(x, 1.2, 0), rgb(226, 190, 90))
	end
end

function Props.Hydrant(add)
	pole(add, 2.6, 1.4, 0, 0, rgb(230, 70, 60))
	add(Vector3.new(1.6, 1.6, 1.6), at(0, 2.7, 0), rgb(230, 70, 60), "Ball")
	add(Vector3.new(2.6, 0.8, 0.8), at(0, 1.7, 0), rgb(245, 200, 80), "Cylinder")
end

function Props.Skyscraper(add, look)
	local wall = look.color or WHITE
	local height = look.random:NextNumber(34, 82)
	local trim = wall:Lerp(DARK, 0.35)
	add(Vector3.new(30, height, 26), at(0, height / 2, 0), wall)
	add(Vector3.new(32, 9, 28), at(0, 4.5, 0), trim)
	add(Vector3.new(22, 6, 18), at(0, height + 3, 0), trim)
	add(Vector3.new(1, 12, 1), at(4, height + 11, 0), DARK)
	for y = 14, height - 5, 9 do
		window(add, look, Vector3.new(30.4, 3.6, 26.4), at(0, y, 0))
	end
	-- Pillars split each floor into separate windows.
	for x = -10, 10, 5 do
		add(Vector3.new(1.7, height - 9, 27), at(x, 9 + (height - 9) / 2, 0), wall)
	end
	for z = -8, 8, 5.3 do
		add(Vector3.new(31, height - 9, 1.7), at(0, 9 + (height - 9) / 2, z), wall)
	end
	-- A lit shop front, with a shade over it
	glow(add, look, Vector3.new(24, 4.5, 0.6), at(0, 3.6, -14), GLASS)
	add(
		Vector3.new(28, 0.5, 3),
		at(0, 7, -15) * CFrame.Angles(-0.25, 0, 0),
		look.random:NextNumber() < 0.5 and rgb(225, 90, 80) or rgb(70, 150, 200)
	)
	if look.isDark then
		add(
			Vector3.new(1.4, 1.4, 1.4),
			at(4, height + 17, 0),
			rgb(255, 60, 60),
			"Ball",
			Enum.Material.Neon
		)
	end
end

function Props.Cactus(add, look)
	local green = look.color or rgb(88, 160, 92)
	pole(add, 9, 2.2, 0, 0, green)
	add(Vector3.new(2.2, 2.2, 2.2), at(0, 9, 0), green, "Ball")
	for _, side in { -1, 1 } do
		local y = 4.6 + side * 0.8
		add(Vector3.new(3, 1.5, 1.5), at(side * 1.9, y, 0), green, "Cylinder")
		add(Vector3.new(3.6, 1.5, 1.5), at(side * 3.2, y + 1.6, 0) * UPRIGHT, green, "Cylinder")
		add(Vector3.new(1.5, 1.5, 1.5), at(side * 3.2, y + 3.4, 0), rgb(245, 120, 150), "Ball")
	end
end

function Props.Rock(add, look)
	local color = look.color or rgb(190, 130, 95)
	add(
		Vector3.new(7, 5, 6),
		at(0, 1.6, 0) * CFrame.Angles(0.3, 0.4, 0.2),
		color,
		nil,
		Enum.Material.Slate
	)
	add(
		Vector3.new(4, 3.4, 4),
		at(4, 1, 1) * CFrame.Angles(0.2, 1, 0.4),
		color:Lerp(DARK, 0.12),
		nil,
		Enum.Material.Slate
	)
end

function Props.DryBush(add)
	add(Vector3.new(3, 3, 3), at(0, 1.1, 0), rgb(190, 165, 90), "Ball")
	add(Vector3.new(2.2, 2.2, 2.2), at(1.6, 0.8, 0.6), rgb(170, 150, 85), "Ball")
end

function Props.Billboard(add)
	for _, x in { -7, 7 } do
		add(Vector3.new(1, 12, 1), at(x, 6, 0), WOOD)
	end
	add(Vector3.new(22, 10, 0.8), at(0, 15, 0), rgb(250, 240, 215))
	add(Vector3.new(20, 8, 0.4), at(0, 15, -0.5), rgb(75, 165, 200))
	-- A little rocket and a sun, instead of words.
	add(Vector3.new(9, 2.6, 2.6), at(-1, 15, -0.9) * CFrame.Angles(0, 0, 0.5), WHITE, "Cylinder")
	add(Vector3.new(2.6, 2.6, 2.6), at(3, 17.1, -0.9), rgb(230, 75, 65), "Ball")
	add(Vector3.new(3.4, 3.4, 3.4), at(-7, 17, -0.4), rgb(255, 210, 80), "Ball")
end

function Props.PowerPole(add)
	pole(add, 22, 0.9, 0, 0, WOOD)
	add(Vector3.new(0.7, 0.7, 8), at(0, 20, 0), WOOD)
	for _, z in { -3.4, 3.4 } do
		add(Vector3.new(70, 0.15, 0.15), at(35, 20.6, z), DARK)
	end
end

function Props.Mesa(add, look)
	local color = look.color or rgb(210, 125, 85)
	for layer = 0, 2 do
		local width = 84 - layer * 12
		local shade = color:Lerp(if layer % 2 == 0 then DARK else WHITE, 0.08)
		add(
			Vector3.new(16, width, width * 0.8),
			at(0, 8 + layer * 16, 0) * UPRIGHT,
			shade,
			"Cylinder",
			Enum.Material.Sandstone
		)
	end
end

function Props.Bollard(add)
	pole(add, 2.4, 1.2, 0, 0, DARK)
	add(Vector3.new(1.7, 1.2, 1.7), at(0, 2.6, 0), rgb(245, 195, 70))
end

function Props.Snowman(add)
	add(Vector3.new(5, 5, 5), at(0, 2.2, 0), SNOW, "Ball")
	add(Vector3.new(3.8, 3.8, 3.8), at(0, 5.6, 0), SNOW, "Ball")
	add(Vector3.new(2.8, 2.8, 2.8), at(0, 8.3, 0), SNOW, "Ball")
	add(Vector3.new(0.5, 0.5, 1.8), at(0, 8.3, -2), rgb(250, 140, 50))
	add(Vector3.new(3.2, 0.4, 3.2), at(0, 9.6, 0), DARK)
	add(Vector3.new(2, 1.8, 2), at(0, 10.6, 0), DARK)
	add(Vector3.new(3.2, 0.8, 3.2), at(0, 7.1, 0), rgb(225, 75, 70))
end

function Props.CrateStack(add)
	add(Vector3.new(4.5, 4.5, 4.5), at(-2.6, 2.25, 0), WOOD)
	add(Vector3.new(4.5, 4.5, 4.5), at(2.6, 2.25, 0.6), WOOD:Lerp(WHITE, 0.15))
	add(Vector3.new(4.5, 4.5, 4.5), at(-0.4, 6.75, 0.2), WOOD:Lerp(WHITE, 0.08))
end

function Props.DockWater(add)
	add(Vector3.new(80, 0.1, 66), at(0, 0.05, 0), rgb(75, 150, 190))
	add(Vector3.new(82, 0.6, 1.6), at(0, 0.3, -33), WOOD)
	-- A little tug boat
	add(Vector3.new(26, 5, 10), at(0, 2.5, 4), rgb(215, 75, 65))
	add(Vector3.new(26.6, 1, 10.6), at(0, 5.2, 4), WHITE)
	add(Vector3.new(9, 6, 7), at(-4, 8.5, 4), WHITE)
	pole(add, 13, 2.4, 4, 4, rgb(245, 190, 60))
end

-- A flat patch of different ground, so fields and yards aren't one plain colour.
function Props.Patch(add, look)
	local wide, long = look.random:NextNumber(34, 80), look.random:NextNumber(30, 66)
	local spin = CFrame.Angles(0, look.random:NextNumber(-0.5, 0.5), 0)
	add(
		Vector3.new(0.06, long, wide),
		at(0, 0.03, 0) * spin * UPRIGHT,
		look.color or rgb(110, 175, 90),
		"Cylinder"
	)
end

local function car(add: Add, look: Look, color: Color3)
	add(Vector3.new(4.4, 1.8, 9), at(0, 1.7, 0), color)
	add(Vector3.new(3.8, 1.6, 4.6), at(0, 3.3, 0.4), GLASS)
	add(Vector3.new(3.9, 0.3, 4.2), at(0, 4.2, 0.4), color)
	add(Vector3.new(4.8, 1.5, 1.7), at(0, 0.8, -2.8), DARK)
	add(Vector3.new(4.8, 1.5, 1.7), at(0, 0.8, 2.8), DARK)
	glow(add, look, Vector3.new(3.6, 0.5, 0.2), at(0, 1.9, -4.5), WHITE)
end

local CAR_COLORS = {
	rgb(235, 85, 75),
	rgb(80, 150, 230),
	rgb(250, 205, 80),
	rgb(245, 245, 240),
	rgb(95, 185, 120),
}

function Props.ParkedCar(add, look)
	car(
		inside(add, CFrame.Angles(0, math.pi / 2, 0)),
		look,
		CAR_COLORS[look.random:NextInteger(1, #CAR_COLORS)]
	)
end

-- A road that runs off to the side. It starts at the pavement and goes away along +Z.
local function sideRoad(
	add: Add,
	look: Look,
	width: number,
	length: number,
	color: Color3,
	hasLines: boolean
)
	add(Vector3.new(width, 0.1, length), at(0, 0.07, length / 2), color)
	if hasLines then
		for z = 10, length - 6, 20 do
			add(Vector3.new(0.7, 0.1, 8), at(0, 0.12, z), look.line)
		end
	end
end

function Props.TownSide(add, look)
	sideRoad(add, look, 24, 180, look.road, true)
	local colors = {
		rgb(245, 160, 130),
		rgb(250, 220, 140),
		rgb(150, 200, 230),
		rgb(180, 220, 160),
		rgb(230, 180, 220),
	}
	for z = 74, 170, 32 do
		for _, side in { -1, 1 } do
			local spot = at(side * 27, 0, z) * CFrame.Angles(0, side * math.pi / 2, 0)
			local house = table.clone(look)
			house.color = colors[look.random:NextInteger(1, #colors)]
			Props.TownHouse(inside(add, spot), house)
		end
	end
	for _, side in { -1, 1 } do
		Props.RoundTree(inside(add, at(side * 17, 0, 24)), { random = look.random } :: any)
		local spot = at(side * 14, 0, 58) * CFrame.Angles(0, side * math.pi / 2, 0)
		Props.Lamp(inside(add, spot), look)
	end
	car(inside(add, at(-7, 0, 40)), look, CAR_COLORS[look.random:NextInteger(1, #CAR_COLORS)])
end

function Props.CitySide(add, look)
	sideRoad(add, look, 34, 210, look.road, true)
	local colors =
		{ rgb(150, 170, 205), rgb(210, 170, 150), rgb(170, 195, 190), rgb(225, 205, 160) }
	for z = 100, 190, 44 do
		for _, side in { -1, 1 } do
			local spot = at(side * 36, 0, z) * CFrame.Angles(0, side * math.pi / 2, 0)
			local tower = table.clone(look)
			tower.color = colors[look.random:NextInteger(1, #colors)]
			Props.Skyscraper(inside(add, spot), tower)
		end
	end
	for index, z in { 26, 40, 70, 96 } do
		local side = if index % 2 == 0 then -1 else 1
		car(
			inside(add, at(side * 12, 0, z)),
			look,
			CAR_COLORS[look.random:NextInteger(1, #CAR_COLORS)]
		)
	end
end

-- A lane to a farm, with a barn, a grain silo, a pond and a tractor.
function Props.FarmSide(add, look)
	sideRoad(add, look, 13, 90, rgb(190, 158, 108), false)
	local red, roof = rgb(195, 70, 58), rgb(85, 70, 72)
	add(Vector3.new(34, 14, 24), at(0, 7, 108), red)
	add(Vector3.new(36, 9, 13), at(0, 18.5, 101.5), roof, "Wedge")
	add(Vector3.new(36, 9, 13), at(0, 18.5, 114.5) * CFrame.Angles(0, math.pi, 0), roof, "Wedge")
	add(Vector3.new(11, 10, 0.6), at(0, 5, 95.8), WHITE)
	window(add, look, Vector3.new(4, 4, 0.6), at(-11.5, 9, 95.8))
	window(add, look, Vector3.new(4, 4, 0.6), at(11.5, 9, 95.8))
	pole(add, 26, 11, 30, 106, rgb(205, 212, 220))
	add(Vector3.new(11, 11, 11), at(30, 26, 106), rgb(175, 185, 196), "Ball")
	add(Vector3.new(0.1, 40, 40), at(-38, 0.08, 66) * UPRIGHT, rgb(95, 175, 210), "Cylinder")
	for _, z in { 44, 58, 72 } do
		Props.HayBale(inside(add, at(15, 0, z)), look)
	end
	local tractor = inside(add, at(-14, 0, 84))
	tractor(Vector3.new(4, 3, 8), at(0, 3.4, 0), rgb(85, 165, 85))
	tractor(Vector3.new(4, 4, 3.4), at(0, 6.6, 2), GLASS)
	tractor(Vector3.new(5.6, 5, 5), at(0, 2.5, 2.4), DARK, "Cylinder")
	tractor(Vector3.new(5, 3, 3), at(0, 1.5, -3), DARK, "Cylinder")
end

-- A tall wind turbine with slowly turning blades.
function Props.Turbine(add, look)
	pole(add, 62, 3, 0, 0, WHITE)
	add(Vector3.new(4, 4, 8), at(0, 62, 0), WHITE)
	look.move(at(0, 62, -5), function(time)
		return CFrame.Angles(0, 0, time * 0.9)
	end)
	add(Vector3.new(3.6, 3.6, 3.6), at(0, 62, -5), WHITE, "Ball")
	for blade = 0, 2 do
		local spin = CFrame.Angles(0, 0, blade * math.pi * 2 / 3)
		add(Vector3.new(2.6, 27, 0.6), at(0, 62, -5) * spin * at(0, 14, 0), WHITE)
	end
	look.move(nil)
end

-- A dusty track to an oil pump that nods up and down.
function Props.DesertSide(add, look)
	sideRoad(add, look, 14, 130, rgb(205, 165, 108), false)
	local steel, orange = rgb(110, 115, 125), rgb(225, 120, 60)
	add(Vector3.new(16, 1, 30), at(0, 0.5, 100), steel)
	add(Vector3.new(2, 16, 2), at(-3, 8, 100) * CFrame.Angles(0, 0, -0.16), orange)
	add(Vector3.new(2, 16, 2), at(3, 8, 100) * CFrame.Angles(0, 0, 0.16), orange)
	local phase = look.random:NextNumber(0, 6)
	look.move(at(0, 16, 100), function(time)
		return CFrame.Angles(math.sin(time * 1.3 + phase) * 0.28, 0, 0)
	end)
	add(Vector3.new(2, 2.4, 30), at(0, 16.5, 100), orange)
	add(Vector3.new(2.6, 8, 4), at(0, 14.5, 85), orange)
	add(Vector3.new(4, 5, 5), at(0, 16, 114), steel)
	look.move(nil)
	-- A little shack
	add(Vector3.new(16, 10, 12), at(26, 5, 76), rgb(190, 140, 95))
	add(Vector3.new(18, 0.8, 15), at(26, 10.6, 76) * CFrame.Angles(0.12, 0, 0), steel)
	window(add, look, Vector3.new(4, 3.4, 0.5), at(22, 6, 69.9))
	add(Vector3.new(3.4, 6.4, 0.5), at(29, 3.2, 69.9), DARK)
	Props.Cactus(inside(add, at(-22, 0, 60)), look)
end

-- A pier with a lighthouse. Its beam sweeps round at night.
function Props.HarbourSide(add, look)
	add(Vector3.new(150, 0.1, 170), at(0, 0.09, 115), rgb(70, 145, 188))
	add(Vector3.new(16, 1, 120), at(0, 0.6, 62), WOOD)
	for z = 20, 116, 24 do
		for _, x in { -8, 8 } do
			pole(add, 4, 1.3, x, z, WOOD:Lerp(DARK, 0.3))
		end
	end
	for level = 0, 4 do
		local color = if level % 2 == 0 then WHITE else rgb(225, 75, 65)
		local width = 13 - level * 1.1
		add(Vector3.new(8, width, width), at(0, 5 + level * 8, 132) * UPRIGHT, color, "Cylinder")
	end
	glow(add, look, Vector3.new(6, 5, 6), at(0, 43.5, 132), rgb(255, 245, 200))
	add(Vector3.new(9, 1.2, 9), at(0, 46.6, 132), DARK)
	if look.isDark then
		look.move(at(0, 43.5, 132), function(time)
			return CFrame.Angles(0, time * 0.7, 0)
		end)
		for _, way in { -1, 1 } do
			local beam = add(
				Vector3.new(4, 3, 70),
				at(0, 43.5, 132 + way * 38),
				WARM,
				nil,
				Enum.Material.Neon
			)
			beam.Transparency = 0.86
		end
		look.move(nil)
	end
	-- A cargo ship
	local ship = inside(add, at(-52, 0, 96))
	ship(Vector3.new(20, 10, 76), at(0, 4, 0), rgb(60, 85, 125))
	ship(Vector3.new(20.6, 1.4, 76.6), at(0, 9.4, 0), rgb(215, 80, 70))
	ship(Vector3.new(16, 16, 12), at(0, 18, 28), WHITE)
	window(ship, look, Vector3.new(16.4, 2.4, 12.4), at(0, 21, 28))
	local boxes = { rgb(235, 95, 75), rgb(75, 145, 210), rgb(245, 190, 75), rgb(95, 180, 130) }
	for z = -28, 12, 13.5 do
		for _, x in { -4.8, 4.8 } do
			ship(Vector3.new(8.6, 8, 12.4), at(x, 14, z), boxes[look.random:NextInteger(1, #boxes)])
		end
	end
end

-- A hot air balloon that drifts gently up and down.
function Props.Balloon(add, look)
	local color = CAR_COLORS[look.random:NextInteger(1, #CAR_COLORS)]
	local phase, height = look.random:NextNumber(0, 6), look.random:NextNumber(46, 74)
	look.move(at(0, height, 0), function(time)
		return CFrame.new(math.sin(time * 0.2 + phase) * 5, math.sin(time * 0.5 + phase) * 4, 0)
	end)
	add(Vector3.new(24, 24, 24), at(0, height, 0), color, "Ball")
	add(Vector3.new(4, 24.6, 24.6), at(0, height, 0), WHITE, "Cylinder")
	add(Vector3.new(5, 7, 7), at(0, height - 12.5, 0) * UPRIGHT, color:Lerp(DARK, 0.2), "Cylinder")
	add(Vector3.new(5, 4, 5), at(0, height - 20, 0), WOOD)
	glow(add, look, Vector3.new(2.4, 2.4, 2.4), at(0, height - 16, 0), WHITE, "Ball")
	look.move(nil)
end

export type Mover = { parts: { BasePart }, offsets: { CFrame }, base: CFrame, motion: Motion }

export type Tall = { position: Vector3, radius: number, height: number, parts: { BasePart } }

-- A pool of light painted on the ground under a lamp. Every lamp has one, however far away, so the
-- whole street looks lit. The few real lights only add to it close by (see Mood.luau).
-- Ten faint circles on one flat panel make a soft glow that costs a phone next to nothing.
local POOL_RINGS = 10
local POOL_SIZE = 46
local poolTemplate: Part? = nil

local function getPoolTemplate(): Part
	if poolTemplate then
		return poolTemplate
	end
	local part = Instance.new("Part")
	part.Name = "LightPool"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(128, 128)
	for ring = 1, POOL_RINGS do
		local circle = Instance.new("Frame")
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 0.5)
		circle.Size = UDim2.fromScale(ring / POOL_RINGS, ring / POOL_RINGS)
		circle.BorderSizePixel = 0
		circle.BackgroundColor3 = rgb(255, 190, 110)
		circle.BackgroundTransparency = 0.955
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = circle
		circle.Parent = gui
	end
	gui.Parent = part
	poolTemplate = part
	return part
end

local function addPool(lamp: Vector3, scale: number, parent: Instance)
	local part = getPoolTemplate():Clone()
	part.Size = Vector3.new(POOL_SIZE * scale, 0.05, POOL_SIZE * scale)
	part.CFrame = at(lamp.X, 0.42, lamp.Z)
	part.Parent = parent
end

local LAMP_HEIGHTS: { [string]: CFrame } = { Lamp = at(0, 14, -4.4), Lantern = at(0, 5.6, -2.4) }

local FADE_HEIGHT = 6 -- anything taller than this could hide your bulldozer

local PropBuilder = {}

-- Builds one prop. Returns details for the camera if it is tall enough to get in the way.
-- Lamps and movers are added to the two lists.
function PropBuilder.build(
	name: string,
	cframe: CFrame,
	options: {
		scale: number,
		color: Color3?,
		random: Random,
		isDark: boolean,
		road: Color3,
		line: Color3,
	},
	parent: Instance,
	lamps: { Vector3 },
	movers: { Mover }
): Tall?
	local mover: Mover? = nil
	local look: Look = {
		scale = options.scale,
		color = options.color,
		random = options.random,
		isDark = options.isDark,
		road = options.road,
		line = options.line,
		move = function(pivot, motion)
			mover = nil
			if pivot and motion then
				local base = cframe * (pivot.Rotation + pivot.Position * options.scale)
				local created: Mover = { parts = {}, offsets = {}, base = base, motion = motion }
				mover = created
				table.insert(movers, created)
			end
		end,
	}
	if LAMP_HEIGHTS[name] then
		local lamp = cframe * LAMP_HEIGHTS[name]
		table.insert(lamps, lamp.Position)
		if options.isDark then
			addPool(lamp.Position, if name == "Lamp" then 1 else 0.6, parent)
		end
	end
	local prop = Props[name] or error(`There is no prop called {name}`)
	local parts: { BasePart } = {}
	local top, reach = 0, 0
	prop(function(size, offset, color, shape, material)
		local part: BasePart
		if shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local plain = Instance.new("Part")
			if shape == "Ball" then
				plain.Shape = Enum.PartType.Ball
			elseif shape == "Cylinder" then
				plain.Shape = Enum.PartType.Cylinder
			end
			part = plain
		end
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = size.Y > 6 and size.Y < 60 -- small and huge shadows cost more than they add
		part.Material = material or Enum.Material.SmoothPlastic
		-- The leafy texture darkens its colour, so start a little lighter.
		part.Color = if material == LEAVES then color:Lerp(WHITE, 0.14) else color
		part.Size = size * look.scale
		part.CFrame = cframe * (offset - offset.Position + offset.Position * look.scale)
		part.Parent = parent
		table.insert(parts, part)
		if mover then
			table.insert(mover.parts, part)
			table.insert(mover.offsets, mover.base:ToObjectSpace(part.CFrame))
		end
		local half = math.max(size.X, size.Y, size.Z) / 2
		top = math.max(top, (offset.Position.Y + half) * look.scale)
		local across = (offset.Position * Vector3.new(1, 0, 1)).Magnitude
		reach = math.max(reach, (across + math.min(half, 12)) * look.scale)
		return part
	end, look)
	if top < FADE_HEIGHT then
		return nil
	end
	return { position = cframe.Position, radius = reach, height = top, parts = parts }
end

return PropBuilder
