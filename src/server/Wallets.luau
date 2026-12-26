--!strict
-- Keeps every player's coins and items while they play. This is the only place they change.
-- What a player's device needs to know is copied onto the player as attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Shared.Items)
local Upgrades = require(ReplicatedStorage.Shared.Upgrades)
local Profiles = require(script.Parent.Profiles)

local AUTOSAVE_SECONDS = 60
local SHUTDOWN_SECONDS = 25
local MODES = { "Solo", "Together" }

local store: Profiles.Store? = nil
local profiles: { [Player]: Profiles.Profile } = {}
local savesRunning = 0
local loadsRunning = 0
local isClosing = false -- the server is shutting down
local onLooksChanged: (player: Player) -> () = function(_player: Player) end
-- Coins earned while a save is still loading. Kept until the load finishes, even if the player
-- leaves first, so they can still be saved.
local waitingCoins: { [Player]: number } = {}
local isLoading: { [Player]: boolean } = {}
-- Best distances reached while a save is still loading, by mode
local waitingBest: { [Player]: { [string]: number } } = {}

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
	for _, upgrade in Upgrades.List do
		local level = Upgrades.clampLevel(upgrade, data.Upgrades[upgrade.Id])
		player:SetAttribute(`Upgrade{upgrade.Id}`, level)
	end
	for _, mode in MODES do
		player:SetAttribute(`Best{mode}`, data.Best[mode] or 0)
	end
end

local function saveAndRelease(profile: Profiles.Profile)
	savesRunning += 1
	Profiles.save(store, profile, true)
	savesRunning -= 1
end

local function onPlayerAdded(player: Player)
	if isLoading[player] or profiles[player] then
		return -- already loading or loaded
	end
	isLoading[player] = true
	loadsRunning += 1
	local profile = Profiles.load(store, player.UserId, function(): boolean
		-- Waiting for another server's lock can take minutes. It is only worth it while the
		-- player is here, or has coins from this visit to save, and the server isn't closing.
		local isHere = player.Parent == Players
		return not isClosing and (isHere or (waitingCoins[player] or 0) > 0)
	end)
	isLoading[player] = nil
	profile.data.Coins += waitingCoins[player] or 0
	waitingCoins[player] = nil
	for mode, percent in waitingBest[player] or {} do
		profile.data.Best[mode] = math.max(profile.data.Best[mode] or 0, percent)
	end
	waitingBest[player] = nil
	if player.Parent ~= Players or isClosing then
		-- They left, or the server is shutting down, while it was loading. Save what they
		-- earned and let go of the save, so their next visit can load it.
		saveAndRelease(profile)
		loadsRunning -= 1
		return
	end
	loadsRunning -= 1
	profiles[player] = profile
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
	if not isLoading[player] then
		waitingCoins[player] = nil
		waitingBest[player] = nil
	end
	local profile = profiles[player]
	if profile then
		profiles[player] = nil
		saveAndRelease(profile)
	end
end

-- Whether this player's coins and upgrades are here yet.
function Wallets.isLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

function Wallets.addCoins(player: Player, amount: number)
	local profile = profiles[player]
	if profile then
		profile.data.Coins += amount
		show(player, profile)
	elseif isLoading[player] or player.Parent == Players then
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

-- Buys the next level of an upgrade. Returns what to tell the player.
function Wallets.upgrade(player: Player, upgrade: Upgrades.Upgrade): (boolean, string)
	local profile = profiles[player]
	if not profile then
		return false, "Still loading your coins"
	end
	local data = profile.data
	local level = Upgrades.clampLevel(upgrade, data.Upgrades[upgrade.Id])
	local price = upgrade.Prices[level + 1]
	if not price then
		return false, `{upgrade.Name} is as good as it gets`
	elseif data.Coins < price then
		return false, `You need {price - data.Coins} more coins`
	end
	data.Coins -= price
	data.Upgrades[upgrade.Id] = level + 1
	show(player, profile)
	return true, `{upgrade.Name} is now level {level + 1}!`
end

-- Remembers the furthest the truck has got with this player. Returns whether this beat it.
function Wallets.recordBest(player: Player, mode: string, percent: number): boolean
	local profile = profiles[player]
	if not profile and isLoading[player] then
		local best = waitingBest[player] or {}
		best[mode] = math.max(best[mode] or 0, percent)
		waitingBest[player] = best
		return false -- whether it beats the saved one isn't known yet
	end
	if not profile or percent <= (profile.data.Best[mode] or 0) then
		return false
	end
	profile.data.Best[mode] = percent
	show(player, profile)
	return true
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
		-- Loads still running stop waiting for locks, then save and let go by themselves.
		isClosing = true
		for player in profiles do
			task.spawn(onPlayerRemoving, player)
		end
		local deadline = os.clock() + SHUTDOWN_SECONDS
		while (savesRunning > 0 or loadsRunning > 0) and os.clock() < deadline do
			task.wait()
		end
	end)
end

return Wallets
