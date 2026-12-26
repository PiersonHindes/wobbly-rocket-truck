--!strict
-- Works out where the truck is from the clock. The server and every device do the same sum, so
-- the truck glides smoothly on screen while the server still decides what it hits.
-- The truck's attributes say which map, which truck and which random path to use.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Maps"))
local Road = require(Shared:WaitForChild("Road"))
local Trucks = require(Shared:WaitForChild("Trucks"))

local STRAIGHT_START = 55 -- drives straight this far first, past the parked bulldozers
local ROAD_EDGE_GAP = 4 -- never swerves closer than this to the pavement

local TruckPath = {}

function TruckPath.getLength(truck: Instance): number
	local map = Maps.get(truck:GetAttribute("Map"))
	return map.FinishAt - map.StartAt
end

function TruckPath.getSpeed(truck: Instance): number
	return Trucks.get(truck:GetAttribute("Kind")).Speed * Maps.get(truck:GetAttribute("Map")).Pace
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

type Waypoint = { distance: number, sideways: number }

-- The same seed always gives the same path, so the server and every device agree on it.
-- Only the latest path is kept, because there is only ever one truck.
local lastKey = ""
local lastWaypoints: { Waypoint } = {}

local function getWaypoints(truck: Instance): { Waypoint }
	local attribute = truck:GetAttribute("PathSeed")
	local seed = if type(attribute) == "number" then attribute else 0
	local map = Maps.get(truck:GetAttribute("Map"))
	local kind = Trucks.get(truck:GetAttribute("Kind"))
	local key = `{seed} {map.Id} {kind.Id}`
	if key == lastKey then
		return lastWaypoints
	end

	local random = Random.new(seed)
	local width = math.min(kind.WeaveWidth, (map.Road.Width - kind.HitSize.X) / 2 - ROAD_EDGE_GAP)
	local length = map.FinishAt - map.StartAt
	local waypoints: { Waypoint } = { { distance = STRAIGHT_START, sideways = 0 } }
	local distance, sideways = STRAIGHT_START, 0
	while distance < length do
		distance += random:NextNumber(kind.SwerveMin, kind.SwerveMax)
		local nextSideways = random:NextNumber(-width, width)
		while math.abs(nextSideways - sideways) < kind.SwerveChange do
			nextSideways = random:NextNumber(-width, width)
		end
		sideways = nextSideways
		table.insert(waypoints, { distance = distance, sideways = sideways })
	end
	lastKey, lastWaypoints = key, waypoints
	return waypoints
end

-- How far left or right of the middle the truck is, gliding from one waypoint to the next.
local function getSideways(waypoints: { Waypoint }, distance: number): number
	for index = 2, #waypoints do
		local from, to = waypoints[index - 1], waypoints[index]
		if distance <= to.distance then
			local t = math.clamp((distance - from.distance) / (to.distance - from.distance), 0, 1)
			return from.sideways + (to.sideways - from.sideways) * t * t * (3 - 2 * t)
		end
	end
	return waypoints[#waypoints].sideways
end

function TruckPath.getCFrame(truck: Instance, distance: number): CFrame
	local map = Maps.get(truck:GetAttribute("Map"))
	local waypoints = getWaypoints(truck)
	local function pointAt(d: number): Vector3
		return Road.getCFrame(map, map.StartAt + d, getSideways(waypoints, d)).Position
	end
	local position = pointAt(distance)
	return CFrame.lookAt(position, position + pointAt(distance + 1) - pointAt(distance - 1))
end

return TruckPath
