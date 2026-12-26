--!strict
-- Makes the smashable buildings and decides which blocks break.
-- Broken blocks are hidden, not deleted. The "Broken" attribute tells every device to show rubble.
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local SmashZone = require(ReplicatedStorage.Shared.SmashZone)

type Building = {
	ground: { BasePart },
	all: { BasePart },
	groundBroken: number,
	isCollapsing: boolean,
}

type BlockInfo = {
	building: Building,
	isGround: boolean,
	above: BasePart?,
	supports: { BasePart }, -- falls once all of these are broken
}

type Style = { wall: Color3, roof: Color3 }

local COLUMNS = 4
local ROWS = 2
local FLOORS = 2
local BLOCK_SIZE = Vector3.new(6, 8.5, 6) -- tall enough for a driver to fit under the upper floor
local ROOF_THICKNESS = 1.2
local WINDOW_COLOR = Color3.fromRGB(170, 220, 240)

local STYLES: { Style } = {
	{ wall = Color3.fromRGB(225, 120, 95), roof = Color3.fromRGB(110, 60, 55) },
	{ wall = Color3.fromRGB(240, 205, 130), roof = Color3.fromRGB(150, 95, 60) },
	{ wall = Color3.fromRGB(130, 180, 215), roof = Color3.fromRGB(60, 85, 120) },
	{ wall = Color3.fromRGB(160, 200, 145), roof = Color3.fromRGB(80, 110, 80) },
	{ wall = Color3.fromRGB(215, 165, 200), roof = Color3.fromRGB(115, 75, 110) },
}

-- Where each building stands. All of them block the middle of the road, where the truck will go.
-- The first 10 are for every game. The last 6 are the extras for 5 or more players.
local LAYOUT = {
	Vector3.new(-6, 0, 130),
	Vector3.new(6, 0, 94),
	Vector3.new(-4, 0, 58),
	Vector3.new(7, 0, 22),
	Vector3.new(-7, 0, -14),
	Vector3.new(5, 0, -50),
	Vector3.new(-6, 0, -86),
	Vector3.new(4, 0, -122),
	Vector3.new(-7, 0, -158),
	Vector3.new(6, 0, -194),

	Vector3.new(-12, 0, 76),
	Vector3.new(12, 0, 40),
	Vector3.new(-12, 0, 4),
	Vector3.new(12, 0, -68),
	Vector3.new(-12, 0, -104),
	Vector3.new(12, 0, -140),
}

local settings = Config.Smashing
local blockInfo: { [BasePart]: BlockInfo } = {}
local isScoring = false
-- Goes up at every reset, so a collapse left over from the last round knows to stop.
local resetCount = 0

local folder = Instance.new("Folder")
folder.Name = "Buildings"
folder.Parent = Workspace

local crushParams = OverlapParams.new()
crushParams.FilterType = Enum.RaycastFilterType.Include

local Buildings = {}

local function makePart(name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanTouch = false
	part.Material = Enum.Material.SmoothPlastic
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	return part
end

-- No player means the truck did it, and nobody scores.
local function addScore(player: Player?)
	if not isScoring then
		return
	end
	local leaderstats = player and player:FindFirstChild("leaderstats")
	local smashed = leaderstats and leaderstats:FindFirstChild("Smashed")
	if smashed and smashed:IsA("IntValue") then
		smashed.Value += 1
	end
end

local function isBroken(block: BasePart): boolean
	return block:GetAttribute("Broken") == true
end

local breakBlock: (block: BasePart, player: Player?) -> ()

-- Everything still standing comes down in a quick ripple, lowest blocks first.
local function collapse(building: Building, player: Player?)
	local startedIn = resetCount
	building.isCollapsing = true
	for _, block in building.all do
		if not isBroken(block) then
			task.wait(settings.CollapseGap)
			if resetCount ~= startedIn then
				return
			end
			breakBlock(block, player)
		end
	end
end

function breakBlock(block: BasePart, player: Player?)
	local info = blockInfo[block]
	if not info or isBroken(block) then
		return
	end
	block:SetAttribute("Broken", true)
	SmashZone.setBlockVisible(block, false)
	addScore(player)

	local building = info.building
	if info.isGround then
		building.groundBroken += 1
	end
	if building.isCollapsing then
		return
	end
	if building.groundBroken / #building.ground >= settings.CollapseAt then
		task.spawn(collapse, building, player)
		return
	end

	local above = info.above
	if above then
		local startedIn = resetCount
		task.delay(settings.FallDelay, function()
			if resetCount ~= startedIn then
				return
			end
			for _, support in blockInfo[above].supports do
				if not isBroken(support) then
					return
				end
			end
			breakBlock(above, player)
		end)
	end
end

local function build(position: Vector3, style: Style)
	local model = Instance.new("Model")
	model.Name = "Building"
	local building: Building = { ground = {}, all = {}, groundBroken = 0, isCollapsing = false }

	local function addBlock(block: Part, supports: { BasePart }, isGround: boolean)
		blockInfo[block] =
			{ building = building, isGround = isGround, above = nil, supports = supports }
		for _, support in supports do
			blockInfo[support].above = block
		end
		if isGround then
			table.insert(building.ground, block)
		end
		table.insert(building.all, block)
		block:AddTag(SmashZone.BLOCK_TAG)
		block.Parent = model
	end

	local shaded = style.wall:Lerp(Color3.new(0, 0, 0), 0.08)
	local below: { [number]: BasePart } = {}
	for floor = 1, FLOORS do
		for column = 1, COLUMNS do
			for row = 1, ROWS do
				local offset = Vector3.new(
					(column - (COLUMNS + 1) / 2) * BLOCK_SIZE.X,
					(floor - 0.5) * BLOCK_SIZE.Y,
					(row - (ROWS + 1) / 2) * BLOCK_SIZE.Z
				)
				local cframe = CFrame.new(position + offset)
				local color = if (floor + column + row) % 2 == 0 then style.wall else shaded
				local block = makePart("Wall", BLOCK_SIZE, cframe, color)

				local outside = if row == 1 then -1 else 1
				local windowPane = makePart(
					"Window",
					Vector3.new(2.8, 4, 0.3),
					cframe * CFrame.new(0, 0.3, outside * BLOCK_SIZE.Z / 2),
					WINDOW_COLOR
				)
				windowPane.CanCollide = false
				windowPane.CanQuery = false
				windowPane.Parent = block

				local spot = column * ROWS + row
				local support = below[spot]
				addBlock(block, if support then { support } else {}, floor == 1)
				below[spot] = block
			end
		end
	end

	for column = 1, COLUMNS do
		local supports: { BasePart } = {}
		for row = 1, ROWS do
			table.insert(supports, below[column * ROWS + row])
		end
		local offset = Vector3.new(
			(column - (COLUMNS + 1) / 2) * BLOCK_SIZE.X,
			FLOORS * BLOCK_SIZE.Y + ROOF_THICKNESS / 2,
			0
		)
		local size = Vector3.new(BLOCK_SIZE.X, ROOF_THICKNESS, ROWS * BLOCK_SIZE.Z + 1.5)
		local roof = makePart("Roof", size, CFrame.new(position + offset), style.roof)
		addBlock(roof, supports, false)
	end

	model.Parent = folder
end

-- Rubble bounces on the ground but passes through everything else, so it can't block anyone.
local function setUpRubbleCollisions()
	PhysicsService:RegisterCollisionGroup("Ground")
	PhysicsService:RegisterCollisionGroup("Rubble")
	PhysicsService:CollisionGroupSetCollidable("Rubble", "Default", false)
	PhysicsService:CollisionGroupSetCollidable("Rubble", "Rubble", false)
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.CollisionGroup = "Ground"
	end
end

function Buildings.start()
	setUpRubbleCollisions()
	for index, position in LAYOUT do
		build(position, STYLES[(index - 1) % #STYLES + 1])
	end
end

-- Blocks only count towards scores during a race.
function Buildings.setScoring(enabled: boolean)
	isScoring = enabled
end

-- Puts every building back up.
function Buildings.reset()
	resetCount += 1
	for block, info in blockInfo do
		info.building.groundBroken = 0
		info.building.isCollapsing = false
		if isBroken(block) then
			block:SetAttribute("Broken", nil)
			SmashZone.setBlockVisible(block, true)
		end
	end
end

-- Breaks whatever this player's bulldozer is touching.
function Buildings.smash(player: Player, bulldozerPivot: CFrame)
	for _, block in SmashZone.getBlocks(bulldozerPivot, settings.ServerReach) do
		breakBlock(block, player)
	end
end

-- Knocks down every building standing in this box, and returns how many there were.
-- Buildings already falling don't count: a player got to them in time.
function Buildings.crush(cframe: CFrame, size: Vector3): number
	crushParams.FilterDescendantsInstances = { folder }
	local hits = 0
	for _, block in Workspace:GetPartBoundsInBox(cframe, size, crushParams) do
		local info = blockInfo[block]
		if info and not info.building.isCollapsing then
			hits += 1
			task.spawn(collapse, info.building, nil)
		end
	end
	return hits
end

return Buildings
