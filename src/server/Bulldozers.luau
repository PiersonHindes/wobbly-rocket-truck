--!strict
-- Gives every player one bulldozer, and checks that nobody drives impossibly fast.
-- The driver's own device moves the bulldozer (see src/client/Vehicles/Driving.luau).
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Boosts = require(script.Parent.Boosts)
local Buildings = require(script.Parent.Buildings)
local BulldozerLook = require(ReplicatedStorage.Shared.BulldozerLook)
local BulldozerModel = require(ReplicatedStorage.Shared.BulldozerModel)
local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)
local Modes = require(script.Parent.Modes)
local Road = require(ReplicatedStorage.Shared.Road)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local Truck = require(script.Parent.Truck)
local World = require(script.Parent.World)

type Entry = {
	bulldozer: BulldozerModel.Bulldozer,
	lastGoodCFrame: CFrame,
	travelAllowance: number,
	flippedFor: number,
	driver: Humanoid?,
}

local COLORS = {
	Color3.fromRGB(245, 190, 40),
	Color3.fromRGB(230, 85, 65),
	Color3.fromRGB(70, 145, 230),
	Color3.fromRGB(95, 190, 95),
	Color3.fromRGB(175, 105, 215),
	Color3.fromRGB(240, 135, 45),
	Color3.fromRGB(75, 200, 200),
	Color3.fromRGB(240, 130, 180),
}
local CORRECTION_SECONDS = 0.4

local check = Config.DriveCheck
local LARGEST_ALLOWANCE = 200 -- studs; checkEntry brings it down to what this player can do

local entries: { [Player]: Entry } = {}
local slots: { [Player]: number } = {}
-- Studs each player has driven this round. Kept apart from the bulldozer, so someone who
-- respawns (and gets a new bulldozer) keeps what they drove before.
local driven: { [Player]: number } = {}

local folder = Instance.new("Folder")
folder.Name = "Bulldozers"
folder.Parent = Workspace

local Bulldozers = {}

local function claimSlot(player: Player): number
	local existing = slots[player]
	if existing then
		return existing
	end
	local taken: { [number]: boolean } = {}
	for _, slot in slots do
		taken[slot] = true
	end
	local slot = 1
	while taken[slot] do
		slot += 1
	end
	slots[player] = slot
	return slot
end

local function removeBulldozer(player: Player)
	local entry = entries[player]
	if entry then
		entries[player] = nil
		entry.bulldozer.model:Destroy()
	end
end

-- Puts a bulldozer somewhere and stops it. The server takes over the physics for a moment,
-- otherwise the driver's device would simply move it straight back.
local function placeBulldozer(player: Player, entry: Entry, cframe: CFrame)
	local chassis = entry.bulldozer.chassis
	chassis:SetNetworkOwner(nil)
	entry.bulldozer.model:PivotTo(cframe)
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	entry.lastGoodCFrame = cframe
	entry.travelAllowance = LARGEST_ALLOWANCE
	entry.flippedFor = 0

	task.delay(CORRECTION_SECONDS, function()
		if entries[player] == entry then
			chassis:SetNetworkOwner(player)
		end
	end)
end

local function seatPlayer(player: Player, entry: Entry)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and not entry.bulldozer.seat.Occupant then
		entry.bulldozer.seat:Sit(humanoid)
	end
end

-- Bulldozers pass through each other. Each one is moved by its own driver's device, so when two
-- pushed against each other they used to get flung off the road.
local function setUpCollisions()
	local group = BulldozerModel.COLLISION_GROUP
	PhysicsService:RegisterCollisionGroup(group)
	PhysicsService:CollisionGroupSetCollidable(group, group, false)
	PhysicsService:CollisionGroupSetCollidable(group, "Rubble", false)
end

local function setCharacterGroup(humanoid: Humanoid, group: string)
	local character = humanoid.Parent
	if character then
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				part.CollisionGroup = group
			end
		end
	end
end

local function onOccupantChanged(player: Player, entry: Entry)
	local occupant = entry.bulldozer.seat.Occupant
	-- The driver passes through other bulldozers too, but is solid again on foot.
	if entry.driver and entry.driver ~= occupant then
		setCharacterGroup(entry.driver, "Default")
	end
	if occupant then
		setCharacterGroup(occupant, BulldozerModel.COLLISION_GROUP)
	end
	entry.driver = occupant
	entry.bulldozer.prompt.Enabled = occupant == nil
	if occupant and Players:GetPlayerFromCharacter(occupant.Parent) ~= player then
		occupant.Sit = false
	end
end

-- Puts a player's paint, blade and topper on their bulldozer.
function Bulldozers.dress(player: Player)
	local entry = entries[player]
	if entry then
		BulldozerLook.dress(
			entry.bulldozer.model,
			Items.getEquipped(player, "Paint"),
			Items.getEquipped(player, "Blade"),
			Items.getEquipped(player, "Topper"),
			COLORS[(claimSlot(player) - 1) % #COLORS + 1]
		)
	end
end

local function giveBulldozer(player: Player, character: Model)
	removeBulldozer(player)

	local slot = claimSlot(player)
	local truckDistance = Truck.getDistance()
	local startSpot = if truckDistance > 0
		then World.getJoinSpot(truckDistance, slot)
		else World.getParkingSpot(slot)
	local bulldozer = BulldozerModel.build(player.DisplayName, COLORS[(slot - 1) % #COLORS + 1])
	bulldozer.model:PivotTo(startSpot)
	-- So devices know whose it is, for sounds and shop previews.
	bulldozer.model:SetAttribute("OwnerId", player.UserId)
	bulldozer.model:SetAttribute("SlotColor", COLORS[(slot - 1) % #COLORS + 1])
	bulldozer.model.Parent = folder

	local entry: Entry = {
		bulldozer = bulldozer,
		lastGoodCFrame = startSpot,
		travelAllowance = LARGEST_ALLOWANCE,
		flippedFor = 0,
		driver = nil,
	}
	entries[player] = entry
	Bulldozers.dress(player)
	bulldozer.chassis:SetNetworkOwner(player)

	bulldozer.seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		onOccupantChanged(player, entry)
	end)
	bulldozer.prompt.Triggered:Connect(function(whoPressed: Player)
		if whoPressed == player then
			seatPlayer(player, entry)
		end
	end)

	-- Roblox is still placing the new character, so sitting may not stick the first time.
	character:WaitForChild("HumanoidRootPart", 10)
	for _ = 1, 10 do
		task.wait(0.2)
		if entries[player] ~= entry or player.Character ~= character then
			return
		end
		if bulldozer.seat.Occupant then
			return
		end
		seatPlayer(player, entry)
	end
	bulldozer.prompt.Enabled = bulldozer.seat.Occupant == nil
end

-- Returns true if the bulldozer is somewhere it could really have driven to.
local function checkEntry(player: Player, entry: Entry, elapsed: number): boolean
	local cframe = entry.bulldozer.model:GetPivot()
	local moved = (cframe.Position - entry.lastGoodCFrame.Position) * Vector3.new(1, 0, 1)

	local isBoosting = Boosts.isBoosting(player, check.LagSeconds)
	local speed = check.SpeedLeeway
		* (if isBoosting then Upgrades.getBoost(player).Speed else Upgrades.getEngine(player).Speed)
	entry.travelAllowance = math.min(
		speed * check.LagSeconds,
		entry.travelAllowance + speed * elapsed
	) - moved.Magnitude

	entry.flippedFor = if cframe.UpVector.Y < 0.3 then entry.flippedFor + elapsed else 0

	-- Written as "not (all fine)" so that broken numbers (NaN) also count as cheating.
	local height = cframe.Position.Y
	if not (height > check.MinHeight) or entry.flippedFor > check.FlippedSeconds then
		placeBulldozer(player, entry, World.getRescueSpot(entry.lastGoodCFrame.Position))
	elseif not (entry.travelAllowance >= 0 and height < check.MaxHeight) then
		placeBulldozer(player, entry, entry.lastGoodCFrame)
	elseif World.isOffRoad(cframe.Position) then
		placeBulldozer(player, entry, World.getRescueSpot(cframe.Position))
	else
		entry.lastGoodCFrame = cframe
		if entry.driver then
			driven[player] = (driven[player] or 0) + moved.Magnitude
		end
		return true
	end
	return false
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		giveBulldozer(player, character)
	end)
	-- Nobody in the lobby has a bulldozer out on the road.
	player:GetAttributeChangedSignal("Mode"):Connect(function()
		if not Modes.hasChosen(player) then
			removeBulldozer(player)
		end
	end)
	if player.Character and Modes.hasChosen(player) then
		giveBulldozer(player, player.Character)
	end
end

-- How far this player has driven this round.
function Bulldozers.getDriven(player: Player): number
	return driven[player] or 0
end

-- How far along the road the leading bulldozer is.
function Bulldozers.getFurthest(): number
	local furthest = 0
	for _, entry in entries do
		local along = Road.getNearest(World.getMap(), entry.lastGoodCFrame.Position)
		furthest = math.max(furthest, along)
	end
	return furthest
end

-- Everyone goes back to their parking spot, in their seat, ready for the next round.
function Bulldozers.reset()
	table.clear(driven)
	for player, entry in entries do
		placeBulldozer(player, entry, World.getParkingSpot(claimSlot(player)))
		seatPlayer(player, entry)
	end
end

function Bulldozers.start()
	setUpCollisions()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		removeBulldozer(player)
		slots[player] = nil
		driven[player] = nil
	end)

	RunService.Heartbeat:Connect(function(elapsed)
		for player, entry in entries do
			local isFine = checkEntry(player, entry, elapsed)
			local isPlaying = entry.bulldozer.seat.Occupant ~= nil and Modes.hasChosen(player)
			if isFine and isPlaying then
				Buildings.smash(player, entry.lastGoodCFrame)
			end
		end
	end)
end

return Bulldozers
