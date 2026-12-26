--!strict
-- Works out where the truck is from the clock. The server and every device do the same sum, so
-- the truck glides smoothly on screen while the server still decides what it hits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local settings = Config.Truck

local TruckPath = {}

TruckPath.LENGTH = settings.StartZ - settings.FinishZ

-- Seconds until the truck sets off, or 0 once it has.
function TruckPath.getCountdown(truck: Instance): number
	local startTime = truck:GetAttribute("StartTime")
	if type(startTime) ~= "number" then
		return settings.StartDelay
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
	local driven = (Workspace:GetServerTimeNow() - startTime) * settings.Speed
	return math.clamp(driven, 0, TruckPath.LENGTH)
end

type Waypoint = { distance: number, sideways: number }

-- The same seed always gives the same path, so the server and every device agree on it.
-- Only the latest path is kept, because there is only ever one truck.
local lastSeed: number? = nil
local lastWaypoints: { Waypoint } = {}

local function getWaypoints(seed: number): { Waypoint }
	if seed == lastSeed then
		return lastWaypoints
	end
	local random = Random.new(seed)
	local width = settings.WeaveWidth
	local waypoints: { Waypoint } = { { distance = settings.StraightStart, sideways = 0 } }
	local distance, sideways = settings.StraightStart, 0
	while distance < TruckPath.LENGTH do
		distance += random:NextNumber(settings.SwerveMin, settings.SwerveMax)
		local nextSideways = random:NextNumber(-width, width)
		while math.abs(nextSideways - sideways) < settings.SwerveChange do
			nextSideways = random:NextNumber(-width, width)
		end
		sideways = nextSideways
		table.insert(waypoints, { distance = distance, sideways = sideways })
	end
	lastSeed, lastWaypoints = seed, waypoints
	return waypoints
end

-- How far left or right of the middle the truck is, gliding from one waypoint to the next.
local function getSideways(seed: number, distance: number): number
	local waypoints = getWaypoints(seed)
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
	local attribute = truck:GetAttribute("PathSeed")
	local seed = if type(attribute) == "number" then attribute else 0
	local function pointAt(d: number): Vector3
		return Vector3.new(getSideways(seed, d), 0, settings.StartZ - d)
	end
	local position = pointAt(distance)
	return CFrame.lookAt(position, position + pointAt(distance + 1) - pointAt(distance - 1))
end

return TruckPath
