--!strict
-- The boost button. It fills up as you smash, and glows when it is ready to press.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Attributes"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local FILL = TweenInfo.new(0.2, Enum.EasingStyle.Linear)
-- Above Roblox's own controls, which would otherwise use Shift to lock the mouse
local INPUT_PRIORITY = 2000

local player = Players.LocalPlayer

local BoostButton = {}

function BoostButton.start(gui: ScreenGui)
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Boost") :: RemoteEvent

	local status = ReplicatedStorage:WaitForChild("Round")

	-- The server only allows boosts during a race.
	local function isRacing(): boolean
		return status:GetAttribute("Phase") == "Playing" and player:GetAttribute("Mode") ~= nil
	end

	local function press()
		if isRacing() and Attributes.getNumber(player, "BoostCharge") >= 1 then
			remote:FireServer()
		end
	end

	local button = Ui.sideButton("BoostButton", "", Ui.PANEL, press)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -12, 0.62, 0)
	button.Size = UDim2.fromScale(0.19, 0.19)
	button.ClipsDescendants = true
	local size = button:FindFirstChildOfClass("UISizeConstraint")
	if size then
		size.MinSize = Vector2.new(58, 58)
		size.MaxSize = Vector2.new(96, 96)
	end
	local padding = button:FindFirstChildOfClass("UIPadding")
	if padding then
		padding:Destroy() -- the fill goes right to the edges
	end
	button.Parent = gui

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	fill.BackgroundColor3 = Ui.ORANGE
	fill.BorderSizePixel = 0
	Ui.corner(fill, UDim.new(0, 14))
	fill.Parent = button
	local icon = Ui.text("Icon", UDim2.fromScale(0.8, 0.48), UDim2.fromScale(0.5, 0.08), 44)
	icon.Text = "🔥"
	icon.ZIndex = 2
	icon.Parent = button
	local label = Ui.text("Label", UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.5, 0.62), 22)
	label.ZIndex = 2
	Ui.outline(label, 2)
	label.Parent = button
	local scale = Ui.scale(label)

	local context = Instance.new("InputContext")
	context.Name = "BoostControls"
	context.Priority = INPUT_PRIORITY
	context.Sink = true
	local action = Instance.new("InputAction")
	action.Name = "Boost"
	for _, key in { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonR1 } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() then
			press()
		end
	end)
	action.Parent = context
	context.Parent = ReplicatedStorage

	local function getHint(): string
		local input = UserInputService.PreferredInput
		if input == Enum.PreferredInput.KeyboardAndMouse then
			return "Shift"
		end
		return if input == Enum.PreferredInput.Gamepad then "R1" else "Boost!"
	end

	local wasReady = true
	local lastShown = -1
	RunService.PreRender:Connect(function()
		local left = Attributes.getNumber(player, "BoostUntil") - Workspace:GetServerTimeNow()
		local isBoosting = left > 0
		local charge = Attributes.getNumber(player, "BoostCharge")
		local isReady = isRacing() and charge >= 1 and not isBoosting
		if charge ~= lastShown then
			lastShown = charge
			TweenService:Create(fill, FILL, { Size = UDim2.fromScale(1, charge) }):Play()
		end
		fill.BackgroundColor3 = if isReady then Ui.ORANGE else Ui.GREY
		Ui.setText(label, if isBoosting then "Go!" elseif isReady then getHint() else "")
		if isReady and not wasReady then
			Ui.pop(scale, 1.6)
			Sounds.play("BoostReady")
		end
		wasReady = isReady
	end)
end

return BoostButton
