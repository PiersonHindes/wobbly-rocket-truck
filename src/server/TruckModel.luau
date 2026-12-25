--!strict
-- Builds the rocket truck out of simple shapes. It faces -Z and sits on Y = 0.
local RED = Color3.fromRGB(205, 65, 60)
local CREAM = Color3.fromRGB(245, 235, 215)
local DARK = Color3.fromRGB(45, 45, 50)
local GLASS = Color3.fromRGB(170, 220, 240)

local TruckModel = {}

function TruckModel.build(): Model
	local model = Instance.new("Model")
	model.Name = "Truck"

	local function add(name: string, size: Vector3, cframe: CFrame, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanTouch = false
		part.Material = Enum.Material.SmoothPlastic
		part.Size = size
		part.CFrame = cframe
		part.Color = color
		part.Parent = model
		return part
	end

	local base = add("Base", Vector3.new(7, 1.2, 21), CFrame.new(0, 2.4, 0), DARK)
	base.PivotOffset = CFrame.new(0, -2.4, 0) -- measure the truck's position from the ground
	model.PrimaryPart = base

	add("Cab", Vector3.new(7, 5, 5), CFrame.new(0, 5.4, -8), RED)
	add("Windscreen", Vector3.new(6, 2, 0.3), CFrame.new(0, 6.4, -10.5), GLASS)
	add("Bed", Vector3.new(7, 1, 15), CFrame.new(0, 3.4, 2.5), RED)

	for _, side in { -1, 1 } do
		for _, z in { -7.5, 1, 7.5 } do
			local wheel = add("Wheel", Vector3.new(1, 3, 3), CFrame.new(side * 3.4, 1.5, z), DARK)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end

	-- Cylinders point along X, so turn them to lie along the truck.
	local alongTruck = CFrame.Angles(0, math.rad(90), 0)
	local rocket = add("Rocket", Vector3.new(13, 4, 4), CFrame.new(0, 6, 3) * alongTruck, CREAM)
	rocket.Shape = Enum.PartType.Cylinder
	local stripe = add("Stripe", Vector3.new(1.5, 4.2, 4.2), CFrame.new(0, 6, 1) * alongTruck, RED)
	stripe.Shape = Enum.PartType.Cylinder
	local nose = add("Nose", Vector3.new(4, 4, 4), CFrame.new(0, 6, -3.5), RED)
	nose.Shape = Enum.PartType.Ball
	add("Fin", Vector3.new(0.4, 7, 2.5), CFrame.new(0, 6.5, 8.6), RED)
	add("Fin", Vector3.new(7, 0.4, 2.5), CFrame.new(0, 6, 8.6), RED)

	local sign = Instance.new("BillboardGui")
	sign.Name = "Sign"
	sign.Size = UDim2.fromOffset(240, 60)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 11, 0)
	sign.AlwaysOnTop = true
	sign.Adornee = base
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = ""
	label.Parent = sign
	sign.Parent = model

	return model
end

return TruckModel
