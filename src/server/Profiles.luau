--!strict
-- Loads and saves each player's coins and items, safely:
--  * Only one server can use a player's save at a time (the Lock), so nothing can be copied by
--    hopping between servers.
--  * If a save can't be loaded, the player gets temporary data that is never written, so the
--    real save can't be overwritten.
--  * It saves regularly, when someone leaves, and when the server shuts down.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

export type Data = {
	Version: number,
	Coins: number,
	Owned: { [string]: boolean },
	Equipped: { [string]: string },
	Upgrades: { [string]: number }, -- level of each upgrade
	Best: { [string]: number }, -- furthest the truck has got in each mode, from 0 to 100
}

type Lock = { Session: string, At: number }
type Saved = { Data: any, Lock: Lock? }

-- The parts of a Roblox data store that are used here, so tests can pass in a stand-in.
export type Store = {
	UpdateAsync: (self: any, key: string, change: (saved: any) -> (any, { number }?)) -> any,
}

export type Profile = {
	userId: number,
	data: Data,
	session: string,
	canSave: boolean, -- false = temporary data
	isBusy: boolean,
}

local STORE_NAME = "PlayerSaves"
local VERSION = 2
local MAX_COINS = 1e9

local settings = {
	Attempts = 4,
	RetrySeconds = 1, -- doubles after every failed attempt
	LockSeconds = 180, -- a lock older than this was left behind by a server that crashed
	LockWaitSeconds = 4, -- how long to wait between looks at a locked save
	-- Keep looking a little past LockSeconds, so a crashed server's lock always runs out first
	-- (server clocks can be a few seconds apart).
	LockSpareSeconds = 15,
}

-- To change what is saved: raise VERSION, then add a step here that turns the old version into
-- the next one. Step 1 would turn version 1 into version 2.
local migrations: { [number]: (data: any) -> () } = {
	-- Upgrades arrived. Everyone starts from the bottom, and keeps their coins and items.
	[1] = function(data)
		data.Upgrades = {}
		data.Best = {}
	end,
}

local Profiles = {}

Profiles.Settings = settings

local function newData(): Data
	return { Version = VERSION, Coins = 0, Owned = {}, Equipped = {}, Upgrades = {}, Best = {} }
end

-- Rebuilds saved data piece by piece, so anything damaged can't break the game.
local function clean(saved: any): Data
	local data = newData()
	if type(saved) ~= "table" then
		return data
	end
	for version = saved.Version or 1, VERSION - 1 do
		migrations[version](saved)
	end
	local coins = saved.Coins
	if type(coins) == "number" and coins == coins then
		data.Coins = math.clamp(math.floor(coins), 0, MAX_COINS)
	end
	if type(saved.Owned) == "table" then
		for id, isOwned in saved.Owned do
			if type(id) == "string" and isOwned == true then
				data.Owned[id] = true
			end
		end
	end
	if type(saved.Equipped) == "table" then
		for slot, id in saved.Equipped do
			if type(slot) == "string" and type(id) == "string" then
				data.Equipped[slot] = id
			end
		end
	end
	for _, name in { "Upgrades", "Best" } do
		local numbers = saved[name]
		if type(numbers) == "table" then
			for id, value in numbers do
				if type(id) == "string" and type(value) == "number" and value == value then
					(data :: any)[name][id] = math.clamp(math.floor(value), 0, 100)
				end
			end
		end
	end
	return data
end

local function copyData(data: Data): Data
	return {
		Version = data.Version,
		Coins = data.Coins,
		Owned = table.clone(data.Owned),
		Equipped = table.clone(data.Equipped),
		Upgrades = table.clone(data.Upgrades),
		Best = table.clone(data.Best),
	}
end

local function getKey(userId: number): string
	return `User_{userId}`
end

local function withRetries(action: () -> ()): (boolean, unknown)
	local wait = settings.RetrySeconds
	local lastError: unknown
	for attempt = 1, settings.Attempts do
		local ok, problem = pcall(action)
		if ok then
			return true, nil
		end
		lastError = problem
		if attempt < settings.Attempts then
			task.wait(wait)
			wait *= 2
		end
	end
	return false, lastError
end

-- The real data store, or nil if saving isn't possible here (Studio, before publishing).
function Profiles.openStore(): Store?
	if game.GameId == 0 then
		return nil
	end
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	return if ok then store :: any else nil
end

local function temporary(userId: number, session: string): Profile
	return {
		userId = userId,
		data = newData(),
		session = session,
		canSave = false,
		isBusy = false,
	}
end

-- Claims and loads one player's save. Always returns something to play with; canSave says
-- whether it is real.
-- If another server holds the save, this keeps looking until that server lets go, or until its
-- lock is old enough to take over (a server that crashed never lets go). That can take up to
-- about 3 minutes. keepWaiting is asked before every wait; when it says no, this gives up and
-- returns temporary data.
function Profiles.load(store: Store?, userId: number, keepWaiting: (() -> boolean)?): Profile
	local session = HttpService:GenerateGUID(false)
	if not store then
		return temporary(userId, session)
	end

	local giveUpAt = os.clock() + settings.LockSeconds + settings.LockSpareSeconds
	while true do
		local loaded: Data? = nil
		local isLocked, isTooNew = false, false
		local ok, problem = withRetries(function()
			store:UpdateAsync(getKey(userId), function(saved: Saved?)
				loaded, isLocked, isTooNew = nil, false, false
				local lock = saved and saved.Lock
				if
					lock
					and lock.Session ~= session
					and os.time() - lock.At < settings.LockSeconds
				then
					isLocked = true
					return nil -- change nothing
				end
				local old = saved and saved.Data
				if type(old) == "table" and (tonumber(old.Version) or 1) > VERSION then
					isTooNew = true -- saved by a newer version of the game
					return nil
				end
				local data = clean(old)
				loaded = data
				return { Data = data, Lock = { Session = session, At = os.time() } }, { userId }
			end)
		end)
		if loaded and ok then
			return {
				userId = userId,
				data = copyData(loaded),
				session = session,
				canSave = true,
				isBusy = false,
			}
		end
		if not ok then
			warn(`[Profiles] Could not load a save, so using temporary data: {problem}`)
			break
		end
		if isTooNew then
			warn("[Profiles] A save is from a newer version of the game, so it was left alone")
			break
		end
		if not isLocked then
			break
		end
		if os.clock() >= giveUpAt then
			warn("[Profiles] Another server kept a save locked, so using temporary data")
			break
		end
		if keepWaiting and not keepWaiting() then
			break
		end
		task.wait(settings.LockWaitSeconds)
		if keepWaiting and not keepWaiting() then
			break
		end
	end
	return temporary(userId, session)
end

-- Writes the profile. Set isLeaving for the last save, which lets another server take over.
function Profiles.save(store: Store?, profile: Profile, isLeaving: boolean): boolean
	if not store or not profile.canSave then
		return false
	end
	-- One save at a time, so an old one can't land after a newer one.
	while profile.isBusy do
		task.wait()
	end
	if not profile.canSave then
		return false
	end
	profile.isBusy = true
	local hasLock = true
	local ok, problem = withRetries(function()
		store:UpdateAsync(getKey(profile.userId), function(saved: Saved?)
			local lock = saved and saved.Lock
			hasLock = lock ~= nil and lock.Session == profile.session
			if not hasLock then
				return nil -- another server owns this save now
			end
			local newLock = if isLeaving then nil else { Session = profile.session, At = os.time() }
			return { Data = copyData(profile.data), Lock = newLock }, { profile.userId }
		end)
	end)
	if not hasLock or (ok and isLeaving) then
		profile.canSave = false
	end
	profile.isBusy = false
	if not ok then
		warn(`[Profiles] Could not save: {problem}`)
	end
	return ok and hasLock
end

return Profiles
