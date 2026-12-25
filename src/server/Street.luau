--!strict
-- Builds the empty street from code, so it never has to be saved in game.rbxl.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local LANES = { -18, -6, 6, 18 }
local ROW_GAP = 18
local DASH_GAP = 20

local Street = {}

-- Paint only: bulldozers drive on the flat ground underneath, so nothing can snag.
local function paint(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3
)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.Position = position
	part.Parent = parent
end

function Street.build()
	local street = Config.Street
	local folder = Instance.new("Folder")
	folder.Name = "Street"

	local roadSize = Vector3.new(street.Width, 0.1, street.Length)
	paint(folder, "Road", roadSize, Vector3.new(0, 0.05, 0), Color3.fromRGB(70, 72, 78))

	for _, side in { -1, 1 } do
		local x = side * (street.Width + street.PavementWidth) / 2
		local size = Vector3.new(street.PavementWidth, 0.2, street.Length)
		paint(folder, "Pavement", size, Vector3.new(x, 0.1, 0), Color3.fromRGB(165, 165, 160))
	end

	for z = -street.Length / 2 + DASH_GAP / 2, street.Length / 2, DASH_GAP do
		local position = Vector3.new(0, 0.1, z)
		paint(folder, "Dash", Vector3.new(0.8, 0.1, 8), position, Color3.fromRGB(240, 220, 120))
	end

	folder.Parent = Workspace

	-- Players appear just behind the parked bulldozers.
	local spawnPad = Workspace:FindFirstChildOfClass("SpawnLocation")
	if spawnPad then
		spawnPad.CFrame = CFrame.new(0, 0.5, street.Length / 2 + 14)
	end
end

-- Parking space for slots 1 to 8: two rows of four, facing down the street.
function Street.getParkingSpot(slot: number): CFrame
	local lane = LANES[(slot - 1) % #LANES + 1]
	local row = (slot - 1) // #LANES
	return CFrame.new(lane, 0, Config.Street.Length / 2 - 28 + row * ROW_GAP)
end

return Street
