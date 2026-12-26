--!strict
-- Rubble that stays in the road where a building fell, on this device only. The truck bumps over
-- it and bulldozers crunch it flat. It's only for show, so it can never block anyone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local settings = Config.Rubble
local APPEAR_SECONDS = 0.45 -- lets the walls come down first
local APPEAR = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local HEIGHT = 2.2 -- studs, in the middle of a fresh pile
local FLATTEN_SPEED = 2.4 -- how quickly it is crushed while something drives over it
local FLAT_STEPS = 4 -- pieces are only resized this many times, which is cheap
local LEAST_HEIGHT = 0.3 -- share of the height left once it is flat

type Piece = { part: Part, home: CFrame, size: Vector3 }
type Pile = {
	base: CFrame,
	halfX: number,
	halfZ: number,
	flat: number, -- 0 is fresh, 1 is crushed
	shownStep: number,
	pieces: { Piece },
}

local random = Random.new()
local folder: Folder? = nil
local spare: { Part } = {}
local piles: { [Instance]: Pile } = {}

local RubblePiles = {}

local function takePart(): Part?
	return table.remove(spare)
end

-- Leaves a pile the size of this building, in its colours.
function RubblePiles.add(building: Model)
	task.wait(APPEAR_SECONDS)
	if not building.Parent or piles[building] or not folder then
		return
	end
	local ground: { BasePart } = {}
	for _, block in building:GetChildren() do
		if block:IsA("BasePart") and block.Position.Y < 9 then
			table.insert(ground, block)
		end
	end
	if #ground == 0 then
		return
	end

	-- The middle and size of the ground floor, measured along the building's own sides.
	-- A pushed wall may be leaning, so only keep which way it faces.
	local facing = ground[1].CFrame.LookVector * Vector3.new(1, 0, 1)
	local turn = CFrame.lookAt(Vector3.zero, facing)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, block in ground do
		local spot = turn:PointToObjectSpace(block.Position)
		low, high = low:Min(spot - block.Size / 2), high:Max(spot + block.Size / 2)
	end
	local middle = turn * ((low + high) / 2)
	local base = CFrame.new(middle.X, 0, middle.Z) * turn
	local halfX, halfZ = (high.X - low.X) / 2 + 1, (high.Z - low.Z) / 2 + 2

	local pieces: { Piece } = {}
	for _ = 1, settings.PiecesPerPile do
		local part = takePart()
		if not part then
			break
		end
		local x = random:NextNumber(-1, 1) * halfX * 0.92
		local z = random:NextNumber(-1, 1) * halfZ * 0.92
		-- Taller in the middle, thin at the edges.
		local rise = (1 - (x / halfX) ^ 2) * (1 - (z / halfZ) ^ 2)
		local size = Vector3.new(
			random:NextNumber(2, 4.6),
			random:NextNumber(0.7, 1.2) + rise * HEIGHT * 0.6,
			random:NextNumber(1.8, 4)
		)
		local home = base
			* CFrame.new(x, size.Y * 0.3, z)
			* CFrame.Angles(
				random:NextNumber(-0.25, 0.25),
				random:NextNumber(0, 6),
				random:NextNumber(-0.25, 0.25)
			)
		part.Color = ground[random:NextInteger(1, #ground)].Color:Lerp(Color3.new(0, 0, 0), 0.12)
		part.CFrame = home
		part.Size = Vector3.new(size.X, 0.1, size.Z)
		part.Parent = folder
		TweenService:Create(part, APPEAR, { Size = size }):Play()
		table.insert(pieces, { part = part, home = home, size = size })
	end
	piles[building] = {
		base = base,
		halfX = halfX,
		halfZ = halfZ,
		flat = 0,
		shownStep = 0,
		pieces = pieces,
	}
end

function RubblePiles.remove(building: Instance)
	local pile = piles[building]
	if pile then
		piles[building] = nil
		for _, piece in pile.pieces do
			piece.part.Parent = nil
			table.insert(spare, piece.part)
		end
	end
end

-- The pile at this spot, and how high it is there.
local function find(position: Vector3): (Pile?, number)
	for _, pile in piles do
		local spot = pile.base:PointToObjectSpace(position)
		local x, z = spot.X / pile.halfX, spot.Z / pile.halfZ
		if math.abs(x) < 1 and math.abs(z) < 1 then
			local rise = (1 - x * x) * (1 - z * z)
			local lumps = 0.6 + math.noise(spot.X * 0.45, spot.Z * 0.45) * 0.9
			local left = 1 - pile.flat * (1 - LEAST_HEIGHT)
			return pile, math.max(0, rise ^ 0.5 * lumps * HEIGHT * left)
		end
	end
	return nil, 0
end

function RubblePiles.getHeight(position: Vector3): number
	local _, height = find(position)
	return height
end

-- Something heavy is on this spot. It can flatten the pile as far as most, from 0 to 1.
-- Returns whether it is still crunching.
function RubblePiles.press(position: Vector3, deltaTime: number, most: number): boolean
	local pile = find(position)
	if not pile or pile.flat >= most then
		return false
	end
	pile.flat = math.min(most, pile.flat + deltaTime * FLATTEN_SPEED)
	local step = math.floor(pile.flat * FLAT_STEPS)
	if step ~= pile.shownStep then
		pile.shownStep = step
		local left = 1 - step / FLAT_STEPS * (1 - LEAST_HEIGHT)
		for _, piece in pile.pieces do
			local height = piece.size.Y * left
			piece.part.Size = Vector3.new(piece.size.X, height, piece.size.Z)
			piece.part.CFrame = piece.home - Vector3.new(0, (piece.size.Y - height) * 0.3, 0)
		end
	end
	return true
end

function RubblePiles.start()
	local created = Instance.new("Folder")
	created.Name = "RubblePiles"
	created.Parent = Workspace
	folder = created
	for _ = 1, settings.MaxPileParts do
		local part = Instance.new("Part")
		part.Name = "PilePiece"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		table.insert(spare, part)
	end
end

return RubblePiles
