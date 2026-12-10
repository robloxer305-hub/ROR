local RigGuards = {}

function RigGuards.isR6(character: Instance?): boolean
	if not character or not character:IsA("Model") then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil
		and humanoid.RigType == Enum.HumanoidRigType.R6
end

function RigGuards.isR15(character: Instance?): boolean
	if not character or not character:IsA("Model") then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil
		and humanoid.RigType == Enum.HumanoidRigType.R15
end

return table.freeze(RigGuards)
