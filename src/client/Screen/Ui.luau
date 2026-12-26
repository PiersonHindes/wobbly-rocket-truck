--!strict
-- The look of everything on screen: colours, text, panels, buttons and small animations.
-- Every screen builds itself from these, so they all match.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local POP = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Ui = {}

Ui.WHITE = Color3.new(1, 1, 1)
Ui.DARK = Color3.fromRGB(38, 40, 54)
Ui.PANEL = Color3.fromRGB(52, 55, 74)
Ui.ORANGE = Color3.fromRGB(255, 160, 60)
Ui.GREEN = Color3.fromRGB(96, 205, 110)
Ui.RED = Color3.fromRGB(255, 95, 80)
Ui.YELLOW = Color3.fromRGB(255, 214, 80)
Ui.BLUE = Color3.fromRGB(80, 160, 245)
Ui.GREY = Color3.fromRGB(120, 124, 146)

function Ui.corner(object: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = object
end

function Ui.outline(object: GuiObject, thickness: number, color: Color3?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Ui.DARK
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = if object:IsA("TextLabel")
		then Enum.ApplyStrokeMode.Contextual
		else Enum.ApplyStrokeMode.Border
	stroke.Parent = object
	return stroke
end

-- Text that shrinks to fit its box, up to maxSize.
function Ui.text(name: string, size: UDim2, position: UDim2, maxSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = ""
	label.TextColor3 = Ui.WHITE
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	return label
end

function Ui.panel(name: string, size: UDim2, position: UDim2, maxSize: Vector2): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Size = size
	panel.Position = position
	panel.BackgroundColor3 = Ui.DARK
	panel.BackgroundTransparency = 0.08
	Ui.corner(panel, UDim.new(0, 18))
	Ui.outline(panel, 3, Ui.WHITE).Transparency = 0.75
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = maxSize
	limit.Parent = panel
	return panel
end

function Ui.scale(object: GuiObject): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = object
	return scale
end

-- Jumps to one size and springs back to normal.
function Ui.pop(scale: UIScale, from: number)
	scale.Scale = from
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
end

-- A big, thumb-friendly button that squashes when pressed.
function Ui.button(name: string, color: Color3, onPress: () -> (), maxSize: number?): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoButtonColor = true
	button.BackgroundColor3 = color
	button.Font = Enum.Font.FredokaOne
	button.Text = ""
	button.TextColor3 = Ui.WHITE
	button.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize or 28
	limit.Parent = button
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.12, 0)
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.Parent = button
	Ui.corner(button, UDim.new(0, 14))
	local scale = Ui.scale(button)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, PRESS, { Scale = 0.93 }):Play()
	end)
	local function release()
		TweenService:Create(scale, POP, { Scale = 1 }):Play()
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)
	button.Activated:Connect(onPress)
	return button
end

-- A round button for the edge of the screen: at least as big as a thumb, on any device.
function Ui.sideButton(name: string, icon: string, color: Color3, onPress: () -> ()): TextButton
	local button = Ui.button(name, color, onPress, 40)
	button.Text = icon
	button.Size = UDim2.fromScale(0.15, 0.15)
	button.SizeConstraint = Enum.SizeConstraint.RelativeYY
	Ui.outline(button, 3, Ui.WHITE)
	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(48, 48)
	size.MaxSize = Vector2.new(76, 76)
	size.Parent = button
	return button
end

-- With a controller, something always has to be selected or no button can be pressed. Call it every
-- frame while this button is on screen. It leaves any other choice the player has made alone.
function Ui.keepSelected(button: GuiButton)
	local isGamepad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	if isGamepad and not GuiService.SelectedObject then
		GuiService.SelectedObject = button
	end
end

-- Gives the controller back to driving.
function Ui.clearSelected()
	GuiService.SelectedObject = nil
end

-- Changes text only when it is different. Returns whether it changed.
function Ui.setText(label: TextLabel | TextButton, text: string): boolean
	if label.Text == text then
		return false
	end
	label.Text = text
	return true
end

return Ui
