--!strict
-- Shows blocks breaking. Your own hits show at once, without waiting for the server.
-- If the server doesn't agree within a moment, the block comes back.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Rubble = require(script.Parent:WaitForChild("Rubble"))
local SmashZone = require(ReplicatedStorage.Shared:WaitForChild("SmashZone"))

local settings = Config.Smashing

-- Blocks this device has already broken, waiting for the server to agree.
local guessed: { [BasePart]: boolean } = {}

local Smashing = {}

local function isBroken(block: BasePart): boolean
	return block:GetAttribute("Broken") == true
end

local function watchBlock(block: Instance)
	if not block:IsA("BasePart") then
		return
	end
	block:GetAttributeChangedSignal("Broken"):Connect(function()
		if isBroken(block) and not guessed[block] then
			Rubble.burst(block, Vector3.zero)
		end
		guessed[block] = nil
	end)
end

local function guessBroken(block: BasePart, push: Vector3)
	guessed[block] = true
	SmashZone.setBlockVisible(block, false)
	Rubble.burst(block, push)
	task.delay(settings.GuessSeconds, function()
		if guessed[block] then
			guessed[block] = nil
			SmashZone.setBlockVisible(block, true)
		end
	end)
end

-- Called every physics step while you are driving.
function Smashing.step(chassis: BasePart, deltaTime: number)
	local velocity = chassis.AssemblyLinearVelocity
	-- Look slightly ahead, so blocks give way before the bulldozer bumps to a stop.
	local reach = settings.DriverReach + velocity.Magnitude * deltaTime * 1.5
	local hits = 0
	for _, block in SmashZone.getBlocks(chassis:GetPivot(), reach) do
		if not isBroken(block) and not guessed[block] then
			guessBroken(block, velocity)
			hits += 1
		end
	end

	-- Each block takes a bite out of your speed, so a building feels solid.
	if hits > 0 and velocity.Magnitude > settings.SlowestSpeed then
		local kept = velocity.Magnitude * (1 - settings.SlowPerBlock) ^ hits
		chassis.AssemblyLinearVelocity = velocity.Unit * math.max(kept, settings.SlowestSpeed)
	end
end

function Smashing.start()
	Rubble.start()
	CollectionService:GetInstanceAddedSignal(SmashZone.BLOCK_TAG):Connect(watchBlock)
	for _, block in CollectionService:GetTagged(SmashZone.BLOCK_TAG) do
		watchBlock(block)
	end
end

return Smashing
