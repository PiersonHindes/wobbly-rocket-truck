--!strict
-- While you drive, the camera sits high and far back, so you can see the truck coming up behind.
-- Walking uses Roblox's normal camera.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local SmashZone = require(Shared:WaitForChild("SmashZone"))

local settings = Config.Camera

local FollowCamera = {}

local faded: { [BasePart]: boolean } = {}

local function setFade(block: BasePart, amount: number)
	block.LocalTransparencyModifier = amount
	for _, child in block:GetChildren() do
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

-- getChassis returns the bulldozer you are driving, or nil.
function FollowCamera.start(getChassis: () -> BasePart?)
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
					fadeBlockers(camera, nil)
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
			camera.CFrame = CFrame.lookAt(eye, focus)
			camera.Focus = chassis.CFrame
			fadeBlockers(camera, chassis.Position)
		end
	)
end

return FollowCamera
