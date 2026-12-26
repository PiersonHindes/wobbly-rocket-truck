--!strict
-- How the truck slides on a wet road. It takes the truck's dry route and gives back a wilder one:
-- wider swerves that run on too far and then slide back, with the back end swinging out.
-- TruckPath.luau uses this for the truck's real route, so what it hits always matches what you see.
local Config = require(script.Parent.Config)

-- Lean says whether the truck turns early (below 1) or late (above 1) on the way to this point.
export type Waypoint = { distance: number, sideways: number, lean: number }

-- The stretch beside a Puppy Hotel. Away is the free side (-1 or 1), and Closest is the least the
-- truck must keep to that side.
export type Hotel = { from: number, to: number, away: number, closest: number }

local settings = Config.Rain

local STEEPEST = 0.5 -- most studs sideways per stud forwards, except when dodging a hotel
local REAL_SWERVE = 5 -- moves smaller than this don't run on past the end
local BACK_DISTANCE = 26 -- studs it takes to slide back
local BACK_SHARE = 0.4 -- but never more than this much of the way to the next move
local EDGE_GAP = 1.5 -- the truck's corners stay this far inside the pavement
local LOOKS_WIDER = 0.6 -- each side of a truck sticks out this much past its HitSize
local BEND_REACH = 9 -- studs ahead and behind that say how hard it is turning
local HARD_BEND = 0.03 -- a turn this sharp swings the back end most of the way out
local HOTEL_FADE = 30 -- the back end swings in again this far from a hotel

local TruckSlide = {}

-- Everything stays between the same limits, so the truck can't slide off the road or into a hotel.
function TruckSlide.widen(
	dry: { Waypoint },
	hotels: { Hotel },
	roadWidth: number,
	size: Vector3
): { Waypoint }
	local tail = size.Z / 2 * math.sin(math.rad(settings.TailSwing))
	local limit = roadWidth / 2 - EDGE_GAP - size.X / 2 - LOOKS_WIDER - tail * 0.6
	local wet: { Waypoint } = { dry[1] }
	local at, side = dry[1].distance, dry[1].sideways

	local function add(distance: number, sideways: number, lean: number)
		at, side = distance, sideways
		table.insert(wet, { distance = distance, sideways = sideways, lean = lean })
	end

	for index = 2, #dry do
		local point = dry[index]
		local after = dry[index + 1]
		local beside: Hotel? = nil
		for _, hotel in hotels do
			if point.distance >= hotel.from - 0.01 and point.distance <= hotel.to + 0.01 then
				beside = hotel
			end
		end
		local low, high = -limit, limit
		if beside then
			low = if beside.away > 0 then beside.closest else low
			high = if beside.away < 0 then -beside.closest else high
		else
			local reach = (point.distance - at) * STEEPEST
			low, high = math.max(low, side - reach), math.min(high, side + reach)
		end

		local goal = math.clamp(point.sideways * settings.TruckWider, low, high)
		local change = goal - side
		local extra = 0
		if math.abs(change) >= REAL_SWERVE then
			local most = math.min(math.abs(change) * settings.TruckSlide, settings.MostSlide)
			extra = math.sign(change) * most
		end
		local furthest = math.clamp(goal + extra, low, high)
		add(point.distance, furthest, point.lean)

		local room = if after then (after.distance - point.distance) * BACK_SHARE else BACK_DISTANCE
		if extra ~= 0 then
			local back = math.clamp(furthest - extra, low, high)
			add(point.distance + math.min(BACK_DISTANCE, room), back, 1)
		end
	end
	return wet
end

-- How far the back end swings out here, in radians. Positive points the nose further right.
function TruckSlide.getSwing(
	getSideways: (distance: number) -> number,
	hotels: { Hotel },
	distance: number
): number
	local ahead, behind = getSideways(distance + BEND_REACH), getSideways(distance - BEND_REACH)
	local bend = (ahead + behind - 2 * getSideways(distance)) / BEND_REACH ^ 2 / HARD_BEND
	local swing = bend / math.sqrt(1 + bend * bend) * math.rad(settings.TailSwing)
	for _, hotel in hotels do
		local gap = math.max(hotel.from - distance, distance - hotel.to, 0)
		swing *= math.min(1, gap / HOTEL_FADE)
	end
	return swing
end

-- Sideways, brought in if a corner of a truck at this angle would poke over the edge of the road.
function TruckSlide.keepOnRoad(
	sideways: number,
	angle: number,
	roadWidth: number,
	size: Vector3
): number
	local reach = math.abs(math.sin(angle)) * size.Z / 2
		+ math.cos(angle) * (size.X / 2 + LOOKS_WIDER)
	local room = roadWidth / 2 - EDGE_GAP - reach
	return math.clamp(sideways, -room, room)
end

return TruckSlide
