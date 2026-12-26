--!strict
-- The first map: one straight, colourful street. Pierson tuned this one by hand, so the road,
-- the buildings and the four-second wait stay as they are.
local Types = require(script.Parent.Types)

local rgb = Color3.fromRGB

local map: Types.Map = {
	Id = "ToyTown",
	Name = "Toy Town",
	Tagline = "One straight street. What could go wrong?",
	CardColor = rgb(255, 150, 90),
	Road = {
		Start = Vector3.new(0, 0, 225),
		Pieces = { { Length = 450 } },
		Width = 52,
		PavementWidth = 10,
		Color = rgb(70, 72, 78),
		PavementColor = rgb(196, 190, 178),
		KerbColor = rgb(230, 226, 214),
		LineColor = rgb(240, 220, 120),
	},
	StartAt = -7,
	FinishAt = 435,
	HeadStart = 4,
	Pace = 1,
	-- All of them block the middle of the road, where the truck will go.
	Buildings = {
		{ Kind = "ToyHouse", At = 95, Side = -6 },
		{ Kind = "ToyHouse", At = 131, Side = 6 },
		{ Kind = "ToyHouse", At = 167, Side = -4 },
		{ Kind = "ToyHouse", At = 203, Side = 7 },
		{ Kind = "ToyHouse", At = 239, Side = -7 },
		{ Kind = "ToyHouse", At = 275, Side = 5 },
		{ Kind = "ToyHouse", At = 311, Side = -6 },
		{ Kind = "ToyHouse", At = 347, Side = 4 },
		{ Kind = "ToyHouse", At = 383, Side = -7 },
		{ Kind = "ToyHouse", At = 419, Side = 6 },

		{ Kind = "ToyHouse", At = 149, Side = -12 },
		{ Kind = "ToyHouse", At = 185, Side = 12 },
		{ Kind = "ToyHouse", At = 221, Side = -12 },
		{ Kind = "ToyHouse", At = 293, Side = 12 },
		{ Kind = "ToyHouse", At = 329, Side = -12 },
		{ Kind = "ToyHouse", At = 365, Side = 12 },
	},
	GroundColor = rgb(122, 194, 96),
	GroundMaterial = Enum.Material.Grass,
	Scenery = {
		{ Prop = "Lamp", Every = 50, Out = -8.5, Offset = 20 },
		{ Prop = "RoundTree", Every = 34, Out = 7, Spread = 6, Scale = NumberRange.new(0.8, 1.2) },
		{ Prop = "Bench", Every = 75, Out = -2.5, Offset = 45, Sides = "Alternate" },
		{ Prop = "PicketFence", Every = 12, Out = 2 },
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
		{ Prop = "Hill", Every = 110, Out = 130, Spread = 40, Colors = { rgb(120, 190, 100) } },
		{ Prop = "Cloud", Every = 120, Out = 60, Spread = 100, Scale = NumberRange.new(0.8, 1.5) },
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

return map
