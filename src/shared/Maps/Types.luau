--!strict
-- What a map description contains. To add a map, copy one of the files beside this one,
-- change it, and add it to the list in init.luau.

-- One stretch of road. Turn is how many degrees it bends to the right (negative = left).
export type RoadPiece = { Length: number, Turn: number? }

export type Road = {
	Start: Vector3,
	Pieces: { RoadPiece },
	Width: number,
	PavementWidth: number,
	Color: Color3,
	PavementColor: Color3,
	KerbColor: Color3,
	LineColor: Color3,
}

-- Kind is a name from src/server/BuildingKinds.luau. At is studs along the road, and Side is
-- studs to the right of the middle (negative = left).
export type BuildingSpot = { Kind: string, At: number, Side: number }

-- Repeats one prop from src/client/Props.luau all along the road.
export type SceneryRule = {
	Prop: string,
	Every: number, -- studs between them
	Out: number, -- studs from the edge of the pavement
	Spread: number?, -- up to this much further out, at random
	Offset: number?, -- studs along the road before the first one
	Sides: ("Both" | "Left" | "Right" | "Alternate")?,
	Scale: NumberRange?,
	Colors: { Color3 }?,
}

export type Lighting = {
	ClockTime: number,
	Latitude: number,
	Brightness: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	HazeColor: Color3,
	HazeDensity: number,
	Tint: Color3,
	Saturation: number,
	Contrast: number,
}

export type Map = {
	Id: string,
	Name: string,
	Tagline: string,
	CardColor: Color3,
	Road: Road,
	StartAt: number, -- where the truck starts, in studs along the road
	FinishAt: number,
	HeadStart: number, -- seconds before the truck sets off
	Pace: number, -- 1 = trucks drive at their normal speed on this map
	Buildings: { BuildingSpot },
	GroundColor: Color3,
	GroundMaterial: Enum.Material,
	Scenery: { SceneryRule },
	Weather: "Snow"?,
	Lighting: Lighting,
}

return nil
