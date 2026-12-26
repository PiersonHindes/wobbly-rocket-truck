--!strict
-- Looks after the ground, the parking spaces and which map is being played.
-- The road and scenery are only for show, so each device draws them (see src/client/MapView.luau).
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Road = require(ReplicatedStorage.Shared.Road)

local GROUND_MARGIN = 520 -- how much bigger the ground is than the road, both sides together
local LARGEST_PART = 2048 -- Roblox's limit
local HOTEL_GAP = 26 -- rescued bulldozers land at least this far from a protected building
local EDGE_GAP = 6 -- how far past the road edge a rescued bulldozer is put
local AHEAD_OF_TRUCK = 120 -- where someone who joins during a race starts

local current = Maps.create(Maps.getTheme(Config.Round.FirstMap), Random.new())

-- Rubble only bounces on this
PhysicsService:RegisterCollisionGroup("Ground")

local extraGround = Instance.new("Folder")
extraGround.Name = "Ground"
extraGround.Parent = Workspace

local World = {}

function World.getMap(): Maps.Map
	return current
end

-- Covers the whole map. The first tile is the baseplate, and big maps get copies of it.
local function layGround(map: Maps.Map, baseplate: BasePart, middle: Vector3, size: Vector3)
	extraGround:ClearAllChildren()
	baseplate.CollisionGroup = "Ground"
	baseplate.Color = map.GroundColor
	baseplate.Material = map.GroundMaterial
	local across = math.ceil(size.X / LARGEST_PART)
	local along = math.ceil(size.Z / LARGEST_PART)
	local tile = Vector3.new(size.X / across, 16, size.Z / along)
	baseplate.Size = tile
	for column = 1, across do
		for row = 1, along do
			local isFirst = column == 1 and row == 1
			local part = if isFirst then baseplate else baseplate:Clone()
			part.Position = middle
				+ Vector3.new(
					(column - (across + 1) / 2) * tile.X,
					-8,
					(row - (along + 1) / 2) * tile.Z
				)
			if not isFirst then
				part.Parent = extraGround
			end
		end
	end
end

function World.load(map: Maps.Map)
	current = map
	local middle, size = Road.getBounds(map)
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		layGround(map, baseplate, middle, size + Vector3.new(GROUND_MARGIN, 0, GROUND_MARGIN))
	end

	-- Beside the parked bulldozers, out of the truck's way.
	local spawnPad = Workspace:FindFirstChildOfClass("SpawnLocation")
	if spawnPad then
		spawnPad.Transparency = 1 -- players go straight into their bulldozers
		for _, decal in spawnPad:GetChildren() do
			if decal:IsA("Decal") then
				decal.Transparency = 1
			end
		end
		spawnPad.CFrame = Road.getCFrame(map, 20, 46) * CFrame.new(0, 0.5, 0)
	end
end

-- Parking space for slots 1 to 8: two rows of four, facing down the road.
function World.getParkingSpot(slot: number): CFrame
	local parking = Config.Parking
	local lane = parking.Lanes[(slot - 1) % #parking.Lanes + 1]
	local row = (slot - 1) // #parking.Lanes
	return Road.getCFrame(current, parking.FirstRow - row * parking.RowGap, lane)
end

-- A clear spot at the side of the road.
local function getRoadside(distance: number, side: number): CFrame
	-- Never next to a Puppy Hotel, or being rescued could knock it over.
	for _, spot in current.Buildings do
		local isHotel = math.abs(spot.Side) > current.Road.Width / 2
		if isHotel and spot.Side * side > 0 and math.abs(spot.At - distance) < HOTEL_GAP then
			distance = spot.At + HOTEL_GAP
		end
	end
	return Road.getCFrame(current, distance, side * (current.Road.Width / 2 + EDGE_GAP))
end

-- Where to put someone who joins or comes back while the truck is moving: ahead of it.
function World.getJoinSpot(truckDistance: number, slot: number): CFrame
	local distance = math.min(current.StartAt + truckDistance + AHEAD_OF_TRUCK, current.FinishAt)
	return getRoadside(distance, if slot % 2 == 0 then -1 else 1)
end

-- Where to put a bulldozer that flipped over, fell or drove off.
function World.getRescueSpot(position: Vector3): CFrame
	-- Broken numbers (NaN) can't be placed on the road.
	if position ~= position then
		return World.getParkingSpot(1)
	end
	local distance = Road.getNearest(current, position)
	local sideways = Road.getCFrame(current, distance):PointToObjectSpace(position).X
	return getRoadside(distance, if sideways < 0 then -1 else 1)
end

function World.isOffRoad(position: Vector3): boolean
	local road = current.Road
	local _, away = Road.getNearest(current, position)
	return away > road.Width / 2 + road.PavementWidth + Config.DriveCheck.MaxOffRoad
end

return World
