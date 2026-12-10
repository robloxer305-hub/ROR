-- Roblox Studio Lua Script
-- Grants custom StarterPack, outfit (including face and accessories) from a reference character if a player is in a specific group with a target rank

-- CONFIGURATION:
local GROUP_ID = 34532987              -- Replace with your group ID
local TARGET_RANK = 250               -- Replace with the target rank number (0-255)

-- SERVICES
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

-- Folder configuration
local ROOT_FOLDER_NAME = "Gang Specs"              -- Top-most folder in ServerStorage
local MID_FOLDER_NAME = "Specs"               -- Nested under ROOT_FOLDER_NAME
local TOP_FOLDER_NAME = "Rokuhara Tandai"                -- Nested under MID_FOLDER_NAME
local PARENT_FOLDER_NAME = "Kakucho"         -- Nested under TOP_FOLDER_NAME
local STARTER_FOLDER_NAME = "KakuchoStarterPack"    -- Subfolder under RewardsSystem
local REFERENCE_CHARACTER_NAME = "KakuchoCharachter"  -- Character model to clone appearance from

-- =========================
-- CUSTOM HEALTH
-- =========================
local CUSTOM_MAX_HEALTH = 250         

-- =========================
-- LOCATE RESOURCES
-- =========================
local function getResources()
	local root = ServerStorage:FindFirstChild(ROOT_FOLDER_NAME)
	if not root then warn("❌ Missing Folder: " .. ROOT_FOLDER_NAME) return nil, nil end

	local mid = root:FindFirstChild(MID_FOLDER_NAME)
	if not mid then warn("❌ Missing Folder: " .. MID_FOLDER_NAME) return nil, nil end

	local top = mid:FindFirstChild(TOP_FOLDER_NAME)
	if not top then warn("❌ Missing Folder: " .. TOP_FOLDER_NAME) return nil, nil end

	local parent = top:FindFirstChild(PARENT_FOLDER_NAME)
	if not parent then warn("❌ Missing Folder: " .. PARENT_FOLDER_NAME) return nil, nil end

	local tools = parent:FindFirstChild(STARTER_FOLDER_NAME)
	if not tools then warn("❌ Missing Folder: " .. STARTER_FOLDER_NAME) return nil, nil end

	local refChar = parent:FindFirstChild(REFERENCE_CHARACTER_NAME)
	if not refChar then warn("❌ Missing Model: " .. REFERENCE_CHARACTER_NAME) return nil, nil end

	return tools, refChar
end

-- =========================
-- CLEAR PLAYER APPEARANCE
-- =========================
local function clearCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid")

	if not player:HasAppearanceLoaded() then
		player.CharacterAppearanceLoaded:Wait()
	end

	humanoid:RemoveAccessories()

	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Shirt") 
			or child:IsA("Pants") 
			or child:IsA("ShirtGraphic") 
			or child:IsA("BodyColors")
			or (child:IsA("BasePart") and child.Name == "fakehead") then -- Remove old fakehead if exists
			child:Destroy()
		end
	end

	local head = character:FindFirstChild("Head")
	if head then
		local existingFace = head:FindFirstChild("face")
		if existingFace then existingFace:Destroy() end
	end
end

-- =========================
-- APPLY REFERENCE APPEARANCE
-- =========================
local function applyAppearanceFromReference(player, character, referenceCharacter)
	clearCharacter(player, character)

	local humanoid = character:WaitForChild("Humanoid")
	local realHead = character:WaitForChild("Head")
	local faceDecal = referenceCharacter:FindFirstChild("face")

	-- 1. CLONE FAKEHEAD AND WELD
	local refFakeHead = referenceCharacter:FindFirstChild("fakehead")
	local targetForFace = realHead -- Default to real head

	if refFakeHead then
		local newFakeHead = refFakeHead:Clone()
		newFakeHead.Parent = character
		newFakeHead.CanCollide = false
		newFakeHead.Massless = true

		-- Create Weld to attach fakehead to real head
		local weld = Instance.new("Weld")
		weld.Name = "FakeHeadWeld"
		weld.Part0 = realHead
		weld.Part1 = newFakeHead
		weld.C0 = CFrame.new(0, 0, 0)
		weld.Parent = newFakeHead

		targetForFace = newFakeHead -- Set target to the fakehead
	end

	-- 2. APPLY FACE TO TARGET (Fakehead or Real Head)
	if faceDecal and faceDecal:IsA("Decal") then
		task.spawn(function()
			for i = 1, 10 do -- Aggressive check to ensure face stays
				local existing = targetForFace:FindFirstChild("face")
				if not existing then
					local f = faceDecal:Clone()
					f.Name = "face"
					f.Parent = targetForFace
				end
				task.wait(0.2)
			end
		end)
	end

	-- 3. APPLY OTHER ITEMS
	for _, item in ipairs(referenceCharacter:GetChildren()) do
		if item:IsA("Accessory") then
			humanoid:AddAccessory(item:Clone()) 
		elseif item:IsA("Shirt") or item:IsA("Pants") or item:IsA("BodyColors") then
			item:Clone().Parent = character
		end
	end
end

-- =========================
-- GIVE TOOLS
-- =========================
local function giveTools(player, toolsFolder)
	local backpack = player:WaitForChild("Backpack")
	for _, item in ipairs(toolsFolder:GetChildren()) do
		if item:IsA("Tool") then
			item:Clone().Parent = backpack
		end
	end
end

-- =========================
-- MAIN LOGIC
-- =========================
local function onCharacterAdded(player, character)
	if player:IsInGroup(GROUP_ID) and player:GetRankInGroup(GROUP_ID) == TARGET_RANK then
		local customTools, referenceChar = getResources()
		if not customTools or not referenceChar then return end

		applyAppearanceFromReference(player, character, referenceChar)
		giveTools(player, customTools)

		local humanoid = character:WaitForChild("Humanoid")
		humanoid.MaxHealth = CUSTOM_MAX_HEALTH
		humanoid.Health = CUSTOM_MAX_HEALTH
	end
end

-- =========================
-- CONNECTIONS
-- =========================
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		task.defer(function()
			onCharacterAdded(player, character)
		end)
	end)
end)