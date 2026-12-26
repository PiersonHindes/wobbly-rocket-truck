--!strict
-- Shows blocks breaking. Your own hits show at once, without waiting for the server.
-- If the server doesn't agree within a moment, the block comes back.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local Items = require(ReplicatedStorage.Shared:WaitForChild("Items"))
local Rubble = require(script.Parent:WaitForChild("Rubble"))
local SmashZone = require(ReplicatedStorage.Shared:WaitForChild("SmashZone"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local settings = Config.Smashing

local SMASH_SHAKE = 0.3
local COLLAPSE_SHAKE = 0.45
local SHAKE_RANGE = 90 -- buildings further away than this don't shake your camera

-- Blocks this device has already broken, waiting for the server to agree.
local guessed: { [BasePart]: boolean } = {}

local Smashing = {}

local function isBroken(block: BasePart): boolean
	return block:GetAttribute("Broken") == true
end

-- Rubble, dust and noise for one block, in the style of whoever broke it.
local function showBreak(block: BasePart, push: Vector3, player: Player?)
	Rubble.burst(block, push)
	-- The free dust, if the truck did it.
	local item = if player then Items.getEquipped(player, "Smash") else Items.find("DustSmash")
	if item then
		Effects.smash(block.Position, item)
	end
	Sounds.playAt("Smash", block.Position)
end

local function watchBuilding(building: Instance)
	building:GetAttributeChangedSignal("Collapsing"):Connect(function()
		if not building:IsA("Model") then
			return
		end
		local position = building:GetBoundingBox().Position
		Effects.collapse(position * Vector3.new(1, 0, 1) + Vector3.new(0, 4, 0))
		Sounds.playAt("Collapse", position)
		local camera = Workspace.CurrentCamera
		if camera and (camera.Focus.Position - position).Magnitude < SHAKE_RANGE then
			Effects.shake(COLLAPSE_SHAKE)
		end
	end)
end

local function watchBlock(block: Instance)
	if not block:IsA("BasePart") then
		return
	end
	block:GetAttributeChangedSignal("Broken"):Connect(function()
		if isBroken(block) and not guessed[block] then
			local by = block:GetAttribute("By")
			local player = if type(by) == "number" then Players:GetPlayerByUserId(by) else nil
			showBreak(block, Vector3.zero, player)
		end
		guessed[block] = nil
	end)
end

local function guessBroken(block: BasePart, push: Vector3)
	guessed[block] = true
	SmashZone.setBlockVisible(block, false)
	showBreak(block, push, Players.LocalPlayer)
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
	if hits > 0 then
		Sounds.playAt("Crash", chassis.Position)
		Effects.shake(SMASH_SHAKE)
	end
	if hits > 0 and velocity.Magnitude > settings.SlowestSpeed then
		local kept = velocity.Magnitude * (1 - settings.SlowPerBlock) ^ hits
		chassis.AssemblyLinearVelocity = velocity.Unit * math.max(kept, settings.SlowestSpeed)
	end
end

function Smashing.start()
	Rubble.start()
	local buildings = Workspace:WaitForChild("Buildings")
	buildings.ChildAdded:Connect(watchBuilding)
	for _, building in buildings:GetChildren() do
		watchBuilding(building)
	end
	CollectionService:GetInstanceAddedSignal(SmashZone.BLOCK_TAG):Connect(watchBlock)
	for _, block in CollectionService:GetTagged(SmashZone.BLOCK_TAG) do
		watchBlock(block)
	end
end

return Smashing
