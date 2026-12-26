--!strict
-- The only ways a player's device can talk to the server. Everything that arrives here could be
-- faked, so whoever listens must check every value.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"
folder.Parent = ReplicatedStorage

local Remotes = {}

function Remotes.event(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

-- Returns a check that says no when one player sends too much. Each player can send a few at
-- once, then only perSecond.
function Remotes.limiter(perSecond: number, burst: number): (player: Player) -> boolean
	local states: { [Player]: { tokens: number, at: number } } = {}
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	return function(player: Player): boolean
		local now = os.clock()
		local state = states[player]
		if not state then
			if player.Parent ~= Players then
				return false
			end
			state = { tokens = burst, at = now }
			states[player] = state
		end
		state.tokens = math.min(burst, state.tokens + (now - state.at) * perSecond)
		state.at = now
		if state.tokens < 1 then
			return false
		end
		state.tokens -= 1
		return true
	end
end

return Remotes
