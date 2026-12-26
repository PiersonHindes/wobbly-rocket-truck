--!strict
-- Every sound in the game. All of them come from the sound libraries Roblox provides for any game
-- to use. A fixed set of players is reused, so a busy moment can't slow a phone down.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))

type Sound = {
	ids: { number }, -- one is picked at random
	volume: number,
	pitch: number?,
	vary: number?, -- up to this much higher or lower each time
	gap: number?, -- never plays again within this many seconds
}

local SOUNDS: { [string]: Sound } = {
	Engine = { ids = { 9125784565 }, volume = 0.16 },
	TruckEngine = { ids = { 9125784873 }, volume = 0.5 },
	Fizz = { ids = { 9119525460 }, volume = 0.22 },
	Smash = {
		ids = { 9125869504, 9125869495, 9125869138, 9125869107 },
		volume = 0.7,
		vary = 0.15,
		gap = 0.08,
	},
	Thud = { ids = { 9125870755, 9125870978 }, volume = 0.5, pitch = 0.75, vary = 0.12, gap = 0.09 },
	Crunch = { ids = { 9118692390 }, volume = 0.6, vary = 0.12, gap = 0.45 },
	Glass = { ids = { 9114591567, 9114592102 }, volume = 0.3, vary = 0.15, gap = 0.35 },
	Crash = { ids = { 9120829267, 9120829080 }, volume = 0.55, vary = 0.1, gap = 0.2 },
	Crack = { ids = { 9118586709 }, volume = 0.6, vary = 0.15, gap = 0.1 },
	Boost = { ids = { 9126228631 }, volume = 0.7 },
	BoostReady = { ids = { 9126073001 }, volume = 0.3, pitch = 1.4 },
	Mistake = { ids = { 9113085438 }, volume = 0.5, pitch = 0.7 },
	Collapse = { ids = { 9120957463, 9120479801 }, volume = 0.9, vary = 0.1, gap = 0.25 },
	Demolish = { ids = { 9114224354 }, volume = 0.75, pitch = 0.72, vary = 0.08, gap = 0.2 },
	Beep = { ids = { 9118777437 }, volume = 0.5 },
	Go = { ids = { 9114822511 }, volume = 0.6, pitch = 1.15 },
	Warning = { ids = { 9118777437 }, volume = 0.45, pitch = 1.5 },
	HeartLost = { ids = { 9113085764 }, volume = 0.55, pitch = 0.8 },
	Win = { ids = { 1848281810 }, volume = 0.8 },
	Cheer = { ids = { 9120974911 }, volume = 0.35 },
	Boom = { ids = { 9114224354 }, volume = 1.2 },
	Coin = { ids = { 9113849651 }, volume = 0.7 },
	Buy = { ids = { 9113728625 }, volume = 0.7 },
	Equip = { ids = { 9126073001 }, volume = 0.5 },
	Click = { ids = { 9119717529 }, volume = 0.6, vary = 0.05 },
	Lobby = { ids = { 9042127221 }, volume = 0.14 }, -- "Shoppers Delight", APM Music
	No = { ids = { 9113085764 }, volume = 0.3, pitch = 1.3 },
}

local SCREEN_PLAYERS = 8 -- sounds that come from nowhere, like buttons
local WORLD_PLAYERS = 14 -- sounds that come from a place
-- Full volume up to the first distance, silent at the last. The camera sits 76 studs away.
local HEARING = { [0] = 1, [90] = 1, [180] = 0.5, [380] = 0 }

export type Loop = { player: AudioPlayer, volume: number, destroy: () -> () }

local random = Random.new()
local screenPlayers: { AudioPlayer } = {}
local worldPlayers: { { player: AudioPlayer, spot: Attachment } } = {}
local nextScreen, nextWorld = 1, 1
local lastPlayed: { [string]: number } = {}

local Sounds = {}

local function connect(from: Instance, to: Instance, parent: Instance)
	local wire = Instance.new("Wire")
	wire.SourceInstance = from
	wire.TargetInstance = to
	wire.Parent = parent
end

-- Puts a player and a speaker inside something in the world.
local function makeWorldPlayer(parent: Instance): AudioPlayer
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation(HEARING)
	emitter.Parent = parent
	local audio = Instance.new("AudioPlayer")
	audio.Parent = parent
	connect(audio, emitter, audio)
	return audio
end

local function begin(audio: AudioPlayer, id: number, volume: number, pitch: number)
	audio.Asset = `rbxassetid://{id}`
	audio.Volume = volume
	audio.PlaybackSpeed = pitch
	audio.TimePosition = 0
	audio:Play()
end

-- Picks the recording and pitch, or returns nil if it played a moment ago.
local function choose(name: string): (number?, number, number)
	local sound = SOUNDS[name]
	local now = os.clock()
	if now - (lastPlayed[name] or -math.huge) < (sound.gap or 0) then
		return nil, 0, 0
	end
	lastPlayed[name] = now
	local vary = sound.vary or 0
	local pitch = (sound.pitch or 1) + random:NextNumber(-vary, vary)
	return sound.ids[random:NextInteger(1, #sound.ids)], sound.volume, pitch
end

-- Plays a sound at the same volume wherever you are.
function Sounds.play(name: string)
	local id, volume, pitch = choose(name)
	if id then
		begin(screenPlayers[nextScreen], id, volume, pitch)
		nextScreen = nextScreen % #screenPlayers + 1
	end
end

local function playSpot(position: Vector3, id: number, volume: number, pitch: number)
	local slot = worldPlayers[nextWorld]
	nextWorld = nextWorld % #worldPlayers + 1
	slot.spot.WorldPosition = position
	begin(slot.player, id, volume, pitch)
end

-- Plays a sound from one spot in the world, quieter when it is far away. Raise lifts the pitch.
function Sounds.playAt(name: string, position: Vector3, raise: number?)
	local id, volume, pitch = choose(name)
	if id then
		playSpot(position, id, volume, pitch + (raise or 0))
	end
end

-- Plays a horn from the shop: at a spot in the world, or on its own for a preview.
function Sounds.horn(item: Items.Item, position: Vector3?)
	local id = item.Sound
	if not id then
		return
	end
	if position then
		playSpot(position, id, 0.6, 1)
	else
		begin(screenPlayers[nextScreen], id, 0.6, 1)
		nextScreen = nextScreen % #screenPlayers + 1
	end
end

-- Starts a sound that repeats inside a part until it is destroyed.
function Sounds.loop(name: string, part: BasePart): Loop
	local sound = SOUNDS[name]
	local spot = Instance.new("Attachment")
	spot.Name = `{name}Sound`
	spot.Parent = part
	local audio = makeWorldPlayer(spot)
	audio.Looping = true
	begin(audio, sound.ids[1], 0, sound.pitch or 1)
	return {
		player = audio,
		volume = sound.volume,
		destroy = function()
			spot:Destroy()
		end,
	}
end

-- Quiet music that repeats until it is destroyed.
function Sounds.music(name: string): Loop
	local sound = SOUNDS[name]
	local audio = Instance.new("AudioPlayer")
	audio.Name = `{name}Music`
	audio.Looping = true
	local output = SoundService:FindFirstChild("GameOutput")
	if output then
		connect(audio, output, audio)
	end
	audio.Parent = SoundService
	begin(audio, sound.ids[1], sound.volume, sound.pitch or 1)
	return {
		player = audio,
		volume = sound.volume,
		destroy = function()
			audio:Destroy()
		end,
	}
end

function Sounds.start()
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "GameOutput"
	output.Parent = SoundService

	for _ = 1, SCREEN_PLAYERS do
		local audio = Instance.new("AudioPlayer")
		audio.Name = "ScreenSound"
		connect(audio, output, audio)
		audio.Parent = SoundService
		table.insert(screenPlayers, audio)
	end
	for _ = 1, WORLD_PLAYERS do
		local spot = Instance.new("Attachment")
		spot.Name = "WorldSound"
		spot.Parent = Workspace.Terrain
		table.insert(worldPlayers, { player = makeWorldPlayer(spot), spot = spot })
	end

	-- The camera is where we listen from.
	local function listen()
		local camera = Workspace.CurrentCamera
		if camera and not camera:FindFirstChild("GameListener") then
			local listener = Instance.new("AudioListener")
			listener.Name = "GameListener"
			connect(listener, output, listener)
			listener.Parent = camera
		end
	end
	listen()
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(listen)
end

return Sounds
