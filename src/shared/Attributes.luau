--!strict
-- Reads attributes safely, because one can be missing for a moment while things load.
local Attributes = {}

function Attributes.getNumber(instance: Instance, name: string, default: number?): number
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else default or 0
end

return Attributes
