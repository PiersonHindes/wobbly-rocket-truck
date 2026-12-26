--!strict
-- Lets everyone pick the next map from three choices. The status folder's attributes tell every
-- device what to show: Choice1 to Choice3 are theme ids and Votes1 to Votes3 are the counts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Modes = require(script.Parent.Modes)
local Remotes = require(script.Parent.Remotes)

local CHOICES = 3

local random = Random.new()
local remote = Remotes.event("Vote")
local isAllowed = Remotes.limiter(4, 6)

-- Only filled in while a vote is open.
local votes: { [Player]: number } = {}
local choices: { Maps.Theme } = {}
local isOpen = false

local Votes = {}

local function countVotes(): { number }
	local counts = table.create(#choices, 0)
	for _, choice in votes do
		counts[choice] += 1
	end
	return counts
end

local function pickChoices(current: Maps.Theme): { Maps.Theme }
	local others: { Maps.Theme } = {}
	for _, theme in Maps.Themes do
		if theme ~= current then
			table.insert(others, theme)
		end
	end
	random:Shuffle(others)
	-- With few themes there is room for the current one too.
	if #others < CHOICES then
		table.insert(others, current)
	end
	return table.move(others, 1, math.min(CHOICES, #others), 1, {})
end

-- The most popular theme. Ties, and rounds where nobody votes, are picked at random.
local function pickWinner(counts: { number }): Maps.Theme
	local best = math.max(table.unpack(counts))
	local tied: { Maps.Theme } = {}
	for index, count in counts do
		if count == best then
			table.insert(tied, choices[index])
		end
	end
	return tied[random:NextInteger(1, #tied)]
end

-- Runs one vote and returns the winning theme.
function Votes.run(status: Instance, current: Maps.Theme): Maps.Theme
	table.clear(votes)
	choices = pickChoices(current)

	local function showCounts()
		for index, count in countVotes() do
			status:SetAttribute(`Votes{index}`, count)
		end
	end
	for index = 1, CHOICES do
		local theme = choices[index]
		status:SetAttribute(`Choice{index}`, if theme then theme.Id else nil)
	end
	showCounts()

	local endsAt = Workspace:GetServerTimeNow() + Config.Round.VoteSeconds
	status:SetAttribute("VoteEndsAt", endsAt)
	status:SetAttribute("Phase", "Vote")
	isOpen = true
	while Workspace:GetServerTimeNow() < endsAt do
		task.wait(0.1)
		showCounts()
		-- No need to keep everyone waiting once they have all picked.
		local voted = 0
		for _ in votes do
			voted += 1
		end
		local soon = Workspace:GetServerTimeNow() + Config.Round.VoteEarlySeconds
		if voted > 0 and voted >= Modes.countPlaying() and endsAt > soon then
			endsAt = soon
			status:SetAttribute("VoteEndsAt", endsAt)
		end
	end
	isOpen = false
	return pickWinner(countVotes())
end

function Votes.start()
	remote.OnServerEvent:Connect(function(player: Player, choice: unknown)
		if not isOpen or not isAllowed(player) or type(choice) ~= "number" then
			return
		end
		-- Only a whole number that matches one of the choices counts. This also rules out NaN.
		if choices[choice] then
			votes[player] = choice
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		votes[player] = nil
	end)
end

return Votes
