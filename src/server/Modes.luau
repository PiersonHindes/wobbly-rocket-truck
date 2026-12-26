--!strict
-- The lobby, and the choice made there: Solo or Together (called Multiplayer on screen; saves use the
-- name Together, so don't change it). Together is an ordinary server that anyone can join. Solo
-- moves the player to a server of their own. Coins, items and upgrades are the same in both.
-- The Round folder's Mode attribute says which kind of server this is. A player's Mode attribute
-- is set while they play. Without one they are in the lobby, with no character and no bulldozer.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Remotes = require(script.Parent.Remotes)

export type Mode = "Solo" | "Together"

local ATTEMPTS = 3
local RETRY_SECONDS = 1
local FAILED = "Couldn't move you. Please try again."
local BUSY = "Solo isn't ready here yet. Try again when you're the only one in this server."

local isAllowed = Remotes.limiter(0.5, 3)
local moving: { [Player]: boolean } = {}
local status: Instance? = nil

-- Reserved servers have an id but nobody owns them. Owned ones are private servers for friends.
local isReserved = game.PrivateServerId ~= ""
	and game.PrivateServerOwnerId == 0
	and not RunService:IsStudio()
local current: Mode = if isReserved then "Solo" else "Together"

local Modes = {}

function Modes.get(): Mode
	return current
end

function Modes.hasChosen(player: Player): boolean
	return player:GetAttribute("Mode") ~= nil
end

-- Everyone who has picked how to play and is staying here.
function Modes.countPlaying(): number
	local count = 0
	for _, player in Players:GetPlayers() do
		if Modes.hasChosen(player) then
			count += 1
		end
	end
	return count
end

local function setCurrent(mode: Mode)
	current = mode
	if status then
		status:SetAttribute("Mode", mode)
	end
end

local function removeCharacter(player: Player)
	local character = player.Character
	if character then
		player.Character = nil
		character:Destroy()
	end
end

local function say(player: Player, text: string?)
	player:SetAttribute("ModeMessage", text)
end

-- Sends one player to the other kind of server. Returns whether they are on their way.
local function move(player: Player, mode: Mode): boolean
	if game.PlaceId == 0 then
		return false -- not published yet
	end
	for attempt = 1, ATTEMPTS do
		local options = Instance.new("TeleportOptions")
		options:SetTeleportData({ Mode = mode })
		if mode == "Solo" then
			options.ReservedServerId = HttpService:GenerateGUID(false)
		else
			options.ForcePublicServer = true
		end
		local ok, problem = pcall(function()
			return TeleportService:TeleportAsync(game.PlaceId, { player }, options)
		end)
		if ok then
			return true
		end
		warn(`[Modes] Could not move a player: {problem}`)
		if player.Parent ~= Players then
			return true -- they left
		elseif attempt < ATTEMPTS then
			task.wait(RETRY_SECONDS)
		end
	end
	return false
end

-- Gives a player a new character. Nobody gets one by themselves, because the lobby has none.
local function spawnCharacter(player: Player)
	if player.Parent ~= Players or not Modes.hasChosen(player) then
		return
	end
	local ok, problem = pcall(function()
		player:LoadCharacterAsync()
	end)
	if not ok then
		warn(`[Modes] Could not load a character: {problem}`)
	end
	if not Modes.hasChosen(player) then
		removeCharacter(player) -- they went back to the lobby while it loaded
	end
end

-- Leaves the lobby and joins in here.
local function enter(player: Player, mode: Mode)
	say(player, nil)
	player:SetAttribute("Mode", mode)
	task.spawn(spawnCharacter, player)
end

function Modes.goToLobby(player: Player)
	say(player, nil)
	player:SetAttribute("Mode", nil)
	removeCharacter(player)
end

local function choose(player: Player, mode: Mode)
	if mode == current then
		enter(player, mode)
		return
	end
	moving[player] = true
	say(player, "Getting your game ready...")
	if move(player, mode) then
		return -- TeleportInitFailed clears this up if it goes wrong now
	end
	moving[player] = nil
	-- Nobody else is here, so this server can simply become the other kind.
	if #Players:GetPlayers() == 1 then
		setCurrent(mode)
		enter(player, mode)
	else
		say(player, if mode == "Solo" then BUSY else FAILED)
	end
end

local function onPlayerAdded(player: Player)
	-- A public server that turned solo goes back as soon as someone else arrives.
	if current == "Solo" and not isReserved and #Players:GetPlayers() > 1 then
		setCurrent("Together")
		for _, other in Players:GetPlayers() do
			if other ~= player and Modes.hasChosen(other) then
				other:SetAttribute("Mode", "Together")
			end
		end
	end
	-- Someone who has just been moved here has already chosen. This comes from their device, so it
	-- only ever skips the question.
	local ok, joined = pcall(function()
		return player:GetJoinData().TeleportData
	end)
	local wanted = if ok and type(joined) == "table" then joined.Mode else nil
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Once(function()
				task.wait(Players.RespawnTime)
				if player.Character == character then
					spawnCharacter(player)
				end
			end)
		end
	end)
	if current == "Solo" or wanted == current then
		enter(player, current)
	else
		removeCharacter(player) -- one may have appeared before this script ran
	end
end

function Modes.start(roundStatus: Instance)
	status = roundStatus
	Players.CharacterAutoLoads = false
	setCurrent(current)
	local remote = Remotes.event("Mode")
	remote.OnServerEvent:Connect(function(player: Player, wanted: unknown)
		if moving[player] or Modes.hasChosen(player) or not isAllowed(player) then
			return
		end
		if wanted == "Solo" or wanted == "Together" then
			choose(player, wanted)
		end
	end)
	TeleportService.TeleportInitFailed:Connect(function(player: Player)
		if moving[player] then
			moving[player] = nil
			say(player, FAILED)
		end
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		moving[player] = nil
	end)
end

return Modes
