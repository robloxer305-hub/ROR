local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local CharacterModule = require(ReplicatedStorage.Modules.Character)

local Initialized = {}
setmetatable(Initialized, {__mode = "k"})

local function setupCharacter(model)
	if not model:IsA("Model") then return end
	if Initialized[model] then return end

	local humanoid = model:WaitForChild("Humanoid", 5)
	local rootPart = model:WaitForChild("HumanoidRootPart", 5)

	if not humanoid or not rootPart then return end

	Initialized[model] = true
	CharacterModule.Create(model)

	-- Handle NPC Death (Grip)
	if not Players:GetPlayerFromCharacter(model) then
		humanoid.Died:Connect(function()
			-- Destroy the NPC after a short delay to allow for death/grip animations
			Debris:AddItem(model, 5)
		end)
	end
end

-- Players
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(setupCharacter)
	player.CharacterRemoving:Connect(function(character)
		Initialized[character] = nil
	end)
end)

-- Existing NPCs
for _, model in ipairs(workspace:GetDescendants()) do
	if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
		if not Players:GetPlayerFromCharacter(model) then
			task.spawn(setupCharacter, model)
		end
	end
end

-- New NPCs
workspace.DescendantAdded:Connect(function(obj)
	if obj:IsA("Humanoid") then
		local model = obj.Parent
		if model and not Players:GetPlayerFromCharacter(model) then
			task.spawn(setupCharacter, model)
		end
	end
end)
