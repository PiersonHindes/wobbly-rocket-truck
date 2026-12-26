--!strict
-- Builds one bulldozer out of plain blocks. It faces -Z and sits on Y = 0. The server builds the ones
-- people drive, and each device builds the one in its garage.
local Config = require(script.Parent.Config)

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
	chassis:SetAttribute("Role", "Body")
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

	-- Role says which colour BulldozerLook gives a part.
	local function addBlock(
		name: string,
		size: Vector3,
		offset: Vector3,
		blockColor: Color3,
		role: string?
	): Part
		local part = Instance.new("Part")
		part:SetAttribute("Role", role)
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
	addBlock("Blade", Vector3.new(10.5, 3.4, 0.8), Vector3.new(0, 1.9, -7), STEEL, "Blade")
	addBlock("Hood", Vector3.new(4, 1.8, 4), Vector3.new(0, 3.9, -2.6), color, "Body")
	addBlock("Exhaust", Vector3.new(0.6, 1.8, 0.6), Vector3.new(1.2, 5.7, -3.4), DARK)
	addBlock("Engine", Vector3.new(5, 1.4, 1.4), Vector3.new(0, 3.7, 4.2), DARK, "Trim")

	-- Details are weightless and can't be touched, so they don't change the driving.
	local function addDetail(
		name: string,
		size: Vector3,
		offset: CFrame,
		detailColor: Color3,
		role: string?
	): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Massless = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Material = Enum.Material.SmoothPlastic
		part.Size = size
		part.CFrame = offset
		part.Color = detailColor
		part:SetAttribute("Role", role)
		attach(part)
		return part
	end
	for _, side in { -1, 1 } do
		for _, z in { -3.6, 0, 3.6 } do
			local wheel =
				addDetail("Wheel", Vector3.new(2, 1.7, 1.7), CFrame.new(side * 3.9, 1.2, z), STEEL)
			wheel.Shape = Enum.PartType.Cylinder
		end
		addDetail("Mudguard", Vector3.new(2, 0.3, 8), CFrame.new(side * 3.9, 2.9, 0), color, "Body")
		local lamp = addDetail(
			"Headlight",
			Vector3.new(0.9, 0.9, 0.3),
			CFrame.new(side * 1.3, 4, -4.7),
			Color3.fromRGB(255, 245, 200)
		)
		lamp.Material = Enum.Material.Neon
		addDetail(
			"TailLight",
			Vector3.new(0.8, 0.6, 0.3),
			CFrame.new(side * 2.3, 2.2, 5.1),
			Color3.fromRGB(235, 60, 55)
		)
	end
	addDetail("Grille", Vector3.new(2.6, 1, 0.2), CFrame.new(0, 3.4, -4.65), DARK, "Trim")
	addDetail("SeatBack", Vector3.new(2.4, 2, 0.5), CFrame.new(0, 4.4, 2.6), DARK, "Trim")
	addDetail("Stripe", Vector3.new(0.9, 0.1, 4.1), CFrame.new(-0.6, 4.85, -2.6), DARK, "Trim")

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
		if part:IsA("BasePart") and not part.Massless then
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
