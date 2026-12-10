-- ServerOptimizer.lua
-- Place in ServerScriptService
if script.Parent.Name:lower():match("disabled") then
	return
end

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

-- SETTINGS
local STREAMING_ENABLED = true -- Highly recommended for big maps
local STREAM_RADIUS = 1024

if STREAMING_ENABLED then
	Workspace.StreamingEnabled = true
	Workspace.StreamingTargetRadius = STREAM_RADIUS
	Workspace.StreamingMinRadius = 256
end

-- 1. Input Lag Fix (Network Ownership)
-- This makes moving your character feel instant, 0 delay.
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		char.ChildAdded:Connect(function(child)
			if child:IsA("BasePart") then
				-- Give player total control over their physics
				child:SetNetworkOwner(player)
			end
		end)

		-- Wait for full load then do a final pass
		task.wait(1)
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and not part.Anchored then
				part:SetNetworkOwner(player)
			end
		end
	end)
end)

print(":: Server Optimization Active ::")