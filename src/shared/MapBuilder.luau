--!strict
-- Makes a new map every round: it joins road pieces from a theme into one long road, then puts
-- buildings on it at random. The same seed and number of players always give the same map, so the server and every
-- device can each build it from one short name and agree on all of it.
local BuildingKinds = require(script.Parent.BuildingKinds)
local Config = require(script.Parent.Config)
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
local PAIR_SIDE = 15 -- how far from the middle each of a pair stands
local EASY_BUILDINGS = 3 -- the first few always break in one hit
local HARD = 3 -- hits per block that count as hard

-- Puppy Hotels stand on one half of the road, and the other half is always free. That leaves room
-- for the truck, which steers round them (see TruckPath.luau), and for players.
local FIRST_HOTEL = 520
local HOTEL_SIDE_MIN, HOTEL_SIDE_MAX = 10, 13
local HOTEL_ROOM = 80 -- clear road before and after one

local difficulty = Config.Difficulty

local MapBuilder = {}

-- Joins pieces until the road is long enough. Pieces are often flipped left to right.
local function buildRoad(theme: Theme, random: Random, stretch: number): { Types.RoadPiece }
	local road: { Types.RoadPiece } = { { Length = START_LENGTH } }
	local target = random:NextInteger(theme.Length.Min, theme.Length.Max) * stretch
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

-- A kind of building for the next spot. How tough it is comes from the kind, so players can tell by
-- looking. The first few are easy, and two hard ones never come in a row.
local function pickKind(
	theme: Theme,
	random: Random,
	count: number,
	last: string,
	extra: number
): string
	local lastStrength = if last == "" then 1 else BuildingKinds.get(last).Strength
	local function isAllowed(name: string): boolean
		local strength = BuildingKinds.get(name).Strength
		if count < EASY_BUILDINGS then
			return strength == 1
		end
		return strength < HARD or lastStrength < HARD
	end
	-- More friends, more tough buildings.
	local wantsTough = random:NextNumber() < extra * difficulty.Tough
	local fallback = ""
	for try = 1, 12 do
		local name = theme.Kinds[random:NextInteger(1, #theme.Kinds)]
		if isAllowed(name) then
			fallback = name
			local isTough = BuildingKinds.get(name).Strength > 1
			-- Try for something different, but not for ever.
			if try > 6 or ((not wantsTough or isTough) and name ~= last) then
				return name
			end
		end
	end
	if fallback == "" then
		for _, name in theme.Kinds do
			if isAllowed(name) then
				return name
			end
		end
	end
	return if fallback ~= "" then fallback else theme.Kinds[1]
end

-- Extra is how many players there are after the first.
local function placeBuildings(
	theme: Theme,
	random: Random,
	finish: number,
	extra: number
): { Types.BuildingSpot }
	local spots: { Types.BuildingSpot } = {}
	local at, side = FIRST_BUILDING, 0
	local lastKind = ""
	local closer = difficulty.Gaps * (1 - extra * difficulty.CloserBuildings)
	local nextHotel = FIRST_HOTEL + random:NextInteger(0, 250)
	while at < finish - LAST_BUILDING_GAP do
		if at >= nextHotel and at < finish - HOTEL_ROOM * 2 then
			local hotelSide = random:NextInteger(HOTEL_SIDE_MIN, HOTEL_SIDE_MAX)
			local isLeft = random:NextInteger(1, 2) == 1
			table.insert(spots, {
				Kind = "PuppyHotel",
				At = at,
				Side = if isLeft then -hotelSide else hotelSide,
			})
			nextHotel = at + random:NextInteger(theme.HotelGap.Min, theme.HotelGap.Max)
			at += HOTEL_ROOM
			continue
		end
		local kind = pickKind(theme, random, #spots, lastKind, extra)
		local nextSide = random:NextInteger(-MOST_SIDE, MOST_SIDE)
		while math.abs(nextSide - side) < LEAST_SIDE_CHANGE do
			nextSide = random:NextInteger(-MOST_SIDE, MOST_SIDE)
		end
		side = nextSide
		lastKind = kind
		-- With friends, some stretches have a building on each side. One player can't clear both in
		-- a single pass.
		local isPair = #spots >= EASY_BUILDINGS and random:NextNumber() < extra * difficulty.Pairs
		local sides = if isPair then { -PAIR_SIDE, PAIR_SIDE } else { side }
		for _, spotSide in sides do
			table.insert(spots, {
				Kind = kind,
				At = at,
				Side = spotSide,
				Style = random:NextInteger(1, 1000),
			})
		end
		local gap = math.floor(random:NextInteger(theme.Gap.Min, theme.Gap.Max) * closer)
		at += if at + gap >= nextHotel then math.max(gap, HOTEL_ROOM) else gap
	end
	return spots
end

-- About half of all maps are in daylight. It has its own dice, so it never changes the road.
local function pickTime(seed: number): Types.Time
	local roll = Random.new(seed + 77):NextNumber()
	return if roll < 0.45 then "Day" elseif roll < 0.7 then "Sunset" else "Night"
end

-- Rain has its own dice too.
function MapBuilder.pickRain(theme: Theme, seed: number): boolean
	return theme.CanRain == true and Random.new(seed + 5077):NextNumber() < Config.Rain.Chance
end

function MapBuilder.build(theme: Theme, id: string, seed: number, players: number): Map
	local extra = math.clamp(players, 1, difficulty.MostPlayers) - 1
	-- A faster truck gets a longer road, so races still take about a minute.
	local faster = difficulty.Pace * (1 + extra * difficulty.TruckPace)
	local random = Random.new(seed)
	local pieces = buildRoad(theme, random, faster)
	local length = 0
	for _, piece in pieces do
		length += piece.Length
	end
	local finish = length - FINISH_GAP
	local buildings = placeBuildings(theme, random, finish, extra)

	local road = table.clone(theme.Road) :: any
	road.Start = Vector3.new(0, 0, length // 2)
	road.Pieces = pieces
	local map = table.clone(theme) :: any
	map.Id = id
	map.Theme = theme.Id
	map.Seed = seed
	map.Time = pickTime(seed)
	map.IsRaining = MapBuilder.pickRain(theme, seed)
	map.Players = extra + 1
	map.Pace = theme.Pace * faster
	map.Road = road
	map.StartAt = -7
	map.FinishAt = finish
	map.Buildings = buildings
	return map
end

return MapBuilder
