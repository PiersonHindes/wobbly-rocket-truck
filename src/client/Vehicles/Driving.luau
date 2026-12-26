--!strict
-- Moves your own bulldozer. The seat already turns WASD, arrow keys, gamepads and the phone
-- thumbstick into ThrottleFloat and SteerFloat, so this only passes them on as speeds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Maps = require(ReplicatedStorage.Shared:WaitForChild("Maps"))
local Upgrades = require(ReplicatedStorage.Shared:WaitForChild("Upgrades"))
local Smashing = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Smashing"))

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

-- Bulldozers stay put until you have picked how to play and the race is ready to start.
local function isHeld(): boolean
	local status = ReplicatedStorage:FindFirstChild("Round")
	return Players.LocalPlayer:GetAttribute("Mode") == nil
		or not status
		or status:GetAttribute("Phase") == "Waiting"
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

local function getTopSpeed(): number
	local player = Players.LocalPlayer
	return if Driving.isBoosting()
		then Upgrades.getBoost(player).Speed
		else Upgrades.getEngine(player).Speed
end

local function isWet(): boolean
	local status = ReplicatedStorage:FindFirstChild("Round")
	local id = status and status:GetAttribute("Map")
	return type(id) == "string" and Maps.get(id).IsRaining
end

-- The share of its usual sideways grip a bulldozer has on a wet road. Speed, braking and turning stay
-- the same. A slow bulldozer never needs all its grip, so in rain it loses more of it. That way rain
-- feels just as slippery before and after buying upgrades.
local function getWetGrip(): number
	local needed = getTopSpeed() * turnSpeed / settings.SideGrip
	return Config.Rain.SideGrip * math.min(1, needed)
end

-- Drag is how much speed is lost to whatever you are smashing, from 0 to 1.
local function setSpeeds(seat: VehicleSeat, throttle: number, steer: number, drag: number)
	local model = seat.Parent
	local chassis = model and model:FindFirstChild("Chassis")
	local drive = chassis and chassis:FindFirstChild("Drive")
	local turn = chassis and chassis:FindFirstChild("Turn")
	if not (drive and drive:IsA("LinearVelocity") and turn and turn:IsA("AngularVelocity")) then
		return
	end
	local topSpeed = if throttle >= 0 then getTopSpeed() * (1 - drag) else settings.ReverseSpeed
	-- Ploughing slows you harder than the engine alone could.
	local normalForce = drive:GetAttribute("NormalForce")
	if typeof(normalForce) ~= "Vector3" then
		normalForce = drive.MaxAxesForce
		drive:SetAttribute("NormalForce", normalForce)
	end
	local grip = 1 + (Config.Smashing.SlowGrip - 1) * math.min(1, drag * 2)
	local sideGrip, forwards = 1, throttle * topSpeed
	if isWet() then
		sideGrip = getWetGrip()
		-- Sliding sideways uses up some of the top speed. Otherwise a long slide would keep getting
		-- faster, and the server would put the bulldozer back for speeding.
		local velocity = (chassis :: BasePart).AssemblyLinearVelocity
		local cframe = (chassis :: BasePart).CFrame
		local sideways = velocity:Dot(cframe.RightVector)
		local left = math.sqrt(math.max(0, getTopSpeed() ^ 2 - sideways ^ 2))
		if forwards > left then
			forwards = left
			if velocity:Dot(cframe.LookVector) > left then
				grip = math.max(grip, Config.Smashing.SlowGrip)
			end
		end
	end
	drive.MaxAxesForce = (normalForce :: Vector3) * Vector3.new(sideGrip, 1, grip)
	-- Forward is -Z, and turning right is a negative turn around Y.
	drive.VectorVelocity = Vector3.new(0, 0, -forwards)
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
			setSpeeds(currentSeat, 0, 0, 0) -- climbed out: brake
		end
		currentSeat = seat
		if seat and isHeld() then
			currentSteer = 0
			Smashing.stop()
			setSpeeds(seat, 0, 0, 0)
		elseif seat then
			local throttle, steer = readControls(seat)
			currentSteer = easeSteer(currentSteer, steer, deltaTime)
			local chassis = Driving.getChassis()
			local drag = 0
			if chassis then
				drag = Smashing.step(chassis, deltaTime, Driving.isBoosting(), getTopSpeed())
			end
			setSpeeds(seat, throttle, currentSteer, drag)
		else
			currentSteer = 0
			Smashing.stop()
		end
	end)
end

return Driving
