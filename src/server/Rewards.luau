--!strict
-- Works out the coins at the end of a round. The parts are written on each player as attributes,
-- so their result card can show where the coins came from.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bulldozers = require(script.Parent.Bulldozers)
local Config = require(ReplicatedStorage.Shared.Config)
local Modes = require(script.Parent.Modes)
local Scores = require(script.Parent.Scores)
local Wallets = require(script.Parent.Wallets)

local settings = Config.Coins

local Rewards = {}

-- Share is how much of the road the truck covered, from 0 to 1.
function Rewards.give(won: boolean, heartsLeft: number, share: number)
	local teamSmashed = 0
	local percent = math.floor(share * 100)
	for _, player in Players:GetPlayers() do
		teamSmashed += Scores.get(player)
	end

	for _, player in Players:GetPlayers() do
		-- Everyone who drove gets the team's rewards, wherever they were on the road. Someone who
		-- sat still the whole time doesn't.
		local helped = Bulldozers.getDriven(player) >= settings.HelpDistance
		local parts = {
			Smash = Scores.get(player) // settings.BlocksPerCoin,
			Team = if helped
				then math.min(teamSmashed // settings.TeamBlocksPerCoin, settings.MostTeamCoins)
				else 0,
			Distance = if helped then math.floor(share * settings.Distance) else 0,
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
		local isBest = helped and Wallets.recordBest(player, Modes.get(), percent)
		player:SetAttribute("IsNewBest", isBest)
	end
end

return Rewards
