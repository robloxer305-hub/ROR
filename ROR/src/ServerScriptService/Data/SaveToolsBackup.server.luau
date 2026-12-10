-- Backup-only script. This entry point is intentionally never run.
-- The active permanent save implementation is Data/SaveTools.server.luau.
if script.Name:lower():match("backup") or script.Parent.Name:lower():match("backup") then
	return
end

local ServerScriptService = game:GetService("ServerScriptService")
local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

local profileStore = ProfileService.GetProfileStore(
	"SAVED_TOOLS",
	{
		Version = 1,
		Styles = { "Combat" },
		Others = {},
	}
)

local RunService = game:GetService("RunService")

local DATASTORE_MAX_RETRIES = 6
local DATASTORE_RETRY_DELAY_SECONDS = 1

local toolsFolder = game.ServerStorage.ToolsData
local stylesFolder = toolsFolder:WaitForChild("Styles")
local othersFolder = toolsFolder:WaitForChild("Others")

local equippedToolValueName = "EQUIPPED_TOOL"
local TOOLS_SCHEMA_VERSION = 1

local sessionData = {} -- Cache loaded data here so we only load once per session. Also tracks live session inventory.
local profiles = {}
local loadingProfiles = {}

local useMockStore
local function getStore()
	if useMockStore == nil then
		if RunService:IsStudio() then
			local ok, isLive = pcall(function()
				return ProfileService.IsLive()
			end)
			useMockStore = not (ok and isLive == true)
		else
			useMockStore = false
		end
	end
	return useMockStore and profileStore.Mock or profileStore
end

local function dedupeNameList(list)
	local out = {}
	local seen = {}
	for _, name in ipairs(list) do
		if type(name) == "string" and not seen[name] then
			seen[name] = true
			table.insert(out, name)
		end
	end
	return out
end

local function getToolCategory(toolName)
	if stylesFolder:FindFirstChild(toolName) then
		return "Styles"
	elseif othersFolder:FindFirstChild(toolName) then
		return "Others"
	end
	return nil
end

local function getToolContainers(player)
	local containers = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		table.insert(containers, backpack)
	end
	local character = player.Character
	if character then
		table.insert(containers, character)
	end
	return containers
end

local function playerHasToolNamed(player, toolName)
	for _, container in ipairs(getToolContainers(player)) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and child.Name == toolName then
				return true
			end
		end
	end
	return false
end

local function getInventoryToolName(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		local tool = backpack:FindFirstChildOfClass("Tool")
		if tool then
			return tool.Name
		end
	end
	local character = player.Character
	if character then
		local tool = character:FindFirstChildOfClass("Tool")
		if tool then
			return tool.Name
		end
	end
	return nil
end

local function clearAllToolsExcept(player, keepToolName)
	for _, container in ipairs(getToolContainers(player)) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then
				if keepToolName == nil or child.Name ~= keepToolName then
					child:Destroy()
				end
			end
		end
	end
end

local function equipToolIfPossible(player, toolName)
	if not toolName then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local tool = backpack:FindFirstChild(toolName)
	if tool and tool:IsA("Tool") then
		humanoid:EquipTool(tool)
	end
end

local function enforceUniqueTools(player)
	-- Prefer equipped style if possible
	local preferredStyle = nil
	local equippedValue = player:FindFirstChild(equippedToolValueName)
	if equippedValue and equippedValue.Value ~= "" and getToolCategory(equippedValue.Value) == "Styles" then
		preferredStyle = equippedValue.Value
	end

	-- Collect all style tools
	local styleTools = {}
	for _, container in ipairs(getToolContainers(player)) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and getToolCategory(child.Name) == "Styles" then
				table.insert(styleTools, child)
			end
		end
	end

	-- Enforce for styles: keep preferred or last one
	if #styleTools > 1 then
		local keepTool = nil
		if preferredStyle then
			for _, t in ipairs(styleTools) do
				if t.Name == preferredStyle then
					keepTool = t
					break
				end
			end
		end
		if not keepTool then
			keepTool = styleTools[#styleTools] -- Keep the last one if no preferred
		end
		for _, t in ipairs(styleTools) do
			if t ~= keepTool then
				t:Destroy()
			end
		end
	end

	-- Collect others by name
	local othersByName = {}
	for _, container in ipairs(getToolContainers(player)) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and getToolCategory(child.Name) == "Others" then
				local name = child.Name
				othersByName[name] = othersByName[name] or {}
				table.insert(othersByName[name], child)
			end
		end
	end

	-- Enforce for others: no duplicates, keep last if any
	for _, list in pairs(othersByName) do
		if #list > 1 then
			local keepTool = list[#list]
			for i = 1, #list - 1 do
				list[i]:Destroy()
			end
		end
	end
end

local function snapshotTools(player)
	local styles = {}
	local others = {}
	local seenStyles = {}
	local seenOthers = {}

	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") then
				local category = getToolCategory(child.Name)
				if category == "Styles" and not seenStyles[child.Name] then
					seenStyles[child.Name] = true
					table.insert(styles, child.Name)
				elseif category == "Others" and not seenOthers[child.Name] then
					seenOthers[child.Name] = true
					table.insert(others, child.Name)
				end
			end
		end
	end

	local character = player.Character
	if character then
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") then
				local category = getToolCategory(child.Name)
				if category == "Styles" and not seenStyles[child.Name] then
					seenStyles[child.Name] = true
					table.insert(styles, child.Name)
				elseif category == "Others" and not seenOthers[child.Name] then
					seenOthers[child.Name] = true
					table.insert(others, child.Name)
				end
			end
		end
	end

	local equippedToolValue = player:FindFirstChild(equippedToolValueName)
	if equippedToolValue and equippedToolValue.Value ~= "" then
		local category = getToolCategory(equippedToolValue.Value)
		if category == "Styles" and not seenStyles[equippedToolValue.Value] then
			seenStyles[equippedToolValue.Value] = true
			table.insert(styles, equippedToolValue.Value)
		elseif category == "Others" and not seenOthers[equippedToolValue.Value] then
			seenOthers[equippedToolValue.Value] = true
			table.insert(others, equippedToolValue.Value)
		end
	end

	return {
		Styles = styles,
		Others = others
	}
end

local function updateToolCache(player)
	local userId = player.UserId
	enforceUniqueTools(player)
	local snapshot = snapshotTools(player)
	-- Only update the session data if we see a non-empty inventory.
	-- This protects against "wiping" the cache during respawn windows (when snapshot is empty).
	if #snapshot.Styles > 0 or #snapshot.Others > 0 then
		sessionData[userId] = snapshot
	end
end

local function attachToolCacheListeners(player)
	local function attachBackpackListeners(backpack)
		backpack.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				enforceUniqueTools(player)
				updateToolCache(player)
			end
		end)
		backpack.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then
				if child.Parent ~= nil then
					updateToolCache(player)
				end
			end
		end)
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		attachBackpackListeners(backpack)
	else
		player.ChildAdded:Connect(function(child)
			if child:IsA("Backpack") then
				attachBackpackListeners(child)
				updateToolCache(player)
			end
		end)
	end

	player.CharacterAdded:Connect(function(character)
		enforceUniqueTools(player)
		updateToolCache(player)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			-- Removed Died connect to updateToolCache
		end
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				enforceUniqueTools(player)
				updateToolCache(player)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then
				if child.Parent ~= nil then
					updateToolCache(player)
				end
			end
		end)
	end)
end

-- Constructs a key for the given user
function constructDataStoreKey(userId)
	return "u*" .. tostring(userId) .. "*v*" .. tostring(TOOLS_SCHEMA_VERSION)
end

-- Retrieves data from the DataStore, retrying on failure. Loads once per join.
function loadData(player)
	local userId = player.UserId

	-- Return cached data if available
	if sessionData[userId] then
		return sessionData[userId]
	end

	while loadingProfiles[userId] do
		task.wait()
		if sessionData[userId] then
			return sessionData[userId]
		end
		if profiles[userId] and profiles[userId].Data and type(profiles[userId].Data.Tools) == "table" then
			return profiles[userId].Data.Tools
		end
	end

	local dataStoreKey = constructDataStoreKey(userId)
	local profile = profiles[userId]
	if not profile then
		loadingProfiles[userId] = true
		local store = getStore()
		for attempt = 1, DATASTORE_MAX_RETRIES do
			local ok, loaded = pcall(function()
				return store:LoadProfileAsync(dataStoreKey, "ForceLoad")
			end)
			if ok and loaded then
				profile = loaded
				break
			end
			if not ok then
				warn("Error loading tools profile for user ID " .. userId .. " (attempt " .. attempt .. "/" .. DATASTORE_MAX_RETRIES .. ") : " .. tostring(loaded))
			else
				warn("Error loading tools profile for user ID " .. userId .. " (attempt " .. attempt .. "/" .. DATASTORE_MAX_RETRIES .. ")")
			end
			task.wait(DATASTORE_RETRY_DELAY_SECONDS * attempt)
		end

		if not profile then
			local fallback = { Styles = { "Combat" }, Others = {} }
			sessionData[userId] = fallback
			loadingProfiles[userId] = nil
			return fallback
		end

		profile:AddUserId(userId)
		profile:Reconcile()
		profile:ListenToRelease(function()
			profiles[userId] = nil
			sessionData[userId] = nil
			if player and player.Parent then
				player:Kick("Your data profile was released. Please rejoin.")
			end
		end)
		profiles[userId] = profile
		loadingProfiles[userId] = nil
	end

	local data = profile.Data

	-- Handle versioning and migration
	local styles = {}
	local others = {}
	if data then
		if type(data) == "table" and data.Version and data.Styles then
			-- New format with Styles and Others
			styles = data.Styles or {}
			others = data.Others or {}
		elseif type(data) == "table" and data.Tools then
			-- Legacy format with single Tools array - migrate by categorizing
			local legacyTools = data.Tools or {}
			for _, toolName in ipairs(legacyTools) do
				local category = getToolCategory(toolName)
				if category == "Styles" then
					table.insert(styles, toolName)
				elseif category == "Others" then
					table.insert(others, toolName)
				end
			end
		elseif type(data) == "table" then
			-- Very old legacy array format - migrate by categorizing
			for _, toolName in ipairs(data) do
				local category = getToolCategory(toolName)
				if category == "Styles" then
					table.insert(styles, toolName)
				elseif category == "Others" then
					table.insert(others, toolName)
				end
			end
		end
	end

	-- Dedupe the lists
	styles = dedupeNameList(styles)
	others = dedupeNameList(others)

	-- If multiple styles (from legacy or error), keep the last one
	if #styles > 1 then
		warn("Multiple styles found in loaded data for user ID " .. userId .. ", keeping the last one: " .. styles[#styles])
		styles = {styles[#styles]}
	end

	-- If the player has no styles, give them the default "Combat" style.
	if #styles == 0 then
		table.insert(styles, "Combat")
	end

	-- Update profile to new format
	profile.Data.Version = 1
	profile.Data.Styles = styles
	profile.Data.Others = others
	profile.Data.Tools = nil -- Remove legacy field

	local toolData = {
		Styles = styles,
		Others = others
	}
	sessionData[userId] = toolData
	return toolData
end

-- Stores tool data in the DataStore using UpdateAsync
function saveData(player)
	local userId = player.UserId
	local profile = profiles[userId]
	if not profile then
		return
	end

	-- Get the current tool snapshot from session cache
	local toolData = sessionData[userId]
	if not toolData then
		-- If no session data, snapshot current inventory
		toolData = snapshotTools(player)

		-- If snapshot is empty (e.g., during respawn), use existing profile data to prevent data loss
		if (#toolData.Styles == 0 and #toolData.Others == 0) and profile.Data then
			local existingStyles = profile.Data.Styles or {}
			local existingOthers = profile.Data.Others or {}
			-- Only use existing data if it's not empty
			if #existingStyles > 0 or #existingOthers > 0 then
				toolData = { Styles = existingStyles, Others = existingOthers }
				warn("Using existing profile data for save (snapshot was empty) for user ID " .. userId)
			end
		end
	end

	-- Ensure we have valid data structure
	local styles = toolData.Styles or {}
	local others = toolData.Others or {}

	-- If multiple styles, keep the last one
	if #styles > 1 then
		warn("Multiple styles found in save data for user ID " .. userId .. ", keeping the last one: " .. styles[#styles])
		styles = {styles[#styles]}
	end

	-- If no styles, default to Combat
	if #styles == 0 then
		styles = { "Combat" }
	end

	profile.Data.Version = 1
	profile.Data.Styles = styles
	profile.Data.Others = others
	profile.Data.Tools = nil -- Remove legacy field

	local success, err = pcall(function()
		profile:Save()
	end)
	if not success then
		warn("Failed to save tools for user ID " .. userId .. ": " .. tostring(err))
	end
end

-- Creates or finds a StringValue on the player to track the equipped tool
function trackEquippedTool(player)
	local equippedToolValue = player:FindFirstChild(equippedToolValueName)
	if not equippedToolValue then
		equippedToolValue = Instance.new("StringValue")
		equippedToolValue.Name = equippedToolValueName
		equippedToolValue.Parent = player
	end

	local function updateEquippedTool(character)
		local tool = character:FindFirstChildOfClass("Tool")
		if tool then
			equippedToolValue.Value = tool.Name
		else
			equippedToolValue.Value = ""
		end
	end

	-- If the player's character exists already, attach event listeners for tool changes
	local character = player.Character
	if character then
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				updateEquippedTool(character)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then
				updateEquippedTool(character)
			end
		end)
	end
end

-- Clones the saved tools from ServerStorage into the player's Backpack
function giveTools(player, toolData)
	if not toolData then
		return
	end

	local styles = toolData.Styles or {}
	local others = toolData.Others or {}

	-- Give style tools (should only be one, but handle multiple for safety)
	for _, toolName in ipairs(styles) do
		local tool = stylesFolder:FindFirstChild(toolName)
		if not tool then
			warn("Style tool " .. toolName .. " doesn't exist in Styles folder")
		else
			if not playerHasToolNamed(player, toolName) then
				tool:Clone().Parent = player.Backpack
			end
		end
	end

	-- Give other tools (can be multiple)
	for _, toolName in ipairs(others) do
		local tool = othersFolder:FindFirstChild(toolName)
		if not tool then
			warn("Other tool " .. toolName .. " doesn't exist in Others folder")
		else
			if not playerHasToolNamed(player, toolName) then
				tool:Clone().Parent = player.Backpack
			end
		end
	end
end

-- Called each time a player's character spawns
function onCharacterAdded(player, character)
	trackEquippedTool(player)
	enforceUniqueTools(player)
	updateToolCache(player)

	-- Restores tools from the session data (which updates when tools are picked up/dropped)
	local tools = loadData(player)
	if tools then
		giveTools(player, tools)
		enforceUniqueTools(player)
		updateToolCache(player)
	end
end

-- When a player joins, set up their character spawn event
function playerJoined(player)
	attachToolCacheListeners(player)

	-- Pre-load profile so PlayerRemoving can save even if the player leaves before CharacterAdded fires
	task.spawn(function()
		loadData(player)
	end)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
end

game.Players.PlayerAdded:Connect(playerJoined)

-- Save tools when a player leaves the game
function playerLeft(player)
	saveData(player)
	sessionData[player.UserId] = nil
	loadingProfiles[player.UserId] = nil
	local profile = profiles[player.UserId]
	if profile then
		profiles[player.UserId] = nil
		profile:Release()
	end
end

game.Players.PlayerRemoving:Connect(playerLeft)

-- Save tools for all players when the game is closing
function onClose()
	if game:GetService("RunService"):IsStudio() then
		return
	end

	for _, player in pairs(game.Players:GetPlayers()) do
		saveData(player)
	end

	for userId, profile in pairs(profiles) do
		profiles[userId] = nil
		pcall(function()
			profile:Release()
		end)
	end
end

game:BindToClose(onClose)