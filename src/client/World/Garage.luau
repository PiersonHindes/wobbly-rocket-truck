--!strict
-- The lobby's garage: a clean workshop with your own bulldozer in the middle, and a camera that
-- drifts slowly round it. It is built on this device only, high above the map where nobody can see
-- it, and removed when you start playing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BulldozerLook = require(Shared:WaitForChild("BulldozerLook"))
local BulldozerModel = require(Shared:WaitForChild("BulldozerModel"))
local Items = require(Shared:WaitForChild("Items"))
local Mood = require(script.Parent:WaitForChild("Mood"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))

local rgb = Color3.fromRGB
local at = CFrame.new
local PLACE = CFrame.new(0, 3000, 0)
local WIDE, DEEP, HIGH = 92, 100, 26
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

local WALL = rgb(232, 226, 214)
local WALL_LOW = rgb(74, 88, 112)
local FLOOR = rgb(150, 154, 162)
local STEEL = rgb(178, 184, 194)
local DARK = rgb(58, 62, 74)
local ORANGE = rgb(250, 160, 70)
local LIGHT = rgb(255, 244, 222)
local PAINT = rgb(245, 190, 40) -- a new player's bulldozer

-- The camera swings from side to side, so it only ever sees three walls.
local EYE_DISTANCE, EYE_HEIGHT, LOOK_HEIGHT = 32, 10, 0.4
local SWING = math.rad(34)
local SWING_SPEED = 0.16
local VIEW, NORMAL_VIEW = 46, 70 -- degrees, in here and outside
local BIND = "GarageCamera"

type Add = (
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	material: Enum.Material?
) -> Part

local player = Players.LocalPlayer
local garage: Model? = nil
local bulldozer: Model? = nil
local music: Sounds.Loop? = nil
local connection: RBXScriptConnection? = nil

local Garage = {}

local function addRoom(add: Add)
	add(Vector3.new(WIDE, 1, DEEP), at(0, -0.5, 0), FLOOR, nil, Enum.Material.Concrete)
	-- A painted parking bay
	for _, x in { -9.5, 9.5 } do
		add(Vector3.new(0.6, 0.06, 26), at(x, 0.03, 0), ORANGE)
	end
	add(Vector3.new(19.6, 0.06, 0.6), at(0, 0.03, 13), ORANGE)
	local back = DEEP / 2 - 18
	add(Vector3.new(WIDE, HIGH, 1), at(0, HIGH / 2, back), WALL)
	add(Vector3.new(WIDE, 6, 1.2), at(0, 3, back), WALL_LOW)
	add(Vector3.new(WIDE, 0.5, 1.4), at(0, 6.2, back), ORANGE)
	for _, side in { -1, 1 } do
		local x = side * WIDE / 2
		add(Vector3.new(1, HIGH, DEEP), at(x, HIGH / 2, 0), WALL)
		add(Vector3.new(1.2, 6, DEEP), at(x, 3, 0), WALL_LOW)
		add(Vector3.new(1.4, 0.5, DEEP), at(x, 6.2, 0), ORANGE)
	end
	add(Vector3.new(WIDE, 1, DEEP), at(0, HIGH + 0.5, 0), WALL:Lerp(DARK, 0.25))
	for _, z in { -16, 8 } do
		add(Vector3.new(WIDE, 1.4, 1.4), at(0, HIGH - 0.8, z), DARK)
	end
	-- Long lamps under the roof
	for _, x in { -18, 0, 18 } do
		add(Vector3.new(2, 0.5, 18), at(x, HIGH - 2.4, 2), DARK)
		add(Vector3.new(1.4, 0.3, 17), at(x, HIGH - 2.8, 2), LIGHT, nil, Enum.Material.Neon)
	end
	-- A big roller door in the middle of the back wall
	local door = back - 0.7
	add(Vector3.new(30, 17, 0.6), at(0, 8.5, door), DARK)
	for row = 0, 7 do
		local shade = if row % 2 == 0 then STEEL else STEEL:Lerp(DARK, 0.12)
		add(Vector3.new(28, 1.9, 0.7), at(0, 1.1 + row * 2, door - 0.2), shade)
	end
	for stripe = 0, 6 do
		local color = if stripe % 2 == 0 then rgb(255, 205, 70) else DARK
		add(Vector3.new(4, 1, 0.8), at(-12 + stripe * 4, 0.6, door - 0.4), color)
	end
end

local function addShelves(add: Add, spot: CFrame)
	for _, x in { -6, 6 } do
		add(Vector3.new(0.6, 13, 3.4), spot * at(x, 6.5, 0), DARK)
	end
	local boxes = { rgb(235, 95, 75), rgb(80, 160, 235), ORANGE, rgb(100, 190, 125) }
	for level = 0, 2 do
		local y = 2.6 + level * 4.2
		add(Vector3.new(12.6, 0.4, 3.6), spot * at(0, y, 0), STEEL)
		for index, x in { -4, 0.2, 4 } do
			local color = boxes[(level + index) % #boxes + 1]
			local high = 1.6 + (level * 2 + index) % 3 * 0.5
			add(Vector3.new(2.8, high, 2.4), spot * at(x, y + 0.2 + high / 2, 0), color)
		end
	end
end

local function addBench(add: Add, spot: CFrame)
	add(Vector3.new(15, 0.7, 4.4), spot * at(0, 4, 0), rgb(176, 128, 84), nil, Enum.Material.Wood)
	for _, x in { -6.6, 6.6 } do
		add(Vector3.new(0.8, 3.8, 3.8), spot * at(x, 1.9, 0), DARK)
	end
	add(Vector3.new(4.4, 3, 3.4), spot * at(-3.4, 1.7, 0), rgb(225, 75, 65))
	for row = 0, 2 do
		add(Vector3.new(3.4, 0.25, 0.2), spot * at(-3.4, 0.9 + row * 0.8, -1.8), STEEL)
	end
	add(Vector3.new(3, 1.4, 1.6), spot * at(3.6, 5, 0), rgb(225, 75, 65))
	add(Vector3.new(1.6, 0.3, 0.4), spot * at(3.6, 5.9, 0), DARK)
	-- Tools on a board
	add(Vector3.new(13, 6, 0.4), spot * at(0, 10, 1.9), WALL_LOW)
	for index, x in { -4.8, -2.4, 0, 2.4, 4.8 } do
		local long = 3 + index % 2
		add(Vector3.new(0.5, long, 0.3), spot * at(x, 10, 1.6), STEEL)
		add(Vector3.new(1.5, 0.8, 0.4), spot * at(x, 10 + long / 2, 1.6), DARK)
	end
end

local function addClutter(add: Add)
	for level = 0, 2 do
		add(
			Vector3.new(2, 6, 6),
			at(-27, 1 + level * 2, 21) * UPRIGHT,
			DARK,
			Enum.PartType.Cylinder
		)
		add(
			Vector3.new(2.1, 2.6, 2.6),
			at(-27, 1 + level * 2, 21) * UPRIGHT,
			STEEL,
			Enum.PartType.Cylinder
		)
	end
	for _, spot in { at(25, 0, 20), at(29.4, 0, 22.5) } do
		add(
			Vector3.new(6, 3.8, 3.8),
			spot * at(0, 3, 0) * UPRIGHT,
			rgb(80, 150, 215),
			Enum.PartType.Cylinder
		)
		add(
			Vector3.new(0.5, 4, 4),
			spot * at(0, 4.4, 0) * UPRIGHT,
			rgb(240, 240, 236),
			Enum.PartType.Cylinder
		)
	end
	for _, spot in { at(-15, 0, 8), at(15, 0, 10) } do
		add(Vector3.new(2.4, 0.3, 2.4), spot * at(0, 0.15, 0), ORANGE)
		for level = 0, 2 do
			local width = 1.7 - level * 0.45
			add(
				Vector3.new(0.9, width, width),
				spot * at(0, 0.7 + level * 0.9, 0) * UPRIGHT,
				if level == 1 then rgb(255, 255, 255) else ORANGE,
				Enum.PartType.Cylinder
			)
		end
	end
end

local function build(): Model
	local model = Instance.new("Model")
	model.Name = "Garage"
	local function add(
		size: Vector3,
		offset: CFrame,
		color: Color3,
		shape: Enum.PartType?,
		material: Enum.Material?
	): Part
		local part = Instance.new("Part")
		part.Shape = shape or Enum.PartType.Block
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		-- The walls and roof would keep all the light out.
		part.CastShadow = math.max(size.X, size.Z) < 16
		part.Material = material or Enum.Material.SmoothPlastic
		part.Color = color
		part.Size = size
		part.CFrame = PLACE * offset
		part.Parent = model
		return part
	end
	addRoom(add)
	addShelves(add, at(-34, 0, 27))
	addShelves(add, at(34, 0, 27))
	addBench(add, at(-42, 0, 2) * CFrame.Angles(0, -math.pi / 2, 0))
	addBench(add, at(42, 0, 2) * CFrame.Angles(0, math.pi / 2, 0))
	addClutter(add)
	for _, spot in { at(0, 15, -8), at(-26, 14, 14), at(26, 14, 14) } do
		local lamp = add(Vector3.one, spot, LIGHT)
		lamp.Transparency = 1
		lamp.CastShadow = false
		local light = Instance.new("PointLight")
		light.Color = LIGHT
		light.Range = 46
		light.Brightness = 0.35
		light.Parent = lamp
	end
	return model
end

-- Your own bulldozer, for show.
local function buildBulldozer(parent: Instance): Model
	local model = BulldozerModel.build(player.DisplayName, PAINT).model
	for _, thing in model:GetDescendants() do
		if thing:IsA("BasePart") then
			thing.Anchored = true
			thing.CanCollide = false
			thing.CanQuery = false
		elseif thing:IsA("ProximityPrompt") or thing:IsA("Constraint") then
			thing:Destroy()
		end
	end
	model:PivotTo(PLACE)
	model.Parent = parent
	return model
end

local function dress()
	if bulldozer then
		BulldozerLook.dress(
			bulldozer,
			Items.getEquipped(player, "Paint"),
			Items.getEquipped(player, "Blade"),
			Items.getEquipped(player, "Topper"),
			PAINT
		)
	end
end

-- Whether this spot is up in the garage. The camera stays here for a moment after the garage has gone.
function Garage.contains(position: Vector3): boolean
	return position.Y > PLACE.Position.Y / 2
end

function Garage.show()
	if garage then
		return
	end
	local built = build()
	garage = built
	bulldozer = buildBulldozer(built)
	dress()
	built.Parent = Workspace
	Mood.setIndoors(true)
	music = Sounds.music("Lobby")
	-- Paint and toppers arrive with the save, a moment after you do.
	connection = player.AttributeChanged:Connect(function(name)
		if string.find(name, "^Equipped") then
			dress()
		end
	end)

	local began = os.clock()
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 2, function()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local angle = math.sin((os.clock() - began) * SWING_SPEED + 0.6) * SWING
		local eye = PLACE * CFrame.Angles(0, angle, 0) * Vector3.new(0, EYE_HEIGHT, -EYE_DISTANCE)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = VIEW
		camera.CFrame = CFrame.lookAt(eye, PLACE * Vector3.new(0, LOOK_HEIGHT, 0))
		camera.Focus = PLACE
	end)
end

function Garage.hide()
	local built = garage
	if not built then
		return
	end
	garage, bulldozer = nil, nil
	RunService:UnbindFromRenderStep(BIND)
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if music then
		music.destroy()
		music = nil
	end
	built:Destroy()
	Mood.setIndoors(false)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = NORMAL_VIEW
	end
end

return Garage
