--!strict
-- Works out the coins at the end of a round. The parts are written on each player as attributes,
-- so their result card can show where the coins came from.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bulldozers = require(script.Parent.Bulldozers)
local Config = require(ReplicatedStorage.Shared.Config)
local Wallets = require(script.Parent.Wallets)

local settings = Config.Coins

local Rewards = {}

local function getSmashed(player: Player): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local smashed = leaderstats and leaderstats:FindFirstChild("Smashed")
	return if smashed and smashed:IsA("IntValue") then smashed.Value else 0
end

function Rewards.give(won: boolean, heartsLeft: number)
	local teamSmashed = 0
	for _, player in Players:GetPlayers() do
		teamSmashed += getSmashed(player)
	end

	for _, player in Players:GetPlayers() do
		-- Everyone who drove gets the team's rewards, wherever they were on the road. Someone who
		-- sat still the whole time doesn't.
		local helped = Bulldozers.getDriven(player) >= settings.HelpDistance
		local parts = {
			Smash = getSmashed(player) // settings.BlocksPerCoin,
			Team = if helped
				then math.min(teamSmashed // settings.TeamBlocksPerCoin, settings.MostTeamCoins)
				else 0,
			Win = if helped and won then settings.Win else 0,
			Hearts = if helped and won then heartsLeft * settings.PerHeart else 0,
		}
		local total = 0
		for name, amount in parts do
			total += amount
			player:SetAttribute(`Earned{name}`, amount)
		end
		player:SetAttribute("EarnedTotal", total)
		Wallets.addCoins(player, total)
	end
end

return Rewards
