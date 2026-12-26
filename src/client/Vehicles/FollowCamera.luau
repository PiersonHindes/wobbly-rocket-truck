--!strict
-- While you drive, the camera sits high and far back, so you can see the truck coming up behind.
-- Walking uses Roblox's normal camera.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Particles = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Particles"))
local MapView = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("MapView"))
local Props = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("Props"))
local SmashZone = require(Shared:WaitForChild("SmashZone"))

local settings = Config.Camera

local FollowCamera = {}

local NORMAL_VIEW = 70 -- degrees
local FLAT = Vector3.new(1, 0, 1)
local FADE_SECONDS = 0.05 -- how often to look for scenery in the way
local PROP_GAP = 4 -- fades scenery that comes this close to hiding you

local faded: { [BasePart]: boolean } = {}
-- Weak, so scenery from old maps can be cleaned up
local fadedProps: { [Props.Tall]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function setFade(block: BasePart, amount: number)
	block.LocalTransparencyModifier = amount
	for _, child in block:GetDescendants() do
		if child:IsA("BasePart") then
			child.LocalTransparencyModifier = amount
		end
	end
end

-- Makes buildings see-through while they stand between the camera and your bulldozer.
local function fadeBlockers(camera: Camera, target: Vector3?)
	local blocking: { [BasePart]: boolean } = {}
	if target then
		for _, part in camera:GetPartsObscuringTarget({ target }, {}) do
			if CollectionService:HasTag(part, SmashZone.BLOCK_TAG) then
				blocking[part] = true
			end
		end
	end
	for block in faded do
		if not blocking[block] then
			faded[block] = nil
			setFade(block, 0)
		end
	end
	for block in blocking do
		if not faded[block] then
			faded[block] = true
			setFade(block, settings.BlockerFade)
		end
	end
end

-- Scenery can't be found by the camera's own check, because nothing can touch it. So measure how
-- close each tall prop is to the line from the camera to the bulldozer.
local function isPropBlocking(prop: Props.Tall, eye: Vector3, target: Vector3): boolean
	local line = (target - eye) * FLAT
	local length = line.Magnitude
	if length < 1 then
		return false
	end
	local along = ((prop.position - eye) * FLAT):Dot(line / length)
	if along < -prop.radius or along > length + prop.radius then
		return false
	end
	local closest = eye * FLAT + line / length * along
	if (prop.position * FLAT - closest).Magnitude > prop.radius + PROP_GAP then
		return false
	end
	-- The sight line gets lower towards the bulldozer. Is the prop taller than it there?
	local nearEnd = math.clamp((along + prop.radius) / length, 0, 1)
	return prop.height > eye.Y + (target.Y - eye.Y) * nearEnd - PROP_GAP
end

local function fadeProps(eye: Vector3, target: Vector3)
	for _, prop in MapView.getTallProps() do
		local isBlocking = isPropBlocking(prop, eye, target)
		if isBlocking ~= (fadedProps[prop] == true) then
			fadedProps[prop] = if isBlocking then true else nil
			for _, part in prop.parts do
				part.LocalTransparencyModifier = if isBlocking then settings.BlockerFade else 0
			end
		end
	end
end

-- Brings back every bit of scenery that was faded.
local function showProps()
	for prop in fadedProps do
		for _, part in prop.parts do
			part.LocalTransparencyModifier = 0
		end
	end
	table.clear(fadedProps)
end

-- getChassis returns the bulldozer you are driving, or nil. isBoosting widens the view a little.
function FollowCamera.start(getChassis: () -> BasePart?, isBoosting: () -> boolean)
	local kick, lastFade = 0, 0
	local heading: number? = nil

	RunService:BindToRenderStep(
		"FollowCamera",
		Enum.RenderPriority.Camera.Value + 1,
		function(deltaTime)
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			local chassis = getChassis()
			if not chassis then
				if heading then
					heading = nil
					camera.CameraType = Enum.CameraType.Custom
					camera.FieldOfView = NORMAL_VIEW
					fadeBlockers(camera, nil)
					showProps()
				end
				return
			end

			-- Swing round behind the bulldozer smoothly instead of snapping with every turn.
			local look = chassis.CFrame.LookVector
			local goal = math.atan2(-look.X, -look.Z)
			local current = heading or goal
			local difference = math.atan2(math.sin(goal - current), math.cos(goal - current))
			current += difference * (1 - math.exp(-settings.SwingSpeed * deltaTime))
			heading = current

			local base = CFrame.new(chassis.Position) * CFrame.Angles(0, current, 0)
			local eye = base * Vector3.new(0, settings.Height, settings.Distance)
			local focus = base * Vector3.new(0, 0, -settings.LookAhead)
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(eye, focus) * Particles.getShake(deltaTime)
			camera.Focus = chassis.CFrame
			local goalKick = if isBoosting() then Config.Boost.ViewKick else 0
			kick += (goalKick - kick) * (1 - math.exp(-6 * deltaTime))
			camera.FieldOfView = NORMAL_VIEW + kick + Particles.getPunch(deltaTime)
			fadeBlockers(camera, chassis.Position)
			if os.clock() - lastFade > FADE_SECONDS then
				lastFade = os.clock()
				fadeProps(eye, chassis.Position)
			end
		end
	)
end

return FollowCamera
