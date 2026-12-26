--!strict
-- A long avenue with sharp corners and buildings four to six floors high. The towers need two
-- passes, or two bulldozers side by side.
local Types = require(script.Parent.Types)

local rgb = Color3.fromRGB

local map: Types.Map = {
	Id = "BigCity",
	Name = "Big City",
	Tagline = "Tall towers. Bring friends.",
	CardColor = rgb(110, 140, 230),
	Road = {
		Start = Vector3.new(0, 0, 380),
		Pieces = {
			{ Length = 150 },
			{ Length = 70, Turn = 60 },
			{ Length = 180 },
			{ Length = 80, Turn = -70 },
			{ Length = 200 },
			{ Length = 70, Turn = 45 },
			{ Length = 190 },
		},
		Width = 60,
		PavementWidth = 12,
		Color = rgb(74, 78, 90),
		PavementColor = rgb(186, 188, 198),
		KerbColor = rgb(222, 224, 230),
		LineColor = rgb(250, 215, 90),
	},
	StartAt = -7,
	FinishAt = 915,
	HeadStart = 6,
	Pace = 0.75,
	Buildings = {
		{ Kind = "Shop", At = 100, Side = -7 },
		{ Kind = "Office", At = 140, Side = 6 },
		{ Kind = "Apartment", At = 245, Side = -5 },
		{ Kind = "Tower", At = 292, Side = 7 },
		{ Kind = "Shop", At = 335, Side = -10 },
		{ Kind = "Office", At = 378, Side = 3 },
		{ Kind = "Apartment", At = 505, Side = 6 },
		{ Kind = "Tower", At = 552, Side = -6 },
		{ Kind = "Shop", At = 595, Side = 10 },
		{ Kind = "Office", At = 640, Side = -4 },
		{ Kind = "Apartment", At = 778, Side = -6 },
		{ Kind = "Shop", At = 818, Side = 9 },
		{ Kind = "Tower", At = 858, Side = -3 },
		{ Kind = "Office", At = 898, Side = 6 },
	},
	GroundColor = rgb(172, 176, 184),
	GroundMaterial = Enum.Material.SmoothPlastic,
	Scenery = {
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
	},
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

return map
