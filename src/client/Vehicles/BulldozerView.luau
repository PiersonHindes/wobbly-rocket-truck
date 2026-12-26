--!strict
-- The engine sound, track dust and horn of every bulldozer, on this device only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Particles = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Particles"))
local Items = require(Shared:WaitForChild("Items"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local RubblePiles =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("RubblePiles"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))

local TRAIL_RATE = 14 -- puffs a second from each track, at top speed
local OTHERS_VOLUME = 0.45 -- friends' engines are quieter than yours
local FLATTEN_MOST = 0.3 -- bulldozers leave plenty of rubble for the truck to bump over
local UPDATE_SECONDS = 0.1

type View = {
	chassis: BasePart,
	owner: Player?,
	engine: Sounds.Loop,
	trail: { ParticleEmitter },
	trailId: string,
	flames: ParticleEmitter,
}

local views: { [Model]: View } = {}

local BulldozerView = {}

local function getOwner(model: Instance): Player?
	local id = model:GetAttribute("OwnerId")
	return if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
end

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local chassis = model:WaitForChild("Chassis", 10)
	if chassis and chassis:IsA("BasePart") and model.Parent then
		views[model] = {
			chassis = chassis,
			owner = getOwner(model),
			engine = Sounds.loop("Engine", chassis),
			trail = Particles.addTrail(chassis),
			trailId = "",
			flames = Particles.addFlames(chassis),
		}
	end
end

local function update(view: View)
	local speed = view.chassis.AssemblyLinearVelocity.Magnitude
		/ Upgrades.getEngine(view.owner).Speed
	local share = math.clamp(speed, 0, 1)
	local loudness = if view.owner == Players.LocalPlayer then 1 else OTHERS_VOLUME
	view.engine.player.Volume = view.engine.volume * loudness * (0.45 + share * 0.55)
	view.engine.player.PlaybackSpeed = 0.7 + share * 0.75

	local boostUntil = view.owner and view.owner:GetAttribute("BoostUntil")
	local isBoosting = type(boostUntil) == "number" and Workspace:GetServerTimeNow() < boostUntil
	if isBoosting and not view.flames.Enabled then
		Sounds.playAt("Boost", view.chassis.Position)
	end
	view.flames.Enabled = isBoosting

	if view.owner then
		local item = Items.getEquipped(view.owner, "Trail")
		if item.Id ~= view.trailId then
			view.trailId = item.Id
			Particles.styleTrail(view.trail, item)
		end
	end
	if share > 0.1 and RubblePiles.press(view.chassis.Position, UPDATE_SECONDS, FLATTEN_MOST) then
		Sounds.playAt("Crunch", view.chassis.Position)
	end
	for _, emitter in view.trail do
		emitter.Rate = if share > 0.15 then TRAIL_RATE * share else 0
	end
end

function BulldozerView.start()
	local folder = Workspace:WaitForChild("Bulldozers")
	folder.ChildAdded:Connect(add)
	for _, model in folder:GetChildren() do
		task.spawn(add, model)
	end
	folder.ChildRemoved:Connect(function(model)
		views[model :: Model] = nil -- its sounds and dust go with it
	end)

	task.spawn(function()
		while true do
			task.wait(UPDATE_SECONDS)
			for _, view in views do
				update(view)
			end
		end
	end)

	local horn = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Horn") :: RemoteEvent
	horn.OnClientEvent:Connect(function(player: Player)
		for _, view in views do
			if view.owner == player then
				Sounds.horn(Items.getEquipped(player, "Horn"), view.chassis.Position)
			end
		end
	end)
end

return BulldozerView
