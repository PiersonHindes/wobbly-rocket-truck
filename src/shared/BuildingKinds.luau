--!strict
-- What each kind of building is made of: layers of smashable blocks, from the ground up,
-- plus small details that vanish with the block they are stuck to.
-- Blocks on the ground layer must be about 8.5 studs tall, so a driver fits under the next one.

export type Style = { [string]: Color3 }

export type Layer = {
	Columns: number, -- blocks across the road
	Rows: number, -- blocks along the road
	Size: Vector3, -- of one block
	Spacing: Vector3?, -- middle to middle; blocks touch if this is left out
	Color: string, -- which colour of the style to use
	Mixed: { string }?, -- or take turns with these colours, block by block
	Shape: ("Block" | "Tank" | "Gable")?, -- Gable is two sloping rows that meet in the middle
	Checked: boolean?, -- every other block is slightly darker
}

-- A detail is added to one block. Offset is from the block's middle, and the side players
-- arrive from is +Z.
export type AddDetail = (
	block: BasePart,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3
) -> Part

export type Blocks = { { { BasePart } } } -- blocks[layer][column][row]

export type Kind = {
	Strength: number, -- hits per block: 1 is flimsy, 2 is solid and 3 is hard work
	Materials: { [string]: Enum.Material }?, -- for each colour of the style; plain if left out
	Layers: { Layer },
	Styles: { Style },
	Words: { string }?, -- for signs; buildings take turns with them
	IsProtected: boolean?, -- the truck passes by, and knocking it over costs a heart
	SideWindows: boolean?, -- also has windows round the sides
	HasFlowers: boolean?, -- some windows get flower boxes
	PlainWindows: boolean?, -- no frames, for wide bands of glass
	CollapseAt: number?, -- share of ground blocks that must go; the usual one is in Config
	Decorate: ((blocks: Blocks, style: Style, add: AddDetail, word: string) -> ())?,
}

local rgb = Color3.fromRGB
local WALL = Vector3.new(6, 8.5, 6)
local GLASS = rgb(170, 220, 240)
local CREAM = rgb(250, 242, 224)
local WOOD = rgb(140, 95, 60)

-- Puts a word on a flat detail. Every sign says something we wrote, never player text.
local function write(part: BasePart, face: Enum.NormalId, text: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0 -- signs glow at night
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = part
end

-- A window on every outside wall that faces along the road.
local function addWindows(
	blocks: Blocks,
	layer: number,
	size: Vector3,
	color: Color3,
	add: AddDetail
)
	for _, column in blocks[layer] do
		for _, row in { 1, #column } do
			local block = column[row]
			local outside = if row == 1 then -1 else 1
			add(block, "Window", size, CFrame.new(0, 0.3, outside * block.Size.Z / 2), color)
		end
	end
end

-- A sloping stripy shade over one ground block, on the side players arrive from.
local function addAwning(block: BasePart, color: Color3, add: AddDetail)
	local width = block.Size.X
	for stripe = 0, 3 do
		local x = (stripe - 1.5) * width / 4
		local spot = CFrame.new(x, 2.2, block.Size.Z / 2 + 1.1) * CFrame.Angles(0.35, 0, 0)
		local stripeColor = if stripe % 2 == 0 then color else CREAM
		add(block, "Awning", Vector3.new(width / 4, 0.3, 2.6), spot, stripeColor)
	end
end

local Kinds: { [string]: Kind } = {}

Kinds.ToyHouse = {
	Strength = 1,
	Materials = { Roof = Enum.Material.Slate },
	SideWindows = true,
	HasFlowers = true,
	Layers = {
		{ Columns = 4, Rows = 2, Size = WALL, Color = "Wall", Checked = true },
		{ Columns = 4, Rows = 2, Size = WALL, Color = "Wall", Checked = true },
		{ Columns = 4, Rows = 1, Size = Vector3.new(6, 1.2, 13.5), Color = "Roof" },
	},
	Styles = {
		{ Wall = rgb(225, 120, 95), Roof = rgb(110, 60, 55) },
		{ Wall = rgb(240, 205, 130), Roof = rgb(150, 95, 60) },
		{ Wall = rgb(130, 180, 215), Roof = rgb(60, 85, 120) },
		{ Wall = rgb(160, 200, 145), Roof = rgb(80, 110, 80) },
		{ Wall = rgb(215, 165, 200), Roof = rgb(115, 75, 110) },
	},
	Words = { "TOYS", "CAKES", "BOOKS", "PIZZA", "BIKES", "SWEETS", "PETS" },
	Decorate = function(blocks, style, add, word)
		addWindows(blocks, 1, Vector3.new(2.8, 4, 0.3), GLASS, add)
		addWindows(blocks, 2, Vector3.new(2.8, 4, 0.3), GLASS, add)
		add(blocks[1][2][2], "Door", Vector3.new(3.2, 6, 0.5), CFrame.new(0, -1.2, 3.1), style.Roof)
		add(blocks[1][2][2], "Knob", Vector3.new(0.4, 0.4, 0.3), CFrame.new(1, -1.4, 3.4), CREAM)
		addAwning(blocks[1][1][2], style.Roof, add)
		addAwning(blocks[1][3][2], style.Roof, add)
		addAwning(blocks[1][4][2], style.Roof, add)
		add(
			blocks[3][4][1],
			"Chimney",
			Vector3.new(1.8, 3.4, 1.8),
			CFrame.new(0.6, 2, -2),
			style.Wall
		)
		local signSpot = CFrame.new(0, 2.4, 6)
		local sign = add(blocks[3][2][1], "Sign", Vector3.new(9, 3, 0.6), signSpot, style.Roof)
		write(sign, Enum.NormalId.Back, word, CREAM)
	end,
}

Kinds.Cottage = {
	Strength = 1,
	Materials = { Wall = Enum.Material.Plaster, Roof = Enum.Material.WoodPlanks },
	SideWindows = true,
	HasFlowers = true,
	Layers = {
		{ Columns = 3, Rows = 2, Size = WALL, Color = "Wall" },
		{ Columns = 3, Rows = 2, Size = Vector3.new(6.6, 5, 7), Color = "Roof", Shape = "Gable" },
	},
	Styles = {
		{ Wall = rgb(245, 232, 205), Roof = rgb(190, 145, 80) },
		{ Wall = rgb(235, 200, 180), Roof = rgb(150, 80, 65) },
		{ Wall = rgb(210, 220, 200), Roof = rgb(120, 110, 100) },
	},
	Decorate = function(blocks, style, add)
		addWindows(blocks, 1, Vector3.new(2.6, 2.8, 0.3), GLASS, add)
		add(blocks[1][2][2], "Door", Vector3.new(2.8, 5.4, 0.5), CFrame.new(0, -1.5, 3.1), WOOD)
		add(
			blocks[2][3][1],
			"Chimney",
			Vector3.new(1.6, 5, 1.6),
			CFrame.new(0.5, 2.6, 0),
			style.Roof
		)
	end,
}

Kinds.Barn = {
	Strength = 1,
	Materials = { Wall = Enum.Material.WoodPlanks, Roof = Enum.Material.Slate },
	Layers = {
		{ Columns = 4, Rows = 2, Size = Vector3.new(6, 9.5, 7), Color = "Wall", Checked = true },
		{ Columns = 4, Rows = 2, Size = Vector3.new(6.2, 6.5, 8), Color = "Roof", Shape = "Gable" },
	},
	Styles = {
		{ Wall = rgb(190, 60, 50), Roof = rgb(85, 70, 70) },
		{ Wall = rgb(170, 75, 45), Roof = rgb(105, 85, 70) },
	},
	Decorate = function(blocks, _, add)
		for _, row in { 1, 2 } do
			local out = if row == 1 then -3.6 else 3.6
			for column = 2, 3 do
				local block = blocks[1][column][row]
				add(block, "Door", Vector3.new(5.4, 7.4, 0.4), CFrame.new(0, -1, out), CREAM)
				local slant = CFrame.Angles(0, 0, math.rad(if column == 2 then 38 else -38))
				local plank = Vector3.new(0.8, 8, 0.4)
				add(block, "Plank", plank, CFrame.new(0, -1, out * 1.05) * slant, rgb(190, 60, 50))
			end
			for _, column in { 1, 4 } do
				local size = Vector3.new(2.4, 2.4, 0.4)
				add(blocks[1][column][row], "Window", size, CFrame.new(0, 1.5, out), CREAM)
			end
		end
	end,
}

Kinds.Windmill = {
	Strength = 2,
	Materials = { Wall = Enum.Material.Cobblestone, Roof = Enum.Material.WoodPlanks },
	Layers = {
		{ Columns = 2, Rows = 2, Size = Vector3.new(7, 8.5, 7), Color = "Wall" },
		{ Columns = 2, Rows = 2, Size = Vector3.new(6, 7, 6), Color = "Wall" },
		{ Columns = 1, Rows = 1, Size = Vector3.new(10, 6, 10), Color = "Wall" },
		{
			Columns = 1,
			Rows = 2,
			Size = Vector3.new(10.6, 4.5, 5.4),
			Color = "Roof",
			Shape = "Gable",
		},
	},
	Styles = { { Wall = CREAM, Roof = rgb(180, 75, 60) } },
	Decorate = function(blocks, style, add)
		addWindows(blocks, 2, Vector3.new(2, 2.6, 0.3), GLASS, add)
		for column = 1, 2 do
			local inward = if column == 1 then 1.7 else -1.7
			local door = CFrame.new(inward, -1.4, 3.6)
			add(blocks[1][column][2], "Door", Vector3.new(3, 5.6, 0.4), door, WOOD)
		end
		local top = blocks[3][1][1]
		add(top, "Hub", Vector3.new(2, 2, 2), CFrame.new(0, 0.5, 5.8), style.Roof)
		for turn = 0, 3 do
			local spin = CFrame.new(0, 0.5, 6.4) * CFrame.Angles(0, 0, math.rad(20 + turn * 90))
			add(top, "Sail", Vector3.new(0.6, 12, 0.4), spin * CFrame.new(0, 6, 0), WOOD)
			add(top, "Cloth", Vector3.new(2.6, 9, 0.2), spin * CFrame.new(1.4, 7, 0), CREAM)
		end
	end,
}

-- City buildings have small blocks at street level and bigger ones above, so a tower that takes
-- some work to bring down is still quick for a phone to draw.
local function cityLayers(columns: number, rows: number, floors: number): { Layer }
	local ground = Vector3.new(6, 8.5, 6)
	local layers: { Layer } =
		{ { Columns = columns, Rows = rows, Size = ground, Color = "Trim", Checked = true } }
	local across = columns // 2
	local upper = Vector3.new(columns * 6 / across, 7, rows * 6 / 2)
	for _ = 2, floors do
		table.insert(
			layers,
			{ Columns = across, Rows = 2, Size = upper, Color = "Wall", Checked = true }
		)
	end
	local roof = Vector3.new(upper.X, 1.4, rows * 6 + 1.5)
	table.insert(layers, { Columns = across, Rows = 1, Size = roof, Color = "Roof" })
	return layers
end

-- Shop windows at street level and a long band of glass on each floor above.
local function decorateCity(blocks: Blocks, glass: Color3, add: AddDetail)
	addWindows(blocks, 1, Vector3.new(4.6, 5, 0.3), GLASS, add)
	for layer = 2, #blocks - 1 do
		local width = blocks[layer][1][1].Size.X - 2.4
		addWindows(blocks, layer, Vector3.new(width, 3.4, 0.3), glass, add)
	end
end

-- The same walls as a toy house, with a tall pointed roof, so it takes the same work to smash.
Kinds.ToyGable = {
	Strength = 1,
	Materials = { Upper = Enum.Material.WoodPlanks, Roof = Enum.Material.Slate },
	SideWindows = true,
	HasFlowers = true,
	Layers = {
		{ Columns = 4, Rows = 2, Size = WALL, Color = "Wall" },
		{ Columns = 4, Rows = 2, Size = WALL, Color = "Upper" },
		{ Columns = 4, Rows = 2, Size = Vector3.new(6.3, 6, 7), Color = "Roof", Shape = "Gable" },
	},
	Styles = {
		{ Wall = rgb(245, 238, 222), Upper = rgb(235, 130, 110), Roof = rgb(95, 70, 85) },
		{ Wall = rgb(250, 225, 160), Upper = rgb(120, 185, 175), Roof = rgb(175, 85, 65) },
		{ Wall = rgb(190, 215, 235), Upper = rgb(245, 240, 230), Roof = rgb(65, 95, 135) },
		{ Wall = rgb(235, 200, 215), Upper = rgb(170, 130, 190), Roof = rgb(90, 65, 105) },
	},
	Decorate = function(blocks, style, add)
		addWindows(blocks, 1, Vector3.new(2.6, 3.4, 0.3), GLASS, add)
		addWindows(blocks, 2, Vector3.new(2.6, 3.4, 0.3), GLASS, add)
		add(blocks[1][3][2], "Door", Vector3.new(3.2, 6, 0.6), CFrame.new(0, -1.2, 3.2), style.Roof)
		add(blocks[1][3][2], "Knob", Vector3.new(0.4, 0.4, 0.3), CFrame.new(1, -1.4, 3.6), CREAM)
		local porch = CFrame.new(0, 2.2, 4.2) * CFrame.Angles(0.2, 0, 0)
		add(blocks[1][3][2], "Porch", Vector3.new(4.6, 0.4, 2.6), porch, style.Roof)
		add(blocks[1][3][2], "Step", Vector3.new(4, 0.5, 1.6), CFrame.new(0, -4, 3.9), CREAM)
		-- Timber beams on the upper floor
		for _, column in blocks[2] do
			for _, row in { 1, 2 } do
				local out = if row == 1 then -3.05 else 3.05
				add(
					column[row],
					"Beam",
					Vector3.new(0.5, 8.5, 0.3),
					CFrame.new(-2.75, 0, out),
					style.Roof
				)
			end
		end
		add(blocks[3][4][1], "Chimney", Vector3.new(1.8, 6, 1.8), CFrame.new(0, 2.4, 0), style.Wall)
		add(
			blocks[3][4][1],
			"ChimneyTop",
			Vector3.new(2.3, 0.6, 2.3),
			CFrame.new(0, 5.4, 0),
			style.Roof
		)
	end,
}

Kinds.Shop = {
	Strength = 1,
	Materials = { Wall = Enum.Material.Plaster },
	PlainWindows = true,
	Layers = cityLayers(4, 2, 2),
	Styles = {
		{ Wall = rgb(230, 130, 100), Trim = CREAM, Roof = rgb(120, 70, 60) },
		{ Wall = rgb(120, 180, 160), Trim = CREAM, Roof = rgb(60, 100, 90) },
	},
	Words = { "CAFE", "MARKET", "CINEMA", "BAKERY" },
	Decorate = function(blocks, style, add, word)
		decorateCity(blocks, GLASS, add)
		for _, column in blocks[1] do
			addAwning(column[2], style.Roof, add)
		end
		local roof = blocks[#blocks][1][1]
		local sign = add(roof, "Sign", Vector3.new(14, 4, 0.7), CFrame.new(6, 2.6, 5.6), style.Roof)
		write(sign, Enum.NormalId.Back, word, CREAM)
	end,
}

Kinds.Apartment = {
	Strength = 3,
	Materials = {
		Wall = Enum.Material.Brick,
		Trim = Enum.Material.Concrete,
		Roof = Enum.Material.Concrete,
	},
	PlainWindows = true,
	Layers = cityLayers(4, 2, 4),
	Styles = {
		{ Wall = rgb(200, 110, 90), Trim = rgb(225, 205, 185), Roof = rgb(100, 65, 60) },
		{ Wall = rgb(225, 190, 120), Trim = rgb(170, 120, 90), Roof = rgb(130, 90, 60) },
	},
	Decorate = function(blocks, style, add)
		decorateCity(blocks, rgb(255, 235, 170), add)
		for layer = 2, #blocks - 1 do
			for _, column in blocks[layer] do
				local size = Vector3.new(column[2].Size.X - 1.6, 1.2, 1.6)
				add(column[2], "Balcony", size, CFrame.new(0, -2.6, 3.8), style.Trim)
			end
		end
		add(blocks[1][2][2], "Door", Vector3.new(3.6, 6.4, 0.5), CFrame.new(0, -1, 3.2), style.Roof)
	end,
}

Kinds.Office = {
	Strength = 2,
	Materials = {
		Wall = Enum.Material.Concrete,
		Trim = Enum.Material.Granite,
		Roof = Enum.Material.Concrete,
	},
	PlainWindows = true,
	Layers = cityLayers(4, 3, 5),
	Styles = {
		{ Wall = rgb(120, 150, 195), Trim = rgb(225, 228, 235), Roof = rgb(70, 85, 115) },
		{ Wall = rgb(150, 130, 190), Trim = rgb(230, 225, 240), Roof = rgb(85, 70, 120) },
	},
	CollapseAt = 0.5,
	Decorate = function(blocks, style, add)
		decorateCity(blocks, rgb(190, 230, 250), add)
		local top = blocks[#blocks][2][1]
		add(top, "Machine", Vector3.new(5, 3, 5), CFrame.new(1, 2, 3), style.Trim)
		add(top, "Fan", Vector3.new(3, 0.4, 3), CFrame.new(1, 3.6, 3), style.Roof)
	end,
}

-- Needs a pass right through the middle, two passes, or two bulldozers at once.
Kinds.Tower = {
	Strength = 2,
	Materials = {
		Wall = Enum.Material.Metal,
		Trim = Enum.Material.Granite,
		Roof = Enum.Material.Metal,
	},
	PlainWindows = true,
	Layers = cityLayers(5, 3, 6),
	Styles = {
		{ Wall = rgb(80, 170, 175), Trim = rgb(70, 80, 100), Roof = rgb(50, 95, 105) },
		{ Wall = rgb(235, 150, 90), Trim = rgb(90, 75, 80), Roof = rgb(130, 75, 55) },
	},
	CollapseAt = 0.58,
	Decorate = function(blocks, style, add)
		decorateCity(blocks, rgb(200, 240, 245), add)
		local top = blocks[#blocks][1][1]
		add(top, "Mast", Vector3.new(0.8, 9, 0.8), CFrame.new(0, 5, 0), style.Trim)
	end,
}

local CHROME = rgb(205, 212, 220)

Kinds.Diner = {
	Strength = 1,
	Materials = { Wall = Enum.Material.Metal },
	PlainWindows = true,
	Layers = {
		{ Columns = 5, Rows = 2, Size = WALL, Color = "Wall" },
		{ Columns = 5, Rows = 1, Size = Vector3.new(6, 1.6, 14), Color = "Roof" },
	},
	Styles = {
		{ Wall = rgb(235, 238, 240), Roof = rgb(215, 65, 65) },
		{ Wall = rgb(150, 220, 210), Roof = rgb(240, 120, 150) },
	},
	Decorate = function(blocks, style, add)
		addWindows(blocks, 1, Vector3.new(5, 3.4, 0.3), GLASS, add)
		for _, column in blocks[1] do
			add(column[2], "Stripe", Vector3.new(6, 1, 0.3), CFrame.new(0, -3, 3.1), style.Roof)
		end
		local sign =
			add(blocks[2][3][1], "Sign", Vector3.new(14, 5, 0.8), CFrame.new(0, 3.2, 5), style.Roof)
		write(sign, Enum.NormalId.Back, "DINER", CREAM)
	end,
}

Kinds.Motel = {
	Strength = 2,
	Materials = { Wall = Enum.Material.Plaster, Roof = Enum.Material.Concrete },
	SideWindows = true,
	Layers = {
		{ Columns = 5, Rows = 2, Size = WALL, Color = "Wall", Checked = true },
		{ Columns = 5, Rows = 2, Size = Vector3.new(6, 7.5, 6), Color = "Wall", Checked = true },
		{ Columns = 5, Rows = 1, Size = Vector3.new(6, 1.2, 15), Color = "Roof" },
	},
	Styles = {
		{ Wall = rgb(245, 180, 130), Roof = rgb(80, 160, 165) },
		{ Wall = rgb(250, 225, 170), Roof = rgb(200, 90, 80) },
	},
	Decorate = function(blocks, style, add)
		for layer = 1, 2 do
			for index, column in blocks[layer] do
				local front = column[2]
				local drop = CFrame.new(-1.2, -front.Size.Y / 2 + 2.9, 3.1)
				add(front, "Door", Vector3.new(2.2, 5.6, 0.3), drop, style.Roof)
				add(front, "Window", Vector3.new(2, 2.4, 0.3), CFrame.new(1.5, 0, 3.1), GLASS)
				if layer == 2 then
					add(front, "Balcony", Vector3.new(6, 0.5, 2), CFrame.new(0, -3.5, 4), CREAM)
				elseif index % 2 == 0 then
					add(column[1], "Window", Vector3.new(3, 3, 0.3), CFrame.new(0, 0, -3.1), GLASS)
				end
			end
		end
		local sign =
			add(blocks[3][3][1], "Sign", Vector3.new(16, 5, 0.8), CFrame.new(0, 3, 6), style.Roof)
		write(sign, Enum.NormalId.Back, "MOTEL", CREAM)
	end,
}

Kinds.WaterTower = {
	Strength = 1,
	Materials = {
		Leg = Enum.Material.Wood,
		Tank = Enum.Material.WoodPlanks,
		Top = Enum.Material.WoodPlanks,
	},
	CollapseAt = 0.5, -- topples once the legs on one side are gone
	Layers = {
		{
			Columns = 2,
			Rows = 2,
			Size = Vector3.new(3.4, 9, 3.4),
			Spacing = Vector3.new(8.4, 0, 8.4),
			Color = "Leg",
		},
		{ Columns = 1, Rows = 1, Size = Vector3.new(15, 1.6, 15), Color = "Leg" },
		{ Columns = 1, Rows = 1, Size = Vector3.new(14, 9, 14), Color = "Tank", Shape = "Tank" },
		{
			Columns = 1,
			Rows = 1,
			Size = Vector3.new(15.4, 1.4, 15.4),
			Color = "Top",
			Shape = "Tank",
		},
		{ Columns = 1, Rows = 1, Size = Vector3.new(8, 1.6, 8), Color = "Top", Shape = "Tank" },
	},
	Styles = {
		{ Leg = rgb(120, 90, 75), Tank = rgb(205, 95, 70), Top = rgb(110, 70, 60) },
		{ Leg = rgb(95, 105, 115), Tank = rgb(130, 200, 205), Top = rgb(70, 110, 120) },
	},
	Decorate = function(blocks, style, add)
		-- The tank stands on its end, so across it is the block's own up and down.
		local band = Vector3.new(1.2, 14.3, 14.3)
		local tank = blocks[3][1][1]
		add(tank, "Band", band, CFrame.new(0, 0, 0), style.Top).Shape = Enum.PartType.Cylinder
	end,
}

Kinds.PetrolStation = {
	Strength = 1,
	Materials = { Canopy = Enum.Material.Metal },
	CollapseAt = 0.5, -- it only stands on thin posts
	Layers = {
		{
			Columns = 3,
			Rows = 2,
			Size = Vector3.new(3, 9, 3),
			Spacing = Vector3.new(9, 0, 8),
			Color = "Post",
		},
		{ Columns = 3, Rows = 1, Size = Vector3.new(9, 2.4, 15), Color = "Canopy" },
	},
	Styles = {
		{ Post = rgb(240, 240, 236), Canopy = rgb(230, 70, 60) },
		{ Post = rgb(240, 240, 236), Canopy = rgb(70, 150, 220) },
	},
	Decorate = function(blocks, style, add)
		for _, column in blocks[1] do
			local pump = CFrame.new(0, -2.2, 2.4)
			add(column[2], "Pump", Vector3.new(2.6, 4.6, 1.8), pump, style.Canopy)
			local screen = CFrame.new(0, -1.2, 3.4)
			add(column[2], "Screen", Vector3.new(1.6, 1.2, 0.2), screen, GLASS)
		end
		for _, column in blocks[2] do
			add(column[1], "Trim", Vector3.new(9, 0.8, 0.3), CFrame.new(0, 0, 7.6), CREAM)
		end
		local sign = add(
			blocks[2][2][1],
			"Sign",
			Vector3.new(15, 4, 0.8),
			CFrame.new(0, 3.2, 6),
			style.Canopy
		)
		write(sign, Enum.NormalId.Back, "PETROL", CREAM)
	end,
}

Kinds.Warehouse = {
	Strength = 1,
	Materials = { Wall = Enum.Material.WoodPlanks, Roof = Enum.Material.Metal },
	Layers = {
		{ Columns = 5, Rows = 2, Size = Vector3.new(6, 10, 8), Color = "Wall", Checked = true },
		{ Columns = 5, Rows = 2, Size = Vector3.new(6, 4, 8.8), Color = "Roof", Shape = "Gable" },
	},
	Styles = {
		{ Wall = rgb(95, 140, 175), Roof = rgb(238, 244, 250) },
		{ Wall = rgb(185, 95, 80), Roof = rgb(238, 244, 250) },
	},
	Decorate = function(blocks, _, add)
		for _, row in { 1, 2 } do
			local out = if row == 1 then -4.1 else 4.1
			for column = 2, 4 do
				local size = Vector3.new(6, 7.5, 0.3)
				add(blocks[1][column][row], "Shutter", size, CFrame.new(0, -1.2, out), CHROME)
				for line = -4, 1, 2.4 do
					local slat = Vector3.new(6, 0.3, 0.4)
					local spot = CFrame.new(0, line, out * 1.03)
					add(blocks[1][column][row], "Slat", slat, spot, rgb(150, 160, 172))
				end
			end
		end
	end,
}

Kinds.Containers = {
	Strength = 2,
	Materials = {
		A = Enum.Material.Metal,
		B = Enum.Material.Metal,
		C = Enum.Material.Metal,
		D = Enum.Material.Metal,
	},
	Layers = {
		{
			Columns = 2,
			Rows = 2,
			Size = Vector3.new(12, 8.5, 7),
			Color = "A",
			Mixed = { "A", "B", "C" },
		},
		{
			Columns = 2,
			Rows = 2,
			Size = Vector3.new(12, 7, 7),
			Color = "B",
			Mixed = { "D", "A", "B" },
		},
		{ Columns = 1, Rows = 2, Size = Vector3.new(12, 7, 7), Color = "C", Mixed = { "C", "D" } },
	},
	Styles = {
		{
			A = rgb(225, 85, 70),
			B = rgb(65, 135, 205),
			C = rgb(245, 185, 65),
			D = rgb(85, 175, 125),
		},
		{
			A = rgb(240, 145, 60),
			B = rgb(95, 180, 190),
			C = rgb(200, 90, 130),
			D = rgb(90, 110, 185),
		},
	},
	Decorate = function(blocks, _, add)
		for _, layer in blocks do
			for _, column in layer do
				for _, row in { 1, #column } do
					local block = column[row]
					local out = (if row == 1 then -1 else 1) * block.Size.Z / 2
					local dark = block.Color:Lerp(rgb(30, 30, 40), 0.25)
					for x = -4.5, 4.5, 3 do
						local rib = Vector3.new(0.7, block.Size.Y - 1.4, 0.4)
						add(block, "Rib", rib, CFrame.new(x, 0, out), dark)
					end
				end
			end
		end
	end,
}

Kinds.Crane = {
	Strength = 1,
	Materials = {
		Frame = Enum.Material.Metal,
		Trim = Enum.Material.DiamondPlate,
		Cabin = Enum.Material.Metal,
	},
	CollapseAt = 0.5, -- topples once the legs on one side are gone
	Layers = {
		{
			Columns = 2,
			Rows = 2,
			Size = Vector3.new(3.4, 9, 3.4),
			Spacing = Vector3.new(10.4, 0, 9),
			Color = "Frame",
		},
		{
			Columns = 2,
			Rows = 2,
			Size = Vector3.new(3, 9, 3),
			Spacing = Vector3.new(10.4, 0, 9),
			Color = "Frame",
		},
		{ Columns = 1, Rows = 1, Size = Vector3.new(16, 3, 14), Color = "Trim" },
		{ Columns = 1, Rows = 1, Size = Vector3.new(6, 6, 7), Color = "Cabin" },
	},
	Styles = {
		{ Frame = rgb(245, 185, 55), Trim = rgb(75, 85, 105), Cabin = rgb(245, 185, 55) },
		{ Frame = rgb(230, 95, 75), Trim = rgb(75, 85, 105), Cabin = rgb(230, 95, 75) },
	},
	Decorate = function(blocks, style, add)
		local cabin = blocks[4][1][1]
		add(cabin, "Window", Vector3.new(4.6, 3, 0.3), CFrame.new(0, 0.6, 3.6), GLASS)
		add(cabin, "Boom", Vector3.new(34, 2, 2), CFrame.new(10, 4, 0), style.Frame)
		add(cabin, "Weight", Vector3.new(4, 4, 4), CFrame.new(-6, 3, 0), style.Trim)
		add(cabin, "Cable", Vector3.new(0.3, 9, 0.3), CFrame.new(24, -1.4, 0), style.Trim)
		add(cabin, "Hook", Vector3.new(1.6, 1.6, 1.6), CFrame.new(24, -6.4, 0), style.Trim)
	end,
}

-- The one building nobody should touch. It looks the same on every map, so everyone learns it.
Kinds.PuppyHotel = {
	Strength = 14, -- takes real effort to knock over
	SideWindows = true,
	HasFlowers = true,
	IsProtected = true,
	CollapseAt = 0.6, -- both rows have to go, so nobody does it by accident
	Layers = {
		{ Columns = 3, Rows = 2, Size = WALL, Color = "Wall", Mixed = { "Wall", "Stripe" } },
		{ Columns = 3, Rows = 2, Size = Vector3.new(6.6, 5, 7), Color = "Roof", Shape = "Gable" },
	},
	Styles = {
		{ Wall = rgb(255, 255, 255), Stripe = rgb(255, 170, 205), Roof = rgb(240, 90, 140) },
	},
	Decorate = function(blocks, _, add)
		local red = rgb(255, 60, 90)
		addWindows(blocks, 1, Vector3.new(2.6, 2.8, 0.3), GLASS, add)
		for _, row in { 1, 2 } do
			local out = if row == 1 then -1 else 1
			local block = blocks[1][2][row]
			add(block, "Door", Vector3.new(3, 5.6, 0.5), CFrame.new(0, -1.4, out * 3.2), red)
			-- Red and white barrier along the bottom
			for _, column in blocks[1] do
				local bar = CFrame.new(0, -2.2, out * 4)
				add(column[row], "Barrier", Vector3.new(6, 0.7, 0.4), bar, red)
				local post = CFrame.new(-2.6, -3.1, out * 4)
				add(column[row], "BarrierPost", Vector3.new(0.6, 2.4, 0.6), post, CREAM)
			end
		end
		-- A sign and a giant heart, seen from both ways along the road
		local ridge = blocks[2][2][1]
		local size = Vector3.new(17, 3.4, 0.8)
		local sign = add(ridge, "Sign", size, CFrame.new(0, 4, 3.5), red)
		write(sign, Enum.NormalId.Front, "PUPPY HOTEL", CREAM)
		write(sign, Enum.NormalId.Back, "PUPPY HOTEL", CREAM)
		local heart = CFrame.new(0, 9.4, 3.5)
		local diamond = heart * CFrame.Angles(0, 0, math.pi / 4)
		add(ridge, "Heart", Vector3.new(5, 5, 1.4), diamond, red).Material = Enum.Material.Neon
		for _, side in { -1, 1 } do
			local lobe = CFrame.new(side * 1.77, 11.17, 3.5) * CFrame.Angles(0, math.pi / 2, 0)
			local part = add(ridge, "Heart", Vector3.new(1.4, 5, 5), lobe, red)
			part.Shape = Enum.PartType.Cylinder
			part.Material = Enum.Material.Neon
		end
	end,
}

local BuildingKinds = {}

BuildingKinds.write = write
BuildingKinds.GLASS = GLASS

function BuildingKinds.get(name: string): Kind
	return Kinds[name] or error(`There is no building kind called {name}`)
end

return BuildingKinds
