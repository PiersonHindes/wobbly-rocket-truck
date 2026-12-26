--!strict
-- Short-lived chunks of broken building, seen only on this device.
-- A fixed set of pieces is reused, so there can never be more than MaxPieces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local SmashZone = require(ReplicatedStorage.Shared:WaitForChild("SmashZone"))

local settings = Config.Rubble
local random = Random.new()
local UP = Vector3.new(0, 1, 0)

type Piece = { part: Part, size: Vector3, age: number, isActive: boolean }

local pieces: { Piece } = {}
local nextIndex = 1

-- Whole pieces of upper floors, which fall and then shatter on the ground.
-- Each is a copy of the real wall, with its windows and doors still on it.
type Slab = { part: BasePart, age: number }
local slabs: { Slab } = {}
local SLAB_SECONDS = 4 -- shatters by then, wherever it is
local FLOAT = 0.5 -- share of gravity taken off slabs, so they sail through the air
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

	RunService.Heartbeat:Connect(function(deltaTime)
		for index = #slabs, 1, -1 do
			local slab = slabs[index]
			slab.age += deltaTime
			local part = slab.part
			-- Shatters when its lowest corner gets near the ground.
			local up, size = part.CFrame, part.Size / 2
			local reach = math.abs(up.XVector.Y) * size.X
				+ math.abs(up.YVector.Y) * size.Y
				+ math.abs(up.ZVector.Y) * size.Z
			local isFalling = part.AssemblyLinearVelocity.Y < 2
			local isDown = isFalling and part.Position.Y - reach < 0.6 and slab.age > 0.12
			if isDown or slab.age > SLAB_SECONDS then
				table.remove(slabs, index)
				throwPieces(part, part.AssemblyLinearVelocity * Vector3.new(0.6, 0, 0.6), 5, 1.15)
				onLanded(part.Position)
				part:Destroy()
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
	-- Bits of window, door and trim fly out among the wall.
	local colors = { block.Color, block.Color, block.Color, block.Color:Lerp(Color3.new(), 0.2) }
	for _, detail in block:GetChildren() do
		if detail:IsA("BasePart") and #colors < 9 then
			table.insert(colors, detail.Color)
		end
	end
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
		part.Color = colors[random:NextInteger(1, #colors)]
		part.Material = block.Material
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

-- Sends a copy of a block flying in one piece, with everything stuck to it.
function Rubble.launch(block: BasePart, velocity: Vector3)
	if #slabs >= settings.MaxSlabs then
		throwPieces(block, velocity * 0.6, 3, 1.3)
		return
	end
	local part = block:Clone()
	part.Name = "Slab"
	for _, tag in part:GetTags() do
		part:RemoveTag(tag) -- it isn't a real block, so nothing should treat it as one
	end
	part.CollisionGroup = "Rubble"
	part.CanTouch = false
	part.CanQuery = false
	part.CanCollide = true
	part.LocalTransparencyModifier = 0
	-- The real block is often hidden by now, and its copy has to be seen.
	SmashZone.setBlockVisible(part, true)
	part.CanQuery = false
	-- A little smaller, so it doesn't catch on the pieces beside it.
	part.Size = block.Size * 0.96
	for _, detail in part:GetChildren() do
		if detail:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = part, detail
			weld.Parent = detail
			detail.Massless = true
			detail.LocalTransparencyModifier = 0
			detail.Anchored = false
		end
	end
	local spot = Instance.new("Attachment")
	spot.Parent = part
	local lift = Instance.new("VectorForce")
	lift.Attachment0 = spot
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.ApplyAtCenterOfMass = true
	lift.Force = Vector3.new(0, part.AssemblyMass * Workspace.Gravity * FLOAT, 0)
	lift.Parent = part
	part.Anchored = false
	part.Parent = Workspace:FindFirstChild("Rubble")
	lift.Force = Vector3.new(0, part.AssemblyMass * Workspace.Gravity * FLOAT, 0)
	part.AssemblyLinearVelocity = velocity
	part.AssemblyAngularVelocity = UP:Cross(velocity) * 0.05
		+ random:NextUnitVector() * random:NextNumber(0.8, 3)
	table.insert(slabs, { part = part, age = 0 })
end

-- Drops a block from an upper floor in one piece. It topples the way it was pushed.
function Rubble.fall(block: BasePart, push: Vector3)
	Rubble.launch(
		block,
		push * random:NextNumber(0.35, 0.6)
			+ Vector3.new(
				random:NextNumber(-6, 6),
				random:NextNumber(0, 10),
				random:NextNumber(-6, 6)
			)
	)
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
