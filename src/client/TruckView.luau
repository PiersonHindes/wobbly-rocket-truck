--!strict
-- Moves the truck smoothly on this device and shows its hearts, countdown and result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Rubble = require(script.Parent:WaitForChild("Rubble"))
local TruckPath = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TruckPath"))

local WOBBLE_DEGREES = 2.5

local TruckView = {}

local function getSignText(truck: Model): string
	local result = truck:GetAttribute("Result")
	if result == "Won" then
		return "Made it!"
	elseif result == "Lost" then
		return "BOOM!"
	end
	local countdown = TruckPath.getCountdown(truck)
	if countdown > 0 then
		return `Leaving in {math.ceil(countdown)}`
	end
	local hearts = truck:GetAttribute("Hearts")
	return string.rep("❤️", if type(hearts) == "number" then hearts else 0)
end

local function blowUp(truck: Model)
	local explosion = Instance.new("Explosion")
	explosion.BlastPressure = 0 -- just for show
	explosion.BlastRadius = 20
	explosion.DestroyJointRadiusPercent = 0
	explosion.Position = truck:GetPivot().Position + Vector3.new(0, 5, 0)
	explosion.Parent = Workspace

	for _, part in truck:GetDescendants() do
		if part:IsA("BasePart") then
			Rubble.burst(part, Vector3.zero)
			part.Transparency = 1
			part.CanCollide = false
		end
	end
end

local function watchTruck(truck: Model)
	local sign = truck:WaitForChild("Sign")
	local label = sign:WaitForChild("Label") :: TextLabel
	local hasBlownUp = false

	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function()
		if not truck.Parent then
			connection:Disconnect()
			return
		end

		local distance = TruckPath.getDistance(truck)
		local isMoving = TruckPath.getCountdown(truck) == 0 and not truck:GetAttribute("Result")
		local tilt = if isMoving then math.sin(distance * 0.6) * WOBBLE_DEGREES else 0
		truck:PivotTo(TruckPath.getCFrame(truck, distance) * CFrame.Angles(0, 0, math.rad(tilt)))

		local text = getSignText(truck)
		if label.Text ~= text then
			label.Text = text
		end

		if truck:GetAttribute("Result") == "Lost" and not hasBlownUp then
			hasBlownUp = true
			blowUp(truck)
		end
	end)
end

function TruckView.start()
	local function onChild(child: Instance)
		if child.Name == "Truck" and child:IsA("Model") then
			watchTruck(child)
		end
	end
	Workspace.ChildAdded:Connect(onChild)
	for _, child in Workspace:GetChildren() do
		task.spawn(onChild, child)
	end
end

return TruckView
