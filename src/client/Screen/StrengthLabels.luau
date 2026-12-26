--!strict
-- Floating signs over buildings that aren't ordinary: how tough they are, or that they are
-- Puppy Hotels. They only show on buildings near you, so the road ahead stays clear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SmashZone = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SmashZone"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local SEE_DISTANCE = 230 -- from the camera, which sits 76 studs behind you

local StrengthLabels = {}

local function add(building: Instance)
	if not building:IsA("Model") then
		return
	end
	local strength = building:GetAttribute("Strength")
	local isProtected = building:GetAttribute("IsProtected") == true
	local text, color = "", Ui.WHITE
	if isProtected then
		text, color = "Don't smash!", Color3.fromRGB(255, 120, 165)
	elseif strength == 2 then
		text, color = "Tough", Ui.ORANGE
	elseif strength == 3 then
		text, color = "Super tough", Ui.RED
	else
		return
	end

	if not SmashZone.waitForBlocks(building) or building:GetAttribute("Collapsing") then
		return
	end
	local cframe, size = building:GetBoundingBox()
	local anchor = building:FindFirstChildWhichIsA("BasePart")
	if not anchor then
		return
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = "StrengthLabel"
	sign.Adornee = anchor
	sign.Size = UDim2.fromScale(15, 3.6)
	sign.StudsOffsetWorldSpace = cframe.Position
		+ Vector3.new(0, size.Y / 2 + 3, 0)
		- anchor.Position
	sign.MaxDistance = SEE_DISTANCE
	sign.LightInfluence = 0
	local label = Ui.text("Label", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0), 60)
	label.Text = text
	label.TextColor3 = color
	Ui.outline(label, 2.5)
	label.Parent = sign
	sign.Parent = building
	building:GetAttributeChangedSignal("Collapsing"):Connect(function()
		sign:Destroy()
	end)
end

function StrengthLabels.start()
	local folder = Workspace:WaitForChild("Buildings")
	folder.ChildAdded:Connect(add)
	for _, building in folder:GetChildren() do
		task.spawn(add, building)
	end
end

return StrengthLabels
