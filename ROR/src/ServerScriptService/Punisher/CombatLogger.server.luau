local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

-- Standard DataStore for player currency/stats
local GripsDataStore = DataStoreService:GetDataStore("PlayerData")

-- Combat log punishment settings
-- This script works with leaderstats.Grips.Value
local COMBAT_LOG_GRIP_PENALTY = 1

-- Track player data
local playerGrips = {}

-- Load player's Grip data when they join
Players.PlayerAdded:Connect(function(player)
	local success, grips = pcall(function()
		return GripsDataStore:GetAsync(tostring(player.UserId))
	end)

	if success then
		playerGrips[player.UserId] = grips or 0
	else
		warn("[CombatLogPunishment] Failed to load Grips for", player.Name)
		playerGrips[player.UserId] = 0
	end
end)

-- Handle player leaving
Players.PlayerRemoving:Connect(function(player)
	local character = player.Character

	-- Check if player is in combat
	local inCombat = false
	if character then
		inCombat = character:GetAttribute("InCombat") == true
	end

	-- If player is in combat and has Grips > 0, apply penalty
	if inCombat then
		local currentGrips = playerGrips[player.UserId] or 0

		if currentGrips > 0 then
			local newGrips = currentGrips - COMBAT_LOG_GRIP_PENALTY

			-- Ensure Grips don't go negative
			if newGrips < 0 then
				newGrips = 0
			end

			-- Save the updated Grips to DataStore
			local success, errorMsg = pcall(function()
				GripsDataStore:SetAsync(tostring(player.UserId), newGrips)
			end)

			if success then
				print(string.format("[CombatLogPunishment] %s combat logged! Grips: %d -> %d", 
					player.Name, currentGrips, newGrips))
			else
				warn(string.format("[CombatLogPunishment] Failed to save penalty for %s: %s", 
					player.Name, tostring(errorMsg)))
			end
		else
			print(string.format("[CombatLogPunishment] %s combat logged but has 0 Grips. No penalty applied.", 
				player.Name))
		end
	end

	-- Clean up stored data
	playerGrips[player.UserId] = nil
end)

-- Optional: Listen for Grip changes during gameplay to keep track updated
-- This ensures we have the most recent Grip count when player leaves
-- You can connect this to your existing Grip system events
local function updatePlayerGrips(player, newGripValue)
	if player and playerGrips[player.UserId] then
		playerGrips[player.UserId] = newGripValue
	end
end

-- Export function if you want to manually update Grips from other scripts
return {
	UpdateGrips = updatePlayerGrips
}
