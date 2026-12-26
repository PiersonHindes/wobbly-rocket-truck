--!strict
-- One long, straight, colourful street. It always stays straight, with
-- a four-second wait: those are Pierson's choices.
local Types = require(script.Parent.Types)

local rgb = Color3.fromRGB

local theme: Types.Theme = {
	Id = "ToyTown",
	Name = "Toy Town",
	Tagline = "One straight street. What could go wrong?",
	CardColor = rgb(255, 150, 90),
	Road = {
		Width = 52,
		PavementWidth = 10,
		Color = rgb(70, 72, 78),
		PavementColor = rgb(196, 190, 178),
		KerbColor = rgb(230, 226, 214),
		LineColor = rgb(240, 220, 120),
	},
	HeadStart = 4,
	Pace = 1,
	Pieces = {
		{ { Length = 150 } },
		{ { Length = 200 } },
	},
	Length = NumberRange.new(2700, 3300),
	Kinds = { "ToyHouse", "ToyHouse", "ToyGable", "ToyGable", "Shop", "Apartment" },
	Gap = NumberRange.new(54, 88),
	HotelGap = NumberRange.new(950, 1300),
	GroundColor = rgb(122, 194, 96),
	GroundMaterial = Enum.Material.Grass,
	Backdrop = {
		Shape = "Hills",
		Colors = { rgb(112, 184, 94), rgb(96, 168, 88), rgb(130, 196, 104) },
	},
	Scenery = {
		{
			Prop = "TownSide",
			Every = 250,
			Out = 0,
			Offset = 170,
			Sides = "Alternate",
			Length = 185,
		},
		{
			Prop = "Patch",
			Every = 60,
			Out = 26,
			Spread = 80,
			Colors = { rgb(140, 205, 105), rgb(108, 180, 88) },
		},
		{
			Prop = "RoundTree",
			Every = 30,
			Out = 74,
			Spread = 40,
			Offset = 14,
			Scale = NumberRange.new(1, 1.5),
		},
		{
			Prop = "Balloon",
			Every = 420,
			Out = 110,
			Spread = 60,
			Offset = 240,
			Sides = "Alternate",
		},
		{ Prop = "ParkedCar", Every = 110, Out = -5, Offset = 90, Sides = "Alternate" },
		{ Prop = "Lamp", Every = 50, Out = -8.5, Offset = 20 },
		{ Prop = "RoundTree", Every = 34, Out = 7, Spread = 6, Scale = NumberRange.new(0.8, 1.2) },
		{ Prop = "Bench", Every = 75, Out = -2.5, Offset = 45, Sides = "Alternate" },
		{ Prop = "PicketFence", Every = 24, Out = 2 },
		{ Prop = "ToyBlocks", Every = 90, Out = 22, Spread = 10, Offset = 30, Sides = "Alternate" },
		{ Prop = "FlowerPatch", Every = 28, Out = 12, Spread = 22, Offset = 9 },
		{
			Prop = "TownHouse",
			Every = 36,
			Out = 40,
			Spread = 8,
			Offset = 8,
			Colors = {
				rgb(245, 160, 130),
				rgb(250, 220, 140),
				rgb(150, 200, 230),
				rgb(180, 220, 160),
				rgb(230, 180, 220),
			},
		},
		{ Prop = "Cloud", Every = 120, Out = 60, Spread = 100, Scale = NumberRange.new(0.8, 1.5) },
		{
			Prop = "FarHouse",
			Every = 44,
			Out = 150,
			Spread = 110,
			Offset = 20,
			Colors = {
				rgb(245, 170, 140),
				rgb(250, 224, 150),
				rgb(160, 205, 230),
				rgb(186, 222, 168),
				rgb(232, 190, 222),
			},
		},
		{
			Prop = "FarTree",
			Every = 13,
			Out = 122,
			Spread = 180,
			Offset = 5,
			Scale = NumberRange.new(0.9, 1.7),
			Colors = { rgb(98, 172, 86), rgb(82, 152, 78), rgb(122, 186, 92) },
		},
	},
	Lighting = {
		ClockTime = 13.5,
		Latitude = 25,
		Brightness = 2.6,
		Ambient = rgb(120, 120, 130),
		OutdoorAmbient = rgb(150, 150, 160),
		HazeColor = rgb(200, 225, 245),
		HazeDensity = 0.22,
		Tint = rgb(255, 250, 240),
		Saturation = 0.18,
		Contrast = 0.06,
	},
}

return theme
