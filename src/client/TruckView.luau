--!strict
-- Moves the truck smoothly on this device and shows its hearts, countdown and result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent:WaitForChild("Effects"))
local Rubble = require(script.Parent:WaitForChild("Rubble"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TruckPath = require(Shared:WaitForChild("TruckPath"))
local Trucks = require(Shared:WaitForChild("Trucks"))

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
	local position = truck:GetPivot().Position + Vector3.new(0, 5, 0)
	Effects.boom(position)
	Effects.shake(1)
	Sounds.play("Boom")

	for _, part in truck:GetDescendants() do
		if part:IsA("BasePart") then
			Rubble.burst(part, Vector3.zero)
			part.Transparency = 1
			part.CanCollide = false
		elseif part:IsA("ParticleEmitter") then
			part.Enabled = false
		end
	end
end

local CONFETTI = {
	Color3.fromRGB(255, 100, 110),
	Color3.fromRGB(255, 215, 80),
	Color3.fromRGB(100, 215, 130),
	Color3.fromRGB(100, 170, 255),
	Color3.fromRGB(200, 130, 250),
}

-- Fires confetti from both sides of the finish line.
local function celebrate(truck: Model)
	Sounds.play("Win")
	Sounds.play("Cheer")
	local base = truck:GetPivot()
	for index, color in CONFETTI do
		local side = if index % 2 == 0 then -22 else 22
		Effects.confetti((base * CFrame.new(side, 8, -8)).Position, color)
		task.wait(0.35)
		if not truck.Parent then
			return
		end
	end
end

local function watchTruck(truck: Model)
	local sign = truck:WaitForChild("Sign")
	local label = sign:WaitForChild("Label") :: TextLabel
	local wobble = Trucks.get(truck:GetAttribute("Kind")).Wobble
	local hasBlownUp, hasCelebrated = false, false

	for _, part in truck:GetChildren() do
		if part.Name == "Fizz" and part:IsA("BasePart") then
			Effects.addFizz(part)
		end
	end
	local body = truck:WaitForChild("Base") :: BasePart
	local engine, fizz = Sounds.loop("TruckEngine", body), Sounds.loop("Fizz", body)
	fizz.player.Volume = fizz.volume

	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function()
		if not truck.Parent then
			connection:Disconnect()
			return
		end

		local distance = TruckPath.getDistance(truck)
		local isMoving = TruckPath.getCountdown(truck) == 0 and not truck:GetAttribute("Result")
		local tilt = if isMoving then math.sin(distance * 0.6) * wobble else 0
		truck:PivotTo(TruckPath.getCFrame(truck, distance) * CFrame.Angles(0, 0, math.rad(tilt)))

		-- The engine idles during the countdown and stops once the race is over.
		engine.player.PlaybackSpeed = if isMoving then 0.75 else 0.5
		engine.player.Volume = if truck:GetAttribute("Result")
			then 0
			else engine.volume * (if isMoving then 1 else 0.5)

		local text = getSignText(truck)
		if label.Text ~= text then
			label.Text = text
		end

		if truck:GetAttribute("Result") == "Won" and not hasCelebrated then
			hasCelebrated = true
			task.spawn(celebrate, truck)
		end
		if truck:GetAttribute("Result") == "Lost" and not hasBlownUp then
			hasBlownUp = true
			fizz.player.Volume = 0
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
