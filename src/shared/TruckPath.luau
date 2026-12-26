--!strict
-- Works out where the truck is from the clock. The server and every device do the same sum, so
-- the truck glides smoothly on screen while the server still decides what it hits.
-- The truck's attributes say which map, which truck and which random path to use.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Maps"))
local Road = require(Shared:WaitForChild("Road"))
local TruckSlide = require(Shared:WaitForChild("TruckSlide"))
local Trucks = require(Shared:WaitForChild("Trucks"))

local STRAIGHT_START = 55 -- drives straight this far first, past the parked bulldozers
local ROAD_EDGE_GAP = 4 -- never swerves closer than this to the pavement

local TruckPath = {}

type Trip = { map: Maps.Map, kind: Trucks.Truck, length: number, speed: number }

-- A truck's map and kind never change, so they are only looked up once. There is only ever one
-- truck, so only the latest is kept.
local lastTruck: Instance? = nil
local lastTrip: Trip? = nil

local function getTrip(truck: Instance): Trip
	if truck == lastTruck and lastTrip then
		return lastTrip
	end
	local map = Maps.get(truck:GetAttribute("Map"))
	local kind = Trucks.get(truck:GetAttribute("Kind"))
	local trip: Trip = {
		map = map,
		kind = kind,
		length = map.FinishAt - map.StartAt,
		speed = kind.Speed * map.Pace,
	}
	lastTruck, lastTrip = truck, trip
	return trip
end

function TruckPath.getLength(truck: Instance): number
	return getTrip(truck).length
end

function TruckPath.getSpeed(truck: Instance): number
	return getTrip(truck).speed
end

-- Seconds until the truck sets off, or 0 once it has.
function TruckPath.getCountdown(truck: Instance): number
	local startTime = truck:GetAttribute("StartTime")
	if type(startTime) ~= "number" then
		return 1
	end
	return math.max(0, startTime - Workspace:GetServerTimeNow())
end

function TruckPath.getDistance(truck: Instance): number
	local stopped = truck:GetAttribute("StoppedAt")
	if type(stopped) == "number" then
		return stopped
	end
	local startTime = truck:GetAttribute("StartTime")
	if type(startTime) ~= "number" then
		return 0
	end
	local driven = (Workspace:GetServerTimeNow() - startTime) * TruckPath.getSpeed(truck)
	return math.clamp(driven, 0, TruckPath.getLength(truck))
end

type Waypoint = TruckSlide.Waypoint

type Move = "Hold" | "Drift" | "Swerve" | "Jink"

local MOVES: { { move: Move, chance: number } } = {
	{ move = "Swerve", chance = 0.42 },
	{ move = "Jink", chance = 0.2 }, -- short and sudden
	{ move = "Drift", chance = 0.2 }, -- long and gentle
	{ move = "Hold", chance = 0.18 }, -- straight on, to keep everyone guessing
}
local STEEPEST = 0.42 -- most studs sideways per stud forwards
local HOTEL_CLEARANCE = 3.5 -- studs between the truck and a Puppy Hotel
local HOTEL_HALF_WIDTH, HOTEL_HALF_DEPTH = 10, 7

local function pickMove(random: Random, last: Move): Move
	local roll = random:NextNumber()
	for _, option in MOVES do
		roll -= option.chance
		if roll <= 0 then
			-- Never holds or drifts twice running.
			local isCalm = option.move == "Hold" or option.move == "Drift"
			return if isCalm and option.move == last then "Swerve" else option.move
		end
	end
	return "Swerve"
end

-- The same seed always gives the same path, so the server and every device agree on it.
-- Only the latest path is kept, because there is only ever one truck.
local lastKey = ""
local lastWaypoints: { Waypoint } = {}
local lastHotels: { TruckSlide.Hotel } = {}

local function getWaypoints(truck: Instance): ({ Waypoint }, { TruckSlide.Hotel })
	local attribute = truck:GetAttribute("PathSeed")
	local seed = if type(attribute) == "number" then attribute else 0
	local trip = getTrip(truck)
	local map, kind = trip.map, trip.kind
	local key = `{seed} {map.Id} {kind.Id}`
	if key == lastKey then
		return lastWaypoints, lastHotels
	end

	local random = Random.new(seed)
	local widest = (map.Road.Width - kind.HitSize.X) / 2 - ROAD_EDGE_GAP
	local width = math.min(kind.WeaveWidth, widest)
	local length = map.FinishAt - map.StartAt
	local hotels: { TruckSlide.Hotel } = {}
	local waypoints: { Waypoint } = { { distance = STRAIGHT_START, sideways = 0, lean = 1 } }
	local distance, sideways = STRAIGHT_START, 0
	local lastMove: Move = "Hold"

	local function add(at: number, side: number, lean: number)
		distance, sideways = at, side
		table.insert(waypoints, { distance = at, sideways = side, lean = lean })
	end

	-- Swerves about at random until this far along the road.
	local function wander(untilDistance: number)
		while distance < untilDistance do
			local move = pickMove(random, lastMove)
			lastMove = move
			local swerve = random:NextNumber(kind.SwerveMin, kind.SwerveMax)
			local nextDistance, nextSideways = swerve, sideways
			if move == "Hold" then
				nextDistance = swerve * random:NextNumber(0.5, 1.1)
			elseif move == "Drift" then
				nextDistance = swerve * random:NextNumber(1.3, 2)
				nextSideways += random:NextNumber(-0.5, 0.5) * width
			else
				-- Anywhere on the road, so it can swerve the same way twice as easily as back.
				if move == "Jink" then
					nextDistance = swerve * random:NextNumber(0.55, 0.75)
				end
				repeat
					nextSideways = random:NextNumber(-width, width)
				until math.abs(nextSideways - sideways) >= kind.SwerveChange * 0.7
			end
			nextSideways = math.clamp(nextSideways, -width, width)
			local change = math.abs(nextSideways - sideways)
			nextDistance = math.max(nextDistance, change / STEEPEST)
			add(distance + nextDistance, nextSideways, random:NextNumber(0.75, 1.35))
		end
	end

	for _, spot in map.Buildings do
		if spot.Kind ~= "PuppyHotel" then
			continue
		end
		-- Get into the free half of the road before the hotel, and stay there until it is behind.
		local at = spot.At - map.StartAt
		local reach = kind.HitSize.Z / 2 + HOTEL_HALF_DEPTH + 3
		local near = math.abs(spot.Side) - HOTEL_HALF_WIDTH - kind.HitSize.X / 2 - HOTEL_CLEARANCE
		local away = -math.sign(spot.Side)
		local closest, furthest = -near, widest -- measured away from the hotel
		local side = away * random:NextNumber(closest, math.min(furthest, closest + 7))
		local change = (width + widest) / STEEPEST
		wander(at - reach - change - kind.SwerveMax)
		-- Any move that ran on too far is dropped, so there is always room to get across.
		while #waypoints > 1 and waypoints[#waypoints].distance > at - reach - change do
			table.remove(waypoints)
		end
		local last = waypoints[#waypoints]
		distance, sideways = last.distance, last.sideways
		add(at - reach, side, 1)
		local after = away * random:NextNumber(closest, math.min(furthest, closest + 7))
		add(at + reach, after, 1)
		table.insert(hotels, { from = at - reach, to = at + reach, away = away, closest = closest })
	end
	wander(length)
	-- In rain, the same moves are made on a slippery road.
	if map.IsRaining then
		waypoints = TruckSlide.widen(waypoints, hotels, map.Road.Width, kind.HitSize)
	end
	lastKey, lastWaypoints, lastHotels = key, waypoints, hotels
	return waypoints, hotels
end

-- How far left or right of the middle the truck is, gliding from one waypoint to the next.
local function getSideways(waypoints: { Waypoint }, distance: number): number
	for index = 2, #waypoints do
		local from, to = waypoints[index - 1], waypoints[index]
		if distance <= to.distance then
			local t = math.clamp((distance - from.distance) / (to.distance - from.distance), 0, 1)
			t = t ^ to.lean
			return from.sideways + (to.sideways - from.sideways) * t * t * (3 - 2 * t)
		end
	end
	return waypoints[#waypoints].sideways
end

function TruckPath.getCFrame(truck: Instance, distance: number): CFrame
	local trip = getTrip(truck)
	local map = trip.map
	local waypoints, hotels = getWaypoints(truck)
	local function pointAt(d: number): Vector3
		return Road.getCFrame(map, map.StartAt + d, getSideways(waypoints, d)).Position
	end
	local position = pointAt(distance)
	local path = CFrame.lookAt(position, position + pointAt(distance + 1) - pointAt(distance - 1))
	if not map.IsRaining then
		return path
	end

	-- Sliding: the nose points further into the turn than the truck is going.
	local function sidewaysAt(d: number): number
		return getSideways(waypoints, d)
	end
	local swing = TruckSlide.getSwing(sidewaysAt, hotels, distance)
	local turned = path * CFrame.Angles(0, -swing, 0)
	local road = Road.getCFrame(map, map.StartAt + distance)
	local look = road:VectorToObjectSpace(turned.LookVector)
	local sideways = sidewaysAt(distance)
	local safe = TruckSlide.keepOnRoad(
		sideways,
		math.atan2(look.X, -look.Z),
		map.Road.Width,
		trip.kind.HitSize
	)
	return turned + road.RightVector * (safe - sideways)
end

return TruckPath
