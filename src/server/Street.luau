--!strict
-- Builds the empty street from code, so it never has to be saved in game.rbxl.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local TruckPath = require(ReplicatedStorage.Shared.TruckPath)

local LANES = { -21, -10, 10, 21 } -- leaves the middle clear for the truck
local ROW_GAP = 18
local DASH_GAP = 10

local Street = {}

-- Paint only: bulldozers drive on the flat ground underneath, so nothing can snag.
local function paint(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3)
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
	part.CFrame = cframe
	part.Parent = parent
end

function Street.build()
	local street = Config.Street
	local folder = Instance.new("Folder")
	folder.Name = "Street"

	local roadSize = Vector3.new(street.Width, 0.1, street.Length)
	paint(folder, "Road", roadSize, CFrame.new(0, 0.05, 0), Color3.fromRGB(70, 72, 78))

	for _, side in { -1, 1 } do
		local x = side * (street.Width + street.PavementWidth) / 2
		local size = Vector3.new(street.PavementWidth, 0.2, street.Length)
		paint(folder, "Pavement", size, CFrame.new(x, 0.1, 0), Color3.fromRGB(165, 165, 160))
	end

	-- The dashed line shows exactly where the truck will drive.
	for distance = 0, TruckPath.LENGTH, DASH_GAP do
		local dash = TruckPath.getCFrame(distance) * CFrame.new(0, 0.1, 0)
		paint(folder, "Route", Vector3.new(1.4, 0.1, 6), dash, Color3.fromRGB(255, 150, 60))
	end

	local finish = Config.Truck.FinishZ - 10
	for column = 0, 12 do
		for row = 0, 1 do
			local color = if (column + row) % 2 == 0
				then Color3.new(1, 1, 1)
				else Color3.new(0, 0, 0)
			local spot = CFrame.new((column - 6) * 4, 0.12, finish + row * 4)
			paint(folder, "Finish", Vector3.new(4, 0.1, 4), spot, color)
		end
	end

	folder.Parent = Workspace

	-- Beside the parked bulldozers, out of the truck's way.
	local spawnPad = Workspace:FindFirstChildOfClass("SpawnLocation")
	if spawnPad then
		spawnPad.CFrame = CFrame.new(46, 0.5, street.Length / 2 - 20)
	end
end

-- Parking space for slots 1 to 8: two rows of four, facing down the street.
function Street.getParkingSpot(slot: number): CFrame
	local lane = LANES[(slot - 1) % #LANES + 1]
	local row = (slot - 1) // #LANES
	return CFrame.new(lane, 0, Config.Street.Length / 2 - 28 + row * ROW_GAP)
end

return Street
