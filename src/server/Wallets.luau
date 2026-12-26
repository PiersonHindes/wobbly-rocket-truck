--!strict
-- Keeps every player's coins and items while they play. This is the only place they change.
-- What a player's device needs to know is copied onto the player as attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Shared.Items)
local Profiles = require(script.Parent.Profiles)

local AUTOSAVE_SECONDS = 60
local SHUTDOWN_SECONDS = 25

local store: Profiles.Store? = nil
local profiles: { [Player]: Profiles.Profile } = {}
local savesRunning = 0
local onLooksChanged: (player: Player) -> () = function(_player: Player) end
-- Coins earned while a save is still loading
local waitingCoins: { [Player]: number } = {}

local Wallets = {}

local function show(player: Player, profile: Profiles.Profile)
	local data = profile.data
	player:SetAttribute("Coins", data.Coins)
	player:SetAttribute("IsTemporary", not profile.canSave)
	local owned: { string } = {}
	for id in data.Owned do
		table.insert(owned, id)
	end
	table.sort(owned)
	player:SetAttribute("Owned", table.concat(owned, ","))
	for _, slot in Items.Slots do
		player:SetAttribute(`Equipped{slot}`, data.Equipped[slot])
	end
end

local function saveAndRelease(profile: Profiles.Profile)
	savesRunning += 1
	Profiles.save(store, profile, true)
	savesRunning -= 1
end

local function onPlayerAdded(player: Player)
	local profile = Profiles.load(store, player.UserId)
	if player.Parent ~= Players then
		saveAndRelease(profile) -- they left while it was loading
		return
	end
	profiles[player] = profile
	profile.data.Coins += waitingCoins[player] or 0
	waitingCoins[player] = nil
	show(player, profile)
	onLooksChanged(player)

	-- Everyone saves on their own clock, so the saves are spread out.
	while true do
		task.wait(AUTOSAVE_SECONDS)
		if profiles[player] ~= profile then
			return
		end
		Profiles.save(store, profile, false)
	end
end

local function onPlayerRemoving(player: Player)
	waitingCoins[player] = nil
	local profile = profiles[player]
	if profile then
		profiles[player] = nil
		saveAndRelease(profile)
	end
end

function Wallets.addCoins(player: Player, amount: number)
	local profile = profiles[player]
	if profile then
		profile.data.Coins += amount
		show(player, profile)
	else
		waitingCoins[player] = (waitingCoins[player] or 0) + amount
	end
end

function Wallets.owns(player: Player, item: Items.Item): boolean
	local profile = profiles[player]
	return item.Price == 0 or (profile ~= nil and profile.data.Owned[item.Id] == true)
end

-- Takes the coins and hands over the item, or does neither. Returns what to tell the player.
function Wallets.buy(player: Player, item: Items.Item): (boolean, string)
	local profile = profiles[player]
	if not profile then
		return false, "Still loading your coins"
	elseif Wallets.owns(player, item) then
		return false, "You already have that"
	elseif profile.data.Coins < item.Price then
		return false, `You need {item.Price - profile.data.Coins} more coins`
	end
	profile.data.Coins -= item.Price
	profile.data.Owned[item.Id] = true
	show(player, profile)
	return true, `You bought {item.Name}!`
end

function Wallets.equip(player: Player, item: Items.Item): (boolean, string)
	local profile = profiles[player]
	if not profile then
		return false, "Still loading your items"
	elseif not Wallets.owns(player, item) then
		return false, "You don't have that yet"
	end
	profile.data.Equipped[item.Slot] = item.Id
	show(player, profile)
	onLooksChanged(player)
	return true, `{item.Name} is on!`
end

-- looksChanged is called whenever a player's bulldozer should be dressed again.
function Wallets.start(looksChanged: (player: Player) -> ())
	onLooksChanged = looksChanged
	store = Profiles.openStore()
	if not store then
		print("[Server] Saving is off here, so coins and items last until you leave")
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	game:BindToClose(function()
		for player in profiles do
			task.spawn(onPlayerRemoving, player)
		end
		local deadline = os.clock() + SHUTDOWN_SECONDS
		while savesRunning > 0 and os.clock() < deadline do
			task.wait()
		end
	end)
end

return Wallets
