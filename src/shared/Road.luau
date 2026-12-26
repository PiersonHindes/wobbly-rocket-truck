--!strict
-- The shape of a map's road. Everything that has to follow the road asks here:
-- the truck, buildings, parking, scenery, the finish line and the off-road check.
local Types = require(script.Parent.Maps.Types)

type Map = Types.Map

type Piece = {
	from: number, -- studs along the road where this piece starts
	length: number,
	start: CFrame,
	radius: number, -- 0 for a straight piece, positive bends right, negative bends left
}

type Shape = { pieces: { Piece }, length: number }

-- Only the latest road is kept, because every round makes a new one.
local latestId = ""
local latestShape: Shape = { pieces = {}, length = 0 }

local Road = {}

local function alongPiece(piece: Piece, distance: number): CFrame
	if piece.radius == 0 then
		return piece.start * CFrame.new(0, 0, -distance)
	end
	return piece.start
		* CFrame.new(piece.radius, 0, 0)
		* CFrame.Angles(0, -distance / piece.radius, 0)
		* CFrame.new(-piece.radius, 0, 0)
end

local function getShape(map: Map): Shape
	if map.Id == latestId then
		return latestShape
	end
	local pieces: { Piece } = {}
	local cframe, distance = CFrame.new(map.Road.Start), 0
	for _, description in map.Road.Pieces do
		local turn = math.rad(description.Turn or 0)
		local piece = {
			from = distance,
			length = description.Length,
			start = cframe,
			radius = if turn == 0 then 0 else description.Length / turn,
		}
		table.insert(pieces, piece)
		cframe = alongPiece(piece, piece.length)
		distance += piece.length
	end
	local shape = { pieces = pieces, length = distance }
	latestId, latestShape = map.Id, shape
	return shape
end

function Road.getLength(map: Map): number
	return getShape(map).length
end

-- A point on the ground, facing the way the truck drives. Sideways is studs to the right.
-- Before the start and past the end, the road carries on in a straight line.
function Road.getCFrame(map: Map, distance: number, sideways: number?): CFrame
	local shape = getShape(map)
	local first, last = shape.pieces[1], shape.pieces[#shape.pieces]
	local cframe
	if distance <= 0 then
		cframe = first.start * CFrame.new(0, 0, -distance)
	elseif distance >= shape.length then
		cframe = alongPiece(last, last.length) * CFrame.new(0, 0, shape.length - distance)
	else
		for index = #shape.pieces, 1, -1 do
			local piece = shape.pieces[index]
			if distance >= piece.from then
				cframe = alongPiece(piece, distance - piece.from)
				break
			end
		end
	end
	return cframe * CFrame.new(sideways or 0, 0, 0)
end

-- How far along the piece is closest to this spot.
local function closestOnPiece(piece: Piece, position: Vector3): number
	if piece.radius == 0 then
		return math.clamp(-piece.start:PointToObjectSpace(position).Z, 0, piece.length)
	end
	-- Measure the angle around the middle of the bend.
	local fromCentre = (piece.start * CFrame.new(piece.radius, 0, 0)):PointToObjectSpace(position)
	local side = math.sign(piece.radius)
	local angle = math.atan2(-fromCentre.Z, -fromCentre.X * side)
	local distance = angle * math.abs(piece.radius)
	-- On the far side of the bend's centre the nearest point is one of the two ends.
	if distance < -math.pi * math.abs(piece.radius) + piece.length / 2 then
		distance = piece.length
	end
	return math.clamp(distance, 0, piece.length)
end

-- The closest point of the road's middle line: studs along the road, and studs away from it.
function Road.getNearest(map: Map, position: Vector3): (number, number)
	local flat = position * Vector3.new(1, 0, 1)
	local bestDistance, bestGap = 0, math.huge
	for _, piece in getShape(map).pieces do
		local distance = closestOnPiece(piece, flat)
		local gap = (alongPiece(piece, distance).Position - flat).Magnitude
		if gap < bestGap then
			bestDistance, bestGap = piece.from + distance, gap
		end
	end
	return bestDistance, bestGap
end

-- The smallest box on the ground that holds the whole road: its middle and its size.
function Road.getBounds(map: Map): (Vector3, Vector3)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for distance = 0, Road.getLength(map), 10 do
		local position = Road.getCFrame(map, distance).Position
		low, high = low:Min(position), high:Max(position)
	end
	return (low + high) / 2, high - low
end

return Road
