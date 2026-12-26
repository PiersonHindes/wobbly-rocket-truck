--!strict
-- Every map theme in the game, and the maps made from them.
-- A finished map's id is its theme, a random number and how many players it is made for, like
-- "BigCity#4821#3". That short name is all
-- the server sends; each device builds the same map from it.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MapBuilder = require(script.Parent.MapBuilder)
local Types = require(script.Types)

export type Map = Types.Map
export type Theme = Types.Theme

local LARGEST_SEED = 1000000
local RAIN_TRIES = 1000

local themes: { Theme } = {
	require(script.ToyTown),
	require(script.WindingHills),
	require(script.BigCity),
	require(script.DesertHighway),
	require(script.SnowyHarbour),
}

local Maps = {}

Maps.Themes = themes

local byId: { [string]: Theme } = {}
for _, theme in themes do
	byId[theme.Id] = theme
end

-- Only the latest map is kept, because there is only ever one.
local latest: Map? = nil

function Maps.exists(themeId: unknown): boolean
	return type(themeId) == "string" and byId[themeId] ~= nil
end

-- Unknown names give the first theme, so nothing breaks halfway through an update.
function Maps.getTheme(themeId: unknown): Theme
	return if type(themeId) == "string" and byId[themeId] then byId[themeId] else themes[1]
end

-- Any theme except the last one.
function Maps.pickTheme(random: Random, last: string?): Theme
	local others: { Theme } = {}
	for _, theme in themes do
		if theme.Id ~= last then
			table.insert(others, theme)
		end
	end
	return if #others > 0 then others[random:NextInteger(1, #others)] else themes[1]
end

-- The finished map with this id.
function Maps.get(id: unknown): Map
	if latest and latest.Id == id then
		return latest
	end
	local name = if type(id) == "string" then id else ""
	local parts = string.split(name, "#")
	local map = MapBuilder.build(
		Maps.getTheme(parts[1]),
		name,
		tonumber(parts[2]) or 1,
		tonumber(parts[3]) or 1
	)
	latest = map
	return map
end

-- For testing: ticking ForceRain on Workspace makes every map that can have rain a rainy one.
-- It does nothing in the published game.
local function isRainForced(): boolean
	return RunService:IsStudio() and Workspace:GetAttribute("ForceRain") == true
end

-- A brand new map in this theme, harder for more players.
function Maps.create(theme: Theme, random: Random, players: number): Map
	local seed = random:NextInteger(1, LARGEST_SEED)
	if theme.CanRain and isRainForced() then
		-- Picks a number that rains by itself, so every device agrees without being told.
		for _ = 1, RAIN_TRIES do
			if MapBuilder.pickRain(theme, seed) then
				break
			end
			seed = random:NextInteger(1, LARGEST_SEED)
		end
	end
	return Maps.get(`{theme.Id}#{seed}#{math.max(1, players)}`)
end

return Maps
