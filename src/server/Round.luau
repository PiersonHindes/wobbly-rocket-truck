--!strict
-- Runs rounds forever: get ready, race, show the result, tidy up, go again.
-- The "Round" folder's attributes tell every device what to show (see src/client/Hud.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Buildings = require(script.Parent.Buildings)
local Bulldozers = require(script.Parent.Bulldozers)
local Config = require(ReplicatedStorage.Shared.Config)
local Truck = require(script.Parent.Truck)

-- Gives every bulldozer time to arrive back at the start before the buildings reappear.
local SETTLE_SECONDS = 0.6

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
	status:SetAttribute("NextRoundAt", Workspace:GetServerTimeNow() + Config.Round.ResultSeconds)
	status:SetAttribute("Phase", "Result")
end

local function tidyUp()
	Truck.clear()
	Bulldozers.reset()
	task.wait(SETTLE_SECONDS)
	Buildings.reset()
	for _, player in Players:GetPlayers() do
		local smashed = getSmashed(player)
		if smashed then
			smashed.Value = 0
		end
	end
end

function Round.start()
	while true do
		status:SetAttribute("Phase", "Waiting")
		while not isAnyoneReady() do
			task.wait(0.2)
		end

		Buildings.setScoring(true)
		status:SetAttribute("Phase", "Playing")
		local won = Truck.run()

		Buildings.setScoring(false)
		showResult(won)
		task.wait(Config.Round.ResultSeconds)
		tidyUp()
	end
end

return Round
