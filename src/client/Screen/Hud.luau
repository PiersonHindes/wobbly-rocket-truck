--!strict
-- The on-screen display during a round: hearts, how far the truck has got, the countdown, tips,
-- warnings and the result card. It only shows what the server says, through attributes on the
-- "Round" folder, the truck and the player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Particles = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Particles"))
local Maps = require(Shared:WaitForChild("Maps"))
local Road = require(Shared:WaitForChild("Road"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))
local TruckPath = require(Shared:WaitForChild("TruckPath"))
local Trucks = require(Shared:WaitForChild("Trucks"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local GO_SECONDS = 1
local WARNING_DISTANCE = 80 -- studs from the truck's middle to yours
local WARNING_GAP = 0.7 -- seconds between warning beeps
local TIP_SECONDS = 14
local TIP_DISTANCE = 90 -- the driving tip goes away once you have driven this far
local JOIN_TIP_SECONDS = 6
local RESULT_DELAY = 1.6 -- lets everyone see the finish, or the BOOM, before the card covers it
local COUNT_UP_SECONDS = 1.2
local HURT = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Where the coins came from, in the order they are shown.
local EARNINGS = {
	{ Key = "Smash", Label = "Your smashing" },
	{ Key = "Distance", Label = "How far it got" },
	{ Key = "Team", Label = "Team work" },
	{ Key = "Win", Label = "The truck made it" },
	{ Key = "Hearts", Label = "Hearts left" },
}

local player = Players.LocalPlayer

local Hud = {}

local function buildTop(gui: GuiObject)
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

	local hearts = Ui.text("Hearts", UDim2.fromScale(1, 0.55), UDim2.fromScale(0.5, 0), 48)
	hearts.Parent = top

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromScale(0.5, 0.8)
	track.Size = UDim2.fromScale(0.9, 0.18)
	track.BackgroundColor3 = Ui.DARK
	track.BackgroundTransparency = 0.25
	track.Parent = top
	Ui.corner(track, UDim.new(0.5, 0))
	Ui.outline(track, 2, Ui.WHITE).Transparency = 0.6

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Ui.ORANGE
	fill.BorderSizePixel = 0
	fill.Parent = track
	Ui.corner(fill, UDim.new(0.5, 0))

	local function addMarker(name: string, icon: string, position: number, order: number): TextLabel
		local size, spot = UDim2.fromScale(0.1, 2.2), UDim2.fromScale(position, 0.5)
		local marker = Ui.text(name, size, spot, 32)
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.Text = icon
		marker.ZIndex = order
		marker.Parent = track
		return marker
	end
	addMarker("Finish", "🏁", 1, 2)
	local you = addMarker("You", "🚜", 0, 3)
	local truck = addMarker("Truck", "🚀", 0, 4)
	-- How far the truck has ever got with you: the mark to beat.
	local best = addMarker("Best", "🚩", 0, 1)
	best.Visible = false
	return hearts, fill, you, truck, best
end

local function buildCard(gui: GuiObject)
	local card = Ui.panel(
		"Result",
		UDim2.fromScale(0.5, 0.7),
		UDim2.fromScale(0.5, 0.52),
		Vector2.new(540, 430)
	)
	card.ZIndex = 5
	card.Visible = false
	card.Parent = gui

	local title = Ui.text("Title", UDim2.fromScale(0.9, 0.2), UDim2.fromScale(0.5, 0.04), 72)
	title.Parent = card
	local mine = Ui.text("Mine", UDim2.fromScale(0.9, 0.09), UDim2.fromScale(0.5, 0.25), 28)
	mine.Parent = card

	local amounts: { [string]: TextLabel } = {}
	for index, earning in EARNINGS do
		local y = 0.35 + (index - 1) * 0.072
		local label =
			Ui.text(earning.Key, UDim2.fromScale(0.52, 0.066), UDim2.fromScale(0.1, y), 24)
		label.AnchorPoint = Vector2.zero
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = earning.Label
		label.Parent = card
		local amount = Ui.text("Amount", UDim2.fromScale(0.25, 0.066), UDim2.fromScale(0.9, y), 24)
		amount.AnchorPoint = Vector2.new(1, 0)
		amount.TextXAlignment = Enum.TextXAlignment.Right
		amount.TextColor3 = Ui.YELLOW
		amount.Parent = card
		amounts[earning.Key] = amount
	end
	local total = Ui.text("Total", UDim2.fromScale(0.9, 0.13), UDim2.fromScale(0.5, 0.71), 44)
	total.TextColor3 = Ui.YELLOW
	total.Parent = card
	local best = Ui.text("Best", UDim2.fromScale(0.9, 0.08), UDim2.fromScale(0.5, 0.87), 22)
	best.TextColor3 = Ui.ORANGE
	best.Parent = card
	return card, title, mine, amounts, total, best
end

local function build(gui: GuiObject)
	-- Red round the whole screen for a moment when the truck is hurt.
	local hurt = Instance.new("Frame")
	hurt.Name = "Hurt"
	hurt.Size = UDim2.fromScale(1, 1)
	hurt.BackgroundColor3 = Ui.RED
	hurt.BackgroundTransparency = 1
	hurt.BorderSizePixel = 0
	hurt.Parent = gui

	local hearts, fill, you, truck, bestMarker = buildTop(gui)

	local message = Ui.text("Message", UDim2.fromScale(0.6, 0.09), UDim2.fromScale(0.5, 0.19), 46)
	Ui.outline(message, 3)
	message.Parent = gui
	local detail = Ui.text("Detail", UDim2.fromScale(0.6, 0.055), UDim2.fromScale(0.5, 0.285), 26)
	Ui.outline(detail, 2.5)
	detail.Parent = gui
	local count = Ui.text("Count", UDim2.fromScale(0.4, 0.13), UDim2.fromScale(0.5, 0.345), 100)
	Ui.outline(count, 3)
	count.Parent = gui

	local warning = Ui.text("Warning", UDim2.fromScale(0.44, 0.08), UDim2.fromScale(0.5, 0.72), 40)
	warning.TextColor3 = Ui.YELLOW
	Ui.outline(warning, 3)
	warning.Text = "⚠ Truck right behind you!"
	warning.Visible = false
	warning.Parent = gui

	local tip = Ui.panel(
		"Tip",
		UDim2.fromScale(0.46, 0.17),
		UDim2.fromScale(0.5, 0.86),
		Vector2.new(560, 110)
	)
	tip.Visible = false
	tip.Parent = gui
	local tipTitle = Ui.text("Title", UDim2.fromScale(0.92, 0.42), UDim2.fromScale(0.5, 0.08), 30)
	tipTitle.TextColor3 = Ui.YELLOW
	tipTitle.Parent = tip
	local tipText = Ui.text("Text", UDim2.fromScale(0.92, 0.34), UDim2.fromScale(0.5, 0.54), 22)
	tipText.Parent = tip

	local card, title, mine, amounts, total, best = buildCard(gui)
	return {
		hurt = hurt,
		hearts = hearts,
		heartsScale = Ui.scale(hearts),
		fill = fill,
		you = you,
		truck = truck,
		bestMarker = bestMarker,
		message = message,
		messageScale = Ui.scale(message),
		detail = detail,
		count = count,
		countScale = Ui.scale(count),
		warning = warning,
		tip = tip,
		tipScale = Ui.scale(tip),
		tipTitle = tipTitle,
		tipText = tipText,
		card = card,
		cardScale = Ui.scale(card),
		title = title,
		mine = mine,
		amounts = amounts,
		total = total,
		totalScale = Ui.scale(total),
		best = best,
	}
end

local function getSmashed(): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local smashed = leaderstats and leaderstats:FindFirstChild("Smashed")
	return if smashed and smashed:IsA("IntValue") then smashed.Value else 0
end

-- Your coins and upgrades arrive together.
local function isStillLoading(): boolean
	return player:GetAttribute("Coins") == nil
end

local function getDrivingTip(): string
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "Slide your left thumb to drive"
	elseif input == Enum.PreferredInput.Gamepad then
		return "Use the left stick to drive"
	end
	return "Drive with W A S D or the arrow keys"
end

-- Two players can share a display name, so check who it really was.
local function nameCulprit(truck: Instance?, name: string): string
	return if truck and truck:GetAttribute("CulpritId") == player.UserId then "You" else name
end

-- getChassis returns the bulldozer you are driving, or nil.
function Hud.start(gui: GuiObject, getChassis: () -> BasePart?)
	local ui = build(gui)
	local status = ReplicatedStorage:WaitForChild("Round")

	-- What was showing last frame, to notice the moment something changes.
	local lastTruck: Instance? = nil
	local lastHearts = 0
	local lastWarning = 0
	local resultAt = 0
	local resultFrom: number? = nil
	local hurtUntil = 0

	-- The driving tip only shows in your first race.
	local tipStartedAt: number? = nil
	local tipFrom: Vector3? = nil
	local isTipDone = false
	local joinTipUntil = 0
	local function onModeChanged()
		local truck = Workspace:FindFirstChild("Truck")
		local isRacing = status:GetAttribute("Phase") == "Playing" and truck ~= nil
		if not Attributes.isInLobby(player) and isRacing then
			if TruckPath.getCountdown(truck :: Instance) == 0 then
				joinTipUntil = os.clock() + JOIN_TIP_SECONDS
			end
		end
	end
	player:GetAttributeChangedSignal("Mode"):Connect(onModeChanged)
	onModeChanged()

	local function onHeartLost(left: number, truck: Instance?)
		local culprit = truck and truck:GetAttribute("Culprit")
		hurtUntil = os.clock() + 1.4
		ui.hurt.BackgroundTransparency = 0.45
		TweenService:Create(ui.hurt, HURT, { BackgroundTransparency = 1 }):Play()
		if type(culprit) == "string" then
			Ui.setText(ui.message, `{nameCulprit(truck, culprit)} flattened a Puppy Hotel!`)
			Sounds.play("Mistake")
		else
			Ui.setText(ui.message, if left == 1 then "Last heart!" else "Ouch! Heart lost")
			Sounds.play("HeartLost")
		end
		ui.message.TextColor3 = Ui.RED
		Ui.pop(ui.messageScale, 1.5)
		Particles.shake(0.75)
	end

	local function showTruck(truck: Instance?)
		local hearts = if truck then Attributes.getNumber(truck, "Hearts") else 0
		if truck ~= lastTruck then
			lastTruck, lastHearts = truck, hearts
			hurtUntil = 0
		elseif hearts < lastHearts then
			lastHearts = hearts
			if hearts > 0 then
				onHeartLost(hearts, truck)
			end
		end
		local most = if truck then Trucks.get(truck:GetAttribute("Kind")).Hearts else 0
		if
			Ui.setText(ui.hearts, string.rep("❤️", hearts) .. string.rep("🖤", most - hearts))
		then
			Ui.pop(ui.heartsScale, 1.5)
		end
		local length = if truck then TruckPath.getLength(truck) else 1
		local progress = if truck then TruckPath.getDistance(truck) / length else 0
		ui.fill.Size = UDim2.fromScale(progress, 1)
		ui.truck.Position = UDim2.fromScale(progress, 0.5)

		local best = Attributes.getNumber(player, `Best{status:GetAttribute("Mode")}`)
		ui.bestMarker.Visible = best > 0 and best < 100
		ui.bestMarker.Position = UDim2.fromScale(best / 100, 0.2)

		local chassis = getChassis()
		ui.you.Visible = chassis ~= nil and truck ~= nil
		if chassis and truck then
			local map = Maps.get(truck:GetAttribute("Map"))
			local along = Road.getNearest(map, chassis.Position) - map.StartAt
			ui.you.Position = UDim2.fromScale(math.clamp(along / length, 0, 1), 0.5)
		end
	end

	local function showWarning(phase: unknown, truck: Instance?)
		local isClose = false
		local chassis = getChassis()
		if phase == "Playing" and truck and chassis and TruckPath.getCountdown(truck) == 0 then
			local map = Maps.get(truck:GetAttribute("Map"))
			local mine = Road.getNearest(map, chassis.Position)
			local gap = mine - (map.StartAt + TruckPath.getDistance(truck))
			isClose = gap > 0 and gap < WARNING_DISTANCE
		end
		ui.warning.Visible = isClose
		if isClose then
			ui.warning.TextTransparency = 0.25 + math.sin(os.clock() * 12) * 0.25
			if os.clock() - lastWarning > WARNING_GAP then
				lastWarning = os.clock()
				Sounds.play("Warning")
			end
		end
	end

	local function showMessages(phase: unknown, truck: Instance?)
		if os.clock() < hurtUntil and phase == "Playing" then
			Ui.setText(ui.detail, "")
			Ui.setText(ui.count, "")
			return
		end
		local message, detail, count = "", "", ""
		if phase == "Waiting" then
			if isStillLoading() then
				message = "Loading your upgrades..."
				detail = "This can take a few minutes if your last game ended badly"
			elseif not getChassis() then
				message = "Get in your bulldozer to start"
			end
		elseif phase == "Playing" and truck then
			local countdown = TruckPath.getCountdown(truck)
			if countdown > 0 then
				local kind = Trucks.get(truck:GetAttribute("Kind"))
				message = `Here comes the {kind.Name}!`
				local players = Maps.get(truck:GetAttribute("Map")).Players
				detail = if players > 1
					then `{kind.Tagline}  Tougher for {players} players!`
					else kind.Tagline
				count = tostring(math.ceil(countdown))
			elseif TruckPath.getDistance(truck) < TruckPath.getSpeed(truck) * GO_SECONDS then
				count = "GO!"
			end
		end
		ui.message.TextColor3 = Ui.WHITE
		if Ui.setText(ui.message, message) and message ~= "" then
			Ui.pop(ui.messageScale, 1.3)
		end
		Ui.setText(ui.detail, detail)
		if Ui.setText(ui.count, count) and count ~= "" then
			ui.count.TextColor3 = if count == "GO!" then Ui.GREEN else Ui.WHITE
			Ui.pop(ui.countScale, 1.6)
			Sounds.play(if count == "GO!" then "Go" else "Beep")
		end
	end

	local function showTip(phase: unknown)
		local title, text = "", ""
		local chassis = getChassis()
		if os.clock() < joinTipUntil then
			title = "A race is already on!"
			text = "Smash the buildings ahead of the truck"
		elseif phase == "Playing" and chassis and isStillLoading() then
			title = "Loading your upgrades..."
			text = "You're driving without them until then"
		elseif phase == "Playing" and chassis and not isTipDone then
			tipStartedAt = tipStartedAt or os.clock()
			local from = tipFrom or chassis.Position
			tipFrom = from
			local isOld = os.clock() - (tipStartedAt or 0) > TIP_SECONDS
			if isOld or (chassis.Position - from).Magnitude > TIP_DISTANCE then
				isTipDone = true
			else
				title = getDrivingTip()
				text = "Smash the road clear, but never the pink Puppy Hotels!"
			end
		end
		local isShowing = title ~= ""
		if ui.tip.Visible ~= isShowing then
			ui.tip.Visible = isShowing
			Ui.pop(ui.tipScale, 0.6)
		end
		if isShowing then
			Ui.setText(ui.tipTitle, title)
			Ui.setText(ui.tipText, text)
		end
	end

	local function openResult()
		resultAt = os.clock()
		local won = status:GetAttribute("Won") == true
		ui.title.Text = if won then "Made it!" else "BOOM!"
		ui.title.TextColor3 = if won then Ui.GREEN else Ui.RED
		local reached = Attributes.getNumber(status, "Reached")
		ui.mine.Text = if won
			then `You smashed {getSmashed()} blocks`
			else `The truck got {reached}% of the way`
		-- Only worth saying when there is someone to compare with.
		local name = status:GetAttribute("BestName")
		ui.best.Text = if #Players:GetPlayers() > 1 and name ~= ""
			then `Top smasher: {name} with {Attributes.getNumber(status, "BestScore")}`
			elseif player:GetAttribute("IsNewBest") then "⭐ Your furthest yet!"
			elseif won then ""
			else `Your best: {Attributes.getNumber(player, `Best{status:GetAttribute("Mode")}`)}%`
		-- Say so if a Puppy Hotel cost the last heart. Nothing else on screen would explain it.
		local truck = Workspace:FindFirstChild("Truck")
		local culprit = truck and truck:GetAttribute("Culprit")
		if not won and type(culprit) == "string" then
			ui.best.Text = `{nameCulprit(truck, culprit)} flattened a Puppy Hotel!`
		end
		Ui.pop(ui.cardScale, 0.5)
	end

	local function showResult(phase: unknown)
		if phase ~= "Result" then
			resultFrom = nil
		elseif not resultFrom then
			resultFrom = os.clock()
		end
		local isResult = resultFrom ~= nil and os.clock() - resultFrom > RESULT_DELAY
		if ui.card.Visible ~= isResult then
			ui.card.Visible = isResult
			if isResult then
				openResult()
			end
		end
		if not isResult then
			return
		end
		for key, label in ui.amounts do
			Ui.setText(label, `+{Attributes.getNumber(player, `Earned{key}`)}`)
		end
		-- Count up to the total, then finish with a jingle.
		local share = math.clamp((os.clock() - resultAt) / COUNT_UP_SECONDS, 0, 1)
		local total = Attributes.getNumber(player, "EarnedTotal")
		local isLast = share == 1
		if Ui.setText(ui.total, `💰 +{math.floor(total * share)}`) and isLast and total > 0 then
			Ui.pop(ui.totalScale, 1.3)
			Sounds.play("Coin")
		end
	end

	RunService.PreRender:Connect(function()
		if Attributes.isInLobby(player) then
			return
		end
		local phase = status:GetAttribute("Phase")
		local truck = Workspace:FindFirstChild("Truck")
		showTruck(truck)
		showMessages(phase, truck)
		showWarning(phase, truck)
		showTip(phase)
		showResult(phase)
	end)
end

return Hud
