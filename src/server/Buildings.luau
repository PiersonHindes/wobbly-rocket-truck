--!strict
-- Makes the smashable buildings and decides which blocks break.
-- Broken blocks are hidden, not deleted. The "Broken" attribute tells every device to show rubble.
-- What each kind looks like is in BuildingKinds.luau, and where they stand is in the map.
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Boosts = require(script.Parent.Boosts)
local BuildingKinds = require(script.Parent.BuildingKinds)
local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Road = require(ReplicatedStorage.Shared.Road)
local SmashZone = require(ReplicatedStorage.Shared.SmashZone)

type Building = {
	model: Model,
	ground: { BasePart },
	all: { BasePart },
	groundBroken: number,
	collapseAt: number,
	strength: number, -- hits each block takes
	isProtected: boolean, -- costs a heart if a player knocks it over
	isCollapsing: boolean,
}

type BlockInfo = {
	building: Building,
	isGround: boolean,
	above: { BasePart }, -- the blocks this one helps to hold up
	supports: { BasePart }, -- falls once all of these are broken
	damage: number,
	lastHits: { [Player]: number }, -- when each player last hit it
}

local settings = Config.Smashing
local blockInfo: { [BasePart]: BlockInfo } = {}
local isScoring = false
local STEEL = Color3.fromRGB(150, 160, 175)
-- Goes up at every reset, so a collapse left over from the last round knows to stop.
local resetCount = 0

local currentMap: Maps.Map? = nil
local standing: { [number]: Building } = {} -- by place in the map's list, while it is in the world
local isFinishedWith: { [number]: boolean } = {} -- already passed by the truck
-- Who knocked over a protected building since the truck last asked
local mistakes: { Player } = {}

local folder = Instance.new("Folder")
folder.Name = "Buildings"
folder.Parent = Workspace

local crushParams = OverlapParams.new()
crushParams.FilterType = Enum.RaycastFilterType.Include

local Buildings = {}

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
	building.model:SetAttribute("Collapsing", true) -- every device shows dust and plays a crash
	if building.isProtected and player and isScoring then
		table.insert(mistakes, player)
	end
	local gap = math.min(settings.CollapseGap, settings.CollapseSeconds / #building.all)
	for _, block in building.all do
		if not isBroken(block) then
			task.wait(gap)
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
	block:SetAttribute("By", if player then player.UserId else nil)
	block:SetAttribute("Broken", true)
	SmashZone.setBlockVisible(block, false)
	local building = info.building
	if not building.isProtected then
		addScore(player)
		if player then
			Boosts.add(player, Config.Boost.PerBlock)
		end
	end
	if info.isGround then
		building.groundBroken += 1
	end
	if building.isCollapsing then
		return
	end
	if building.groundBroken / #building.ground >= building.collapseAt then
		task.spawn(collapse, building, player)
		return
	end

	for _, above in info.above do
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

-- One hit from a bulldozer. Tough blocks crack first, and hits from different players add up.
local function hitBlock(block: BasePart, player: Player, power: number)
	local info = blockInfo[block]
	if not info or isBroken(block) then
		return
	end
	local now = os.clock()
	if now - (info.lastHits[player] or -math.huge) < settings.ServerHitSeconds then
		return
	end
	info.lastHits[player] = now
	-- A boost is no help against a Puppy Hotel.
	info.damage += if info.building.isProtected then 1 else power
	if info.damage >= info.building.strength or info.building.isCollapsing then
		breakBlock(block, player)
	else
		block:SetAttribute("Damage", info.damage)
	end
end

type Placed = { block: BasePart, x: number, z: number, size: Vector3 }

-- The blocks in the layer below that this one rests on.
local function findSupports(below: { Placed }, x: number, z: number, size: Vector3): { BasePart }
	local supports: { BasePart } = {}
	local nearest: BasePart? = nil
	local nearestGap = math.huge
	for _, placed in below do
		local gapX = math.abs(placed.x - x) - (placed.size.X + size.X) / 2
		local gapZ = math.abs(placed.z - z) - (placed.size.Z + size.Z) / 2
		if gapX < -0.5 and gapZ < -0.5 then
			table.insert(supports, placed.block)
		end
		local gap = math.abs(placed.x - x) + math.abs(placed.z - z)
		if gap < nearestGap then
			nearest, nearestGap = placed.block, gap
		end
	end
	if #supports == 0 and nearest then
		supports = { nearest } -- nothing underneath, like the arm of a crane
	end
	return supports
end

local function makeBlock(
	layer: BuildingKinds.Layer,
	row: number,
	cframe: CFrame,
	color: Color3
): BasePart
	local block: BasePart
	if layer.Shape == "Gable" then
		block = Instance.new("WedgePart")
		-- Wedges slope up towards +Z, so the second row turns round to meet the first.
		cframe *= CFrame.Angles(0, if row == 1 then 0 else math.pi, 0)
	else
		block = Instance.new("Part")
	end
	block.Name = "Wall"
	block.Anchored = true
	block.CanTouch = false
	block.Material = layer.Material or Enum.Material.SmoothPlastic
	block.Color = color
	if layer.Shape == "Tank" then
		(block :: Part).Shape = Enum.PartType.Cylinder
		-- Cylinders point along X, so stand them up.
		block.Size = Vector3.new(layer.Size.Y, layer.Size.X, layer.Size.Z)
		block.CFrame = cframe * CFrame.Angles(0, 0, math.pi / 2)
	else
		block.Size = layer.Size
		block.CFrame = cframe
	end
	return block
end

-- Tough walls look like brick, and super tough ones like steel.
local function toughen(block: BasePart, strength: number)
	if strength >= 3 then
		block.Material = Enum.Material.DiamondPlate
		block.Color = block.Color:Lerp(STEEL, 0.55)
	elseif strength == 2 then
		block.Material = Enum.Material.Brick
		block.Color = block.Color:Lerp(Color3.new(0, 0, 0), 0.18)
	end
end

local function build(
	base: CFrame,
	kind: BuildingKinds.Kind,
	style: BuildingKinds.Style,
	word: string,
	strength: number
): Building
	local model = Instance.new("Model")
	model.Name = "Building"
	local building: Building = {
		model = model,
		ground = {},
		all = {},
		groundBroken = 0,
		collapseAt = kind.CollapseAt or settings.CollapseAt,
		strength = strength,
		isProtected = kind.IsProtected == true,
		isCollapsing = false,
	}

	local blocks: BuildingKinds.Blocks = {}
	local below: { Placed } = {}
	local height = 0
	for layerIndex, layer in kind.Layers do
		local spacing = layer.Spacing or layer.Size
		local color = style[layer.Color]
		local shaded = color:Lerp(Color3.new(0, 0, 0), 0.08)
		local placed: { Placed } = {}
		blocks[layerIndex] = {}
		for column = 1, layer.Columns do
			blocks[layerIndex][column] = {}
			for row = 1, layer.Rows do
				local x = (column - (layer.Columns + 1) / 2) * spacing.X
				local z = (row - (layer.Rows + 1) / 2) * spacing.Z
				local mixed = layer.Mixed
				if mixed then
					color = style[mixed[(column * layer.Rows + row) % #mixed + 1]]
				end
				local isDark = layer.Checked and (layerIndex + column + row) % 2 == 1
				local cframe = base * CFrame.new(x, height + layer.Size.Y / 2, z)
				local block = makeBlock(layer, row, cframe, if isDark then shaded else color)
				local supports = findSupports(below, x, z, layer.Size)

				blockInfo[block] = {
					building = building,
					isGround = layerIndex == 1,
					above = {},
					supports = supports,
					damage = 0,
					lastHits = {},
				}
				block:SetAttribute("Strength", if strength > 1 then strength else nil)
				if not kind.IsProtected then
					toughen(block, strength)
				end
				for _, support in supports do
					table.insert(blockInfo[support].above, block)
				end
				if layerIndex == 1 then
					table.insert(building.ground, block)
				end
				table.insert(building.all, block)
				table.insert(placed, { block = block, x = x, z = z, size = layer.Size })
				blocks[layerIndex][column][row] = block
			end
		end
		below = placed
		height += layer.Size.Y
	end

	if kind.Decorate then
		kind.Decorate(blocks, style, function(block, name, size, offset, color)
			local part = Instance.new("Part")
			part.Name = name
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			part.Size = size
			part.Color = color
			part.CFrame = block.CFrame * offset
			part.Parent = block
			return part
		end, word)
	end

	for _, block in building.all do
		block:AddTag(SmashZone.BLOCK_TAG)
		block.Parent = model
	end
	model:SetAttribute("Strength", strength)
	model:SetAttribute("IsProtected", building.isProtected)
	model.Parent = folder
	return building
end

-- Rubble bounces on the ground but passes through everything else, so it can't block anyone.
local function setUpRubbleCollisions()
	PhysicsService:RegisterCollisionGroup("Rubble")
	PhysicsService:CollisionGroupSetCollidable("Rubble", "Default", false)
	PhysicsService:CollisionGroupSetCollidable("Rubble", "Rubble", false)
end

function Buildings.start()
	setUpRubbleCollisions()
end

function Buildings.clear()
	resetCount += 1
	currentMap = nil
	table.clear(blockInfo)
	table.clear(standing)
	table.clear(isFinishedWith)
	table.clear(mistakes)
	folder:ClearAllChildren()
end

-- Long maps are too big for a phone to draw at once, so only the stretch between these two
-- distances stands at any moment. Call it often, as the truck moves along.
function Buildings.show(from: number, to: number)
	local map = currentMap
	if not map then
		return
	end
	for index, spot in map.Buildings do
		local building = standing[index]
		if building and spot.At < from then
			for _, block in building.all do
				blockInfo[block] = nil
			end
			building.model:Destroy()
			standing[index] = nil
			isFinishedWith[index] = true
		elseif not building and not isFinishedWith[index] and spot.At >= from and spot.At <= to then
			local kind = BuildingKinds.get(spot.Kind)
			local pick = spot.Style or index
			local style = kind.Styles[(pick - 1) % #kind.Styles + 1]
			local words = kind.Words or { "" }
			local word = words[(pick - 1) % #words + 1]
			local base = Road.getCFrame(map, spot.At, spot.Side)
			standing[index] = build(base, kind, style, word, spot.Strength or 1)
		end
	end
end

-- Gets this map's buildings ready, fresh. Buildings.show puts them up.
function Buildings.load(map: Maps.Map)
	Buildings.clear()
	currentMap = map
end

-- Everyone who knocked over a protected building since this was last called.
function Buildings.takeMistakes(): { Player }
	local taken = mistakes
	mistakes = {}
	return taken
end

-- Blocks only count towards scores during a race.
function Buildings.setScoring(enabled: boolean)
	isScoring = enabled
end

-- Breaks whatever this player's bulldozer is touching.
function Buildings.smash(player: Player, bulldozerPivot: CFrame)
	local power = if Boosts.isBoosting(player) then settings.BoostPower else 1
	for _, block in SmashZone.getBlocks(bulldozerPivot, settings.ServerReach) do
		hitBlock(block, player, power)
	end
end

-- Knocks down every building standing in this box, and returns how many there were.
-- Buildings already falling don't count: a player got to them in time.
function Buildings.crush(cframe: CFrame, size: Vector3): number
	crushParams.FilterDescendantsInstances = { folder }
	local hits = 0
	for _, block in Workspace:GetPartBoundsInBox(cframe, size, crushParams) do
		local info = blockInfo[block]
		if info and not info.building.isCollapsing and not info.building.isProtected then
			hits += 1
			task.spawn(collapse, info.building, nil)
		end
	end
	return hits
end

return Buildings
