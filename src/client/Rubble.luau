--!strict
-- Short-lived chunks of broken building, seen only on this device.
-- A fixed set of pieces is reused, so there can never be more than MaxPieces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local settings = Config.Rubble
local random = Random.new()

type Piece = { part: Part, size: Vector3, age: number, isActive: boolean }

local pieces: { Piece } = {}
local nextIndex = 1

local Rubble = {}

function Rubble.start()
	local folder = Instance.new("Folder")
	folder.Name = "Rubble"
	folder.Parent = Workspace

	for _ = 1, settings.MaxPieces do
		local part = Instance.new("Part")
		part.Name = "Rubble"
		part.Material = Enum.Material.SmoothPlastic
		part.CollisionGroup = "Rubble"
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		table.insert(pieces, { part = part, size = Vector3.one, age = 0, isActive = false })
	end

	RunService.Heartbeat:Connect(function(deltaTime)
		for _, piece in pieces do
			if not piece.isActive then
				continue
			end
			piece.age += deltaTime
			local left = settings.Lifetime - piece.age
			if left <= 0 then
				piece.isActive = false
				piece.part.Parent = nil
			elseif left < settings.ShrinkTime then
				piece.part.Size = piece.size * math.max(0.05, left / settings.ShrinkTime)
			end
		end
	end)
end

local function throwPieces(block: BasePart, push: Vector3, count: number, scale: number)
	local folder = Workspace:FindFirstChild("Rubble")
	for _ = 1, count do
		local piece = pieces[nextIndex]
		nextIndex = nextIndex % #pieces + 1

		local spot = Vector3.new(
			random:NextNumber(-0.4, 0.4),
			random:NextNumber(-0.4, 0.4),
			random:NextNumber(-0.4, 0.4)
		) * block.Size
		local size = scale
			* Vector3.new(
				random:NextNumber(1.2, 2.8),
				random:NextNumber(1, 2),
				random:NextNumber(1.2, 2.8)
			)

		piece.size = size
		piece.age = random:NextNumber(0, 0.4) -- so they don't all vanish together
		piece.isActive = true

		local part = piece.part
		part.Size = size
		part.Color = block.Color
		part.CFrame = block.CFrame
			* CFrame.new(spot)
			* CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
		part.Parent = folder
		part.AssemblyLinearVelocity = push * random:NextNumber(0.5, 1.1)
			+ spot * settings.Spread
			+ Vector3.new(0, random:NextNumber(8, 26), 0)
		part.AssemblyAngularVelocity = random:NextUnitVector() * random:NextNumber(3, 14)
	end
end

-- Bursts one block into chunks. Push is the direction and speed of whatever hit it.
function Rubble.burst(block: BasePart, push: Vector3)
	throwPieces(block, push, settings.PiecesPerBlock, 1)
end

-- A few small bits, for a block that cracked but didn't break.
function Rubble.chip(block: BasePart, push: Vector3)
	throwPieces(block, push * 0.4, 2, 0.5)
end

return Rubble
