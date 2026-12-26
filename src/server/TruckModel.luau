--!strict
-- Builds every truck out of simple shapes. Trucks face -Z and sit on Y = 0.
-- Only HitSize in src/shared/Trucks.luau decides what a truck hits, so looks can change freely.

type Shape = "Block" | "Ball" | "Cylinder"
type Add = (name: string, size: Vector3, cframe: CFrame, color: Color3, shape: Shape?) -> Part

local rgb = Color3.fromRGB
local at = CFrame.new
local ALONG = CFrame.Angles(0, math.pi / 2, 0) -- cylinders point along X; this turns them to Z
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

local RED = rgb(225, 65, 60)
local CREAM = rgb(250, 240, 220)
local DARK = rgb(45, 45, 54)
local STEEL = rgb(195, 200, 210)
local GLASS = rgb(170, 220, 240)
local YELLOW = rgb(255, 205, 75)
local TAPE = rgb(180, 185, 192)

local TruckModel = {}

-- The frame underneath. Everything else is placed around it.
local function addBase(add: Add, width: number, length: number)
	add("Base", Vector3.new(width, 1.2, length), at(0, 2.4, 0), DARK)
	add("Bumper", Vector3.new(width + 0.6, 1.2, 1), at(0, 1.9, -length / 2 - 0.3), STEEL)
end

local function addWheels(add: Add, x: number, spots: { number }, size: number)
	for _, side in { -1, 1 } do
		for _, z in spots do
			local tyre = Vector3.new(1.2, size, size)
			add("Wheel", tyre, at(side * x, size / 2, z), DARK, "Cylinder")
			local hub = Vector3.new(1.3, size * 0.5, size * 0.5)
			add("Hub", hub, at(side * x, size / 2, z), STEEL, "Cylinder")
		end
	end
end

local function addLights(add: Add, x: number, y: number, front: number, back: number)
	for _, side in { -1, 1 } do
		local lamp = add(
			"Headlight",
			Vector3.new(0.5, 1.3, 1.3),
			at(side * x, y, front) * ALONG,
			rgb(255, 244, 200),
			"Cylinder"
		)
		lamp.Material = Enum.Material.Neon
		local tail = add("TailLight", Vector3.new(1, 0.8, 0.3), at(side * x, y, back), RED)
		tail.Material = Enum.Material.Neon
	end
end

-- A rocket lying down, pointing forwards. The "Fizz" part is where sparks come out.
local function addRocket(
	add: Add,
	middle: CFrame,
	length: number,
	width: number,
	body: Color3,
	trim: Color3
)
	add("Rocket", Vector3.new(length, width, width), middle * ALONG, body, "Cylinder")
	for _, z in { -length * 0.18, length * 0.3 } do
		local band = Vector3.new(1.1, width + 0.25, width + 0.25)
		add("Band", band, middle * at(0, 0, z) * ALONG, trim, "Cylinder")
	end
	-- Held together with tape
	local tape = Vector3.new(0.5, width + 0.3, width + 0.3)
	add("Tape", tape, middle * at(0, 0, length * 0.08) * ALONG, TAPE, "Cylinder")
	add("Nose", Vector3.one * width, middle * at(0, 0, -length / 2), trim, "Ball")
	add(
		"NoseTip",
		Vector3.one * width * 0.45,
		middle * at(0, 0, -length / 2 - width * 0.45),
		trim,
		"Ball"
	)
	add(
		"Porthole",
		Vector3.new(0.3, 1.7, 1.7),
		middle * at(0, width / 2, -length * 0.32) * UPRIGHT,
		GLASS,
		"Cylinder"
	)
	local back = length / 2 - 0.6
	add("Fin", Vector3.new(0.4, width * 1.75, 2.6), middle * at(0, width * 0.12, back), trim)
	add("Fin", Vector3.new(width * 1.75, 0.4, 2.6), middle * at(0, 0, back), trim)
	add(
		"Nozzle",
		Vector3.new(1.2, width * 0.6, width * 0.6),
		middle * at(0, 0, length / 2 + 0.5) * ALONG,
		DARK,
		"Cylinder"
	)
	local fizz =
		add("Fizz", Vector3.new(0.6, 0.6, 0.6), middle * at(0, 0, length / 2 + 1.3), YELLOW, "Ball")
	fizz.Material = Enum.Material.Neon
end

local builders: { [string]: (add: Add) -> () } = {}

function builders.RocketTruck(add)
	addBase(add, 7, 21)
	add("Cab", Vector3.new(7, 5, 5), at(0, 5.4, -8), RED)
	add("CabRoof", Vector3.new(6, 0.7, 4.2), at(0, 8.2, -7.9), CREAM)
	add("Windscreen", Vector3.new(6, 2, 0.3), at(0, 6.4, -10.5), GLASS)
	add("SideWindow", Vector3.new(7.2, 1.8, 2.4), at(0, 6.4, -8), GLASS)
	add("Grille", Vector3.new(3.6, 1.4, 0.3), at(0, 4, -10.6), STEEL)
	add("Bed", Vector3.new(7, 1, 15), at(0, 3.4, 2.5), RED)
	addLights(add, 2.6, 4, -10.6, 10.6)
	addWheels(add, 3.4, { -7.5, 1, 7.5 }, 3)
	for _, z in { -1, 6 } do
		add("Cradle", Vector3.new(5, 1.4, 1), at(0, 4.4, z), DARK)
	end
	addRocket(add, at(0, 6.4, 3), 12, 4, CREAM, RED)
end

-- A giant fizzy drink bottle with fins, lying on its side.
function builders.Tanker(add)
	local green, cap = rgb(85, 185, 115), rgb(240, 95, 75)
	addBase(add, 9, 25)
	add("Cab", Vector3.new(9, 6, 5.4), at(0, 6, -9.8), rgb(60, 125, 190))
	add("CabRoof", Vector3.new(8, 0.7, 4.6), at(0, 9.3, -9.7), CREAM)
	add("Windscreen", Vector3.new(7.8, 2.4, 0.3), at(0, 7.2, -12.6), GLASS)
	add("SideWindow", Vector3.new(9.2, 2.2, 2.6), at(0, 7.2, -9.8), GLASS)
	add("Grille", Vector3.new(5, 1.8, 0.3), at(0, 4.4, -12.7), STEEL)
	addLights(add, 3.5, 4.2, -12.7, 12.6)
	addWheels(add, 4.4, { -9, -1, 3, 7, 11 }, 3.4)
	for _, x in { -3.8, 3.8 } do
		add("Stack", Vector3.new(6, 0.9, 0.9), at(x, 9.5, -6.4) * UPRIGHT, STEEL, "Cylinder")
	end

	local bottle = at(0, 7.4, 3.4)
	add("Rocket", Vector3.new(14, 7.4, 7.4), bottle * ALONG, green, "Cylinder")
	add("Label", Vector3.new(6, 7.7, 7.7), bottle * ALONG, CREAM, "Cylinder")
	add("LabelBand", Vector3.new(2, 7.9, 7.9), bottle * ALONG, cap, "Cylinder")
	add("Shoulder", Vector3.new(7.4, 7.4, 7.4), bottle * at(0, 0, 7), green, "Ball")
	add("Neck", Vector3.new(4, 3.4, 3.4), bottle * at(0, 0, 11) * ALONG, green, "Cylinder")
	add("Cap", Vector3.new(1.4, 4, 4), bottle * at(0, 0, 12.6) * ALONG, cap, "Cylinder")
	add("BottleEnd", Vector3.new(7.4, 7.4, 7.4), bottle * at(0, 0, -5), green, "Ball")
	add("Fin", Vector3.new(0.5, 12, 3), bottle * at(0, 1, 5), cap)
	add("Fin", Vector3.new(11, 0.5, 3), bottle * at(0, 0, 5), cap)
	local fizz = add("Fizz", Vector3.new(1, 1, 1), bottle * at(0, 0, 13.6), YELLOW, "Ball")
	fizz.Material = Enum.Material.Neon
end

-- The rocket is a huge ice cream cone strapped to the roof.
function builders.IceCreamVan(add)
	local pink, mint, waffle = rgb(250, 165, 195), rgb(150, 225, 205), rgb(225, 165, 95)
	addBase(add, 6, 14)
	add("Van", Vector3.new(6, 5.6, 10), at(0, 5.6, 1.8), pink)
	add("Skirt", Vector3.new(6.2, 1.4, 10.2), at(0, 3.6, 1.8), CREAM)
	add("Nose", Vector3.new(6, 3, 4), at(0, 4.3, -5), pink)
	add("Windscreen", Vector3.new(5.4, 2.4, 0.3), at(0, 6.9, -3.3), GLASS)
	add("Hatch", Vector3.new(6.3, 2.4, 4.4), at(0, 6.4, 2.4), GLASS)
	for index = 0, 3 do
		local color = if index % 2 == 0 then CREAM else mint
		add("Awning", Vector3.new(8, 0.4, 1.2), at(0, 8, 0.6 + index * 1.2), color)
	end
	addLights(add, 2.1, 4.3, -7.1, 7)
	addWheels(add, 2.9, { -4.6, 4.6 }, 2.8)

	local cone = at(0, 10.4, 1.5)
	for step = 0, 5 do
		local width = 4 - step * 0.62
		local slice = Vector3.new(1.5, width, width)
		local color = if step % 2 == 0 then waffle else waffle:Lerp(DARK, 0.12)
		add("Rocket", slice, cone * at(0, 0, step * 1.4) * ALONG, color, "Cylinder")
	end
	add("Scoop", Vector3.new(4.8, 4.8, 4.8), cone * at(0, 0, -1.8), CREAM, "Ball")
	add("Scoop", Vector3.new(4, 4, 4), cone * at(0, 0, -4.4), pink, "Ball")
	add("Cherry", Vector3.new(1.7, 1.7, 1.7), cone * at(0, 0, -6.8), RED, "Ball")
	add("Fin", Vector3.new(0.4, 5, 2), cone * at(0, 0.5, 5.4), mint)
	add("Fin", Vector3.new(5, 0.4, 2), cone * at(0, 0, 5.4), mint)
	local fizz = add("Fizz", Vector3.new(0.6, 0.6, 0.6), cone * at(0, 0, 8.4), YELLOW, "Ball")
	fizz.Material = Enum.Material.Neon
end

function builders.DoubleRocket(add)
	local purple, orange = rgb(130, 95, 200), rgb(255, 150, 60)
	addBase(add, 7, 31)
	add("Cab", Vector3.new(7, 5.4, 5), at(0, 5.6, -13), purple)
	add("CabRoof", Vector3.new(6, 0.7, 4.2), at(0, 8.6, -12.9), orange)
	add("Windscreen", Vector3.new(6, 2.2, 0.3), at(0, 6.6, -15.6), GLASS)
	add("SideWindow", Vector3.new(7.2, 2, 2.4), at(0, 6.6, -13), GLASS)
	add("Grille", Vector3.new(3.6, 1.6, 0.3), at(0, 4, -15.6), STEEL)
	add("Bed", Vector3.new(7, 1, 25), at(0, 3.4, 2.5), purple)
	addLights(add, 2.6, 4, -15.7, 15.6)
	addWheels(add, 3.4, { -12.5, -4, 0, 7, 11, 14.5 }, 3)
	for _, z in { -5, 1, 9, 13 } do
		add("Cradle", Vector3.new(5, 1.4, 1), at(0, 4.4, z), DARK)
	end
	-- One slightly crooked rocket behind the other
	addRocket(add, at(0, 6.4, -2.5) * CFrame.Angles(0, 0.06, 0), 9, 3.8, CREAM, orange)
	addRocket(add, at(0, 6.8, 11) * CFrame.Angles(0.05, -0.08, 0), 8, 4, orange, purple)
end

local function addSign(model: Model, base: BasePart)
	local sign = Instance.new("BillboardGui")
	sign.Name = "Sign"
	sign.Size = UDim2.fromOffset(240, 60)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 13, 0)
	sign.AlwaysOnTop = true
	sign.Adornee = base
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = ""
	label.Parent = sign
	sign.Parent = model
end

function TruckModel.build(kindId: string): Model
	local builder = builders[kindId] or error(`There is no truck model called {kindId}`)
	local model = Instance.new("Model")
	model.Name = "Truck"

	builder(function(name, size, cframe, color, shape)
		local part = Instance.new("Part")
		part.Name = name
		if shape == "Ball" then
			part.Shape = Enum.PartType.Ball
		elseif shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		end
		part.Anchored = true
		part.CanTouch = false
		part.Material = Enum.Material.SmoothPlastic
		part.Size = size
		part.CFrame = cframe
		part.Color = color
		part.Parent = model
		if not model.PrimaryPart then
			-- The first part is always the base. Measure the truck's position from the ground.
			part.PivotOffset = part.CFrame:Inverse()
			model.PrimaryPart = part
			addSign(model, part)
		end
		return part
	end)
	return model
end

return TruckModel
