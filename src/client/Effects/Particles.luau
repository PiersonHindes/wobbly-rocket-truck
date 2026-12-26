--!strict
-- Puffs, sparks and camera shake. A fixed set of particle emitters is reused, so there is a firm
-- limit on how much can be on screen at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))

local POOL = 44
local PUFF = "rbxasset://textures/particles/smoke_main.dds"
local FLAME = "rbxasset://textures/particles/fire_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local MOST_SHAKE = 1
local SHAKE_FADE = 2.4 -- how quickly shaking dies down
local SHAKE_STUDS = 1.1
local SHAKE_DEGREES = 0.9
local PUNCH_FADE = 5

local pool: { { spot: Attachment, emitter: ParticleEmitter } } = {}
local nextIndex = 1
local shake = 0
local punch = 0

local Particles = {}

-- One colour stays the same; several change over a particle's life.
local function toSequence(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local points: { ColorSequenceKeypoint } = {}
	for index, color in colors do
		table.insert(points, ColorSequenceKeypoint.new((index - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(points)
end

local function growAndFade(emitter: ParticleEmitter, size: number, transparency: number)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.4),
		NumberSequenceKeypoint.new(0.3, size),
		NumberSequenceKeypoint.new(1, size * 1.3),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
end

type Burst = {
	texture: string,
	colors: { Color3 },
	size: number,
	speed: number,
	count: number,
	life: number,
	fall: number?, -- pulls particles down, in studs per second per second
	push: Vector3?, -- blows them this way instead
}

local function burst(position: Vector3, look: Burst)
	local slot = pool[nextIndex]
	nextIndex = nextIndex % #pool + 1
	local emitter = slot.emitter
	slot.spot.WorldPosition = position
	emitter.Texture = look.texture
	emitter.Color = toSequence(look.colors)
	emitter.Speed = NumberRange.new(look.speed * 0.4, look.speed)
	emitter.Lifetime = NumberRange.new(look.life * 0.6, look.life)
	emitter.Acceleration = look.push or Vector3.new(0, -(look.fall or -4), 0)
	emitter.LightEmission = if look.texture == PUFF then 0 else 0.7
	emitter.LightInfluence = if look.texture == PUFF then 1 else 0
	growAndFade(emitter, look.size, if look.texture == PUFF then 0.5 else 0)
	emitter:Emit(look.count)
end

-- One block breaking, in the style of whoever broke it.
function Particles.smash(position: Vector3, item: Items.Item)
	local isPuff = item.Texture == PUFF
	burst(position, {
		texture = item.Texture or PUFF,
		colors = item.Colors or { Color3.new(1, 1, 1) },
		size = if isPuff then 4 else 3,
		speed = if isPuff then 12 else 26,
		count = if isPuff then 3 else 7,
		life = 0.9,
		fall = if isPuff then nil else 30,
	})
end

-- A heavy piece landing, or wheels crunching over rubble.
function Particles.thud(position: Vector3)
	burst(position * Vector3.new(1, 0, 1) + Vector3.new(0, 1, 0), {
		texture = PUFF,
		colors = { Color3.fromRGB(220, 208, 190) },
		size = 6,
		speed = 14,
		count = 4,
		life = 1,
	})
end

-- A big ring of dust where a building came down.
function Particles.collapse(position: Vector3)
	burst(position, {
		texture = PUFF,
		colors = { Color3.fromRGB(225, 215, 200) },
		size = 13,
		speed = 24,
		count = 16,
		life = 1.7,
	})
end

-- A building coming down: dust rolling out along the ground, a tall cloud, and flying splinters.
function Particles.demolish(position: Vector3, wide: number, high: number)
	local dust = { Color3.fromRGB(236, 224, 204), Color3.fromRGB(196, 184, 168) }
	for step = 1, 8 do
		local way = CFrame.Angles(0, step * math.pi / 4, 0).LookVector
		burst(position + way * wide * 0.6 + Vector3.new(0, 2, 0), {
			texture = PUFF,
			colors = dust,
			size = 11,
			speed = 34,
			count = 5,
			life = 1.7,
			push = way * 60,
		})
	end
	-- The tall cloud is thin and rises fast, so it never hides whoever is driving through it.
	for level = 1, 2 do
		burst(position + Vector3.new(0, 6 + high * level * 0.4, 0), {
			texture = PUFF,
			colors = dust,
			size = 15,
			speed = 28,
			count = 4,
			life = 1.6,
			push = Vector3.new(0, 22, 0),
		})
	end
	burst(position + Vector3.new(0, high * 0.4, 0), {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 150, 70) },
		size = 2.2,
		speed = 85,
		count = 30,
		life = 1.3,
		fall = 60,
	})
end

function Particles.boom(position: Vector3)
	local flames = { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 120, 40) }
	burst(
		position,
		{ texture = FLAME, colors = flames, size = 16, speed = 45, count = 30, life = 1 }
	)
	local smoke = { Color3.fromRGB(90, 85, 90) }
	burst(
		position,
		{ texture = PUFF, colors = smoke, size = 22, speed = 30, count = 24, life = 2.6 }
	)
	burst(position, {
		texture = SPARKLE,
		colors = { Color3.fromRGB(255, 220, 120) },
		size = 3,
		speed = 80,
		count = 40,
		life = 1.8,
		fall = 40,
	})
end

-- Colourful confetti, for the finish line.
function Particles.confetti(position: Vector3, color: Color3)
	burst(position, {
		texture = SPARKLE,
		colors = { color },
		size = 2.6,
		speed = 55,
		count = 26,
		life = 2.6,
		fall = 28,
	})
end

-- The sparks and smoke that stream out of a truck's rocket.
function Particles.addFizz(part: BasePart)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = SPARKLE
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 220, 110))
	sparks.LightEmission = 0.8
	sparks.Rate = 28
	sparks.Lifetime = NumberRange.new(0.3, 0.7)
	sparks.Speed = NumberRange.new(10, 22)
	sparks.SpreadAngle = Vector2.new(35, 35)
	sparks.EmissionDirection = Enum.NormalId.Back
	sparks.Acceleration = Vector3.new(0, -25, 0)
	sparks.Size = NumberSequence.new(1.6, 0.2)
	sparks.Parent = part

	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Texture = PUFF
	smoke.Color = ColorSequence.new(Color3.fromRGB(235, 235, 240))
	smoke.Rate = 12
	smoke.Lifetime = NumberRange.new(0.8, 1.4)
	smoke.Speed = NumberRange.new(4, 9)
	smoke.SpreadAngle = Vector2.new(20, 20)
	smoke.EmissionDirection = Enum.NormalId.Back
	smoke.Acceleration = Vector3.new(0, 6, 0)
	growAndFade(smoke, 3.4, 0.45)
	smoke.Parent = part
end

-- Dust from the back of a bulldozer's tracks. Returns the emitters, for the driver to turn up.
function Particles.addTrail(chassis: BasePart): { ParticleEmitter }
	local emitters: { ParticleEmitter } = {}
	for _, side in { -1, 1 } do
		local spot = Instance.new("Attachment")
		spot.Name = "TrailSpot"
		spot.Position = Vector3.new(side * 3.9, -1.5, 5.2)
		spot.Parent = chassis
		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.6, 1.1)
		emitter.Speed = NumberRange.new(3, 7)
		emitter.SpreadAngle = Vector2.new(30, 30)
		emitter.Acceleration = Vector3.new(0, 5, 0)
		emitter.Parent = spot
		table.insert(emitters, emitter)
	end
	return emitters
end

-- Flames from the back of a bulldozer, off until its driver boosts.
function Particles.addFlames(chassis: BasePart): ParticleEmitter
	local spot = Instance.new("Attachment")
	spot.Name = "BoostSpot"
	spot.Position = Vector3.new(0, 0.6, 5.4)
	spot.Parent = chassis
	local flames = Instance.new("ParticleEmitter")
	flames.Enabled = false
	flames.Texture = FLAME
	flames.Color = ColorSequence.new(Color3.fromRGB(255, 235, 130), Color3.fromRGB(255, 110, 40))
	flames.LightEmission = 0.8
	flames.Rate = 45
	flames.Lifetime = NumberRange.new(0.25, 0.5)
	flames.Speed = NumberRange.new(14, 24)
	flames.SpreadAngle = Vector2.new(12, 12)
	flames.EmissionDirection = Enum.NormalId.Back
	growAndFade(flames, 3.6, 0)
	flames.Parent = spot
	return flames
end

function Particles.styleTrail(emitters: { ParticleEmitter }, item: Items.Item)
	local isPuff = item.Texture == PUFF
	for _, emitter in emitters do
		emitter.Texture = item.Texture or PUFF
		emitter.Color = toSequence(item.Colors or { Color3.new(1, 1, 1) })
		emitter.LightEmission = if isPuff then 0 else 0.7
		growAndFade(emitter, if isPuff then 2.8 else 2, if isPuff then 0.4 else 0)
	end
end

-- Adds some shake, from 0 to 1. It fades quickly and never builds up past the limit.
function Particles.shake(amount: number)
	shake = math.min(MOST_SHAKE, math.max(shake, amount) + amount * 0.15)
end

-- Widens the view for an instant, in degrees, so a big hit feels like one.
function Particles.punch(degrees: number)
	punch = math.max(punch, degrees)
end

function Particles.getPunch(deltaTime: number): number
	punch *= math.exp(-PUNCH_FADE * deltaTime)
	return punch
end

-- How far to nudge the camera this frame.
function Particles.getShake(deltaTime: number): CFrame
	if shake <= 0 then
		return CFrame.identity
	end
	shake = math.max(0, shake - SHAKE_FADE * deltaTime * math.max(shake, 0.25))
	local strength = shake * shake
	local now = os.clock() * 22
	local function wobble(seed: number): number
		return math.noise(now, seed) * 2 * strength
	end
	return CFrame.new(wobble(1) * SHAKE_STUDS, wobble(2) * SHAKE_STUDS, 0)
		* CFrame.Angles(0, 0, math.rad(wobble(3) * SHAKE_DEGREES))
end

function Particles.start()
	for _ = 1, POOL do
		local spot = Instance.new("Attachment")
		spot.Name = "Burst"
		local emitter = Instance.new("ParticleEmitter")
		emitter.Enabled = false
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.Drag = 2
		emitter.Parent = spot
		spot.Parent = Workspace.Terrain
		table.insert(pool, { spot = spot, emitter = emitter })
	end
end

return Particles
