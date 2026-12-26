--!strict
-- A city avenue with sharp corners and buildings up to six floors high. The towers need two
-- passes, or two bulldozers side by side.
local Types = require(script.Parent.Types)

local rgb = Color3.fromRGB

local theme: Types.Theme = {
	Id = "BigCity",
	Name = "Big City",
	Tagline = "Tall towers. Bring friends.",
	CardColor = rgb(110, 140, 230),
	Road = {
		Width = 60,
		PavementWidth = 12,
		Color = rgb(74, 78, 90),
		PavementColor = rgb(186, 188, 198),
		KerbColor = rgb(222, 224, 230),
		LineColor = rgb(250, 215, 90),
	},
	HeadStart = 6,
	Pace = 0.92,
	Pieces = {
		{ { Length = 180 } },
		{ { Length = 90, Turn = 60 }, { Length = 180 } },
		{ { Length = 100, Turn = -70 }, { Length = 200 } },
		{ { Length = 90, Turn = 45 }, { Length = 150 } },
		{
			{ Length = 100, Turn = 65 },
			{ Length = 120 },
			{ Length = 100, Turn = -65 },
			{ Length = 60 },
		},
		{
			{ Length = 90, Turn = 40 },
			{ Length = 80 },
			{ Length = 90, Turn = -40 },
			{ Length = 80 },
		},
	},
	Length = NumberRange.new(2450, 3000),
	Kinds = { "Shop", "Shop", "Apartment", "Apartment", "Office", "Office", "Tower" },
	Gap = NumberRange.new(88, 124),
	HotelGap = NumberRange.new(850, 1150),
	GroundColor = rgb(172, 176, 184),
	GroundMaterial = Enum.Material.SmoothPlastic,
	Backdrop = {
		Shape = "Towers",
		Colors = { rgb(130, 150, 190), rgb(186, 160, 164), rgb(158, 176, 200), rgb(204, 188, 160) },
	},
	Scenery = {
		{
			Prop = "CitySide",
			Every = 270,
			Out = 0,
			Offset = 200,
			Sides = "Alternate",
			Length = 220,
		},
		{ Prop = "ParkedCar", Every = 58, Out = -7, Offset = 34, Sides = "Alternate" },
		{
			Prop = "Skyscraper",
			Every = 52,
			Out = 82,
			Spread = 8,
			Offset = 24,
			Scale = NumberRange.new(1.2, 1.6),
			Colors = { rgb(130, 150, 190), rgb(190, 160, 160), rgb(160, 175, 200) },
		},
		{ Prop = "Lamp", Every = 44, Out = -10.5, Offset = 20 },
		{
			Prop = "RoundTree",
			Every = 30,
			Out = -3,
			Offset = 8,
			Scale = NumberRange.new(0.6, 0.75),
		},
		{ Prop = "Bench", Every = 60, Out = -4, Offset = 36, Sides = "Alternate" },
		{ Prop = "Hydrant", Every = 88, Out = -9.5, Offset = 30, Sides = "Alternate" },
		{
			Prop = "Skyscraper",
			Every = 40,
			Out = 34,
			Spread = 6,
			Offset = 5,
			Colors = {
				rgb(150, 170, 205),
				rgb(210, 170, 150),
				rgb(170, 195, 190),
				rgb(200, 190, 215),
				rgb(225, 205, 160),
			},
		},
		{ Prop = "Cloud", Every = 170, Out = 60, Spread = 80, Scale = NumberRange.new(1, 1.6) },
		{
			Prop = "Skyscraper",
			Every = 74,
			Out = 150,
			Spread = 60,
			Offset = 10,
			Scale = NumberRange.new(1.5, 2.2),
			Colors = { rgb(140, 158, 195), rgb(196, 166, 158), rgb(168, 186, 196) },
		},
	},
	CanRain = true,
	Lighting = {
		ClockTime = 15,
		Latitude = 35,
		Brightness = 2.5,
		Ambient = rgb(125, 125, 140),
		OutdoorAmbient = rgb(150, 152, 170),
		HazeColor = rgb(205, 215, 240),
		HazeDensity = 0.24,
		Tint = rgb(250, 248, 255),
		Saturation = 0.14,
		Contrast = 0.07,
	},
}

return theme
