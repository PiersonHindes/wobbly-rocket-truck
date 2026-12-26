--!strict
-- Everyone's boost: a short burst of speed that also hits harder. A device can only ask for one;
-- the server keeps the charge and decides. How strong it is comes from each player's Boost upgrade.
-- The player's BoostCharge (0 to 1) and BoostUntil attributes tell every device what to show.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local Remotes = require(script.Parent.Remotes)

local settings = Config.Boost
local SHOW_SECONDS = 0.2 -- how often the charge is sent to devices

local charges: { [Player]: number } = {}
local endsAt: { [Player]: number } = {}
local isRacing = false

local isAllowed = Remotes.limiter(4, 6)

local Boosts = {}

-- Late counts a moment after it ends too, to allow for lag when checking speed.
function Boosts.isBoosting(player: Player, late: number?): boolean
	return Workspace:GetServerTimeNow() < (endsAt[player] or 0) + (late or 0)
end

function Boosts.add(player: Player, amount: number)
	if charges[player] and not Boosts.isBoosting(player) then
		charges[player] = math.min(1, charges[player] + amount)
	end
end

-- What one smashed block is worth.
function Boosts.addBlock(player: Player)
	Boosts.add(player, settings.BlockSeconds / Upgrades.getBoost(player).RechargeSeconds)
end

-- Everyone starts each race with a full charge.
function Boosts.setRacing(racing: boolean)
	isRacing = racing
	for _, player in Players:GetPlayers() do
		endsAt[player] = 0
		charges[player] = 1
		player:SetAttribute("BoostUntil", 0)
		player:SetAttribute("BoostCharge", 1)
	end
end

local function use(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local isDriving = humanoid ~= nil and humanoid.SeatPart ~= nil
	if not isRacing or not isDriving or (charges[player] or 0) < 1 then
		return
	end
	charges[player] = 0
	endsAt[player] = Workspace:GetServerTimeNow() + Upgrades.getBoost(player).Seconds
	player:SetAttribute("BoostCharge", 0)
	player:SetAttribute("BoostUntil", endsAt[player])
end

function Boosts.start()
	local remote = Remotes.event("Boost")
	remote.OnServerEvent:Connect(function(player: Player)
		if isAllowed(player) then
			use(player)
		end
	end)

	local function onPlayerAdded(player: Player)
		charges[player] = 1
		player:SetAttribute("BoostCharge", 1)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		charges[player] = nil
		endsAt[player] = nil
	end)

	task.spawn(function()
		while true do
			local elapsed = task.wait(SHOW_SECONDS)
			for player, charge in charges do
				Boosts.add(player, elapsed / Upgrades.getBoost(player).RechargeSeconds)
				if charge ~= charges[player] or player:GetAttribute("BoostCharge") ~= charge then
					player:SetAttribute("BoostCharge", charges[player])
				end
			end
		end
	end)
end

return Boosts
