--!strict
-- Scenery made out of a few simple shapes each. Nothing here can be bumped into, so it can
-- never block a bulldozer or the truck. Props stand on Y = 0 and face -Z.
-- To add one: write a function below, then use its name in a map's Scenery list.

type Look = { scale: number, color: Color3?, random: Random }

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
local WHITE = rgb(248, 248, 244)
local DARK = rgb(60, 62, 70)
local SNOW = rgb(240, 246, 252)

local function pole(add: Add, height: number, width: number, x: number, z: number, color: Color3)
	add(Vector3.new(height, width, width), at(x, height / 2, z) * UPRIGHT, color, "Cylinder")
end

local Props: { [string]: (add: Add, look: Look) -> () } = {}

function Props.Lamp(add)
	pole(add, 15, 0.7, 0, 0, DARK)
	pole(add, 1, 1.8, 0, 0, DARK)
	add(Vector3.new(2.6, 0.6, 2.6), at(0, 17.2, 0), DARK)
	add(Vector3.new(2.4, 2.4, 2.4), at(0, 15.8, 0), rgb(255, 236, 170), "Ball", Enum.Material.Neon)
end

function Props.RoundTree(add, look)
	local green = look.color or rgb(92, 170, 84)
	pole(add, 7, 1.6, 0, 0, WOOD)
	add(Vector3.new(9, 9, 9), at(0, 10, 0), green, "Ball")
	local lighter = green:Lerp(WHITE, 0.12)
	add(Vector3.new(6.5, 6.5, 6.5), at(1.6, 14, 0.8), lighter, "Ball")
	add(Vector3.new(5.5, 5.5, 5.5), at(-2.8, 12, -1), green:Lerp(DARK, 0.08), "Ball")
end

-- Three tiers of branches. The top half of each is a second colour, for snow.
local function pine(add: Add, green: Color3, top: Color3)
	pole(add, 4, 1.6, 0, 0, WOOD)
	for tier = 0, 2 do
		local width = 9.5 - tier * 2.4
		local y = 4 + tier * 3.6
		add(Vector3.new(1.8, width, width), at(0, y, 0) * UPRIGHT, green, "Cylinder")
		add(
			Vector3.new(1.6, width * 0.7, width * 0.7),
			at(0, y + 1.7, 0) * UPRIGHT,
			top,
			"Cylinder"
		)
	end
	add(Vector3.new(2.4, 2.4, 2.4), at(0, 14, 0), top, "Ball")
end

function Props.PineTree(add, look)
	local green = look.color or rgb(70, 130, 85)
	pine(add, green, green:Lerp(WHITE, 0.1))
end

function Props.SnowPine(add, look)
	pine(add, look.color or rgb(70, 125, 110), SNOW)
end

function Props.Bench(add)
	add(Vector3.new(6, 0.5, 2), at(0, 2, 0), WOOD)
	add(Vector3.new(6, 1.8, 0.4), at(0, 3.4, 1), WOOD)
	for _, x in { -2.4, 2.4 } do
		add(Vector3.new(0.5, 2, 1.8), at(x, 1, 0), DARK)
	end
end

function Props.PicketFence(add)
	add(Vector3.new(12, 0.5, 0.3), at(0, 1.3, 0), WHITE)
	for x = -4.5, 4.5, 3 do
		add(Vector3.new(1.2, 3, 0.4), at(x, 1.5, 0.1), WHITE)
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
	local height = look.random:NextNumber(13, 20)
	add(Vector3.new(18, height, 14), at(0, height / 2, 0), wall)
	add(Vector3.new(20, 1.4, 16), at(0, height + 0.7, 0), wall:Lerp(DARK, 0.45))
	for _, x in { -5.5, 5.5 } do
		add(Vector3.new(3.4, 4, 0.4), at(x, height - 4, -7), rgb(190, 230, 245))
	end
	add(Vector3.new(3.4, 6, 0.4), at(0, 3, -7), WOOD)
end

function Props.Hill(add, look)
	local green = look.color or rgb(120, 180, 90)
	add(Vector3.new(100, 100, 100), at(0, -26, 0), green, "Ball")
	add(Vector3.new(70, 70, 70), at(44, -22, 10), green:Lerp(WHITE, 0.06), "Ball")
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
	local height = look.random:NextNumber(34, 78)
	add(Vector3.new(30, height, 26), at(0, height / 2, 0), wall)
	add(Vector3.new(22, 5, 18), at(0, height + 2.5, 0), wall:Lerp(DARK, 0.3))
	for y = 9, height - 5, 9 do
		add(Vector3.new(30.4, 3.4, 26.4), at(0, y, 0), wall:Lerp(rgb(190, 230, 250), 0.6))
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
	add(Vector3.new(7, 5, 6), at(0, 1.6, 0) * CFrame.Angles(0.3, 0.4, 0.2), color)
	add(Vector3.new(4, 3.4, 4), at(4, 1, 1) * CFrame.Angles(0.2, 1, 0.4), color:Lerp(DARK, 0.12))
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
			"Cylinder"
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

export type Tall = { position: Vector3, radius: number, height: number, parts: { BasePart } }

local FADE_HEIGHT = 6 -- anything taller than this could hide your bulldozer

local PropBuilder = {}

-- Builds one prop. Returns details for the camera if it is tall enough to get in the way.
function PropBuilder.build(name: string, cframe: CFrame, look: Look, parent: Instance): Tall?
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
		part.CastShadow = size.Y > 3 and size.Y < 60
		part.Material = material or Enum.Material.SmoothPlastic
		part.Color = color
		part.Size = size * look.scale
		part.CFrame = cframe * (offset - offset.Position + offset.Position * look.scale)
		part.Parent = parent
		table.insert(parts, part)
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
