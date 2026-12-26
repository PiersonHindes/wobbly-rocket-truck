--!strict
-- Moves the truck smoothly on this device and shows its hearts, countdown and result.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Particles = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Particles"))
local Mood = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("Mood"))
local RubblePiles =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("RubblePiles"))
local Rubble = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Rubble"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Maps = require(Shared:WaitForChild("Maps"))
local TruckPath = require(Shared:WaitForChild("TruckPath"))
local Trucks = require(Shared:WaitForChild("Trucks"))

local SPRING, DAMPING = 210, 13 -- bouncy, but it settles
local BUMP_HEIGHT = 1.9 -- more than real life, so it shows from the high camera
local CRUNCH_SECONDS = 0.12

-- One springy movement: up and down, nose to tail, or side to side.
type Spring = { at: number, speed: number }

local TruckView = {}

local function moveSpring(spring: Spring, goal: number, deltaTime: number): number
	spring.speed += ((goal - spring.at) * SPRING - spring.speed * DAMPING) * deltaTime
	spring.at += spring.speed * deltaTime
	return spring.at
end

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
	Particles.boom(position)
	if not Attributes.isInLobby(Players.LocalPlayer) then
		Particles.shake(1)
		Sounds.play("Boom")
	end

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
	if not Attributes.isInLobby(Players.LocalPlayer) then
		Sounds.play("Win")
		Sounds.play("Cheer")
	end
	local base = truck:GetPivot()
	for index, color in CONFETTI do
		local side = if index % 2 == 0 then -22 else 22
		Particles.confetti((base * CFrame.new(side, 8, -8)).Position, color)
		task.wait(0.35)
		if not truck.Parent then
			return
		end
	end
end

local function watchTruck(truck: Model)
	local sign = truck:WaitForChild("Sign")
	local label = sign:WaitForChild("Label") :: TextLabel
	local kind = Trucks.get(truck:GetAttribute("Kind"))
	local wobble = kind.Wobble
	local axle, track = kind.HitSize.Z * 0.38, kind.HitSize.X * 0.5
	local lift: Spring = { at = 0, speed = 0 }
	local pitch: Spring = { at = 0, speed = 0 }
	local roll: Spring = { at = 0, speed = 0 }
	local lastCrunch = 0

	-- Rocks the truck over whatever its four wheels are on, and crushes it.
	local function rideOver(path: CFrame, deltaTime: number, isMoving: boolean): CFrame
		local wheels = {
			path * Vector3.new(-track, 0, -axle),
			path * Vector3.new(track, 0, -axle),
			path * Vector3.new(-track, 0, axle),
			path * Vector3.new(track, 0, axle),
		}
		local heights: { number } = {}
		for index, wheel in wheels do
			heights[index] = RubblePiles.getHeight(wheel) * BUMP_HEIGHT
		end
		if isMoving then
			local isCrunching = false
			for index = 1, 2 do
				isCrunching = RubblePiles.press(wheels[index], deltaTime * 0.35, 1) or isCrunching
			end
			if isCrunching and os.clock() - lastCrunch > CRUNCH_SECONDS then
				lastCrunch = os.clock()
				local nose = path * Vector3.new(0, 1, -axle)
				Particles.thud(nose)
				Sounds.playAt("Crunch", nose)
				Rubble.kick(nose, 9, path.LookVector * 26)
			end
		end
		local front, back = (heights[1] + heights[2]) / 2, (heights[3] + heights[4]) / 2
		local left, right = (heights[1] + heights[3]) / 2, (heights[2] + heights[4]) / 2
		-- Long frames would make a spring explode.
		local step = math.min(deltaTime, 1 / 30)
		local up = moveSpring(lift, (front + back) / 2, step)
		local nose = moveSpring(pitch, math.atan2(front - back, axle * 2), step)
		local lean = moveSpring(roll, math.atan2(right - left, track * 2), step)
		return path * CFrame.new(0, math.max(0, up), 0) * CFrame.Angles(nose, 0, lean)
	end
	local hasBlownUp, hasCelebrated = false, false

	for _, part in truck:GetChildren() do
		if part.Name == "Fizz" and part:IsA("BasePart") then
			Particles.addFizz(part)
		end
	end
	local body = truck:WaitForChild("Base") :: BasePart
	local isDark = Maps.get(truck:GetAttribute("Map")).Time ~= "Day"
	Mood.addHeadlights(body, kind.HitSize.Z / 2, isDark)
	local engine, fizz = Sounds.loop("TruckEngine", body), Sounds.loop("Fizz", body)
	fizz.player.Volume = fizz.volume

	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function(deltaTime)
		if not truck.Parent then
			connection:Disconnect()
			return
		end

		local distance = TruckPath.getDistance(truck)
		local isMoving = TruckPath.getCountdown(truck) == 0 and not truck:GetAttribute("Result")
		local tilt = if isMoving then math.sin(distance * 0.6) * wobble else 0
		local path = TruckPath.getCFrame(truck, distance)
		truck:PivotTo(rideOver(path, deltaTime, isMoving) * CFrame.Angles(0, 0, math.rad(tilt)))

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
