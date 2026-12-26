--!strict
-- The shop, the coin counter and the horn button. It only asks the server to buy or equip, and
-- shows whatever the server then writes on the player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BulldozerLook = require(Shared:WaitForChild("BulldozerLook"))
local Items = require(Shared:WaitForChild("Items"))
local Sounds = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sounds"))
local Ui = require(script.Parent:WaitForChild("Ui"))
local UpgradeCard = require(script.Parent:WaitForChild("UpgradeCard"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

type Tab = Items.Slot | "Upgrade"

local TAB_NAMES: { [Tab]: string } = {
	Upgrade = "Upgrades",
	Paint = "Paint",
	Blade = "Blades",
	Topper = "Toppers",
	Horn = "Horns",
	Trail = "Trails",
	Smash = "Smashes",
}
local TAB_COLOR = Ui.PANEL
local CARD_GAP = 10
local SMALLEST_CARD = 128 -- pixels wide, so prices stay readable on a phone

type Card = { item: Items.Item, button: TextButton, outline: UIStroke }

local player = Players.LocalPlayer

local ShopScreen = {}

local function getCoins(): number
	local coins = player:GetAttribute("Coins")
	return if type(coins) == "number" then coins else 0
end

local function owns(item: Items.Item): boolean
	local owned = player:GetAttribute("Owned")
	return item.Price == 0
		or (type(owned) == "string" and table.find(string.split(owned, ","), item.Id) ~= nil)
end

-- 12345 becomes 12,345
function ShopScreen.formatCoins(amount: number): string
	local text = tostring(math.floor(amount))
	local count
	repeat
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

-- Your own bulldozer wearing the item, from the side that shows it best.
local function addPreview(item: Items.Item, parent: Instance): boolean
	local mine: Model? = nil
	for _, model in (Workspace:FindFirstChild("Bulldozers") :: Instance):GetChildren() do
		if model:IsA("Model") and model:GetAttribute("OwnerId") == player.UserId then
			mine = model
		end
	end
	if not mine or not mine:FindFirstChild("Chassis") then
		return false
	end
	local copy = mine:Clone()
	for _, thing in copy:GetDescendants() do
		if not thing:IsA("BasePart") then
			thing:Destroy()
		end
	end
	copy:PivotTo(CFrame.identity)
	local color = copy:GetAttribute("SlotColor")
	BulldozerLook.dress(
		copy,
		if item.Slot == "Paint" then item else Items.getEquipped(player, "Paint"),
		if item.Slot == "Blade" then item else Items.getEquipped(player, "Blade"),
		if item.Slot == "Topper" then item else Items.getEquipped(player, "Topper"),
		if typeof(color) == "Color3" then color else Color3.fromRGB(245, 190, 40)
	)

	local view = Instance.new("ViewportFrame")
	view.Name = "Preview"
	view.Size = UDim2.fromScale(1, 0.56)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(170, 170, 180)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(-1, -2, 1)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	local eye = if item.Slot == "Topper"
		then CFrame.lookAt(Vector3.new(9, 11, 17), Vector3.new(0, 4.5, 2.5))
		elseif item.Slot == "Blade" then CFrame.lookAt(
			Vector3.new(7, 7, -23),
			Vector3.new(0, 2.6, -3)
		)
		else CFrame.lookAt(Vector3.new(16, 12, -17), Vector3.new(0, 2.6, -0.5))
	camera.CFrame = eye
	camera.Parent = view
	view.CurrentCamera = camera
	copy.Parent = view
	view.Parent = parent
	return true
end

-- Horns, trails and smash effects show a picture and their colours instead.
local function addPicture(item: Items.Item, parent: Instance)
	local icon = Ui.text("Icon", UDim2.fromScale(0.9, 0.38), UDim2.fromScale(0.5, 0.05), 60)
	icon.Text = item.Icon
	icon.Parent = parent
	if item.Slot == "Horn" then
		local listen = Ui.button("Listen", Ui.BLUE, function()
			Sounds.horn(item, nil)
		end, 18)
		listen.Text = "▶ Listen"
		listen.AnchorPoint = Vector2.new(0.5, 0)
		listen.Size = UDim2.fromScale(0.62, 0.15)
		listen.Position = UDim2.fromScale(0.5, 0.42)
		listen.Parent = parent
		return
	end
	local colors = item.Colors or {}
	for index, color in colors do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.SizeConstraint = Enum.SizeConstraint.RelativeYY
		dot.Size = UDim2.fromScale(0.1, 0.1)
		dot.Position = UDim2.fromScale(0.5 + (index - (#colors + 1) / 2) * 0.13, 0.5)
		dot.BackgroundColor3 = color
		Ui.corner(dot, UDim.new(0.5, 0))
		dot.Parent = parent
	end
end

local setOpen: (isOpen: boolean, tab: Tab?) -> ()
local setBreak: (isBreak: boolean) -> ()

-- Opens or shuts the shop, on this tab if one is given.
function ShopScreen.setOpen(isOpen: boolean, tab: Tab?)
	setOpen(isOpen, tab)
end

-- Makes room under the shop for the break's own buttons.
function ShopScreen.setBreak(isBreak: boolean)
	setBreak(isBreak)
end

function ShopScreen.start(gui: GuiObject)
	local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop") :: RemoteFunction
	local horn = ReplicatedStorage.Remotes:WaitForChild("Horn") :: RemoteEvent
	local cards: { Card } = {}
	local upgradeCards: { UpgradeCard.Card } = {}
	local openTab: Tab = "Upgrade"
	local isWaiting = false

	local panel = Ui.panel(
		"Shop",
		UDim2.fromScale(0.84, 0.9),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(940, 600)
	)
	panel.ZIndex = 10
	panel.Active = true -- so taps don't go through to the game
	panel.Visible = false
	panel.Parent = gui
	local panelScale = Ui.scale(panel)

	local title = Ui.text("Title", UDim2.fromScale(0.3, 0.11), UDim2.fromScale(0.04, 0.025), 40)
	title.AnchorPoint = Vector2.zero
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Ui.YELLOW
	title.Text = "Shop"
	title.Parent = panel

	local coinsInside =
		Ui.text("Coins", UDim2.fromScale(0.3, 0.09), UDim2.fromScale(0.87, 0.035), 32)
	coinsInside.AnchorPoint = Vector2.new(1, 0)
	coinsInside.TextXAlignment = Enum.TextXAlignment.Right
	coinsInside.Parent = panel

	local message =
		Ui.text("Message", UDim2.fromScale(0.34, 0.075), UDim2.fromScale(0.4, 0.043), 24)
	message.TextColor3 = Ui.GREEN
	message.Parent = panel

	local tabs = Instance.new("Frame")
	tabs.Name = "Tabs"
	tabs.AnchorPoint = Vector2.new(0.5, 0)
	tabs.Position = UDim2.fromScale(0.5, 0.15)
	tabs.Size = UDim2.fromScale(0.94, 0.12)
	tabs.BackgroundTransparency = 1
	tabs.Parent = panel
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.HorizontalFlex = Enum.UIFlexAlignment.Fill
	tabLayout.Padding = UDim.new(0.01, 0)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabs

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.AnchorPoint = Vector2.new(0.5, 0)
	list.Position = UDim2.fromScale(0.5, 0.3)
	list.Size = UDim2.fromScale(0.94, 0.67)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = panel
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 5)
	padding.PaddingBottom = UDim.new(0, 5)
	padding.PaddingLeft = UDim.new(0, 5)
	padding.PaddingRight = UDim.new(0, 14)
	padding.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.CellPadding = UDim2.fromOffset(CARD_GAP, CARD_GAP)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	-- As many cards across as fit comfortably.
	local function fitCards()
		local width = list.AbsoluteSize.X / math.max(panelScale.Scale, 0.01) - 20
		local isUpgrades = openTab == "Upgrade"
		local columns = if isUpgrades
			then #Upgrades.List
			else math.clamp(width // (SMALLEST_CARD + CARD_GAP), 2, 4)
		local cardWidth = math.floor((width - CARD_GAP * (columns - 1)) / columns)
		if cardWidth > 0 then
			-- Upgrades fill the whole space, so all of them show at once.
			local height = if isUpgrades
				then list.AbsoluteSize.Y / math.max(panelScale.Scale, 0.01) - 12
				else math.max(cardWidth * 0.95, 150)
			grid.CellSize = UDim2.fromOffset(cardWidth, math.floor(height))
		end
	end

	local function updateCards()
		Ui.setText(coinsInside, `💰 {ShopScreen.formatCoins(getCoins())}`)
		for _, card in upgradeCards do
			card.update(getCoins())
		end
		for _, card in cards do
			local item = card.item
			local isEquipped = Items.getEquipped(player, item.Slot) == item
			local text, color
			if isEquipped then
				text, color = "✓ Equipped", Ui.GREY
			elseif owns(item) then
				text, color = "Equip", Ui.BLUE
			else
				text = `💰 {ShopScreen.formatCoins(item.Price)}`
				color = if getCoins() >= item.Price then Ui.GREEN else Ui.GREY
			end
			Ui.setText(card.button, text)
			card.button.BackgroundColor3 = color
			card.outline.Transparency = if isEquipped then 0 else 1
		end
	end

	local function say(ok: boolean, text: string)
		message.Text = text
		message.TextColor3 = if ok then Ui.GREEN else Ui.RED
	end

	local function ask(action: string, id: string)
		if isWaiting then
			return
		end
		isWaiting = true
		-- A lost connection makes this fail, which must not lock the shop.
		local reached, ok, text = pcall(function()
			return request:InvokeServer(action, id)
		end)
		isWaiting = false
		if not reached then
			ok, text = false, "Couldn't reach the shop"
		end
		say(ok, text)
		Sounds.play(if not ok then "No" elseif action == "Equip" then "Equip" else "Buy")
	end

	local function press(item: Items.Item)
		if Items.getEquipped(player, item.Slot) ~= item then
			ask(if owns(item) then "Equip" else "Buy", item.Id)
		end
	end

	local function makeCard(item: Items.Item, order: number)
		local frame = Instance.new("Frame")
		frame.Name = item.Id
		frame.LayoutOrder = order
		frame.BackgroundColor3 = Ui.PANEL
		Ui.corner(frame, UDim.new(0, 14))
		local outline = Ui.outline(frame, 3, Ui.YELLOW)
		local is3D = item.Slot == "Paint" or item.Slot == "Blade" or item.Slot == "Topper"
		if not (is3D and addPreview(item, frame)) then
			addPicture(item, frame)
		end
		local name = Ui.text("Name", UDim2.fromScale(0.92, 0.14), UDim2.fromScale(0.5, 0.58), 22)
		name.Text = item.Name
		name.Parent = frame
		local button = Ui.button("Buy", Ui.GREEN, function()
			press(item)
		end, 24)
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Size = UDim2.fromScale(0.86, 0.22)
		button.Position = UDim2.fromScale(0.5, 0.96)
		button.Parent = frame
		frame.Parent = list
		table.insert(cards, { item = item, button = button, outline = outline })
	end

	local function clearCards()
		for _, card in cards do
			(card.button.Parent :: Instance):Destroy()
		end
		table.clear(cards)
		for _, card in upgradeCards do
			card.frame:Destroy()
		end
		table.clear(upgradeCards)
	end

	local tabButtons: { [Tab]: TextButton } = {}
	local function showTab(slot: Tab)
		openTab = slot
		clearCards()
		fitCards()
		if slot == "Upgrade" then
			for order, upgrade in Upgrades.List do
				local card = UpgradeCard.make(upgrade, order, ShopScreen.formatCoins, function()
					ask("Upgrade", upgrade.Id)
				end)
				card.frame.Parent = list
				table.insert(upgradeCards, card)
			end
		end
		for name, button in tabButtons do
			button.BackgroundColor3 = if name == slot then Ui.ORANGE else TAB_COLOR
		end
		for order, item in Items.List do
			if item.Slot == slot then
				makeCard(item, order)
			end
		end
		list.CanvasPosition = Vector2.zero
		updateCards()
	end
	local tabNames: { Tab } = { "Upgrade", table.unpack(Items.Slots :: { any }) }
	for order, slot in tabNames do
		local button = Ui.button(slot, TAB_COLOR, function()
			Sounds.play("Click")
			showTab(slot)
		end, 22)
		button.LayoutOrder = order
		button.Size = UDim2.fromScale(0.13, 1)
		button.Text = TAB_NAMES[slot]
		button.Parent = tabs
		tabButtons[slot] = button
	end

	local shopButton: TextButton, hornButton: TextButton

	function setBreak(isBreak: boolean)
		panel.Size = UDim2.fromScale(0.84, if isBreak then 0.76 else 0.9)
		panel.Position = UDim2.fromScale(0.5, if isBreak then 0.41 else 0.5)
		task.defer(fitCards)
	end

	function setOpen(isOpen: boolean, tab: Tab?)
		openTab = tab or openTab
		if panel.Visible == isOpen then
			if isOpen then
				showTab(openTab)
			end
			return
		end
		Sounds.play("Click")
		panel.Visible = isOpen
		shopButton.Visible = not isOpen
		hornButton.Visible = not isOpen
		if isOpen then
			say(true, if player:GetAttribute("IsTemporary") then "Saving is off right now" else "")
			showTab(openTab)
			Ui.pop(panelScale, 0.8)
		else
			-- Previews cost a little to draw, so don't keep them while the shop is shut.
			clearCards()
		end
	end
	local function toggle()
		if gui.Visible then -- not from the lobby
			setOpen(not panel.Visible)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(fitCards)
	end)

	local close = Ui.button("Close", Ui.RED, toggle, 30)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 10)
	close.Size = UDim2.fromScale(0.12, 0.12)
	close.SizeConstraint = Enum.SizeConstraint.RelativeYY
	close.Text = "X"
	close.Parent = panel

	-- Buttons at the side of the screen, clear of the Roblox menu, thumbstick and jump button.
	shopButton = Ui.sideButton("ShopButton", "🛒", Ui.ORANGE, toggle)
	shopButton.AnchorPoint = Vector2.new(0, 0.5)
	shopButton.Position = UDim2.new(0, 12, 0.32, 0)
	shopButton.Parent = gui
	local coins = Ui.text("Coins", UDim2.fromScale(1.7, 0.42), UDim2.fromScale(0, 1.08), 26)
	coins.AnchorPoint = Vector2.zero
	coins.TextXAlignment = Enum.TextXAlignment.Left
	Ui.outline(coins, 2.5)
	coins.Parent = shopButton
	local coinsScale = Ui.scale(coins)

	-- A green badge while there is an upgrade you can afford.
	local badge = Ui.text("Badge", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, -0.18), 24)
	badge.Text = "⬆"
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = Ui.GREEN
	badge.ZIndex = 3
	Ui.corner(badge, UDim.new(0.5, 0))
	badge.Parent = shopButton
	local badgeScale = Ui.scale(badge)

	hornButton = Ui.sideButton("HornButton", "📣", Ui.BLUE, function()
		horn:FireServer()
	end)
	hornButton.AnchorPoint = Vector2.new(1, 0.5)
	hornButton.Position = UDim2.new(1, -12, 0.36, 0)
	hornButton.Parent = gui

	local function bind(name: string, keys: { Enum.KeyCode }, onPress: () -> ())
		local action = Instance.new("InputAction")
		action.Name = name
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = action
		end
		action.Pressed:Connect(function()
			-- Not while someone is typing in the chat
			if not UserInputService:GetFocusedTextBox() then
				onPress()
			end
		end)
		return action
	end
	local context = Instance.new("InputContext")
	context.Name = "GameButtons"
	bind("Shop", { Enum.KeyCode.B, Enum.KeyCode.ButtonY }, toggle).Parent = context
	bind("Horn", { Enum.KeyCode.H, Enum.KeyCode.ButtonX }, function()
		horn:FireServer()
	end).Parent =
		context
	context.Parent = ReplicatedStorage

	local function showCoins()
		if Ui.setText(coins, `💰 {ShopScreen.formatCoins(getCoins())}`) then
			Ui.pop(coinsScale, 1.35)
		end
		local canUpgrade = UpgradeCard.canAffordAny(getCoins())
		if badge.Visible ~= canUpgrade then
			badge.Visible = canUpgrade
			Ui.pop(badgeScale, 1.8)
		end
	end
	player.AttributeChanged:Connect(function(name)
		if name == "Coins" or string.find(name, "^Upgrade") then
			showCoins()
		end
		if panel.Visible and not string.find(name, "^Earned") then
			updateCards()
		end
	end)
	showCoins()
end

return ShopScreen
