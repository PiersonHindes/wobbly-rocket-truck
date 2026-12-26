--!strict
-- Where a map's side streets run, so other scenery can keep out of their way.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Road = require(Shared:WaitForChild("Road"))
local Types = require(Shared:WaitForChild("Maps"):WaitForChild("Types"))

local SPOT_GAP = 30

local SideStreets = {}

-- Whether a scenery rule puts something on this side of the road (-1 is left, 1 is right).
function SideStreets.isOnSide(rule: Types.SceneryRule, index: number, side: number): boolean
	local sides = rule.Sides or "Both"
	if sides == "Both" then
		return true
	elseif sides == "Alternate" then
		return (index % 2 == 0) == (side == -1)
	end
	return (sides == "Left") == (side == -1)
end

-- Spots along the middle of every side street on this map.
function SideStreets.getSpots(map: Types.Map): { Vector3 }
	local spots: { Vector3 } = {}
	local edge = map.Road.Width / 2 + map.Road.PavementWidth
	for _, rule in map.Scenery do
		if not rule.Length then
			continue
		end
		local first = rule.Offset or 0
		for index = 0, math.floor((Road.getLength(map) - first) / rule.Every) do
			for _, side in { -1, 1 } do
				if SideStreets.isOnSide(rule, index, side) then
					for out = edge, edge + rule.Length, SPOT_GAP do
						local at = first + index * rule.Every
						table.insert(spots, Road.getCFrame(map, at, side * out).Position)
					end
				end
			end
		end
	end
	return spots
end

-- Whether any of those spots is closer to this position than room.
function SideStreets.isNear(spots: { Vector3 }, position: Vector3, room: number): boolean
	for _, spot in spots do
		if (spot - position).Magnitude < room then
			return true
		end
	end
	return false
end

return SideStreets
