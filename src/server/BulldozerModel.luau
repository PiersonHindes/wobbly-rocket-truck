--!strict
-- Builds one bulldozer out of plain blocks. It faces -Z and sits on Y = 0.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Bulldozer = {
	model: Model,
	chassis: Part,
	seat: VehicleSeat,
	prompt: ProximityPrompt,
}

-- Heavy and slippery: the weight keeps it upright, and the drive force does the gripping.
local TRACK_PHYSICS = PhysicalProperties.new(3, 0, 0, 100, 100)
local BODY_PHYSICS = PhysicalProperties.new(0.5, 0, 0, 100, 100)

local DARK = Color3.fromRGB(45, 45, 50)
local STEEL = Color3.fromRGB(190, 195, 200)

local BulldozerModel = {}

BulldozerModel.COLLISION_GROUP = "Bulldozer"

local function setUpPart(
	part: BasePart,
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3
)
	part.Name = name
	part.Size = size
	part.CFrame = CFrame.new(offset)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CustomPhysicalProperties = BODY_PHYSICS
	part.CollisionGroup = BulldozerModel.COLLISION_GROUP
end

function BulldozerModel.build(ownerName: string, color: Color3): Bulldozer
	local model = Instance.new("Model")
	model.Name = "Bulldozer"

	local chassis = Instance.new("Part")
	setUpPart(chassis, "Chassis", Vector3.new(6, 2, 10), Vector3.new(0, 2, 0), color)
	chassis.RootPriority = 100
	chassis.Parent = model
	model.PrimaryPart = chassis
	chassis.PivotOffset = CFrame.new(0, -2, 0) -- measure the model's position from the ground

	local function attach(part: BasePart)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = chassis
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end

	local function addBlock(name: string, size: Vector3, offset: Vector3, blockColor: Color3): Part
		local part = Instance.new("Part")
		setUpPart(part, name, size, offset, blockColor)
		attach(part)
		return part
	end

	for _, side in { -1, 1 } do
		local track =
			addBlock("Track", Vector3.new(1.8, 2.6, 10.5), Vector3.new(side * 3.9, 1.3, 0), DARK)
		track.CustomPhysicalProperties = TRACK_PHYSICS
		local arm =
			addBlock("Arm", Vector3.new(0.6, 0.6, 2.2), Vector3.new(side * 2.4, 1.8, -5.8), DARK)
		arm.CanCollide = false
	end
	addBlock("Blade", Vector3.new(10.5, 3.4, 0.8), Vector3.new(0, 1.9, -7), STEEL)
	addBlock("Hood", Vector3.new(4, 1.8, 4), Vector3.new(0, 3.9, -2.6), color)
	addBlock("Exhaust", Vector3.new(0.6, 1.8, 0.6), Vector3.new(1.2, 5.7, -3.4), DARK)
	addBlock("Engine", Vector3.new(5, 1.4, 1.4), Vector3.new(0, 3.7, 4.2), DARK)

	local seat = Instance.new("VehicleSeat")
	setUpPart(seat, "Seat", Vector3.new(2.4, 0.6, 2.4), Vector3.new(0, 3.3, 1.2), DARK)
	seat.HeadsUpDisplay = false
	-- Only the server seats people, so nobody climbs into a friend's bulldozer by touching it.
	seat.CanTouch = false
	attach(seat)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Drive"
	prompt.ObjectText = `{ownerName}'s bulldozer`
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 14
	prompt.Enabled = false
	prompt.Parent = chassis

	-- The driver's device sets the target speeds on these two. Left at zero, they act as brakes.
	local attachment = Instance.new("Attachment")
	attachment.Name = "DriveAttachment"
	attachment.Parent = chassis

	local mass = 0
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			mass += part:GetMass()
		end
	end

	local settings = Config.Bulldozer
	local drive = Instance.new("LinearVelocity")
	drive.Name = "Drive"
	drive.Attachment0 = attachment
	drive.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	drive.ForceLimitsEnabled = true
	drive.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	-- No force up or down, so gravity still works.
	drive.MaxAxesForce = Vector3.new(settings.SideGrip * mass, 0, settings.Acceleration * mass)
	drive.VectorVelocity = Vector3.zero
	drive.Parent = chassis

	local turn = Instance.new("AngularVelocity")
	turn.Name = "Turn"
	turn.Attachment0 = attachment
	turn.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	turn.MaxTorque = settings.TurnPower * mass
	turn.AngularVelocity = Vector3.zero
	turn.Parent = chassis

	return { model = model, chassis = chassis, seat = seat, prompt = prompt }
end

return BulldozerModel
