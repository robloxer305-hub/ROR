-- SERVICES --
local CS = game:GetService("CollectionService")
local StarterPlayer = game:GetService("StarterPlayer")

-- MODULES --
local ragdollBuilder = require(script.RagdollBuilder)

-- MISC VARIABLES --
local ragdollParts = script.RagdollParts

script.RagdollClient.Parent = StarterPlayer.StarterPlayerScripts

local function setupRagdoll(char)
	if char:FindFirstChild("RagdollConstraintsAdded") then return end

	-- Basic R6 check
	if not char:WaitForChild("Torso", 10) or not char:WaitForChild("HumanoidRootPart", 10) then return end

	local clones = {}
	for i, v in pairs(ragdollParts:GetChildren()) do
		clones[v.Name] = v:Clone()
	end

	for i, v in pairs(clones) do
		if v:IsA("Attachment") then
			if char:FindFirstChild(v:GetAttribute("Parent")) then
				v.Parent = char[v:GetAttribute("Parent")]
			end
		elseif v:IsA("BallSocketConstraint") then
			v.Parent = char.Torso
			v.Attachment0 = clones[v:GetAttribute("0")]
			v.Attachment1 = clones[v:GetAttribute("1")]
		else
			v.Part0 = char.HumanoidRootPart
			v.Part1 = char.Torso
			v.Parent = char.HumanoidRootPart
		end
	end

	local marker = Instance.new("BoolValue")
	marker.Name = "RagdollConstraintsAdded"
	marker.Parent = char
end

game.Players.PlayerAdded:Connect(function(player)
	if player.Character then
		setupRagdoll(player.Character)
	end
	player.CharacterAdded:Connect(setupRagdoll)
end)

-- NPC Support
for _, descendant in pairs(workspace:GetDescendants()) do
	if descendant:IsA("Model") and descendant:FindFirstChild("Humanoid") then
		setupRagdoll(descendant)
	end
end

workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("Model") and descendant:FindFirstChild("Humanoid") then
		setupRagdoll(descendant)
	end
end)

CS:GetInstanceAddedSignal("Ragdoll"):Connect(function(v)
	if v:IsA("Model") then
		ragdollBuilder:Ragdoll(v)
	end
end)

CS:GetInstanceRemovedSignal("Ragdoll"):Connect(function(v)
	if v:IsA("Model") then
		ragdollBuilder:Unragdoll(v)
	end
end)
