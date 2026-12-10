local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local CharacterState = {}

function CharacterState.getHumanoid(character: Instance?): Humanoid?
	if not character or not character:IsA("Model") then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

function CharacterState.isKnocked(character: Instance?): boolean
	if not character or not character:IsA("Model") then
		return false
	end

	if character:GetAttribute("Knocked") == true
		or character:GetAttribute("BeingCarried") == true
		or character:GetAttribute("Stun") ~= nil
			and typeof(character:GetAttribute("Stun")) == "number"
			and character:GetAttribute("Stun") > 0
	then
		return true
	end

	if CollectionService:HasTag(character, "Ragdolled")
		or CollectionService:HasTag(character, "Knocked")
		or CollectionService:HasTag(character, "KnockedImmunity")
	then
		return true
	end

	local humanoid = CharacterState.getHumanoid(character)
	return humanoid ~= nil
		and (humanoid.WalkSpeed == 0 and humanoid.JumpPower == 0
			or humanoid.PlatformStand == true)
end

function CharacterState.isBlocking(character: Instance?): boolean
	if not character or not character:IsA("Model") then
		return false
	end

	local player = Players:GetPlayerFromCharacter(character)
	local blocking = player and player:FindFirstChild("isBlocking")
		or character:FindFirstChild("isBlocking")

	return blocking ~= nil
		and blocking:IsA("BoolValue")
		and blocking.Value
end

function CharacterState.canDash(character: Instance?): boolean
	if not character or not character:IsA("Model") then
		return false
	end
	if character:FindFirstChild("Disabled") then
		return false
	end
	if character:GetAttribute("AbilityBusy") == true
		or CharacterState.isKnocked(character)
		or CharacterState.isBlocking(character)
	then
		return false
	end
	return true
end

return table.freeze(CharacterState)
