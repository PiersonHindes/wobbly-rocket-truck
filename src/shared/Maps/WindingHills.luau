--!strict
-- A country road that sweeps left and right between barns, cottages and windmills.
local Types = require(script.Parent.Types)

local rgb = Color3.fromRGB

local theme: Types.Theme = {
	Id = "WindingHills",
	Name = "Winding Hills",
	Tagline = "Sweeping bends and flying hay.",
	CardColor = rgb(120, 190, 90),
	Road = {
		Width = 52,
		PavementWidth = 6,
		Color = rgb(112, 104, 98),
		PavementColor = rgb(176, 150, 105),
		KerbColor = rgb(150, 126, 88),
		LineColor = rgb(245, 225, 130),
	},
	HeadStart = 5,
	Pace = 0.95,
	Pieces = {
		{ { Length = 170, Turn = 50 }, { Length = 60 } },
		{ { Length = 200, Turn = -75 }, { Length = 50 } },
		{ { Length = 180, Turn = 60 }, { Length = 60 } },
		{ { Length = 150, Turn = -45 }, { Length = 90 } },
		{ { Length = 140, Turn = 30 }, { Length = 140, Turn = -30 } },
		{ { Length = 200, Turn = 45 }, { Length = 200, Turn = -45 }, { Length = 40 } },
		{ { Length = 130 } },
	},
	Length = NumberRange.new(2650, 3350),
	Kinds = { "Cottage", "Cottage", "Barn", "Barn", "Windmill" },
	Gap = NumberRange.new(60, 88),
	ToughShare = 0.25,
	SuperToughShare = 0.12,
	HotelGap = NumberRange.new(950, 1300),
	GroundColor = rgb(134, 184, 84),
	GroundMaterial = Enum.Material.Grass,
	Scenery = {
		{
			Prop = "RoundTree",
			Every = 42,
			Out = 9,
			Spread = 24,
			Scale = NumberRange.new(0.9, 1.5),
			Colors = { rgb(98, 160, 70), rgb(130, 180, 70), rgb(220, 160, 70) },
		},
		{ Prop = "RailFence", Every = 14, Out = 2 },
		{ Prop = "HayBale", Every = 60, Out = 12, Spread = 24, Offset = 25 },
		{ Prop = "Sheep", Every = 65, Out = 12, Spread = 26, Offset = 12, Sides = "Alternate" },
		{ Prop = "FlowerPatch", Every = 48, Out = 6, Spread = 30, Offset = 20 },
		{ Prop = "CropField", Every = 150, Out = 45, Spread = 6, Offset = 60, Sides = "Alternate" },
		{
			Prop = "Hill",
			Every = 130,
			Out = 100,
			Spread = 50,
			Scale = NumberRange.new(0.9, 1.6),
			Colors = { rgb(124, 176, 80), rgb(150, 190, 90) },
		},
		{ Prop = "Cloud", Every = 190, Out = 50, Spread = 110, Scale = NumberRange.new(1, 1.8) },
	},
	Lighting = {
		ClockTime = 16.2,
		Latitude = 30,
		Brightness = 2.7,
		Ambient = rgb(125, 115, 110),
		OutdoorAmbient = rgb(150, 142, 135),
		HazeColor = rgb(245, 225, 190),
		HazeDensity = 0.26,
		Tint = rgb(255, 246, 226),
		Saturation = 0.16,
		Contrast = 0.06,
	},
}

return theme
