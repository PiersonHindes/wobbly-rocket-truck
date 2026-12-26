--!strict
-- The longest theme: a wide, fast road past diners, motels, water towers and petrol stations.
local Types = require(script.Parent.Types)

local rgb = Color3.fromRGB

local theme: Types.Theme = {
	Id = "DesertHighway",
	Name = "Desert Highway",
	Tagline = "Long, wide and very, very hot.",
	CardColor = rgb(240, 170, 80),
	Road = {
		Width = 68,
		PavementWidth = 6,
		Color = rgb(92, 84, 82),
		PavementColor = rgb(214, 176, 122),
		KerbColor = rgb(236, 208, 160),
		LineColor = rgb(255, 226, 120),
	},
	HeadStart = 8,
	Pace = 0.9,
	Pieces = {
		{ { Length = 230, Turn = 30 }, { Length = 150 } },
		{ { Length = 260, Turn = -55 }, { Length = 170 } },
		{ { Length = 240, Turn = 45 }, { Length = 100 } },
		{ { Length = 150, Turn = -20 }, { Length = 100 } },
		{ { Length = 300, Turn = 50 }, { Length = 120 }, { Length = 300, Turn = -50 } },
		{ { Length = 250 } },
		{ { Length = 320 } },
	},
	Length = NumberRange.new(2450, 3050),
	Kinds = { "Diner", "PetrolStation", "WaterTower", "Motel" },
	Gap = NumberRange.new(90, 130),
	ToughShare = 0.24,
	SuperToughShare = 0.12,
	HotelGap = NumberRange.new(1050, 1400),
	GroundColor = rgb(226, 188, 126),
	GroundMaterial = Enum.Material.Sand,
	Scenery = {
		{
			Prop = "DesertSide",
			Every = 340,
			Out = 0,
			Offset = 230,
			Sides = "Alternate",
			Length = 135,
		},
		{ Prop = "Lamp", Every = 110, Out = -4, Offset = 50, Sides = "Alternate" },
		{
			Prop = "Patch",
			Every = 56,
			Out = 12,
			Spread = 100,
			Colors = { rgb(238, 204, 146), rgb(210, 168, 108) },
		},
		{
			Prop = "Cactus",
			Every = 30,
			Out = 60,
			Spread = 70,
			Offset = 12,
			Scale = NumberRange.new(1, 2),
		},
		{ Prop = "Balloon", Every = 760, Out = 80, Spread = 40, Offset = 420, Sides = "Alternate" },
		{ Prop = "Cactus", Every = 38, Out = 8, Spread = 34, Scale = NumberRange.new(0.8, 1.5) },
		{ Prop = "Rock", Every = 55, Out = 10, Spread = 40, Scale = NumberRange.new(0.6, 1.6) },
		{ Prop = "DryBush", Every = 46, Out = 4, Spread = 40, Offset = 15 },
		{ Prop = "Billboard", Every = 260, Out = 14, Offset = 140, Sides = "Alternate" },
		{ Prop = "PowerPole", Every = 70, Out = 6, Offset = 30, Sides = "Left" },
		{
			Prop = "Mesa",
			Every = 190,
			Out = 95,
			Spread = 45,
			Scale = NumberRange.new(0.8, 1.5),
			Colors = { rgb(205, 120, 80), rgb(220, 140, 90) },
		},
	},
	Lighting = {
		ClockTime = 14.5,
		Latitude = 15,
		Brightness = 2.9,
		Ambient = rgb(135, 120, 105),
		OutdoorAmbient = rgb(165, 150, 130),
		HazeColor = rgb(250, 220, 175),
		HazeDensity = 0.28,
		Tint = rgb(255, 244, 222),
		Saturation = 0.15,
		Contrast = 0.07,
	},
}

return theme
