-- SERVICES --
local CS = game:GetService("CollectionService")

-- OTHER VARIABLES --
-- OTHER VARIABLES --
local player = game.Players.LocalPlayer

-- FUNCTIONS --
local function setupCharacter(char)
	local hrp = char:WaitForChild("HumanoidRootPart")
	local humanoid = char:WaitForChild("Humanoid")

	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)

	local head = char:WaitForChild("Head")
	if head and head:IsA("BasePart") and head:IsA("Part") then
		head.Shape = Enum.PartType.Ball
		head.Size = Vector3.new(1,1,1)
	end
end

player.CharacterAdded:Connect(setupCharacter)
if player.Character then
	setupCharacter(player.Character)
end

CS:GetInstanceAddedSignal("Ragdoll"):Connect(function(v)
	if v == player.Character then
		local humanoid = v:FindFirstChild("Humanoid")
		local hrp = v:FindFirstChild("HumanoidRootPart")

		if humanoid and hrp then
			humanoid:ChangeState(Enum.HumanoidStateType.Physics)
			hrp:ApplyAngularImpulse(Vector3.new(90, 0, 0))
		end
	end
end)

CS:GetInstanceRemovedSignal("Ragdoll"):Connect(function(v)
	if v == player.Character then
		local humanoid = v:FindFirstChild("Humanoid")
		if humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end)