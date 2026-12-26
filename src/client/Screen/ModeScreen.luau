--!strict
-- Picks how to play: Solo or Together. It opens by itself when you arrive, and again from the
-- button beside the shop. The server decides and does the moving.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Attributes"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))
local Ui = require(script.Parent:WaitForChild("Ui"))

type Choice = { mode: string, icon: string, name: string, about: string, color: Color3 }

local CHOICES: { Choice } = {
	{
		mode = "Solo",
		icon = "🚜",
		name = "Solo",
		about = "Just you. Your own road, at your own pace.",
		color = Ui.ORANGE,
	},
	{
		mode = "Together",
		icon = "🚜🚜🚜",
		name = "Together",
		about = "Up to 8 players. More help, but a tougher road.",
		color = Ui.BLUE,
	},
}

local player = Players.LocalPlayer

local ModeScreen = {}

function ModeScreen.start(gui: ScreenGui)
	local status = ReplicatedStorage:WaitForChild("Round")
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Mode") :: RemoteEvent

	local panel = Ui.panel(
		"Mode",
		UDim2.fromScale(0.72, 0.74),
		UDim2.fromScale(0.5, 0.52),
		Vector2.new(780, 440)
	)
	panel.ZIndex = 20
	panel.BackgroundTransparency = 0
	panel.Active = true
	panel.Visible = false
	panel.Parent = gui
	local scale = Ui.scale(panel)

	local title = Ui.text("Title", UDim2.fromScale(0.8, 0.14), UDim2.fromScale(0.5, 0.04), 44)
	title.Text = "How do you want to play?"
	title.TextColor3 = Ui.YELLOW
	title.Parent = panel
	local message = Ui.text("Message", UDim2.fromScale(0.94, 0.08), UDim2.fromScale(0.5, 0.89), 22)
	message.Parent = panel

	local isOpen = false
	local bests: { [string]: TextLabel } = {}
	local outlines: { [string]: UIStroke } = {}

	local function close()
		isOpen = false
		panel.Visible = false
	end

	for index, choice in CHOICES do
		local button = Ui.button(choice.mode, choice.color, function()
			Sounds.play("Click")
			if player:GetAttribute("Mode") == choice.mode then
				close() -- already playing this way
			else
				remote:FireServer(choice.mode)
			end
		end)
		local padding = button:FindFirstChildOfClass("UIPadding")
		if padding then
			padding:Destroy() -- the card lays out its own text
		end
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Size = UDim2.fromScale(0.45, 0.64)
		button.Position = UDim2.fromScale(0.5 + (index - 1.5) * 0.48, 0.21)
		button.Parent = panel
		local icon = Ui.text("Icon", UDim2.fromScale(0.9, 0.26), UDim2.fromScale(0.5, 0.06), 60)
		icon.Text = choice.icon
		icon.Parent = button
		local name = Ui.text("Name", UDim2.fromScale(0.9, 0.2), UDim2.fromScale(0.5, 0.34), 42)
		name.Text = choice.name
		Ui.outline(name, 2.5)
		name.Parent = button
		local about = Ui.text("About", UDim2.fromScale(0.88, 0.22), UDim2.fromScale(0.5, 0.56), 22)
		about.Text = choice.about
		about.TextWrapped = true
		about.Parent = button
		local best = Ui.text("Best", UDim2.fromScale(0.9, 0.13), UDim2.fromScale(0.5, 0.82), 22)
		Ui.outline(best, 2)
		best.Parent = button
		bests[choice.mode] = best
		outlines[choice.mode] = Ui.outline(button, 0, Ui.WHITE)
	end

	local modeButton: TextButton

	local function update()
		local chosen = player:GetAttribute("Mode")
		for mode, label in bests do
			local best = Attributes.getNumber(player, `Best{mode}`)
			Ui.setText(
				label,
				if best >= 100
					then "🏁 Finished!"
					elseif best > 0 then `Best: {best}% of the way`
					else ""
			)
			outlines[mode].Thickness = if chosen == mode then 5 else 0
		end
		local text = player:GetAttribute("ModeMessage")
		local hint = if chosen then "Tap the one you're playing to go back" else ""
		Ui.setText(message, if type(text) == "string" then text else hint)
		Ui.setText(modeButton, if status:GetAttribute("Mode") == "Solo" then "👤" else "👥")
	end

	local function open()
		isOpen = true
		panel.Visible = true
		update()
		Ui.pop(scale, 0.7)
	end

	modeButton = Ui.sideButton("ModeButton", "👥", Ui.PANEL, function()
		Sounds.play("Click")
		if not isOpen then
			open()
		elseif player:GetAttribute("Mode") then
			close()
		end
	end)
	modeButton.AnchorPoint = Vector2.new(0, 0.5)
	modeButton.Position = UDim2.new(0, 98, 0.32, 0)
	modeButton.Parent = gui

	player.AttributeChanged:Connect(function(name)
		if name == "Mode" then
			close()
		end
		if name == "Mode" or name == "ModeMessage" or string.find(name, "^Best") then
			update()
		end
	end)
	status:GetAttributeChangedSignal("Mode"):Connect(update)
	update()
	if not player:GetAttribute("Mode") then
		open()
	end
end

return ModeScreen
