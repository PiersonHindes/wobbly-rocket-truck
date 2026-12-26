--!strict
-- Dresses a bulldozer in someone's paint, blade and topper. The server uses it for real
-- bulldozers and the shop uses it for previews, so what you see is what you get.
-- Everything added here is weightless and can't be touched, so no item changes the driving.
local Items = require(script.Parent.Items)

type Add = (
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: ("Ball" | "Cylinder")?,
	material: Enum.Material?
) -> ()

local rgb = Color3.fromRGB
local at = CFrame.new
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local WHITE = rgb(255, 255, 255)
local STEEL = rgb(190, 195, 200)
local TRIM = rgb(45, 45, 50)
local BLADE_FRONT = -7.45 -- just in front of the blade
local TOPPER_SPOT = at(0, 4.4, 4.2) -- on the engine at the back

-- Offsets are from the spot the topper stands on.
local toppers: { [string]: (add: Add) -> () } = {}

function toppers.ConeTopper(add)
	add(Vector3.new(2.6, 0.3, 2.6), at(0, 0.15, 0), rgb(250, 110, 40))
	for layer = 0, 3 do
		local width = 1.9 - layer * 0.42
		local color = if layer % 2 == 0 then rgb(250, 110, 40) else WHITE
		add(
			Vector3.new(0.7, width, width),
			at(0, 0.6 + layer * 0.7, 0) * UPRIGHT,
			color,
			"Cylinder"
		)
	end
end

function toppers.PartyTopper(add)
	local colors = { rgb(90, 170, 255), rgb(255, 120, 170), rgb(255, 220, 90), rgb(120, 220, 130) }
	for layer, color in colors do
		local width = 2.6 - layer * 0.5
		add(
			Vector3.new(0.75, width, width),
			at(0, layer * 0.75 - 0.35, 0) * UPRIGHT,
			color,
			"Cylinder"
		)
	end
	add(Vector3.one, at(0, 3.3, 0), WHITE, "Ball")
end

function toppers.DuckTopper(add)
	local yellow, orange = rgb(255, 220, 60), rgb(255, 140, 40)
	add(Vector3.new(2.8, 2.8, 2.8), at(0, 1.2, 0.3), yellow, "Ball")
	add(Vector3.new(2, 2, 2), at(0, 3, -0.6), yellow, "Ball")
	add(Vector3.new(1, 0.35, 0.9), at(0, 2.9, -1.8), orange)
	add(Vector3.new(0.9, 0.9, 1.2), at(0, 1.9, 1.8), yellow)
	for _, x in { -0.6, 0.6 } do
		add(Vector3.new(0.4, 0.4, 0.4), at(x, 3.4, -1.35), TRIM, "Ball")
	end
end

function toppers.CactusTopper(add)
	local green = rgb(90, 180, 95)
	add(Vector3.new(1.3, 2, 2), at(0, 0.65, 0) * UPRIGHT, rgb(200, 105, 70), "Cylinder")
	add(Vector3.new(2.4, 1.2, 1.2), at(0, 2.2, 0) * UPRIGHT, green, "Cylinder")
	add(Vector3.new(1.2, 1.2, 1.2), at(0, 3.4, 0), green, "Ball")
	for _, side in { -1, 1 } do
		add(Vector3.new(0.8, 0.8, 0.8), at(side * 0.9, 2.3 + side * 0.3, 0), green, "Ball")
	end
	add(Vector3.new(0.8, 0.8, 0.8), at(0, 4.1, 0), rgb(255, 120, 170), "Ball")
end

function toppers.CrownTopper(add)
	local gold = rgb(255, 205, 70)
	add(Vector3.new(1.1, 3, 3), at(0, 0.55, 0) * UPRIGHT, gold, "Cylinder", Enum.Material.Metal)
	for index = 0, 5 do
		local spin = CFrame.Angles(0, index * math.pi / 3, 0)
		add(Vector3.new(0.6, 1.3, 0.4), spin * at(0, 1.6, 1.25), gold, nil, Enum.Material.Metal)
		local gem = if index % 2 == 0 then rgb(235, 70, 90) else rgb(80, 160, 255)
		add(Vector3.new(0.6, 0.6, 0.6), spin * at(0, 2.4, 1.25), gem, "Ball", Enum.Material.Neon)
	end
end

function toppers.RocketTopper(add)
	local red = rgb(230, 70, 65)
	for index = 0, 2 do
		local spin = CFrame.Angles(0, index * math.pi * 2 / 3, 0)
		add(Vector3.new(0.3, 1.6, 1.4), spin * at(0, 0.8, 1.2), red)
	end
	add(Vector3.new(3.4, 1.7, 1.7), at(0, 2.4, 0) * UPRIGHT, rgb(250, 245, 235), "Cylinder")
	add(Vector3.new(0.5, 1.85, 1.85), at(0, 1.6, 0) * UPRIGHT, red, "Cylinder")
	add(Vector3.new(1.7, 1.7, 1.7), at(0, 4.1, 0), red, "Ball")
	add(Vector3.new(0.7, 0.7, 0.7), at(0, 5, 0), red, "Ball")
	add(Vector3.new(0.8, 0.8, 0.8), at(0, 0.5, 0), rgb(255, 205, 75), "Ball", Enum.Material.Neon)
end

local blades: { [string]: (add: Add, pattern: Color3) -> () } = {}

function blades.RedBlade(add, pattern)
	add(Vector3.new(10.5, 0.7, 0.2), at(0, 2.8, BLADE_FRONT), pattern)
end

function blades.HazardBlade(add, pattern)
	for x = -4, 4, 2.7 do
		local slant = at(x, 1.9, BLADE_FRONT) * CFrame.Angles(0, 0, -0.5)
		add(Vector3.new(1.1, 3.4, 0.2), slant, pattern)
	end
end

function blades.SharkBlade(add, pattern)
	add(Vector3.new(9, 1.7, 0.1), at(0, 1.3, BLADE_FRONT), rgb(150, 45, 60))
	for x = -3.9, 3.9, 1.3 do
		local tooth = CFrame.Angles(0, 0, math.pi / 4)
		add(Vector3.new(0.8, 0.8, 0.2), at(x, 1.95, BLADE_FRONT) * tooth, pattern)
		add(Vector3.new(0.8, 0.8, 0.2), at(x, 0.65, BLADE_FRONT) * tooth, pattern)
	end
	for _, x in { -3, 3 } do
		add(Vector3.new(1.2, 1.2, 0.5), at(x, 3.1, BLADE_FRONT), WHITE, "Ball")
		add(Vector3.new(0.6, 0.6, 0.4), at(x, 3.1, BLADE_FRONT - 0.3), TRIM, "Ball")
	end
end

function blades.IceBlade(add, pattern)
	for index, x in { -4.4, -2.2, 0, 2.2, 4.4 } do
		local height = if index % 2 == 0 then 1.6 else 1
		add(
			Vector3.new(1.4, height, 0.6),
			at(x, 3.6 + height / 2, -7),
			pattern,
			nil,
			Enum.Material.Ice
		)
	end
end

local BulldozerLook = {}

-- slotColor is the player's own colour, used when they have no paint equipped.
function BulldozerLook.dress(
	model: Model,
	paint: Items.Item,
	blade: Items.Item,
	topper: Items.Item,
	slotColor: Color3
)
	local chassis = model:FindFirstChild("Chassis") :: BasePart
	for _, part in model:GetChildren() do
		if part.Name == "Cosmetic" then
			part:Destroy()
		end
	end

	local body = if paint.Colors then paint.Colors[1] else slotColor
	local trim = if paint.Colors then paint.Colors[2] else TRIM
	local steel = if blade.Colors then blade.Colors[1] else STEEL
	for _, part in model:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		-- Each part of the model says which colour it takes.
		local role = part:GetAttribute("Role")
		if role == "Body" then
			part.Color = body
			part.Material = paint.Material or Enum.Material.SmoothPlastic
		elseif role == "Trim" then
			part.Color = trim
		elseif role == "Blade" then
			part.Color = steel
			part.Material = blade.Material or Enum.Material.SmoothPlastic
		end
	end

	-- Offsets are from the ground under the middle of the bulldozer.
	local ground = chassis.CFrame * chassis.PivotOffset
	local function adder(base: CFrame): Add
		return function(size, offset, color, shape, material)
			local part = Instance.new("Part")
			part.Name = "Cosmetic"
			if shape == "Ball" then
				part.Shape = Enum.PartType.Ball
			elseif shape == "Cylinder" then
				part.Shape = Enum.PartType.Cylinder
			end
			part.Massless = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Material = material or Enum.Material.SmoothPlastic
			part.Color = color
			part.Size = size
			part.CFrame = ground * base * offset
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = chassis
			weld.Part1 = part
			weld.Parent = part
			part.Parent = model
		end
	end
	local addBlade = blades[blade.Id]
	if addBlade then
		addBlade(adder(CFrame.identity), if blade.Colors then blade.Colors[2] else WHITE)
	end
	local addTopper = toppers[topper.Id]
	if addTopper then
		addTopper(adder(TOPPER_SPOT))
	end
end

return BulldozerLook
