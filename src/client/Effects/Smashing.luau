--!strict
-- Shows blocks breaking. Your own hits show at once, without waiting for the server.
-- If the server doesn't agree within a moment, the block comes back.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Attributes"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Demolition = require(script.Parent:WaitForChild("Demolition"))
local Combo = require(script.Parent.Parent:WaitForChild("Screen"):WaitForChild("Combo"))
local Particles = require(script.Parent:WaitForChild("Particles"))
local Items = require(ReplicatedStorage.Shared:WaitForChild("Items"))
local RubblePiles = require(script.Parent:WaitForChild("RubblePiles"))
local Rubble = require(script.Parent:WaitForChild("Rubble"))
local SmashZone = require(ReplicatedStorage.Shared:WaitForChild("SmashZone"))
local Upgrades = require(ReplicatedStorage.Shared:WaitForChild("Upgrades"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local settings = Config.Smashing

local SMASH_SHAKE = 0.24
local COLLAPSE_SHAKE = 0.5
local THUD_SHAKE = 0.16
local UPSTAIRS = 9 -- blocks higher than this fall in one piece
local LEAST_PUSH = 20 -- rubble always flies at least this fast, even from a slow shove
local HIGHEST_RAISE = 0.5 -- long combos sound higher, up to this much
local FLAT = Vector3.new(1, 0, 1)
local UP = Vector3.new(0, 1, 0)
local CRACKED = Color3.fromRGB(35, 30, 30)
local SHAKE_RANGE = 90 -- buildings further away than this don't shake your camera
-- The blade's front edge and half its width, plus a little room, from BulldozerModel.luau.
local BLADE_FRONT = 7.4
local BLADE_HALF_WIDTH = 10.5 / 2 + 0.75
local NORMAL_FRAME = 1 / 60 -- seconds
local SETTLE_SECONDS = 0.5
local HOTEL_CORNERS = {
	Vector3.new(1, 0, 1),
	Vector3.new(1, 0, -1),
	Vector3.new(-1, 0, 1),
	Vector3.new(-1, 0, -1),
}

-- Blocks this device has already broken, waiting for the server to agree.
local guessed: { [BasePart]: boolean } = {}

-- Blocks that already flew off with a falling building, before the server got round to them.
local flown: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Tough blocks: how much damage this device has done, and when it last hit each one.
type Hits = { damage: number, at: number }
local tough: { [BasePart]: Hits } = {}

-- Tough walls give way a little while you push. Each remembers where it stood.
type Buckling = { home: CFrame, pushed: Vector3, touchedAt: number }
local buckling: { [BasePart]: Buckling } = {}

type Hotel = { frame: CFrame, half: Vector3 }
local hotels: { [Instance]: Hotel } = {}

local load = 0 -- how much rubble you are ploughing through
local drag = 0 -- how much of your speed is gone right now, eased so it never jolts

local Smashing = {}

local function isBroken(block: BasePart): boolean
	return block:GetAttribute("Broken") == true
end

-- Which way things fly when this player, or the truck, breaks something.
local function getPush(player: Player?): Vector3
	if player then
		for _, bulldozer in (Workspace:FindFirstChild("Bulldozers") :: Instance):GetChildren() do
			if bulldozer:IsA("Model") and bulldozer:GetAttribute("OwnerId") == player.UserId then
				local root = bulldozer.PrimaryPart or bulldozer:FindFirstChild("Chassis")
				local speed = if root and root:IsA("BasePart")
					then (root.AssemblyLinearVelocity * FLAT).Magnitude
					else 0
				return bulldozer:GetPivot().LookVector * math.max(LEAST_PUSH, speed)
			end
		end
	end
	local truck = Workspace:FindFirstChild("Truck")
	return if truck and truck:IsA("Model")
		then truck:GetPivot().LookVector * LEAST_PUSH
		else Vector3.zero
end

local function shakeNear(position: Vector3, amount: number)
	local camera = Workspace.CurrentCamera
	if camera and (camera.Focus.Position - position).Magnitude < SHAKE_RANGE then
		Particles.shake(amount)
	end
end

-- Adds one of your own blocks to the combo. Returns how much higher it should sound.
local function countBlock(block: BasePart, player: Player?): number
	local model = block.Parent
	if player == Players.LocalPlayer and model and not model:GetAttribute("IsProtected") then
		return math.min(HIGHEST_RAISE, Combo.add() * 0.008)
	end
	return 0
end

-- Whoever broke a block of this building most recently, or nil for the truck.
local function getSmasher(building: Model): Player?
	local by = building:GetAttribute("By")
	return if type(by) == "number" then Players:GetPlayerByUserId(by) else nil
end

-- Rubble, dust and noise for one block, in the style of whoever broke it.
local function showBreak(block: BasePart, push: Vector3, player: Player?)
	-- The free dust, if the truck did it.
	local item = if player then Items.getEquipped(player, "Smash") else Items.find("DustSmash")
	if item then
		Particles.smash(block.Position, item)
	end
	if block:FindFirstChild("Window") then
		Sounds.playAt("Glass", block.Position)
	end
	if block.Position.Y > UPSTAIRS then
		Rubble.fall(block, push)
	else
		Rubble.burst(block, push)
	end
	Sounds.playAt("Smash", block.Position, countBlock(block, player))
end

local function watchBuilding(building: Instance)
	if not building:IsA("Model") then
		return
	end
	building:GetAttributeChangedSignal("Collapsing"):Connect(function()
		hotels[building] = nil
		local position = building:GetBoundingBox().Position
		local push = getPush(getSmasher(building))
		local isShown = Demolition.bringDown(building, push, function(block)
			flown[block] = true
			buckling[block] = nil
			SmashZone.setBlockVisible(block, false)
		end)
		if isShown then
			RubblePiles.add(building)
			return
		end
		Particles.collapse(position * FLAT + Vector3.new(0, 4, 0))
		Sounds.playAt("Collapse", position)
		shakeNear(position, COLLAPSE_SHAKE)
		RubblePiles.add(building)
	end)
	if
		building:GetAttribute("IsProtected")
		and SmashZone.waitForBlocks(building)
		and not building:GetAttribute("Collapsing")
	then
		local frame, size = building:GetBoundingBox()
		hotels[building] = { frame = frame, half = size / 2 }
	end
end

local function watchBlock(block: Instance)
	if not block:IsA("BasePart") then
		return
	end
	block:GetAttributeChangedSignal("Broken"):Connect(function()
		if isBroken(block) then
			-- The server only knows about the plain block, not the details this device added.
			SmashZone.setBlockVisible(block, false)
		end
		if isBroken(block) and not guessed[block] then
			local by = block:GetAttribute("By")
			local player = if type(by) == "number" then Players:GetPlayerByUserId(by) else nil
			if flown[block] then
				countBlock(block, player)
			else
				showBreak(block, getPush(player), player)
			end
		end
		guessed[block] = nil
	end)
end

local function guessBroken(block: BasePart, push: Vector3)
	guessed[block] = true
	buckling[block] = nil
	SmashZone.setBlockVisible(block, false)
	showBreak(block, push, Players.LocalPlayer)
	task.delay(settings.GuessSeconds, function()
		if guessed[block] then
			guessed[block] = nil
			if flown[block] then
				return
			end
			SmashZone.setBlockVisible(block, true)
		end
	end)
end

-- A tough block that took a hit but is still standing: darker, with a few chips flying off.
local function showCrack(block: BasePart, push: Vector3, power: number)
	local share = math.min(1, power / Attributes.getNumber(block, "Strength", 1))
	block.Color = block.Color:Lerp(CRACKED, 0.6 * share)
	Rubble.chip(block, push)
	Sounds.playAt("Crack", block.Position)
end

-- Works out whether this hit breaks the block, in the same way as the server.
local function hit(block: BasePart, push: Vector3, power: number): boolean
	local strength = Attributes.getNumber(block, "Strength", 1)
	if power >= strength then
		guessBroken(block, push)
		return true
	end
	local hits = tough[block]
	if not hits then
		hits = { damage = 0, at = -math.huge }
		tough[block] = hits
	end
	if os.clock() - hits.at < settings.HitSeconds then
		return false
	end
	hits.at = os.clock()
	-- Friends may have hit it as well.
	hits.damage = math.max(hits.damage, Attributes.getNumber(block, "Damage", 0)) + power
	if hits.damage >= strength then
		guessBroken(block, push)
		return true
	end
	showCrack(block, push, power)
	Particles.shake(SMASH_SHAKE)
	return false
end

-- A tough wall leans and slides in front of the blade, instead of stopping you dead.
local function buckle(block: BasePart, movement: Vector3)
	local state = buckling[block]
	if not state then
		state = { home = block.CFrame, pushed = Vector3.zero, touchedAt = 0 }
		buckling[block] = state
		block.CanCollide = false
	end
	state.touchedAt = os.clock()
	local pushed = state.pushed + movement * FLAT
	if pushed.Magnitude > settings.PushDepth then
		pushed = pushed.Unit * settings.PushDepth
	end
	state.pushed = pushed
	local tilt = UP:Cross(pushed) * 0.035
	local lean = CFrame.fromAxisAngle(
		if tilt.Magnitude > 0.001 then tilt.Unit else Vector3.xAxis,
		tilt.Magnitude
	)
	block:PivotTo((lean * state.home.Rotation) + state.home.Position + pushed)
end

-- A wall you have stopped pushing for this many seconds is solid again.
local function settleWalls(seconds: number)
	for block, state in buckling do
		if os.clock() - state.touchedAt >= seconds then
			buckling[block] = nil
			if not isBroken(block) and not guessed[block] then
				block.CanCollide = true
			end
		end
	end
end

-- Puppy Hotels are solid, so slow down before the bump. Returns the most speed allowed.
-- Only a hotel that the blade would really hit, driving straight on, slows you down. Steering past
-- one in the free half of the road keeps your speed.
local function getHotelLimit(pivot: CFrame, topSpeed: number): number
	local limit = topSpeed
	for _, hotel in hotels do
		-- The hotel's four corners, seen from the bulldozer: X is to the right, ahead is in front
		-- of the blade.
		local left, right = math.huge, -math.huge
		local nearest, furthest = math.huge, -math.huge
		for _, corner in HOTEL_CORNERS do
			local world = hotel.frame:PointToWorldSpace(corner * hotel.half)
			local spot = pivot:PointToObjectSpace(world)
			local ahead = -spot.Z - BLADE_FRONT
			left, right = math.min(left, spot.X), math.max(right, spot.X)
			nearest, furthest = math.min(nearest, ahead), math.max(furthest, ahead)
		end
		local isInLine = left < BLADE_HALF_WIDTH and right > -BLADE_HALF_WIDTH
		local gap = math.max(0, nearest)
		if isInLine and furthest > 0 and gap < settings.HotelCushion then
			local share = gap / settings.HotelCushion
			limit = math.min(limit, settings.HotelCrawl + (topSpeed - settings.HotelCrawl) * share)
		end
	end
	return limit
end

-- Called every physics step while you are driving. Returns how much of your speed is lost to
-- whatever you are ploughing through, from 0 to 1.
function Smashing.step(
	chassis: BasePart,
	deltaTime: number,
	isBoosting: boolean,
	topSpeed: number
): number
	local pivot = chassis:GetPivot()
	local velocity = chassis.AssemblyLinearVelocity
	local forwards = velocity:Dot(pivot.LookVector)
	local push = pivot.LookVector
		* math.max(math.abs(forwards), LEAST_PUSH)
		* math.sign(forwards + 0.01)
	-- Look slightly ahead, so blocks give way before the bulldozer bumps to a stop. Only at the
	-- front: at the sides this device must never reach further than the server does, or blocks
	-- you brush past would break here, then come back when the server disagrees. A slow frame
	-- (a busy phone) counts as a normal one, for the same reason.
	local ahead = math.max(0, forwards) * math.min(deltaTime, NORMAL_FRAME) * 1.5
	local broken = 0
	local myPower = Upgrades.getCrusher(Players.LocalPlayer).Power
		* (if isBoosting then settings.BoostPower else 1)
	local limit = getHotelLimit(pivot, topSpeed)
	for _, block in SmashZone.getBlocks(pivot, settings.DriverReach, ahead) do
		if isBroken(block) or guessed[block] or flown[block] then
			continue
		end
		local model = block.Parent
		local isHotel = model ~= nil and model:GetAttribute("IsProtected") == true
		local power = if isHotel then 1 else myPower
		if hit(block, push, power) then
			broken += 1
		elseif not isHotel then
			buckle(block, velocity * deltaTime)
			local isSteel = Attributes.getNumber(block, "Strength", 1) >= 3
			limit =
				math.min(limit, if isSteel then settings.SuperToughCrawl else settings.ToughCrawl)
		end
	end
	settleWalls(SETTLE_SECONDS)

	if broken > 0 then
		Sounds.playAt("Crash", chassis.Position)
		Particles.shake(SMASH_SHAKE)
	end
	-- Every block adds weight, which fades again. A boost ploughs on through most of it.
	load = math.clamp(load + broken * settings.LoadPerBlock, 0, settings.MostLoad)
	load = math.max(0, load - settings.LoadFade * deltaTime * math.max(load, 0.25))
	local wanted = math.max(load * (if isBoosting then 0.3 else 1), 1 - limit / topSpeed)
	local ease = if wanted > drag then settings.SlowEase else settings.RecoverEase
	drag += (wanted - drag) * (1 - math.exp(-ease * deltaTime))
	return drag
end

-- You aren't driving: every wall is solid again at once, and nothing slows you when you get back in.
function Smashing.stop()
	settleWalls(0)
	load, drag = 0, 0
end

function Smashing.start()
	RubblePiles.start()
	Rubble.start(function(position)
		Particles.thud(position)
		Sounds.playAt("Thud", position)
		shakeNear(position, THUD_SHAKE)
	end)
	local buildings = Workspace:WaitForChild("Buildings")
	buildings.ChildAdded:Connect(watchBuilding)
	for _, building in buildings:GetChildren() do
		task.spawn(watchBuilding, building)
	end
	buildings.ChildRemoved:Connect(function(building)
		hotels[building] = nil
		RubblePiles.remove(building)
	end)
	CollectionService:GetInstanceRemovedSignal(SmashZone.BLOCK_TAG):Connect(function(block)
		buckling[block :: BasePart] = nil
		tough[block :: BasePart] = nil
		guessed[block :: BasePart] = nil
	end)
	CollectionService:GetInstanceAddedSignal(SmashZone.BLOCK_TAG):Connect(watchBlock)
	for _, block in CollectionService:GetTagged(SmashZone.BLOCK_TAG) do
		watchBlock(block)
	end
end

return Smashing
