--!strict
-- Adds everything that makes a building look nice: windows, frames, trim, doors and signs.
-- The server only makes the plain blocks. Details are added on this device, one building at a
-- time and only when you get close, which keeps the game light for phones and for the network.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingKinds = require(Shared:WaitForChild("BuildingKinds"))
local Maps = require(Shared:WaitForChild("Maps"))
local MapView = require(script.Parent:WaitForChild("MapView"))

local DETAIL_DISTANCE = 1200 -- studs from the camera: every building that is standing
local LIT_SHARE = 0.68 -- share of windows with the light on at night
local LIT =
	{ Color3.fromRGB(238, 170, 84), Color3.fromRGB(230, 146, 66), Color3.fromRGB(242, 192, 116) }
local SOFT_LIT = Color3.fromRGB(186, 132, 76)
local UNLIT = Color3.fromRGB(52, 62, 96)
local WHITE = Color3.fromRGB(255, 250, 238)
local BLACK = Color3.new(0, 0, 0)
local LEAF = Color3.fromRGB(95, 165, 80)
local FLOWERS = {
	Color3.fromRGB(245, 90, 110),
	Color3.fromRGB(255, 205, 80),
	Color3.fromRGB(190, 120, 235),
}

type Add = BuildingKinds.AddDetail

-- Buildings that still need details.
local waiting: { [Model]: boolean } = {}

local BuildingView = {}

local function makeAdd(random: Random, isDark: boolean): Add
	return function(block, name, size, offset, color)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Size = size
		part.Color = color
		if name == "Window" then
			if not isDark then
				part.Reflectance = 0.12
			elseif random:NextNumber() < LIT_SHARE then
				part.Material = Enum.Material.Neon
				local lit = LIT[random:NextInteger(1, #LIT)]
				-- Big panes would dazzle, so they glow more softly.
				part.Color = if size.X > 5 then SOFT_LIT else lit
			else
				part.Color = UNLIT
			end
		end
		part.CFrame = block.CFrame * offset
		part.Parent = block
		return part
	end
end

-- A frame, a sill and sometimes a flower box round every window.
local function dressWindows(block: BasePart, add: Add, random: Random, hasFlowers: boolean)
	for _, window in block:GetChildren() do
		if window.Name ~= "Window" or not window:IsA("BasePart") then
			continue
		end
		local spot = block.CFrame:ToObjectSpace(window.CFrame)
		local size = window.Size
		-- Windows are flat in either X or Z. Everything else goes round that.
		local isSide = size.X < size.Z
		local width = if isSide then size.Z else size.X
		local out = if isSide then math.sign(spot.X) else math.sign(spot.Z)
		local function put(
			name: string,
			w: number,
			h: number,
			d: number,
			y: number,
			push: number,
			color: Color3
		)
			local partSize = if isSide then Vector3.new(d, h, w) else Vector3.new(w, h, d)
			local move = if isSide
				then Vector3.new(push * out, y, 0)
				else Vector3.new(0, y, push * out)
			add(block, name, partSize, spot + move, color)
		end
		put("Frame", width + 0.7, size.Y + 0.7, 0.3, 0, -0.08, WHITE)
		put("Sill", width + 1.1, 0.35, 0.8, -size.Y / 2 - 0.35, 0.25, WHITE)
		if hasFlowers and random:NextNumber() < 0.4 then
			put("FlowerBox", width + 0.6, 0.6, 0.8, -size.Y / 2 + 0.05, 0.4, LEAF)
			put(
				"Flowers",
				width,
				0.4,
				0.6,
				-size.Y / 2 + 0.5,
				0.4,
				FLOWERS[random:NextInteger(1, 3)]
			)
		elseif width > 1.8 and width < 4 then
			put("Bar", 0.22, size.Y, 0.2, 0, 0.14, WHITE)
		end
	end
end

-- Bands between floors, a darker foot, corner posts and windows round the sides.
local function dressWalls(kind: BuildingKinds.Kind, blocks: BuildingKinds.Blocks, add: Add)
	for index, layer in kind.Layers do
		local isWall = not layer.Shape and not layer.Spacing and layer.Size.Y >= 6.5
		if not isWall or layer.Size.Z < 5 then
			continue
		end
		local columns = blocks[index]
		for columnIndex, column in columns do
			local isEnd = columnIndex == 1 or columnIndex == #columns
			local side = if columnIndex == 1 then -1 else 1
			for rowIndex, block in column do
				local size = layer.Size
				local light, dark = block.Color:Lerp(WHITE, 0.55), block.Color:Lerp(BLACK, 0.35)
				if rowIndex == 1 or rowIndex == #column then
					local out = if rowIndex == 1 then -1 else 1
					local face = out * (size.Z / 2 + 0.12)
					add(
						block,
						"Band",
						Vector3.new(size.X, 0.55, 0.5),
						CFrame.new(0, size.Y / 2 - 0.27, face),
						light
					)
					if index == 1 then
						add(
							block,
							"Foot",
							Vector3.new(size.X, 1, 0.4),
							CFrame.new(0, -size.Y / 2 + 0.5, face),
							dark
						)
					end
					if isEnd then
						local corner = CFrame.new(side * size.X / 2, 0, out * size.Z / 2)
						add(block, "Corner", Vector3.new(0.9, size.Y, 0.9), corner, light)
					end
				end
				if isEnd and kind.SideWindows then
					local spot = CFrame.new(side * size.X / 2, 0.3, 0)
					add(
						block,
						"Window",
						Vector3.new(0.3, math.min(3.6, size.Y - 3.4), 2.6),
						spot,
						BuildingKinds.GLASS
					)
				end
			end
		end
	end
end

-- Returns false if some of its blocks haven't arrived yet.
local function decorate(model: Model): boolean
	local kindName, pick = model:GetAttribute("Kind"), model:GetAttribute("Style")
	if type(kindName) ~= "string" or type(pick) ~= "number" then
		return true
	end
	local kind = BuildingKinds.get(kindName)
	local status = ReplicatedStorage:FindFirstChild("Round")
	local isDark = Maps.get(status and status:GetAttribute("Map")).Time ~= "Day"
	local random = Random.new(pick)
	local add = makeAdd(random, isDark)

	-- Blocks are named by where they are: layer, column and row.
	local blocks: BuildingKinds.Blocks = {}
	for layerIndex, layer in kind.Layers do
		blocks[layerIndex] = {}
		for column = 1, layer.Columns do
			blocks[layerIndex][column] = {}
			for row = 1, layer.Rows do
				local block = model:FindFirstChild(`{layerIndex}_{column}_{row}`)
				if not block or not block:IsA("BasePart") then
					return false
				end
				blocks[layerIndex][column][row] = block
			end
		end
	end

	local style = kind.Styles[(pick - 1) % #kind.Styles + 1]
	local words = kind.Words or { "" }
	if kind.Decorate then
		kind.Decorate(blocks, style, add, words[(pick - 1) % #words + 1])
	end
	dressWalls(kind, blocks, add)
	for _, layer in blocks do
		for _, column in layer do
			for _, block in column do
				if not kind.PlainWindows then
					dressWindows(block, add, random, kind.HasFlowers == true)
				end
				-- Something may have been smashed before you got here.
				if block.Transparency == 1 then
					for _, detail in block:GetDescendants() do
						if detail:IsA("BasePart") then
							detail.Transparency = 1
						elseif detail:IsA("SurfaceGui") then
							detail.Enabled = false
						end
					end
				end
			end
		end
	end
	return true
end

function BuildingView.start()
	local folder = Workspace:WaitForChild("Buildings")
	local function add(model: Instance)
		if model:IsA("Model") then
			waiting[model] = true
		end
	end
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(model)
		waiting[model :: Model] = nil
	end)
	for _, model in folder:GetChildren() do
		add(model)
	end

	-- At most one building per frame, nearest first.
	RunService.Heartbeat:Connect(function()
		local camera = Workspace.CurrentCamera
		if not camera or not next(waiting) then
			return
		end
		local best: Model? = nil
		local bestDistance = DETAIL_DISTANCE
		local eye = MapView.getViewpoint(camera)
		for model in waiting do
			local distance = (model:GetPivot().Position - eye).Magnitude
			if distance < bestDistance then
				best, bestDistance = model, distance
			end
		end
		if best then
			if decorate(best) then
				waiting[best] = nil
			end
		end
	end)
end

return BuildingView
