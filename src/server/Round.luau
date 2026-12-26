--!strict
-- Runs rounds forever: get ready, race, show the result, vote, set up the next map, go again.
-- The "Round" folder's attributes tell every device what to show (see src/client/Hud.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buildings = require(script.Parent.Buildings)
local Bulldozers = require(script.Parent.Bulldozers)
local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Rewards = require(script.Parent.Rewards)
local Truck = require(script.Parent.Truck)
local Trucks = require(ReplicatedStorage.Shared.Trucks)
local Votes = require(script.Parent.Votes)
local World = require(script.Parent.World)

-- Gives every bulldozer time to arrive back at the start before the buildings reappear.
local SETTLE_SECONDS = 0.6

local random = Random.new()

local status = Instance.new("Folder")
status.Name = "Round"
status:SetAttribute("Phase", "Waiting")
status.Parent = ReplicatedStorage

local Round = {}

local function getSmashed(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local smashed = leaderstats and leaderstats:FindFirstChild("Smashed")
	return if smashed and smashed:IsA("IntValue") then smashed else nil
end

-- Someone has finished loading and is sitting in their bulldozer.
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

local function showResult(won: boolean)
	local bestName, bestScore = "", 0
	for _, player in Players:GetPlayers() do
		local smashed = getSmashed(player)
		if smashed and smashed.Value > bestScore then
			bestName, bestScore = player.DisplayName, smashed.Value
		end
	end
	status:SetAttribute("Won", won)
	status:SetAttribute("BestName", bestName)
	status:SetAttribute("BestScore", bestScore)
	status:SetAttribute("Phase", "Result")
end

-- Swaps everything over to this map. Used for every round, so nothing can be left behind.
local function setUp(map: Maps.Map)
	Truck.clear()
	Buildings.clear()
	World.load(map)
	status:SetAttribute("Map", map.Id)
	Bulldozers.reset()
	task.wait(SETTLE_SECONDS)
	Buildings.load(map)
	for _, player in Players:GetPlayers() do
		local smashed = getSmashed(player)
		if smashed then
			smashed.Value = 0
		end
	end
end

function Round.start()
	Votes.start()
	local map = World.getMap()
	while true do
		setUp(map)
		status:SetAttribute("Phase", "Waiting")
		while not isAnyoneReady() do
			task.wait(0.2)
		end

		local kind = Trucks.List[random:NextInteger(1, #Trucks.List)]
		Buildings.setScoring(true)
		status:SetAttribute("Phase", "Playing")
		local won, heartsLeft = Truck.run(kind)

		Buildings.setScoring(false)
		Rewards.give(won, heartsLeft)
		showResult(won)
		task.wait(Config.Round.ResultSeconds)
		map = Votes.run(status, map)
	end
end

return Round
