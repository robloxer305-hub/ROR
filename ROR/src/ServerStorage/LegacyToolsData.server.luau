local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local ToolFolder = ServerStorage:WaitForChild("Tools")
local SaveData = DataStoreService:GetDataStore("FINAL_TOOL_STORE_V5")

local sessionInventory = {}
local lastScan = {} -- Debounce table

--------------------------------------------------
-- SCAN TOOLS (WITH SAFETY)
--------------------------------------------------
local function getPlayerTools(player)
	-- Debounce check to prevent the (x56) spam in your logs
	if lastScan[player.UserId] and tick() - lastScan[player.UserId] < 1 then
		return sessionInventory[player.UserId] 
	end
	lastScan[player.UserId] = tick()

	local toolsFound = {}

	local function check(container)
		if not container then return end
		for _, item in ipairs(container:GetChildren()) do
			if item:IsA("Tool") and ToolFolder:FindFirstChild(item.Name) then
				table.insert(toolsFound, item.Name)
			end
		end
	end

	check(player:FindFirstChild("Backpack"))
	check(player.Character)

	-- SAFETY: If we found 0 tools but we know the player HAD tools, 
	-- don't overwrite with 0. They might just be in the middle of respawning.
	if #toolsFound == 0 and sessionInventory[player.UserId] and #sessionInventory[player.UserId] > 0 then
		print("⚠️ [SCAN] Prevented potential wipe for " .. player.Name .. " (Found 0, kept previous)")
		return sessionInventory[player.UserId]
	end

	return toolsFound
end

--------------------------------------------------
-- SAVE/LOAD
--------------------------------------------------
local function saveData(player)
	local userId = player.UserId
	local dataToSave = sessionInventory[userId]

	if not dataToSave or #dataToSave == 0 then 
		-- Final check: If they really have 0, we save 0, but usually we want to be careful
		print("ℹ️ [SAVE] Saving 0 items for " .. player.Name)
	end

	local success, err = pcall(function()
		SaveData:UpdateAsync(userId, function(oldData)
			return dataToSave
		end)
	end)

	if success then
		print("💾 [DATABASE] Saved " .. #dataToSave .. " items for " .. player.Name)
	else
		warn("❌ [DATABASE] Save Failed: " .. tostring(err))
	end
end

--------------------------------------------------
-- EVENTS
--------------------------------------------------

Players.PlayerAdded:Connect(function(player)
	-- LOAD
	local success, result = pcall(function()
		return SaveData:GetAsync(player.UserId)
	end)
	sessionInventory[player.UserId] = (success and result) or {}
	print("✅ [LOAD] " .. player.Name .. " has " .. #sessionInventory[player.UserId] .. " tools.")

	-- SPAWN
	player.CharacterAdded:Connect(function(character)
		local backpack = player:WaitForChild("Backpack")
		task.wait(0.5) -- Wait for character to fully exist

		for _, toolName in ipairs(sessionInventory[player.UserId]) do
			local t = ToolFolder:FindFirstChild(toolName)
			if t then t:Clone().Parent = backpack end
		end

		-- DEATH MONITOR
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			-- Capture tools RIGHT as they die, before they vanish
			local captured = getPlayerTools(player)
			sessionInventory[player.UserId] = captured
			print("💀 [DEATH] Cached " .. #captured .. " items.")
		end)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	local final = getPlayerTools(player)
	sessionInventory[player.UserId] = final
	saveData(player)
	sessionInventory[player.UserId] = nil
	lastScan[player.UserId] = nil
end)

game:BindToClose(function()
	if RunService:IsStudio() then task.wait(2) end
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			sessionInventory[player.UserId] = getPlayerTools(player)
			saveData(player)
		end)
	end
	task.wait(3)
end)