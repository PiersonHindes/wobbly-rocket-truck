--!strict
-- Tight bends between warehouses, cranes and stacks of shipping containers.
local Types = require(script.Parent.Types)

local rgb = Color3.fromRGB

local theme: Types.Theme = {
	Id = "SnowyHarbour",
	Name = "Snowy Harbour",
	Tagline = "Tight bends. Watch the cranes!",
	CardColor = rgb(110, 200, 225),
	Road = {
		Width = 54,
		PavementWidth = 8,
		Color = rgb(84, 92, 106),
		PavementColor = rgb(206, 216, 226),
		KerbColor = rgb(236, 242, 248),
		LineColor = rgb(255, 205, 90),
	},
	HeadStart = 5,
	Pace = 0.96,
	Pieces = {
		{ { Length = 90, Turn = -55 }, { Length = 110 } },
		{ { Length = 100, Turn = 70 }, { Length = 90 } },
		{ { Length = 90, Turn = 50 }, { Length = 100 } },
		{ { Length = 110, Turn = -60 }, { Length = 100 } },
		{
			{ Length = 100, Turn = 55 },
			{ Length = 70 },
			{ Length = 110, Turn = -55 },
			{ Length = 60 },
		},
		{ { Length = 100, Turn = 45 }, { Length = 100, Turn = -45 }, { Length = 40 } },
		{ { Length = 120 } },
	},
	Length = NumberRange.new(2550, 3200),
	Kinds = { "Containers", "Containers", "Warehouse", "Warehouse", "Crane" },
	Gap = NumberRange.new(54, 78),
	HotelGap = NumberRange.new(900, 1250),
	GroundColor = rgb(232, 240, 247),
	GroundMaterial = Enum.Material.Snow,
	Backdrop = {
		Shape = "Mountains",
		Colors = { rgb(122, 142, 172), rgb(104, 126, 158), rgb(140, 158, 184) },
	},
	Scenery = {
		{
			Prop = "HarbourSide",
			Every = 380,
			Out = 0,
			Offset = 230,
			Sides = "Alternate",
			Length = 200,
		},
		{
			Prop = "Patch",
			Every = 56,
			Out = 12,
			Spread = 70,
			Colors = { rgb(216, 230, 242), rgb(246, 250, 255) },
		},
		{
			Prop = "SnowPine",
			Every = 26,
			Out = 66,
			Spread = 60,
			Offset = 10,
			Scale = NumberRange.new(1.1, 1.9),
		},
		{ Prop = "Lamp", Every = 55, Out = -7, Offset = 25 },
		{ Prop = "Bollard", Every = 12, Out = 1 },
		{ Prop = "SnowPine", Every = 32, Out = 9, Spread = 22, Scale = NumberRange.new(0.9, 1.5) },
		{ Prop = "Snowman", Every = 120, Out = 8, Spread = 6, Offset = 70, Sides = "Alternate" },
		{ Prop = "CrateStack", Every = 80, Out = 6, Spread = 6, Offset = 40, Sides = "Alternate" },
		{ Prop = "DockWater", Every = 95, Out = 62, Offset = 45 },
		{
			Prop = "FarHouse",
			Every = 110,
			Out = 160,
			Spread = 100,
			Offset = 40,
			Colors = { rgb(196, 92, 80), rgb(96, 140, 176), rgb(230, 196, 120) },
		},
		{
			Prop = "FarPine",
			Every = 13,
			Out = 122,
			Spread = 180,
			Offset = 5,
			Scale = NumberRange.new(1, 2),
			Colors = { rgb(84, 134, 122), rgb(70, 120, 108) },
		},
	},
	Weather = "Snow",
	Lighting = {
		ClockTime = 10,
		Latitude = 45,
		Brightness = 2.2,
		Ambient = rgb(135, 145, 165),
		OutdoorAmbient = rgb(160, 170, 190),
		HazeColor = rgb(215, 230, 245),
		HazeDensity = 0.32,
		Tint = rgb(240, 247, 255),
		Saturation = 0.12,
		Contrast = 0.05,
	},
}

return theme
