--!strict
-- What a map theme contains. MapBuilder.luau turns a theme into a different map every round.
-- To add a theme, copy one of the files beside this one, change it, and add it to init.luau.

-- One stretch of road. Turn is how many degrees it bends to the right (negative = left).
export type RoadPiece = { Length: number, Turn: number? }

export type RoadLook = {
	Width: number,
	PavementWidth: number,
	Color: Color3,
	PavementColor: Color3,
	KerbColor: Color3,
	LineColor: Color3,
}

export type Road = RoadLook & {
	Start: Vector3,
	Pieces: { RoadPiece },
}

-- Kind is a name from src/shared/BuildingKinds.luau, which also says how tough it is. At is studs along the road, and Side is
-- studs to the right of the middle (negative = left).
-- Style picks one of the kind's colour schemes and signs.
export type BuildingSpot = {
	Kind: string,
	At: number,
	Side: number,
	Style: number?,
}

-- Repeats one prop from src/client/World/Props.luau all along the road.
export type SceneryRule = {
	Prop: string,
	Every: number, -- studs between them
	Out: number, -- studs from the edge of the pavement
	Spread: number?, -- up to this much further out, at random
	Offset: number?, -- studs along the road before the first one
	Sides: ("Both" | "Left" | "Right" | "Alternate")?,
	Length: number?, -- for side streets: how far they run away from the road, in studs
	Scale: NumberRange?,
	Colors: { Color3 }?,
}

export type Time = "Day" | "Sunset" | "Night"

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

-- What fills the horizon, all the way round the map. See src/client/World/Backdrop.luau.
export type Backdrop = {
	Shape: "Hills" | "Towers" | "Mesas" | "Mountains",
	Colors: { Color3 },
}

type Look = {
	Id: string,
	Name: string,
	Tagline: string,
	CardColor: Color3,
	HeadStart: number, -- seconds before the truck sets off
	Pace: number, -- 1 = trucks drive at their normal speed on this map
	GroundColor: Color3,
	GroundMaterial: Enum.Material,
	Scenery: { SceneryRule },
	Backdrop: Backdrop,
	Weather: ("Snow" | "Leaves")?,
	CanRain: boolean?, -- some races here are rainy
	Lighting: Lighting,
}

export type Theme = Look & {
	Road: RoadLook,
	Pieces: { { RoadPiece } }, -- short stretches of road, joined in a random order
	Length: NumberRange, -- how long the whole road can be, in studs
	Kinds: { string }, -- buildings to pick from; list one twice to see it more often
	Gap: NumberRange, -- studs from one building to the next
	HotelGap: NumberRange, -- studs between Puppy Hotels
}

-- One finished map, made from a theme.
export type Map = Look & {
	Theme: string,
	Time: Time,
	IsRaining: boolean,
	Seed: number,
	Players: number, -- how many players it was made for
	Road: Road,
	StartAt: number, -- where the truck starts, in studs along the road
	FinishAt: number,
	Buildings: { BuildingSpot },
}

return nil
