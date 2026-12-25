--!strict
-- Works out where the truck is from the clock. The server and every device do the same sum, so
-- the truck glides smoothly on screen while the server still decides what it hits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local settings = Config.Truck

local EASE_IN_STUDS = 40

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

-- How far left or right of the middle the truck is. It eases in, so there is no sudden jerk.
local function getSideways(distance: number): number
	local weaving = distance - settings.StraightStart
	local ease = math.clamp(weaving / EASE_IN_STUDS, 0, 1)
	ease = ease * ease * (3 - 2 * ease)
	return -settings.WeaveWidth * ease * math.sin(2 * math.pi * weaving / settings.WeaveLength)
end

function TruckPath.getCFrame(distance: number): CFrame
	local function pointAt(d: number): Vector3
		return Vector3.new(getSideways(d), 0, settings.StartZ - d)
	end
	local direction = pointAt(distance + 1) - pointAt(distance - 1)
	local position = pointAt(distance)
	return CFrame.lookAt(position, position + direction)
end

return TruckPath
