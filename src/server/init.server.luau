--!strict
-- Runs on Roblox's servers. Anything that matters (scores, damage, saves) belongs here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buildings = require(script.Buildings)
local Bulldozers = require(script.Bulldozers)
local Config = require(ReplicatedStorage.Shared.Config)
local Street = require(script.Street)
local Truck = require(script.Truck)

local function onPlayerAdded(player: Player)
	-- A folder named "leaderstats" shows up on the in-game leaderboard.
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local smashed = Instance.new("IntValue")
	smashed.Name = "Smashed"
	smashed.Parent = leaderstats

	leaderstats.Parent = player
end

Players.PlayerAdded:Connect(onPlayerAdded)
-- In case someone joined before this script started.
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Street.build()
Buildings.start()
Bulldozers.start()

print(`[Server] {Config.GameName} is running`)

-- One truck run for now. Repeating rounds come later.
-- The truck waits until someone has finished loading and is in their bulldozer.
local function isAnyoneReady(): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if player.Presence == Enum.PlayerPresence.Connected and humanoid and humanoid.SeatPart then
			return true
		end
	end
	return false
end

while not isAnyoneReady() do
	task.wait(0.2)
end
Truck.run()
