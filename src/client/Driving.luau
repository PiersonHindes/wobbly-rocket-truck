--!strict
-- Moves your own bulldozer. The seat already turns WASD, arrow keys, gamepads and the phone
-- thumbstick into ThrottleFloat and SteerFloat, so this only passes them on as speeds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Smashing = require(script.Parent:WaitForChild("Smashing"))

local settings = Config.Bulldozer
local turnSpeed = math.rad(settings.TurnSpeed)

local currentSeat: VehicleSeat? = nil

local Driving = {}

-- The bulldozer you are driving, or nil if you are on foot.
function Driving.getChassis(): BasePart?
	local chassis = currentSeat and currentSeat.AssemblyRootPart
	return if chassis and chassis.Name == "Chassis" then chassis else nil
end

-- Whether your boost is running. The server says when it ends.
function Driving.isBoosting(): boolean
	local untilTime = Players.LocalPlayer:GetAttribute("BoostUntil")
	return type(untilTime) == "number" and Workspace:GetServerTimeNow() < untilTime
end

-- A thumbstick pushed diagonally only reaches about 0.7 each way, but W + D gives a full 1 and 1.
-- This stretches the stick so phone players can also turn at full speed.
local function readControls(seat: VehicleSeat): (number, number)
	local throttle, steer = seat.ThrottleFloat, seat.SteerFloat
	local largest = math.max(math.abs(throttle), math.abs(steer))
	if largest == 0 then
		return 0, 0
	end
	local stretch = math.sqrt(throttle ^ 2 + steer ^ 2) / largest
	return math.clamp(throttle * stretch, -1, 1), math.clamp(steer * stretch, -1, 1)
end

-- Builds steering up while it is held, so a quick tap is a nudge and a hold is a full turn.
-- Letting go, or switching sides, straightens up quickly first.
local function easeSteer(current: number, target: number, deltaTime: number): number
	local isBuildingUp = current * target >= 0 and math.abs(target) > math.abs(current)
	local seconds = if isBuildingUp then settings.TurnEaseIn else settings.TurnEaseOut
	local goal = if current * target < 0 then 0 else target
	local step = deltaTime / seconds
	return current + math.clamp(goal - current, -step, step)
end

local function setSpeeds(seat: VehicleSeat, throttle: number, steer: number)
	local model = seat.Parent
	local chassis = model and model:FindFirstChild("Chassis")
	local drive = chassis and chassis:FindFirstChild("Drive")
	local turn = chassis and chassis:FindFirstChild("Turn")
	if not (drive and drive:IsA("LinearVelocity") and turn and turn:IsA("AngularVelocity")) then
		return
	end
	local topSpeed = settings.ReverseSpeed
	if throttle >= 0 then
		topSpeed = if Driving.isBoosting() then Config.Boost.Speed else settings.ForwardSpeed
	end
	-- Forward is -Z, and turning right is a negative turn around Y.
	drive.VectorVelocity = Vector3.new(0, 0, -throttle * topSpeed)
	turn.AngularVelocity = Vector3.new(0, -steer * turnSpeed, 0)
end

function Driving.start()
	local currentSteer = 0

	RunService.PreSimulation:Connect(function(deltaTime)
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seatPart = humanoid and humanoid.SeatPart
		local seat = if seatPart and seatPart:IsA("VehicleSeat") then seatPart else nil

		if currentSeat and currentSeat ~= seat then
			setSpeeds(currentSeat, 0, 0) -- climbed out: brake
		end
		currentSeat = seat
		if seat then
			local throttle, steer = readControls(seat)
			currentSteer = easeSteer(currentSteer, steer, deltaTime)
			setSpeeds(seat, throttle, currentSteer)
			local chassis = Driving.getChassis()
			if chassis then
				Smashing.step(chassis, deltaTime, Driving.isBoosting())
			end
		else
			currentSteer = 0
		end
	end)
end

return Driving
