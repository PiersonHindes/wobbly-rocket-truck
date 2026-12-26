--!strict
-- Every map in the game. To add one, make a file beside this one and add it to the list.
local Types = require(script.Types)

export type Map = Types.Map

local list: { Map } = {
	require(script.ToyTown),
	require(script.WindingHills),
	require(script.BigCity),
	require(script.DesertHighway),
	require(script.SnowyHarbour),
}

local Maps = {}

Maps.List = list

local byId: { [string]: Map } = {}
for _, map in list do
	byId[map.Id] = map
end

function Maps.exists(id: unknown): boolean
	return type(id) == "string" and byId[id] ~= nil
end

-- Unknown names give the first map, so nothing breaks halfway through an update.
function Maps.get(id: unknown): Map
	return if type(id) == "string" and byId[id] then byId[id] else list[1]
end

return Maps
