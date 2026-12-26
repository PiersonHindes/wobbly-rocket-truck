--!strict
-- The space a bulldozer smashes. The driver's device uses it to break blocks instantly,
-- and the server uses the same space to decide what really broke.
local Workspace = game:GetService("Workspace")

local SIZE = Vector3.new(10.5, 4.8, 12.7)
local CENTER = CFrame.new(0, 2.6, -1.1)

local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include

local SmashZone = {}

SmashZone.BLOCK_TAG = "SmashBlock"

-- bulldozerPivot is on the ground, facing forwards. Reach widens the zone on every side, and
-- ahead (if given) stretches it only at the front.
function SmashZone.getBlocks(bulldozerPivot: CFrame, reach: number, ahead: number?): { BasePart }
	local buildings = Workspace:FindFirstChild("Buildings")
	if not buildings then
		return {}
	end
	params.FilterDescendantsInstances = { buildings }
	local extra = ahead or 0
	local size = SIZE + Vector3.new(reach * 2, 0, reach * 2 + extra)
	local center = bulldozerPivot * CENTER * CFrame.new(0, 0, -extra / 2)
	return Workspace:GetPartBoundsInBox(center, size, params)
end

-- A building can reach a player's device before its blocks do. This waits until every block is
-- here, so the building can be measured. Returns false if it was cleared away first.
function SmashZone.waitForBlocks(building: Model): boolean
	while building.Parent do
		local count = 0
		for _, child in building:GetChildren() do
			if child:IsA("BasePart") then
				count += 1
			end
		end
		local wanted = building:GetAttribute("BlockCount")
		if type(wanted) == "number" and count >= wanted then
			return true
		end
		task.wait(0.1)
	end
	return false
end

-- Used by both sides so a broken block looks the same on each.
function SmashZone.setBlockVisible(block: BasePart, visible: boolean)
	block.Transparency = if visible then 0 else 1
	block.CanCollide = visible
	block.CanQuery = visible
	for _, detail in block:GetDescendants() do
		if detail:IsA("BasePart") then
			detail.Transparency = if visible then 0 else 1
		elseif detail:IsA("SurfaceGui") then
			detail.Enabled = visible
		end
	end
end

return SmashZone
