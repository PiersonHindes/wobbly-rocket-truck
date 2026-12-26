--!strict
-- The break between races, when the shop is open. It ends when time runs out, or as soon as
-- everyone playing has pressed Ready. The Round folder's attributes tell every device what to show:
-- NextMap, BreakEndsAt, ReadyCount and PlayingCount.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Modes = require(script.Parent.Modes)
local Remotes = require(script.Parent.Remotes)

local isAllowed = Remotes.limiter(2, 4)
local isOpen = false

local Breaks = {}

function Breaks.run(status: Instance, nextTheme: string)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Ready", nil)
	end
	local endsAt = Workspace:GetServerTimeNow() + Config.Round.BreakSeconds
	status:SetAttribute("NextMap", nextTheme)
	status:SetAttribute("BreakEndsAt", endsAt)
	status:SetAttribute("Phase", "Break")
	isOpen = true
	while Workspace:GetServerTimeNow() < endsAt do
		-- Counted afresh every time, so someone leaving can never hold up the rest.
		local playing, ready = 0, 0
		for _, player in Players:GetPlayers() do
			if Modes.hasChosen(player) then
				playing += 1
				if player:GetAttribute("Ready") == true then
					ready += 1
				end
			end
		end
		status:SetAttribute("PlayingCount", playing)
		status:SetAttribute("ReadyCount", ready)
		if ready >= playing then
			break -- everyone is ready, or everyone has gone to the lobby
		end
		task.wait(0.1)
	end
	isOpen = false
	status:SetAttribute("Phase", "Waiting")
end

function Breaks.start()
	Remotes.event("Ready").OnServerEvent:Connect(function(player: Player)
		if isOpen and isAllowed(player) and Modes.hasChosen(player) then
			player:SetAttribute("Ready", true)
		end
	end)
	-- Back to the lobby. Only during a break, so nobody leaves a race by accident.
	Remotes.event("Lobby").OnServerEvent:Connect(function(player: Player)
		if isOpen and isAllowed(player) and Modes.hasChosen(player) then
			player:SetAttribute("Ready", nil)
			Modes.goToLobby(player)
		end
	end)
end

return Breaks
