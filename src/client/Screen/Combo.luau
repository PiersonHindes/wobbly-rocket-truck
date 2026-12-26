--!strict
-- Counts the blocks you smash without stopping. Just for fun: it never changes your coins.
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent:WaitForChild("Ui"))

local LASTS_SECONDS = 2.4 -- smash something else within this long to keep it going
local FIRST_SHOWN = 6
local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local WORDS = {
	{ at = 220, word = "UNSTOPPABLE!", color = Color3.fromRGB(255, 110, 220) },
	{ at = 130, word = "DEMOLISHED!", color = Color3.fromRGB(255, 95, 80) },
	{ at = 70, word = "WRECKED!", color = Color3.fromRGB(255, 160, 60) },
	{ at = 30, word = "SMASH!", color = Color3.fromRGB(255, 214, 80) },
	{ at = 0, word = "Crunch!", color = Color3.new(1, 1, 1) },
}

local count = 0
local lastAt = 0
local label: TextLabel? = nil
local scale: UIScale? = nil
local isShowing = false

local Combo = {}

-- Adds one smashed block. Returns how long the run is.
function Combo.add(): number
	count = if os.clock() - lastAt > LASTS_SECONDS then 1 else count + 1
	lastAt = os.clock()
	if label and scale and count >= FIRST_SHOWN then
		local tier = WORDS[#WORDS]
		for _, option in WORDS do
			if count >= option.at then
				tier = option
				break
			end
		end
		local isNew = not isShowing or not string.find(label.Text, tier.word, 1, true)
		label.Text = `{tier.word}\nx{count}`
		label.TextColor3 = tier.color
		label.TextTransparency = 0
		label.Visible = true
		isShowing = true
		Ui.pop(scale, if isNew then 1.6 else 1.12)
	end
	return count
end

function Combo.start(gui: ScreenGui)
	local created = Ui.text("Combo", UDim2.fromScale(0.24, 0.17), UDim2.fromScale(0.74, 0.4), 44)
	created.Rotation = 6
	created.Visible = false
	Ui.outline(created, 3)
	created.Parent = gui
	label, scale = created, Ui.scale(created)

	task.spawn(function()
		while true do
			task.wait(0.2)
			if isShowing and os.clock() - lastAt > LASTS_SECONDS then
				isShowing = false
				local tween = TweenService:Create(created, FADE, { TextTransparency = 1 })
				tween:Play()
				tween.Completed:Wait()
				if not isShowing then
					created.Visible = false
				end
			end
		end
	end)
end

return Combo
