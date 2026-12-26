--!strict
-- The lobby: the garage behind, with the game's name, your coins and the Solo and Multiplayer
-- buttons in front. It shows whenever you aren't playing. The server decides and does any moving.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local Garage = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("Garage"))
local ShopScreen = require(script.Parent:WaitForChild("ShopScreen"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local START_SECONDS = 5 -- the garage stays up until you are in your bulldozer, or this long

type Choice = { mode: string, icon: string, name: string, about: string, color: Color3 }

-- Mode is the name the server and saves use, so never change it.
local CHOICES: { Choice } = {
	{ mode = "Solo", icon = "🚜", name = "Solo", about = "Just you", color = Ui.ORANGE },
	{
		mode = "Together",
		icon = "🚜🚜🚜",
		name = "Multiplayer",
		about = "Up to 8 players",
		color = Ui.BLUE,
	},
}

local player = Players.LocalPlayer

local LobbyScreen = {}

-- Race is the frame with everything that only belongs in a race. GetChassis returns the bulldozer
-- you are driving, or nil.
function LobbyScreen.start(gui: ScreenGui, race: Frame, getChassis: () -> BasePart?)
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Mode") :: RemoteEvent

	local screen = Instance.new("Frame")
	screen.Name = "Lobby"
	screen.Size = UDim2.fromScale(1, 1)
	screen.BackgroundTransparency = 1
	screen.Visible = false
	screen.Parent = gui

	local title = Ui.text("Title", UDim2.fromScale(0.6, 0.15), UDim2.fromScale(0.5, 0.04), 80)
	title.Text = Config.GameName
	title.TextColor3 = Ui.YELLOW
	Ui.outline(title, 4)
	title.Parent = screen
	local coins = Ui.text("Coins", UDim2.fromScale(0.3, 0.07), UDim2.fromScale(0.5, 0.2), 32)
	Ui.outline(coins, 2.5)
	coins.Parent = screen
	local message = Ui.text("Message", UDim2.fromScale(0.8, 0.06), UDim2.fromScale(0.5, 0.635), 26)
	Ui.outline(message, 2.5)
	message.Parent = screen

	local bests: { [string]: TextLabel } = {}
	local buttons: { TextButton } = {}
	for index, choice in CHOICES do
		local button = Ui.button(choice.mode, choice.color, function()
			if Attributes.isInLobby(player) then
				Sounds.play("Click")
				remote:FireServer(choice.mode)
			end
		end)
		local padding = button:FindFirstChildOfClass("UIPadding")
		if padding then
			padding:Destroy() -- the button lays out its own text
		end
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Size = UDim2.fromScale(0.27, 0.23)
		button.Position = UDim2.fromScale(0.5 + (index - 1.5) * 0.3, 0.71)
		Ui.outline(button, 3, Ui.WHITE)
		button.Parent = screen
		local icon = Ui.text("Icon", UDim2.fromScale(0.9, 0.26), UDim2.fromScale(0.5, 0.06), 40)
		icon.Text = choice.icon
		icon.Parent = button
		local name = Ui.text("Name", UDim2.fromScale(0.9, 0.32), UDim2.fromScale(0.5, 0.31), 46)
		name.Text = choice.name
		Ui.outline(name, 2.5)
		name.Parent = button
		local about = Ui.text("About", UDim2.fromScale(0.9, 0.16), UDim2.fromScale(0.5, 0.62), 20)
		about.Text = choice.about
		about.Parent = button
		local best = Ui.text("Best", UDim2.fromScale(0.9, 0.16), UDim2.fromScale(0.5, 0.79), 20)
		best.Parent = button
		bests[choice.mode] = best
		buttons[index] = button
	end

	local function update()
		local amount = player:GetAttribute("Coins")
		Ui.setText(
			coins,
			if type(amount) == "number"
				then `💰 {ShopScreen.formatCoins(amount)}`
				else "Loading..."
		)
		for mode, label in bests do
			local best = Attributes.getNumber(player, `Best{mode}`)
			Ui.setText(
				label,
				if best >= 100
					then "🏁 Finished!"
					elseif best > 0 then `Best: {best}% of the way`
					else "Not played yet"
			)
		end
		local text = player:GetAttribute("ModeMessage")
		Ui.setText(message, if type(text) == "string" then text else "")
	end

	local isShown = false
	local chosenAt: number? = nil
	local function setShown(shown: boolean)
		isShown = shown
		screen.Visible = shown
		race.Visible = not shown
		if shown then
			ShopScreen.setOpen(false)
			update()
			Garage.show()
		else
			Garage.hide()
			Ui.clearSelected()
		end
	end

	player.AttributeChanged:Connect(update)
	RunService.PreRender:Connect(function()
		if Attributes.isInLobby(player) then
			chosenAt = nil
			if not isShown then
				setShown(true)
			end
			Ui.keepSelected(buttons[1])
		elseif isShown then
			-- Stay in the garage while your bulldozer gets ready, so you never see the join.
			chosenAt = chosenAt or os.clock()
			local waited = os.clock() - (chosenAt :: number)
			Ui.setText(message, "Starting...")
			if getChassis() or waited > START_SECONDS then
				setShown(false)
			end
		end
	end)
end

return LobbyScreen
