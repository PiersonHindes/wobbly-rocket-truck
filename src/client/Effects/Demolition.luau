--!strict
-- A whole building coming down, on this device only. The walls burst out in real pieces with their
-- windows, doors and signs still on them, a shock wave rolls along the ground, and dust pours out.
-- The server decides when a building falls. This only makes it look and sound huge.
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Particles = require(script.Parent:WaitForChild("Particles"))
local Rubble = require(script.Parent:WaitForChild("Rubble"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local FLAT = Vector3.new(1, 0, 1)
local FAR = 450 -- buildings further from the camera than this just crumble
local NEAR = 130 -- this close, the camera feels it
local FLOOR_DELAY = 0.05 -- seconds between floors, from the ground up
local OUTWARDS = 2.7 -- how hard pieces fly away from the middle
local FORWARDS = 0.75 -- and the way the building was hit
local WAVE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FLASH = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local random = Random.new()

local Demolition = {}

-- A faint ring that slips out along the ground. Kept subtle on purpose.
local function showWave(position: Vector3, size: number)
	local ring = Instance.new("Part")
	ring.Name = "ShockWave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 236, 200)
	ring.Transparency = 0.86
	ring.Size = Vector3.new(0.2, size * 0.6, size * 0.6)
	ring.CFrame = CFrame.new(position * FLAT + Vector3.new(0, 0.7, 0))
		* CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = Workspace
	local goal = { Size = Vector3.new(0.2, size * 1.7, size * 1.7), Transparency = 1 }
	local tween = TweenService:Create(ring, WAVE, goal)
	tween.Completed:Once(function()
		ring:Destroy()
	end)
	tween:Play()
end

local function showFlash(position: Vector3)
	local spot = Instance.new("Attachment")
	spot.WorldPosition = position
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 160)
	light.Range = 60
	light.Brightness = 5
	light.Parent = spot
	spot.Parent = Workspace.Terrain
	spot.WorldPosition = position
	local tween = TweenService:Create(light, FLASH, { Brightness = 0 })
	tween.Completed:Once(function()
		spot:Destroy()
	end)
	tween:Play()
end

-- Bursts everything still standing. Push is the speed and direction of whatever hit it, and hide
-- takes one block out of view. Returns false if it was too far away to be worth it.
function Demolition.bringDown(
	building: Model,
	push: Vector3,
	hide: (block: BasePart) -> ()
): boolean
	local camera = Workspace.CurrentCamera
	local frame, size = building:GetBoundingBox()
	local middle = frame.Position
	local distance = if camera then (camera.Focus.Position - middle).Magnitude else math.huge
	if distance > FAR then
		return false
	end

	local blocks: { BasePart } = {}
	for _, block in building:GetChildren() do
		if block:IsA("BasePart") and block.Transparency < 1 then
			table.insert(blocks, block)
		end
	end
	table.sort(blocks, function(a, b)
		return a.Position.Y < b.Position.Y
	end)

	local wide = math.max(size.X, size.Z)
	showWave(middle, wide)
	showFlash(middle)
	Particles.demolish(middle * FLAT, wide, size.Y)
	Sounds.playAt("Demolish", middle)
	Sounds.playAt("Collapse", middle)
	Sounds.playAt("Glass", middle)
	if distance < NEAR then
		-- Bigger buildings hit harder.
		Particles.shake(math.clamp(0.55 + #blocks * 0.012, 0.6, 1))
		Particles.punch(math.clamp(4 + #blocks * 0.12, 5, 10))
	end

	task.spawn(function()
		local floor = 0
		for _, block in blocks do
			local level = block.Position.Y // 7
			if level > floor then
				floor = level
				task.wait(FLOOR_DELAY)
			end
			if not building.Parent then
				return
			end
			if block.Transparency == 1 then
				continue -- the server broke this one first, so it has already been shown
			end
			local out = (block.Position - middle) * FLAT * OUTWARDS
			local high = block.Position.Y / math.max(size.Y, 1)
			local velocity = out
				+ push * FORWARDS * random:NextNumber(0.7, 1.15)
				+ Vector3.new(0, random:NextNumber(26, 50) + high * 20, 0)
			Rubble.launch(block, velocity)
			hide(block)
		end
	end)
	return true
end

return Demolition
