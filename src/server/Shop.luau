--!strict
-- Answers shop requests and horn presses. A device only ever says which item it wants; the
-- price, the coins and whether it is allowed are all decided here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Shared.Items)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local Remotes = require(script.Parent.Remotes)
local Wallets = require(script.Parent.Wallets)

local isRequestAllowed = Remotes.limiter(4, 8)
local isHornAllowed = Remotes.limiter(0.8, 2)

local Shop = {}

local function onRequest(player: Player, action: unknown, itemId: unknown): (boolean, string)
	if not isRequestAllowed(player) then
		return false, "Slow down a little!"
	end
	if action == "Upgrade" then
		local upgrade = Upgrades.find(itemId)
		if not upgrade then
			return false, "That can't be upgraded"
		end
		return Wallets.upgrade(player, upgrade)
	end
	local item = Items.find(itemId)
	if not item then
		return false, "That isn't in the shop"
	end
	if action == "Buy" then
		return Wallets.buy(player, item)
	elseif action == "Equip" then
		return Wallets.equip(player, item)
	end
	return false, "Something went wrong"
end

function Shop.start()
	local request = Instance.new("RemoteFunction")
	request.Name = "Shop"
	request.OnServerInvoke = onRequest
	request.Parent = ReplicatedStorage:WaitForChild("Remotes")

	-- Everyone hears a horn. Each device looks up which horn that player has.
	local horn = Remotes.event("Horn")
	horn.OnServerEvent:Connect(function(player: Player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.SeatPart and isHornAllowed(player) then
			horn:FireAllClients(player)
		end
	end)
end

return Shop
