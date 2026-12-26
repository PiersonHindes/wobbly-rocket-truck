--!strict
-- The on-screen display: hearts, how far the truck has got, countdown and result.
-- It only shows what the server says (attributes on the "Round" folder and the truck).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local TruckPath = require(Shared:WaitForChild("TruckPath"))

local POP = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local GO_SECONDS = 1

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(30, 32, 40)
local ORANGE = Color3.fromRGB(255, 150, 50)
local GREEN = Color3.fromRGB(110, 220, 120)
local RED = Color3.fromRGB(255, 95, 80)

local player = Players.LocalPlayer

local Hud = {}

local function makeText(name: string, size: UDim2, position: UDim2, maxSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = ""
	label.TextColor3 = WHITE
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	return label
end

local function addOutline(label: TextLabel)
	local stroke = Instance.new("UIStroke")
	stroke.Color = DARK
	stroke.Thickness = 3
	stroke.Parent = label
end

local function addCorner(frame: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = frame
end

local function addScale(object: GuiObject): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = object
	return scale
end

local function pop(scale: UIScale, from: number)
	scale.Scale = from
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
end

local function setText(label: TextLabel, text: string): boolean
	if label.Text == text then
		return false
	end
	label.Text = text
	return true
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	-- Use the very top of the screen, but stay clear of a phone's notch.
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets

	local top = Instance.new("Frame")
	top.Name = "Top"
	top.AnchorPoint = Vector2.new(0.5, 0)
	top.Position = UDim2.fromScale(0.5, 0.02)
	top.Size = UDim2.fromScale(0.4, 0.15)
	top.BackgroundTransparency = 1
	top.Parent = gui
	local topLimit = Instance.new("UISizeConstraint")
	topLimit.MaxSize = Vector2.new(520, 110)
	topLimit.Parent = top

	local hearts = makeText("Hearts", UDim2.fromScale(1, 0.55), UDim2.fromScale(0.5, 0), 48)
	hearts.Parent = top

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromScale(0.5, 0.8)
	track.Size = UDim2.fromScale(0.9, 0.18)
	track.BackgroundColor3 = DARK
	track.BackgroundTransparency = 0.25
	track.Parent = top
	addCorner(track, UDim.new(0.5, 0))

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = ORANGE
	fill.BorderSizePixel = 0
	fill.Parent = track
	addCorner(fill, UDim.new(0.5, 0))

	local flag = makeText("Finish", UDim2.fromScale(0.1, 2.2), UDim2.fromScale(1, 0.5), 32)
	flag.AnchorPoint = Vector2.new(0.5, 0.5)
	flag.Text = "🏁"
	flag.Parent = track

	local marker = makeText("Truck", UDim2.fromScale(0.1, 2.2), UDim2.fromScale(0, 0.5), 32)
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Text = "🚀"
	marker.ZIndex = 2
	marker.Parent = track

	local message = makeText("Message", UDim2.fromScale(0.7, 0.08), UDim2.fromScale(0.5, 0.18), 40)
	addOutline(message)
	message.Parent = gui

	local count = makeText("Count", UDim2.fromScale(0.4, 0.18), UDim2.fromScale(0.5, 0.26), 120)
	addOutline(count)
	count.Parent = gui

	local card = Instance.new("Frame")
	card.Name = "Result"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.45)
	card.Size = UDim2.fromScale(0.5, 0.46)
	card.BackgroundColor3 = DARK
	card.BackgroundTransparency = 0.15
	card.Visible = false
	card.Parent = gui
	addCorner(card, UDim.new(0.08, 0))
	local cardLimit = Instance.new("UISizeConstraint")
	cardLimit.MaxSize = Vector2.new(560, 340)
	cardLimit.Parent = card

	local title = makeText("Title", UDim2.fromScale(0.9, 0.32), UDim2.fromScale(0.5, 0.07), 80)
	title.Parent = card
	local mine = makeText("Mine", UDim2.fromScale(0.9, 0.15), UDim2.fromScale(0.5, 0.43), 34)
	mine.Parent = card
	local best = makeText("Best", UDim2.fromScale(0.9, 0.13), UDim2.fromScale(0.5, 0.6), 28)
	best.TextColor3 = ORANGE
	best.Parent = card
	local nextRound = makeText("Next", UDim2.fromScale(0.9, 0.12), UDim2.fromScale(0.5, 0.8), 26)
	nextRound.TextTransparency = 0.25
	nextRound.Parent = card

	gui.Parent = player:WaitForChild("PlayerGui")
	return {
		hearts = hearts,
		heartsScale = addScale(hearts),
		fill = fill,
		marker = marker,
		message = message,
		count = count,
		countScale = addScale(count),
		card = card,
		cardScale = addScale(card),
		title = title,
		mine = mine,
		best = best,
		nextRound = nextRound,
	}
end

local function getMySmashed(): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local smashed = leaderstats and leaderstats:FindFirstChild("Smashed")
	return if smashed and smashed:IsA("IntValue") then smashed.Value else 0
end

function Hud.start()
	local ui = build()
	local status = ReplicatedStorage:WaitForChild("Round")

	local function showProgress(truck: Instance?)
		local hearts = truck and truck:GetAttribute("Hearts")
		local full = if type(hearts) == "number" then hearts else Config.Truck.Hearts
		local text = string.rep("❤️", full) .. string.rep("🖤", Config.Truck.Hearts - full)
		if setText(ui.hearts, text) then
			pop(ui.heartsScale, 1.5)
		end
		local progress = if truck then TruckPath.getDistance(truck) / TruckPath.LENGTH else 0
		ui.fill.Size = UDim2.fromScale(progress, 1)
		ui.marker.Position = UDim2.fromScale(progress, 0.5)
	end

	local function showCountdown(phase: unknown, truck: Instance?)
		local message, count = "", ""
		if phase == "Waiting" then
			message = "Get in your bulldozer to start"
		elseif phase == "Playing" and truck then
			local countdown = TruckPath.getCountdown(truck)
			if countdown > 0 then
				message = "Clear the road! The truck leaves in"
				count = tostring(math.ceil(countdown))
			elseif TruckPath.getDistance(truck) < Config.Truck.Speed * GO_SECONDS then
				count = "GO!"
			end
		end
		setText(ui.message, message)
		if setText(ui.count, count) and count ~= "" then
			pop(ui.countScale, 1.6)
		end
	end

	local function showResult(phase: unknown)
		local isResult = phase == "Result"
		if isResult then
			local won = status:GetAttribute("Won") == true
			setText(ui.title, if won then "Made it!" else "BOOM!")
			ui.title.TextColor3 = if won then GREEN else RED
			setText(ui.mine, `You smashed {getMySmashed()} blocks`)

			-- Only worth saying when there is someone to compare with.
			local best = ""
			if #Players:GetPlayers() > 1 and status:GetAttribute("BestName") ~= "" then
				local name, score =
					status:GetAttribute("BestName"), status:GetAttribute("BestScore")
				best = `Top smasher: {name} with {score}`
			end
			setText(ui.best, best)

			local nextAt = status:GetAttribute("NextRoundAt")
			local left = if type(nextAt) == "number"
				then nextAt - Workspace:GetServerTimeNow()
				else 0
			setText(ui.nextRound, `Next round in {math.max(0, math.ceil(left))}`)
		end
		if ui.card.Visible ~= isResult then
			ui.card.Visible = isResult
			if isResult then
				pop(ui.cardScale, 0.5)
			end
		end
	end

	RunService.PreRender:Connect(function()
		local phase = status:GetAttribute("Phase")
		local truck = Workspace:FindFirstChild("Truck")
		showProgress(truck)
		showCountdown(phase, truck)
		showResult(phase)
	end)
end

return Hud
