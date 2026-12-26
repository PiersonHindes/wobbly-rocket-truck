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
local CRACKED = Color3.fromRGB(35, 30, 30)
local SHAKE_RANGE = 90 -- buildings further away than this don't shake your camera

-- Blocks this device has already broken, waiting for the server to agree.
local guessed: { [BasePart]: boolean } = {}

-- Tough blocks: how much damage this device has done, and when it last hit each one.
type Hits = { damage: number, at: number }
local tough: { [BasePart]: Hits } = {}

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

local function getNumber(block: BasePart, name: string, default: number): number
	local value = block:GetAttribute(name)
	return if type(value) == "number" then value else default
end

-- A tough block that took a hit but is still standing: darker, with a few chips flying off.
local function showCrack(block: BasePart, push: Vector3)
	block.Color = block.Color:Lerp(CRACKED, 0.35)
	Rubble.chip(block, push)
	Sounds.playAt("Crack", block.Position)
end

-- Works out whether this hit breaks the block, in the same way as the server.
local function hit(block: BasePart, push: Vector3, isBoosting: boolean): boolean
	local strength = getNumber(block, "Strength", 1)
	if strength <= 1 then
		guessBroken(block, push)
		return true
	end
	local hits = tough[block]
	if not hits then
		hits = { damage = 0, at = -math.huge }
		tough[block] = hits
	end
	if os.clock() - hits.at < settings.HitSeconds then
		return false
	end
	hits.at = os.clock()
	-- Friends may have hit it as well.
	local before = math.max(hits.damage, getNumber(block, "Damage", 0))
	hits.damage = before + (if isBoosting then settings.BoostPower else 1)
	if hits.damage >= strength then
		guessBroken(block, push)
		return true
	end
	showCrack(block, push)
	Effects.shake(SMASH_SHAKE)
	return false
end

-- Called every physics step while you are driving.
function Smashing.step(chassis: BasePart, deltaTime: number, isBoosting: boolean)
	local velocity = chassis.AssemblyLinearVelocity
	-- Look slightly ahead, so blocks give way before the bulldozer bumps to a stop.
	local reach = settings.DriverReach + velocity.Magnitude * deltaTime * 1.5
	local hits = 0
	for _, block in SmashZone.getBlocks(chassis:GetPivot(), reach) do
		if not isBroken(block) and not guessed[block] then
			if hit(block, velocity, isBoosting) then
				hits += 1
			end
		end
	end

	if hits > 0 then
		Sounds.playAt("Crash", chassis.Position)
		Effects.shake(SMASH_SHAKE)
	end
	-- Each block takes a bite out of your speed, so a building feels solid. A boost ploughs on.
	if hits > 0 and not isBoosting and velocity.Magnitude > settings.SlowestSpeed then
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
	CollectionService:GetInstanceRemovedSignal(SmashZone.BLOCK_TAG):Connect(function(block)
		tough[block :: BasePart] = nil
		guessed[block :: BasePart] = nil
	end)
	CollectionService:GetInstanceAddedSignal(SmashZone.BLOCK_TAG):Connect(watchBlock)
	for _, block in CollectionService:GetTagged(SmashZone.BLOCK_TAG) do
		watchBlock(block)
	end
end

return Smashing
