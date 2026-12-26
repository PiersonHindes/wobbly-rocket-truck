--!strict
-- Runs rounds forever: get ready, race, show the result, vote, set up the next map, go again.
-- The "Round" folder's attributes tell every device what to show (see src/client/Screen/Hud.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boosts = require(script.Parent.Boosts)
local Buildings = require(script.Parent.Buildings)
local Bulldozers = require(script.Parent.Bulldozers)
local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Modes = require(script.Parent.Modes)
local Rewards = require(script.Parent.Rewards)
local Scores = require(script.Parent.Scores)
local Truck = require(script.Parent.Truck)
local Trucks = require(ReplicatedStorage.Shared.Trucks)
local Votes = require(script.Parent.Votes)
local Wallets = require(script.Parent.Wallets)
local World = require(script.Parent.World)

-- Gives every bulldozer time to arrive back at the start before the buildings reappear.
local SETTLE_SECONDS = 0.6

-- Buildings stand from a little behind the truck to well ahead of the leading player.
local SHOW_BEHIND = 150
local SHOW_AHEAD = 850
local SHOW_SECONDS = 0.25

local random = Random.new()

local status = Instance.new("Folder")
status.Name = "Round"
status:SetAttribute("Phase", "Waiting")
status.Parent = ReplicatedStorage

local Round = {}

-- Someone has finished loading, has their coins and upgrades, picked how to play, and is sitting in
-- their bulldozer.
local function isAnyoneReady(): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local isPlaying = Modes.hasChosen(player) and Wallets.isLoaded(player)
		if
			isPlaying
			and player.Presence == Enum.PlayerPresence.Connected
			and humanoid
			and humanoid.SeatPart
		then
			return true
		end
	end
	return false
end

local function showResult(won: boolean)
	local bestName, bestScore = "", 0
	for _, player in Players:GetPlayers() do
		local smashed = Scores.get(player)
		if smashed > bestScore then
			bestName, bestScore = player.DisplayName, smashed
		end
	end
	status:SetAttribute("Won", won)
	status:SetAttribute("BestName", bestName)
	status:SetAttribute("BestScore", bestScore)
	status:SetAttribute("Phase", "Result")
end

local function showBuildings(map: Maps.Map)
	local truckAt = map.StartAt + Truck.getDistance()
	Buildings.show(truckAt - SHOW_BEHIND, math.max(truckAt, Bulldozers.getFurthest()) + SHOW_AHEAD)
end

-- Swaps everything over to this map. Used for every round, so nothing can be left behind.
local function setUp(map: Maps.Map)
	Buildings.setOpen(false)
	Truck.clear()
	Buildings.clear()
	World.load(map)
	status:SetAttribute("Map", map.Id)
	Bulldozers.reset()
	task.wait(SETTLE_SECONDS)
	Buildings.load(map)
	showBuildings(map)
	Scores.clear()
end

function Round.start()
	Modes.start(status)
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
		Buildings.setOpen(true)
		status:SetAttribute("Phase", "Playing")
		Boosts.setRacing(true)
		local isRacing = true
		task.spawn(function()
			while isRacing do
				showBuildings(map)
				task.wait(SHOW_SECONDS)
			end
		end)
		local won, heartsLeft, share = Truck.run(kind)
		isRacing = false
		Boosts.setRacing(false)

		Buildings.setScoring(false)
		status:SetAttribute("Reached", math.floor(share * 100))
		Rewards.give(won, heartsLeft, share)
		showResult(won)
		task.wait(Config.Round.ResultSeconds)
		-- A new road and new buildings every time, even if the same theme wins again.
		local theme = Votes.run(status, Maps.getTheme(map.Theme))
		map = Maps.create(theme, random, Modes.countPlaying())
	end
end

return Round
