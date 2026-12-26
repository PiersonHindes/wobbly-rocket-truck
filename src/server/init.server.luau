--!strict
-- Runs on Roblox's servers. Anything that matters (scores, damage, saves) belongs here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boosts = require(script.Boosts)
local Buildings = require(script.Buildings)
local Bulldozers = require(script.Bulldozers)
local Config = require(ReplicatedStorage.Shared.Config)
local Round = require(script.Round)
local Scores = require(script.Scores)
local Shop = require(script.Shop)
local Wallets = require(script.Wallets)
local World = require(script.World)

Players.PlayerAdded:Connect(Scores.setUp)
-- In case someone joined before this script started.
for _, player in Players:GetPlayers() do
	task.spawn(Scores.setUp, player)
end

World.load(World.getMap())
Boosts.start()
Buildings.start()
Bulldozers.start()
Wallets.start(Bulldozers.dress)
Shop.start()

print(`[Server] {Config.GameName} is running`)

Round.start()
