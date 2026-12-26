--!strict
-- Looks after the ground, the parking spaces and which map is being played.
-- The road and scenery are only for show, so each device draws them (see src/client/MapView.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Road = require(ReplicatedStorage.Shared.Road)

local GROUND_MARGIN = 520 -- how much bigger the ground is than the road, both sides together
local LARGEST_PART = 2048 -- Roblox's limit
local EDGE_GAP = 6 -- how far past the road edge a rescued bulldozer is put
local AHEAD_OF_TRUCK = 120 -- where someone who joins during a race starts

local current = Maps.get(Config.Round.FirstMap)

local World = {}

function World.getMap(): Maps.Map
	return current
end

function World.load(map: Maps.Map)
	current = map
	local middle, size = Road.getBounds(map)
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Size = Vector3.new(
			math.clamp(size.X + GROUND_MARGIN, 512, LARGEST_PART),
			16,
			math.clamp(size.Z + GROUND_MARGIN, 512, LARGEST_PART)
		)
		baseplate.Position = middle - Vector3.new(0, 8, 0)
		baseplate.Color = map.GroundColor
		baseplate.Material = map.GroundMaterial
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
