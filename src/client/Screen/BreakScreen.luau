--!strict
-- The break between races. The shop opens by itself, and a bar underneath shows what is next, how
-- long is left, and the Ready and Lobby buttons.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Maps = require(Shared:WaitForChild("Maps"))
local ShopScreen = require(script.Parent:WaitForChild("ShopScreen"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local LAST_SECONDS = 3 -- the timer turns red and beeps

local player = Players.LocalPlayer

local BreakScreen = {}

function BreakScreen.start(gui: GuiObject)
	local status = ReplicatedStorage:WaitForChild("Round")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local ready = remotes:WaitForChild("Ready") :: RemoteEvent
	local lobby = remotes:WaitForChild("Lobby") :: RemoteEvent

	local bar = Ui.panel(
		"Break",
		UDim2.fromScale(0.56, 0.16),
		UDim2.fromScale(0.5, 0.9),
		Vector2.new(700, 116)
	)
	bar.ZIndex = 11
	bar.Active = true
	bar.Visible = false
	bar.Parent = gui
	local barScale = Ui.scale(bar)

	local nextMap = Ui.text("NextMap", UDim2.fromScale(0.46, 0.42), UDim2.fromScale(0.5, 0.08), 28)
	nextMap.TextColor3 = Ui.YELLOW
	nextMap.Parent = bar
	local timer = Ui.text("Timer", UDim2.fromScale(0.46, 0.38), UDim2.fromScale(0.5, 0.53), 24)
	timer.Parent = bar

	local lobbyButton = Ui.button("Lobby", Ui.GREY, function()
		Sounds.play("Click")
		lobby:FireServer()
	end, 26)
	lobbyButton.Text = "Lobby"
	lobbyButton.AnchorPoint = Vector2.new(0, 0.5)
	lobbyButton.Position = UDim2.fromScale(0.02, 0.5)
	lobbyButton.Size = UDim2.fromScale(0.23, 0.76)
	lobbyButton.Parent = bar
	local readyButton = Ui.button("Ready", Ui.GREEN, function()
		if player:GetAttribute("Ready") ~= true then
			Sounds.play("Equip")
			ready:FireServer()
		end
	end, 30)
	readyButton.AnchorPoint = Vector2.new(1, 0.5)
	readyButton.Position = UDim2.fromScale(0.98, 0.5)
	readyButton.Size = UDim2.fromScale(0.23, 0.76)
	readyButton.Parent = bar

	local lastSeconds = 0
	RunService.PreRender:Connect(function()
		local isBreak = status:GetAttribute("Phase") == "Break" and not Attributes.isInLobby(player)
		if bar.Visible ~= isBreak then
			bar.Visible = isBreak
			ShopScreen.setBreak(isBreak)
			ShopScreen.setOpen(isBreak, "Upgrade")
			if isBreak then
				Ui.pop(barScale, 0.7)
			else
				Ui.clearSelected()
			end
		end
		if not isBreak then
			return
		end
		Ui.keepSelected(readyButton)
		Ui.setText(nextMap, `Next: {Maps.getTheme(status:GetAttribute("NextMap")).Name}`)

		local left = Attributes.getNumber(status, "BreakEndsAt") - Workspace:GetServerTimeNow()
		local seconds = math.max(0, math.ceil(left))
		local playing = Attributes.getNumber(status, "PlayingCount")
		local text = `Starts in {seconds}`
		if playing > 1 then
			text ..= `  ·  {Attributes.getNumber(status, "ReadyCount")} of {playing} ready`
		end
		Ui.setText(timer, text)
		local isLast = seconds <= LAST_SECONDS
		timer.TextColor3 = if isLast then Ui.RED else Ui.WHITE
		if isLast and seconds > 0 and seconds ~= lastSeconds then
			Sounds.play("Beep")
		end
		lastSeconds = seconds

		local isReady = player:GetAttribute("Ready") == true
		Ui.setText(readyButton, if isReady then "✓ Ready" else "Ready!")
		readyButton.BackgroundColor3 = if isReady then Ui.GREY else Ui.GREEN
	end)
end

return BreakScreen
