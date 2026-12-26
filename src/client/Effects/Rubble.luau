--!strict
-- Short-lived chunks of broken building, seen only on this device.
-- A fixed set of pieces is reused, so there can never be more than MaxPieces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local settings = Config.Rubble
local random = Random.new()
local UP = Vector3.new(0, 1, 0)

type Piece = { part: Part, size: Vector3, age: number, isActive: boolean }

local pieces: { Piece } = {}
local nextIndex = 1

-- Whole pieces of upper floors, which fall and then shatter on the ground.
type Slab = { part: Part, age: number, isActive: boolean }
local slabs: { Slab } = {}
local SLAB_SECONDS = 2.5 -- shatters by then, wherever it is
local onLanded: (position: Vector3) -> () = function(_position: Vector3) end

local Rubble = {}

local throwPieces: (block: BasePart, push: Vector3, count: number, scale: number) -> ()

-- landed is called with the spot where each falling slab shatters.
function Rubble.start(landed: (position: Vector3) -> ())
	onLanded = landed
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

	for _ = 1, settings.MaxSlabs do
		local part = Instance.new("Part")
		part.Name = "Slab"
		part.CollisionGroup = "Rubble"
		part.CanTouch = false
		part.CanQuery = false
		table.insert(slabs, { part = part, age = 0, isActive = false })
	end

	RunService.Heartbeat:Connect(function(deltaTime)
		for _, slab in slabs do
			if not slab.isActive then
				continue
			end
			slab.age += deltaTime
			local part = slab.part
			-- Shatters when its lowest corner gets near the ground.
			local up, size = part.CFrame, part.Size / 2
			local reach = math.abs(up.XVector.Y) * size.X
				+ math.abs(up.YVector.Y) * size.Y
				+ math.abs(up.ZVector.Y) * size.Z
			local isDown = part.Position.Y - reach < 0.6 and slab.age > 0.12
			if isDown or slab.age > SLAB_SECONDS then
				slab.isActive = false
				throwPieces(part, part.AssemblyLinearVelocity * Vector3.new(0.6, 0, 0.6), 6, 1.15)
				onLanded(part.Position)
				part.Parent = nil
			end
		end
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

function throwPieces(block: BasePart, push: Vector3, count: number, scale: number)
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

-- Drops a block from an upper floor in one piece. It topples the way it was pushed.
function Rubble.fall(block: BasePart, push: Vector3)
	for _, slab in slabs do
		if not slab.isActive then
			slab.isActive = true
			slab.age = 0
			local part = slab.part
			part.Size = block.Size * 0.94
			part.Color = block.Color
			part.Material = block.Material
			part.CFrame = block.CFrame
			part.Parent = Workspace:FindFirstChild("Rubble")
			part.AssemblyLinearVelocity = push * random:NextNumber(0.25, 0.5)
				+ Vector3.new(
					random:NextNumber(-5, 5),
					random:NextNumber(-4, 5),
					random:NextNumber(-5, 5)
				)
			local topple = UP:Cross(push) * 0.06
			part.AssemblyAngularVelocity = topple
				+ random:NextUnitVector() * random:NextNumber(0.4, 1.6)
			return
		end
	end
	Rubble.burst(block, push) -- too many falling already
end

-- Knocks loose pieces out of the way of something heavy.
function Rubble.kick(position: Vector3, radius: number, velocity: Vector3)
	for _, piece in pieces do
		local part = piece.part
		if piece.isActive and (part.Position - position).Magnitude < radius then
			local away = (part.Position - position) * Vector3.new(1, 0, 1)
			part.AssemblyLinearVelocity = velocity * random:NextNumber(0.4, 0.9)
				+ away * random:NextNumber(1, 3)
				+ Vector3.new(0, random:NextNumber(8, 20), 0)
		end
	end
end

-- A few small bits, for a block that cracked but didn't break.
function Rubble.chip(block: BasePart, push: Vector3)
	throwPieces(block, push * 0.4, 2, 0.5)
end

return Rubble
