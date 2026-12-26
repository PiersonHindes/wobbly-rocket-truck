--!strict
-- Everyone's "Smashed" score for this round. Players see it on the leaderboard.
local Players = game:GetService("Players")

local Scores = {}

-- A folder named "leaderstats" shows up on the in-game leaderboard.
function Scores.setUp(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local smashed = Instance.new("IntValue")
	smashed.Name = "Smashed"
	smashed.Parent = leaderstats
	leaderstats.Parent = player
end

local function find(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local smashed = leaderstats and leaderstats:FindFirstChild("Smashed")
	return if smashed and smashed:IsA("IntValue") then smashed else nil
end

function Scores.get(player: Player): number
	local smashed = find(player)
	return if smashed then smashed.Value else 0
end

function Scores.add(player: Player)
	local smashed = find(player)
	if smashed then
		smashed.Value += 1
	end
end

function Scores.clear()
	for _, player in Players:GetPlayers() do
		local smashed = find(player)
		if smashed then
			smashed.Value = 0
		end
	end
end

return Scores
