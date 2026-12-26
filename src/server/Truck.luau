--!strict
-- Runs the rocket truck: what it hits, how many hearts are left, and whether it makes it.
-- The truck's attributes tell every device what to show (see src/client/Vehicles/TruckView.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Buildings = require(script.Parent.Buildings)
local TruckModel = require(script.Parent.TruckModel)
local TruckPath = require(ReplicatedStorage.Shared.TruckPath)
local Trucks = require(ReplicatedStorage.Shared.Trucks)
local World = require(script.Parent.World)

local HIT_CENTER = CFrame.new(0, 4, 0)

local random = Random.new()

local current: Model? = nil

local Truck = {}

-- How far the truck has driven, or 0 while it waits or when there isn't one.
function Truck.getDistance(): number
	return if current then TruckPath.getDistance(current) else 0
end

-- Drives one truck down the road. Returns whether it made it, how many hearts were left,
-- and how much of the road it covered, from 0 to 1.
function Truck.run(kind: Trucks.Truck): (boolean, number, number)
	local map = World.getMap()
	local truck = TruckModel.build(kind.Id)
	truck:SetAttribute("Map", map.Id)
	truck:SetAttribute("Kind", kind.Id)
	truck:SetAttribute("PathSeed", random:NextInteger(1, 1000000))
	truck:PivotTo(TruckPath.getCFrame(truck, 0))
	truck:SetAttribute("Hearts", kind.Hearts)
	local wait = map.HeadStart + kind.ExtraWait
	truck:SetAttribute("StartTime", Workspace:GetServerTimeNow() + wait)
	truck.Parent = Workspace
	current = truck

	local length = TruckPath.getLength(truck)
	local hearts = kind.Hearts
	while true do
		RunService.Heartbeat:Wait()
		local distance = TruckPath.getDistance(truck)
		local hits =
			Buildings.crush(TruckPath.getCFrame(truck, distance) * HIT_CENTER, kind.HitSize)
		local mistakes = Buildings.takeMistakes()
		local culprit = mistakes[1]
		if hits > 0 or culprit then
			hearts = math.max(0, hearts - hits - #mistakes)
			-- Set first, so devices know why the heart went.
			truck:SetAttribute("Culprit", if culprit then culprit.DisplayName else nil)
			truck:SetAttribute("CulpritId", if culprit then culprit.UserId else nil)
			truck:SetAttribute("Hearts", hearts)
		end

		if hearts == 0 or distance >= length then
			local won = hearts > 0
			truck:SetAttribute("StoppedAt", distance)
			truck:SetAttribute("Result", if won then "Won" else "Lost")
			return won, hearts, distance / length
		end
	end
end

-- Takes the truck away, ready for the next round.
function Truck.clear()
	if current then
		current:Destroy()
		current = nil
	end
end

return Truck
