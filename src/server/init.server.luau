--!strict
-- Runs on Roblox's servers. Anything that matters (coins, damage, saves) belongs here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bulldozers = require(script.Bulldozers)
local Config = require(ReplicatedStorage.Shared.Config)
local Street = require(script.Street)

local function onPlayerAdded(player: Player)
	-- A folder named "leaderstats" shows up on the in-game leaderboard.
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = Config.StartingCoins
	coins.Parent = leaderstats

	leaderstats.Parent = player
end

Players.PlayerAdded:Connect(onPlayerAdded)
-- In case someone joined before this script started.
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Street.build()
Bulldozers.start()

print(`[Server] {Config.GameName} is running`)
