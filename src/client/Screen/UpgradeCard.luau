--!strict
-- One upgrade in the shop: what it does, its level, and the button to buy the next one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Upgrades"))
local Ui = require(script.Parent:WaitForChild("Ui"))

local player = Players.LocalPlayer

export type Card = { frame: Frame, update: (coins: number) -> () }

local UpgradeCard = {}

-- Whether any upgrade can be bought right now.
function UpgradeCard.canAffordAny(coins: number): boolean
	for _, upgrade in Upgrades.List do
		local price = upgrade.Prices[Upgrades.getLevel(player, upgrade.Id) + 1]
		if price and coins >= price then
			return true
		end
	end
	return false
end

function UpgradeCard.make(
	upgrade: Upgrades.Upgrade,
	order: number,
	formatCoins: (amount: number) -> string,
	onPress: () -> ()
): Card
	local frame = Instance.new("Frame")
	frame.Name = upgrade.Id
	frame.LayoutOrder = order
	frame.BackgroundColor3 = Ui.PANEL
	Ui.corner(frame, UDim.new(0, 14))

	local icon = Ui.text("Icon", UDim2.fromScale(0.5, 0.24), UDim2.fromScale(0.5, 0.04), 60)
	icon.Text = upgrade.Icon
	icon.Parent = frame
	local name = Ui.text("Name", UDim2.fromScale(0.92, 0.12), UDim2.fromScale(0.5, 0.29), 30)
	name.Text = upgrade.Name
	name.TextColor3 = Ui.YELLOW
	name.Parent = frame
	local about = Ui.text("About", UDim2.fromScale(0.9, 0.09), UDim2.fromScale(0.5, 0.41), 20)
	about.Text = upgrade.About
	about.Parent = frame

	-- One dot per level, filled in as you buy them.
	local dots = Instance.new("Frame")
	dots.Name = "Dots"
	dots.AnchorPoint = Vector2.new(0.5, 0)
	dots.Position = UDim2.fromScale(0.5, 0.53)
	dots.Size = UDim2.fromScale(0.86, 0.045)
	dots.BackgroundTransparency = 1
	dots.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalFlex = Enum.UIFlexAlignment.Fill
	layout.Padding = UDim.new(0.02, 0)
	layout.Parent = dots
	local levels: { Frame } = {}
	for index = 1, #upgrade.Prices do
		local dot = Instance.new("Frame")
		dot.Name = tostring(index)
		dot.Size = UDim2.fromScale(0.08, 1)
		dot.BorderSizePixel = 0
		Ui.corner(dot, UDim.new(0.5, 0))
		dot.Parent = dots
		levels[index] = dot
	end

	local change = Ui.text("Change", UDim2.fromScale(0.94, 0.15), UDim2.fromScale(0.5, 0.6), 20)
	change.TextWrapped = true
	change.Parent = frame
	local button = Ui.button("Buy", Ui.GREEN, onPress, 26)
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Size = UDim2.fromScale(0.86, 0.18)
	button.Position = UDim2.fromScale(0.5, 0.96)
	button.Parent = frame

	return {
		frame = frame,
		update = function(coins)
			local level = Upgrades.getLevel(player, upgrade.Id)
			local price = upgrade.Prices[level + 1]
			for index, dot in levels do
				dot.BackgroundColor3 = if index <= level then Ui.GREEN else Ui.DARK
			end
			if price then
				local now, after = upgrade.Describe(level), upgrade.Describe(level + 1)
				Ui.setText(change, `Now: {now}\nNext: {after}`)
				Ui.setText(button, `💰 {formatCoins(price)}`)
				button.BackgroundColor3 = if coins >= price then Ui.GREEN else Ui.GREY
			else
				Ui.setText(change, upgrade.Describe(level))
				Ui.setText(button, "Best!")
				button.BackgroundColor3 = Ui.GREY
			end
		end,
	}
end

return UpgradeCard
