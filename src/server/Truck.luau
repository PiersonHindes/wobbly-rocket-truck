--!strict
-- Runs the rocket truck: what it hits, how many hearts are left, and whether it makes it.
-- The truck's attributes tell every device what to show (see src/client/TruckView.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Buildings = require(script.Parent.Buildings)
local Config = require(ReplicatedStorage.Shared.Config)
local TruckModel = require(script.Parent.TruckModel)
local TruckPath = require(ReplicatedStorage.Shared.TruckPath)

local settings = Config.Truck
-- A touch narrower than the truck looks, so near misses count as misses.
local HIT_SIZE = Vector3.new(6.4, 7, 21)
local HIT_CENTER = CFrame.new(0, 4, 0)

local random = Random.new()

local current: Model? = nil

local Truck = {}

-- Drives the truck down the street once. Returns true if it made it.
function Truck.run(): boolean
	local truck = TruckModel.build()
	truck:SetAttribute("PathSeed", random:NextInteger(1, 1000000))
	truck:PivotTo(TruckPath.getCFrame(truck, 0))
	truck:SetAttribute("Hearts", settings.Hearts)
	truck:SetAttribute("StartTime", Workspace:GetServerTimeNow() + settings.StartDelay)
	truck.Parent = Workspace
	current = truck

	local hearts = settings.Hearts
	while true do
		RunService.Heartbeat:Wait()
		local distance = TruckPath.getDistance(truck)
		local hits = Buildings.crush(TruckPath.getCFrame(truck, distance) * HIT_CENTER, HIT_SIZE)
		if hits > 0 then
			hearts = math.max(0, hearts - hits)
			truck:SetAttribute("Hearts", hearts)
		end

		if hearts == 0 or distance >= TruckPath.LENGTH then
			local won = hearts > 0
			truck:SetAttribute("StoppedAt", distance)
			truck:SetAttribute("Result", if won then "Won" else "Lost")
			return won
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
