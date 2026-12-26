--!strict
-- What coins can improve on your bulldozer. Everyone starts slow and weak, and the best of these
-- is well past what you need to reach the finish. Coins only come from playing.
-- The server writes each player's levels on them as attributes, so their own device can drive at
-- the right speed. The server never trusts a level that a device sends.
-- Never change an Id: saves remember it. Prices and numbers can change at any time.

export type Engine = { Speed: number } -- studs per second
export type Crusher = { Power: number } -- damage per hit; buildings have 1 to 3 per block
export type Boost = { Speed: number, Seconds: number, RechargeSeconds: number }

export type Upgrade = {
	Id: string,
	Name: string,
	Icon: string,
	About: string,
	Prices: { number }, -- for level 1, level 2 and so on
	Describe: (level: number) -> string, -- what a level does, in a few words
}

-- The first entry of each is what everyone starts with.
local ENGINE: { Engine } = {
	{ Speed = 38 },
	{ Speed = 41 },
	{ Speed = 44 },
	{ Speed = 47 },
	{ Speed = 50 },
	{ Speed = 53 },
	{ Speed = 56 },
	{ Speed = 59 },
	{ Speed = 63 },
}

local CRUSHER: { Crusher } = {
	{ Power = 0.5 },
	{ Power = 0.75 },
	{ Power = 1 },
	{ Power = 1.5 },
	{ Power = 2 },
	{ Power = 3 },
}

local BOOST: { Boost } = {
	{ Speed = 66, Seconds = 1.4, RechargeSeconds = 16 },
	{ Speed = 72, Seconds = 1.7, RechargeSeconds = 14 },
	{ Speed = 78, Seconds = 2, RechargeSeconds = 12 },
	{ Speed = 84, Seconds = 2.2, RechargeSeconds = 10.5 },
	{ Speed = 90, Seconds = 2.5, RechargeSeconds = 9 },
	{ Speed = 95, Seconds = 2.8, RechargeSeconds = 8 },
	{ Speed = 100, Seconds = 3.2, RechargeSeconds = 7 },
}

local list: { Upgrade } = {
	{
		Id = "Engine",
		Name = "Engine",
		Icon = "⚙️",
		About = "Drive faster",
		Prices = { 40, 70, 120, 190, 290, 430, 620, 900 },
		Describe = function(level)
			return `Speed {ENGINE[level + 1].Speed}`
		end,
	},
	{
		Id = "Crusher",
		Name = "Crusher",
		Icon = "💥",
		About = "Break walls in fewer hits",
		Prices = { 60, 150, 380, 750, 1300 },
		Describe = function(level)
			return `Power {CRUSHER[level + 1].Power * 2}`
		end,
	},
	{
		Id = "Boost",
		Name = "Boost",
		Icon = "🔥",
		About = "Faster, longer and more often",
		Prices = { 50, 100, 190, 330, 560, 900 },
		Describe = function(level)
			return `{BOOST[level + 1].Seconds} s, every {BOOST[level + 1].RechargeSeconds} s`
		end,
	},
}

local Upgrades = {}

Upgrades.List = list

local byId: { [string]: Upgrade } = {}
for _, upgrade in list do
	byId[upgrade.Id] = upgrade
end

function Upgrades.find(id: unknown): Upgrade?
	return if type(id) == "string" then byId[id] else nil
end

-- A level from a save or an attribute, made safe to use.
function Upgrades.clampLevel(upgrade: Upgrade, level: unknown): number
	if type(level) ~= "number" or level ~= level then
		return 0
	end
	return math.clamp(math.floor(level), 0, #upgrade.Prices)
end

function Upgrades.getLevel(player: Player?, id: string): number
	local upgrade = byId[id]
	return if player then Upgrades.clampLevel(upgrade, player:GetAttribute(`Upgrade{id}`)) else 0
end

function Upgrades.getEngine(player: Player?): Engine
	return ENGINE[Upgrades.getLevel(player, "Engine") + 1]
end

function Upgrades.getCrusher(player: Player?): Crusher
	return CRUSHER[Upgrades.getLevel(player, "Crusher") + 1]
end

function Upgrades.getBoost(player: Player?): Boost
	return BOOST[Upgrades.getLevel(player, "Boost") + 1]
end

return Upgrades
