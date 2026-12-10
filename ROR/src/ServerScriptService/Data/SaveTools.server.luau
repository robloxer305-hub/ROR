local ServerScriptService = game:GetService("ServerScriptService")
local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

local profileStore = ProfileService.GetProfileStore(
	"SAVED_TOOLS_PERMA", -- Changed name slightly to ensure fresh data for testing
	{
		Version = 1,
		Styles = { "Combat" },
		Others = {},
	}
)

local RunService = game:GetService("RunService")
local toolsFolder = game.ServerStorage:WaitForChild("ToolsData")
local stylesFolder = toolsFolder:WaitForChild("Styles")
local othersFolder = toolsFolder:WaitForChild("Others")

local equippedToolValueName = "EQUIPPED_TOOL"

-- This table holds the "Permanent" version of the player's data for this session
local sessionData = {} 
local profiles = {}
local loadingProfiles = {}

local useMockStore
local function getStore()
	if useMockStore == nil then
		if RunService:IsStudio() then
			local ok, isLive = pcall(function() return ProfileService.IsLive() end)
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
	if player:FindFirstChild("Backpack") then table.insert(containers, player.Backpack) end
	if player.Character then table.insert(containers, player.Character) end
	return containers
end

local function playerHasToolNamed(player, toolName)
	for _, container in ipairs(getToolContainers(player)) do
		if container:FindFirstChild(toolName) then return true end
	end
	return false
end

-- --- CORE LOGIC ---

local function snapshotTools(player)
	local styles = {}
	local others = {}
	local seenStyles = {}
	local seenOthers = {}

	local function scan(container)
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then
				local cat = getToolCategory(child.Name)
				if cat == "Styles" and not seenStyles[child.Name] then
					seenStyles[child.Name] = true
					table.insert(styles, child.Name)
				elseif cat == "Others" and not seenOthers[child.Name] then
					seenOthers[child.Name] = true
					table.insert(others, child.Name)
				end
			end
		end
	end

	if player:FindFirstChild("Backpack") then scan(player.Backpack) end
	if player.Character then scan(player.Character) end

	return { Styles = styles, Others = others }
end

-- KEY FIX: This function is now ADDITIVE. 
-- It adds new tools to the cache but NEVER removes "Others".
local function updateToolCache(player)
	local userId = player.UserId

	-- Safety: Don't update if data hasn't loaded yet
	if not profiles[userId] or not sessionData[userId] then return end

	local snapshot = snapshotTools(player)
	local cache = sessionData[userId]

	-- 1. PERMANENT UNLOCK LOGIC FOR "OTHERS"
	-- If we see a tool in your hand, add it to cache. 
	-- If we DON'T see it (e.g. you died), we do NOTHING (keep it in cache).
	for _, toolName in ipairs(snapshot.Others) do
		local alreadyOwned = false
		for _, ownedName in ipairs(cache.Others) do
			if ownedName == toolName then 
				alreadyOwned = true 
				break 
			end
		end

		if not alreadyOwned then
			table.insert(cache.Others, toolName)
			print("PERMANENTLY UNLOCKED: " .. toolName) -- Debug proof
		end
	end

	-- 2. UPDATE STYLE (Only if we see a new one)
	-- If snapshot is empty (death), we keep the old style.
	if #snapshot.Styles > 0 then
		cache.Styles = snapshot.Styles
	end

	-- Force save back to session to be safe
	sessionData[userId] = cache
end

local function attachToolCacheListeners(player)
	local function attach(backpack)
		backpack.ChildAdded:Connect(function(c) if c:IsA("Tool") then updateToolCache(player) end end)
		-- We don't even need ChildRemoved for "Others" anymore because we never delete them!
	end

	if player:FindFirstChild("Backpack") then attach(player.Backpack) end
	player.ChildAdded:Connect(function(c) if c:IsA("Backpack") then attach(c) end end)

	player.CharacterAdded:Connect(function(char)
		char.ChildAdded:Connect(function(c) if c:IsA("Tool") then updateToolCache(player) end end)
	end)
end

-- --- DATASTORE LOGIC ---

function constructKey(userId)
	return "u*" .. tostring(userId) .. "*v*PERMA_1"
end

function loadData(player)
	local userId = player.UserId

	if profiles[userId] and sessionData[userId] then return sessionData[userId] end
	while loadingProfiles[userId] do task.wait() if profiles[userId] then return sessionData[userId] end end

	loadingProfiles[userId] = true
	local store = getStore()
	local profile = store:LoadProfileAsync(constructKey(userId), "ForceLoad")

	if not profile then
		loadingProfiles[userId] = nil
		player:Kick("Failed to load data. Rejoin.")
		return nil
	end

	profile:AddUserId(userId)
	profile:Reconcile()

	profile:ListenToRelease(function()
		profiles[userId] = nil
		sessionData[userId] = nil
		pcall(function() player:Kick("Profile released.") end)
	end)

	if not player:IsDescendantOf(game.Players) then
		profile:Release()
		return nil
	end

	profiles[userId] = profile
	loadingProfiles[userId] = nil

	local data = profile.Data
	local styles = data.Styles or { "Combat" }
	local others = data.Others or {}

	-- Make sure we have defaults
	if #styles == 0 then styles = {"Combat"} end

	-- Initialize Session Data
	sessionData[userId] = {
		Styles = styles,
		Others = others
	}

	print("LOADED DATA: ", sessionData[userId])
	return sessionData[userId]
end

function saveData(player)
	local userId = player.UserId
	local profile = profiles[userId]

	if not profile then return end

	-- We save exactly what is in the session cache
	-- Since we never removed items from session cache, this saves all "Others" ever found
	local data = sessionData[userId]
	if not data then return end 

	profile.Data.Styles = data.Styles
	profile.Data.Others = data.Others
	print("SAVING DATA: ", data)
end

-- --- GIVING TOOLS ---

function giveTools(player, toolData)
	if not toolData then return end

	local backpack = player:FindFirstChild("Backpack") or player:WaitForChild("Backpack")
	local styles = toolData.Styles or {}
	local others = toolData.Others or {}

	-- Give Styles
	for _, name in ipairs(styles) do
		local t = stylesFolder:FindFirstChild(name)
		if t and not playerHasToolNamed(player, name) then
			t:Clone().Parent = backpack
		end
	end

	-- Give Others (The Perma-List)
	for _, name in ipairs(others) do
		local t = othersFolder:FindFirstChild(name)
		if t then
			if not playerHasToolNamed(player, name) then
				t:Clone().Parent = backpack
			end
		else
			warn("Warning: Player has unlocked '"..name.."' but it is missing from ServerStorage.Others!")
		end
	end
end

-- --- EVENTS ---

local function onCharacterAdded(player, character)
	local equippedVal = player:FindFirstChild(equippedToolValueName) or Instance.new("StringValue", player)
	equippedVal.Name = equippedToolValueName

	local function updateVal()
		local t = character:FindFirstChildOfClass("Tool")
		equippedVal.Value = t and t.Name or ""
	end
	character.ChildAdded:Connect(updateVal)
	character.ChildRemoved:Connect(updateVal)

	-- Wait for Roblox to clear backpack on death
	task.wait(0.5) 

	-- Load from the PERMANENT session cache
	local tools = loadData(player)

	-- Give tools back
	if tools then
		giveTools(player, tools)
	end
end

local function onPlayerAdded(player)
	attachToolCacheListeners(player)
	task.spawn(function() loadData(player) end)
	player.CharacterAdded:Connect(function(char) onCharacterAdded(player, char) end)
end

game.Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(game.Players:GetPlayers()) do onPlayerAdded(p) end

game.Players.PlayerRemoving:Connect(function(player)
	saveData(player)
	local profile = profiles[player.UserId]
	if profile then profile:Release() end
	profiles[player.UserId] = nil
	sessionData[player.UserId] = nil
end)

game:BindToClose(function()
	if RunService:IsStudio() then return end
	for _, p in ipairs(game.Players:GetPlayers()) do saveData(p) end
end)