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

	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		return
	end

	-- Wait for Humanoid (works for both Players and NPCs)
	humanoid = char:WaitForChild("Humanoid", 10)
	if not humanoid then return end

	-- Basic R6 check - wait for required body parts
	local torso = char:WaitForChild("Torso", 10)
	local rootPart = char:WaitForChild("HumanoidRootPart", 10)
	if not torso or not rootPart then return end

	-- Wait for all R6 body parts to ensure proper setup
	local requiredParts = {"Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}
	for _, partName in ipairs(requiredParts) do
		if not char:WaitForChild(partName, 10) then
			warn("RagdollR6: Missing body part", partName, "for", char.Name)
			return
		end
	end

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

	-- Debug confirmation (optional, can be removed)
	local isPlayer = game.Players:GetPlayerFromCharacter(char)
	if isPlayer then
		print("[RagdollR6] Setup complete for Player:", char.Name)
	else
		print("[RagdollR6] Setup complete for NPC:", char.Name)
	end
end

-- Player Support
game.Players.PlayerAdded:Connect(function(player)
	if player.Character then
		task.spawn(function()
			setupRagdoll(player.Character)
		end)
	end
	player.CharacterAdded:Connect(function(char)
		task.spawn(function()
			setupRagdoll(char)
		end)
	end)
end)

-- Setup for existing players
for _, player in ipairs(game.Players:GetPlayers()) do
	if player.Character then
		task.spawn(function()
			setupRagdoll(player.Character)
		end)
	end
	player.CharacterAdded:Connect(function(char)
		task.spawn(function()
			setupRagdoll(char)
		end)
	end)
end

-- NPC Support - Setup for all existing humanoids in workspace
local function setupExistingNPCs()
	for _, descendant in pairs(workspace:GetDescendants()) do
		if descendant:IsA("Humanoid") and descendant.Parent then
			local char = descendant.Parent
			-- Only setup if it's not a player character
			if not game.Players:GetPlayerFromCharacter(char) then
				task.spawn(function()
					setupRagdoll(char)
				end)
			end
		end
	end
end

-- Run initial setup
task.spawn(setupExistingNPCs)

-- NPC Support - Listen for new humanoids being added
workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("Humanoid") and descendant.Parent then
		-- Small delay to ensure the model is fully loaded
		task.wait(0.1)
		local char = descendant.Parent
		-- Only setup if it's not a player character
		if char and not game.Players:GetPlayerFromCharacter(char) then
			task.spawn(function()
				setupRagdoll(char)
			end)
		end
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
