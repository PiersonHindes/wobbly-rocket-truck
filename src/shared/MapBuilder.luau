--!strict
-- Makes a new map every round: it joins road pieces from a theme into one long road, then puts
-- buildings on it at random. The same seed always gives the same map, so the server and every
-- device can each build it from one short name and agree on all of it.
local Types = require(script.Parent.Maps.Types)

type Theme = Types.Theme
type Map = Types.Map

local START_LENGTH = 150 -- a straight start, with room to park and get going
local END_LENGTH = 130 -- and a straight finish
local MOST_TURN = 55 -- the road never points further than this from its first direction, in
-- degrees, so it always heads onwards and can't cross itself
local FINISH_GAP = 25 -- studs of road past the finish line

local FIRST_BUILDING = 100
local LAST_BUILDING_GAP = 30 -- before the finish line
local MOST_SIDE = 10 -- how far a building can stand from the middle of the road
local LEAST_SIDE_CHANGE = 5 -- so buildings never line up in a row
local EASY_BUILDINGS = 3 -- the first few always break in one hit

local FIRST_HOTEL = 230
local HOTEL_HALF_WIDTH = 9
local HOTEL_OVERHANG = 2 -- how far a Puppy Hotel leans over the edge of the road

local MapBuilder = {}

-- Joins pieces until the road is long enough. Pieces are often flipped left to right.
local function buildRoad(theme: Theme, random: Random): { Types.RoadPiece }
	local road: { Types.RoadPiece } = { { Length = START_LENGTH } }
	local target = random:NextInteger(theme.Length.Min, theme.Length.Max)
	local length, heading = START_LENGTH, 0
	local last = 0

	-- The heading at the end, or nil if this piece would turn too far on the way.
	local function follow(piece: { Types.RoadPiece }, flip: number): number?
		local now = heading
		for _, part in piece do
			now += (part.Turn or 0) * flip
			if math.abs(now) > MOST_TURN then
				return nil
			end
		end
		return now
	end

	while length < target - END_LENGTH do
		local index = random:NextInteger(1, #theme.Pieces)
		if index == last and #theme.Pieces > 1 then
			index = index % #theme.Pieces + 1
		end
		local piece = theme.Pieces[index]
		local flip = if random:NextInteger(1, 2) == 1 then 1 else -1
		local after = follow(piece, flip)
		if not after then
			flip = -flip
			after = follow(piece, flip)
		end
		if after then
			for _, part in piece do
				local turn = part.Turn
				table.insert(
					road,
					{ Length = part.Length, Turn = if turn then turn * flip else nil }
				)
				length += part.Length
			end
			heading = after
			last = index
		else
			-- Too twisty for either way round. A short straight keeps things moving.
			table.insert(road, { Length = 60 })
			length += 60
		end
	end
	table.insert(road, { Length = END_LENGTH })
	return road
end

local function pickStrength(theme: Theme, random: Random, count: number, last: number): number
	local roll = random:NextNumber()
	if count < EASY_BUILDINGS then
		return 1
	elseif roll < theme.SuperToughShare then
		return if last == 3 then 1 else 3 -- never two super tough ones in a row
	elseif roll < theme.SuperToughShare + theme.ToughShare then
		return if last == 3 then 1 else 2
	end
	return 1
end

local function placeBuildings(theme: Theme, random: Random, finish: number): { Types.BuildingSpot }
	local spots: { Types.BuildingSpot } = {}
	local at, side, strength = FIRST_BUILDING, 0, 1
	local lastKind = ""
	while at < finish - LAST_BUILDING_GAP do
		local kind = theme.Kinds[random:NextInteger(1, #theme.Kinds)]
		if kind == lastKind then
			kind = theme.Kinds[random:NextInteger(1, #theme.Kinds)] -- a second go, for variety
		end
		local nextSide = random:NextInteger(-MOST_SIDE, MOST_SIDE)
		while math.abs(nextSide - side) < LEAST_SIDE_CHANGE do
			nextSide = random:NextInteger(-MOST_SIDE, MOST_SIDE)
		end
		side = nextSide
		strength = pickStrength(theme, random, #spots, strength)
		if theme.NeverTough and table.find(theme.NeverTough, kind) then
			strength = 1
		end
		lastKind = kind
		table.insert(spots, {
			Kind = kind,
			At = at,
			Side = side,
			Strength = strength,
			Style = random:NextInteger(1, 1000),
		})
		at += random:NextInteger(theme.Gap.Min, theme.Gap.Max)
	end
	return spots
end

-- Puppy Hotels stand halfway between two buildings, off the edge of the road. The truck keeps
-- away from the edge, so it can never reach them.
local function placeHotels(theme: Theme, random: Random, spots: { Types.BuildingSpot })
	local side = theme.Road.Width / 2 - HOTEL_OVERHANG + HOTEL_HALF_WIDTH
	local nextAt = FIRST_HOTEL + random:NextInteger(0, 60)
	for index = 1, #spots - 1 do
		local middle = (spots[index].At + spots[index + 1].At) // 2
		if middle >= nextAt then
			local isLeft = random:NextInteger(1, 2) == 1
			table.insert(spots, {
				Kind = "PuppyHotel",
				At = middle,
				Side = if isLeft then -side else side,
			})
			nextAt = middle + random:NextInteger(theme.HotelGap.Min, theme.HotelGap.Max)
		end
	end
end

function MapBuilder.build(theme: Theme, id: string, seed: number): Map
	local random = Random.new(seed)
	local pieces = buildRoad(theme, random)
	local length = 0
	for _, piece in pieces do
		length += piece.Length
	end
	local finish = length - FINISH_GAP
	local buildings = placeBuildings(theme, random, finish)
	placeHotels(theme, random, buildings)

	local road = table.clone(theme.Road) :: any
	road.Start = Vector3.new(0, 0, length // 2)
	road.Pieces = pieces
	local map = table.clone(theme) :: any
	map.Id = id
	map.Theme = theme.Id
	map.Seed = seed
	map.Road = road
	map.StartAt = -7
	map.FinishAt = finish
	map.Buildings = buildings
	return map
end

return MapBuilder
