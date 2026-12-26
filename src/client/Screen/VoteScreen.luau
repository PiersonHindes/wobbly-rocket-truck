--!strict
-- Three cards to pick the next map from. It shows the counts the server sends, and tells the
-- server which card you pressed; the server decides whether the vote counts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Maps = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Maps"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local CHOICES = 3

type Card = {
	button: TextButton,
	name: TextLabel,
	tagline: TextLabel,
	votes: TextLabel,
	outline: UIStroke,
	scale: UIScale,
}

local VoteScreen = {}

function VoteScreen.start(gui: ScreenGui)
	local status = ReplicatedStorage:WaitForChild("Round")
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Vote") :: RemoteEvent
	local picked: number? = nil

	local panel = Ui.panel(
		"Vote",
		UDim2.fromScale(0.72, 0.62),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(820, 380)
	)
	panel.Visible = false
	panel.Parent = gui
	local panelScale = Ui.scale(panel)

	local title = Ui.text("Title", UDim2.fromScale(0.9, 0.16), UDim2.fromScale(0.5, 0.04), 44)
	title.Text = "Where next?"
	title.TextColor3 = Ui.YELLOW
	title.Parent = panel

	local cards: { Card } = {}
	for index = 1, CHOICES do
		local button = Ui.button(`Choice{index}`, Ui.GREY, function()
			picked = index
			remote:FireServer(index)
			Sounds.play("Vote")
		end)
		local padding = button:FindFirstChildOfClass("UIPadding")
		if padding then
			padding:Destroy() -- the card lays out its own text
		end
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Size = UDim2.fromScale(0.3, 0.62)
		button.Position = UDim2.fromScale(0.5 + (index - 2) * 0.32, 0.22)
		button.Parent = panel
		local name = Ui.text("Name", UDim2.fromScale(0.9, 0.24), UDim2.fromScale(0.5, 0.08), 32)
		Ui.outline(name, 2)
		name.Parent = button
		local tagline =
			Ui.text("Tagline", UDim2.fromScale(0.86, 0.32), UDim2.fromScale(0.5, 0.36), 20)
		tagline.TextWrapped = true
		tagline.Parent = button
		local votes = Ui.text("Votes", UDim2.fromScale(0.9, 0.22), UDim2.fromScale(0.5, 0.72), 30)
		Ui.outline(votes, 2)
		votes.Parent = button
		cards[index] = {
			button = button,
			name = name,
			tagline = tagline,
			votes = votes,
			outline = Ui.outline(button, 0, Ui.WHITE),
			scale = Ui.scale(votes),
		}
	end

	local timer = Ui.text("Timer", UDim2.fromScale(0.9, 0.09), UDim2.fromScale(0.5, 0.88), 24)
	timer.Parent = panel

	local function updateCards()
		for index, card in cards do
			local id = status:GetAttribute(`Choice{index}`)
			card.button.Visible = Maps.exists(id)
			local map = Maps.getTheme(id)
			card.button.BackgroundColor3 = map.CardColor
			Ui.setText(card.name, map.Name)
			Ui.setText(card.tagline, map.Tagline)
			local count = status:GetAttribute(`Votes{index}`)
			local votes = if type(count) == "number" then count else 0
			local text = if votes == 1 then "1 vote" else `{votes} votes`
			if Ui.setText(card.votes, text) then
				Ui.pop(card.scale, 1.4)
			end
			card.outline.Thickness = if picked == index then 5 else 0
		end
	end

	RunService.PreRender:Connect(function()
		local isOpen = status:GetAttribute("Phase") == "Vote"
		if panel.Visible ~= isOpen then
			panel.Visible = isOpen
			picked = nil
			if isOpen then
				Ui.pop(panelScale, 0.6)
			end
		end
		if not isOpen then
			return
		end
		updateCards()
		local endsAt = status:GetAttribute("VoteEndsAt")
		local left = if type(endsAt) == "number" then endsAt - Workspace:GetServerTimeNow() else 0
		local seconds = math.max(0, math.ceil(left))
		local prompt = if picked then "Waiting for everyone" else "Tap a map to vote"
		Ui.setText(timer, `{prompt}  ·  {seconds}`)
	end)
end

return VoteScreen
