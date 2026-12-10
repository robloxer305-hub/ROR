local dss = game:GetService("DataStoreService")
local ds = dss:GetDataStore("CharacterShopData")
local rs = game:GetService("ReplicatedStorage")

-- ensure shared folders exist
-- storage for any legacy data; not needed for clothing-only equip
local originalsFolder = rs:FindFirstChild("OriginalCharacters") or Instance.new("Folder")
originalsFolder.Name = "OriginalCharacters"
originalsFolder.Parent = rs

-- helpers for clothing-only system
local function getOrCreate(childClass, parent)
	local inst = parent:FindFirstChildOfClass(childClass)
	if not inst then
		inst = Instance.new(childClass)
		inst.Parent = parent
	end
	return inst
end

local function recordOriginalClothes(player)
	local char = player.Character or player.CharacterAdded:Wait()
	local shirt = char:FindFirstChildOfClass("Shirt")
	local pants = char:FindFirstChildOfClass("Pants")

	local os = player:FindFirstChild("OriginalShirtTemplate") or Instance.new("StringValue")
	os.Name = "OriginalShirtTemplate"
	os.Parent = player
	if os.Value == nil or os.Value == "" then
		os.Value = shirt and shirt.ShirtTemplate or ""
	end

	local op = player:FindFirstChild("OriginalPantsTemplate") or Instance.new("StringValue")
	op.Name = "OriginalPantsTemplate"
	op.Parent = player
	if op.Value == nil or op.Value == "" then
		op.Value = pants and pants.PantsTemplate or ""
	end
end

local function applyClothesFromTemplate(player, template)
	-- STRICT: only StringValues ShirtId and PantsId are read; no accessories or instances
	local char = player.Character or player.CharacterAdded:Wait()
	if not char then return end

	local shirt = getOrCreate("Shirt", char)
	local pants = getOrCreate("Pants", char)

	local function toAssetUrl(value)
		if not value or value == "" then return nil end
		local s = tostring(value)
		-- already correct
		if s:find("rbxassetid://") or s:find("asset/%?id=") then return s end
		-- convert catalog or any URL containing an id to rbxassetid://<digits>
		local id = s:match("%d+")
		if id then return "rbxassetid://" .. id end
		-- plain numeric string
		if tonumber(s) then return "rbxassetid://" .. s end
		return s
	end

	-- allow Shirt/Pants instances or ShirtId/PantsId values anywhere under the template folder
	local function findAnyRecursive(root, names)
		for _, n in ipairs(names) do
			local f = root:FindFirstChild(n, true)
			if f then return f end
		end
		return nil
	end
	local function findFirstDescendantOfClass(root, className)
		for _, d in ipairs(root:GetDescendants()) do
			if d.ClassName == className then return d end
		end
		return nil
	end

	-- Prefer real instances if present
	local srcShirtInst = findFirstDescendantOfClass(template, "Shirt")
	local srcPantsInst = findFirstDescendantOfClass(template, "Pants")

	-- Fallback to StringValues with common names
	local svShirt = findAnyRecursive(template, {"ShirtId", "ShirtID", "ShitID"})
	local svPants = findAnyRecursive(template, {"PantsId", "PantsID", "PantId", "PantID"})

	local function getValueAny(v)
		if not v then return nil end
		if v:IsA("StringValue") then return v.Value end
		if v:IsA("IntValue") or v:IsA("NumberValue") then return tostring(v.Value) end
		return nil
	end

	local shirtTemplate = srcShirtInst and srcShirtInst.ShirtTemplate or getValueAny(svShirt)
	local pantsTemplate = srcPantsInst and srcPantsInst.PantsTemplate or getValueAny(svPants)

	shirtTemplate = toAssetUrl(shirtTemplate)
	pantsTemplate = toAssetUrl(pantsTemplate)

	if not shirtTemplate and not pantsTemplate then
		warn("applyClothesFromTemplate: no ShirtId/PantsId found for", player.Name, template.Name)
		-- diagnostic: list StringValues under template to help naming
		local found = {}
		for _, d in ipairs(template:GetDescendants()) do
			if d:IsA("StringValue") then table.insert(found, d.Name) end
		end
		if #found > 0 then
			warn("StringValues present:", table.concat(found, ", "))
		else
			warn("No StringValues found under template.")
		end
		return false
	end

	if shirtTemplate then
		shirt.ShirtTemplate = shirtTemplate
	end
	if pantsTemplate then
		pants.PantsTemplate = pantsTemplate
	end
	return true
end

local function restoreOriginalClothes(player)
	local char = player.Character or player.CharacterAdded:Wait()
	if not char then return end
	local shirt = char:FindFirstChildOfClass("Shirt")
	local pants = char:FindFirstChildOfClass("Pants")
	local os = player:FindFirstChild("OriginalShirtTemplate")
	local op = player:FindFirstChild("OriginalPantsTemplate")
	if os then
		if os.Value == "" then if shirt then shirt:Destroy() end else
			shirt = shirt or Instance.new("Shirt", char)
			shirt.ShirtTemplate = os.Value
		end
	end
	if op then
		if op.Value == "" then if pants then pants:Destroy() end else
			pants = pants or Instance.new("Pants", char)
			pants.PantsTemplate = op.Value
		end
	end
end


local loadedPlayers = {}

function saveData(player)
	if not loadedPlayers[player.UserId] then
		warn("saveData: Skipping save for", player.Name, "because data never loaded successfully.")
		return
	end

	local charactersList = {}
	for i, character in pairs(player.OwnedCharacters:GetChildren()) do
		table.insert(charactersList, character.Name)
	end

	local success, err = pcall(function()
		ds:SetAsync(player.UserId .. "Characters", charactersList)
		ds:SetAsync(player.UserId .. "LastCharacter", player.EquippedCharacter.Value)
	end)

	if not success then
		warn("saveData: Failed to save data for", player.Name, ":", err)
	end

	local originals = rs:FindFirstChild("OriginalCharacters")
	if originals and originals:FindFirstChild(player.Name) then
		originals[player.Name]:Destroy()
	end
end

-- changeCharacter no longer used for clothing-only; keep for compatibility if needed
local function changeCharacter() end

game.Players.PlayerAdded:Connect(function(player)
	local charFolder = Instance.new("Folder")
	charFolder.Name = "OwnedCharacters"
	charFolder.Parent = player

	local equippedChar = Instance.new("StringValue")
	equippedChar.Name = "EquippedCharacter"
	equippedChar.Parent = player

	local lastCharSaved = ""
	local savedCharacters = {}
	local loadSuccess, loadErr = pcall(function()
		lastCharSaved = ds:GetAsync(player.UserId .. "LastCharacter") or ""
		savedCharacters = ds:GetAsync(player.UserId .. "Characters") or {}
	end)

	if loadSuccess then
		loadedPlayers[player.UserId] = true
		equippedChar.Value = lastCharSaved

		for i, character in pairs(savedCharacters) do
			if game.ReplicatedStorage:WaitForChild("CharactersFolder"):FindFirstChild(character) then
				game.ReplicatedStorage.CharactersFolder[character]:Clone().Parent = charFolder
			end
		end
	else
		warn("PlayerAdded: Failed to load data for", player.Name, ":", loadErr)
		-- Safety: if load fails, we don't mark as loaded so we don't overwrite on leave.
	end

	local function applyIfEquipped()
		local eq = player:FindFirstChild("EquippedCharacter")
		if not eq or eq.Value == "" then return end
		local cf = game.ReplicatedStorage.CharactersFolder:FindFirstChild(eq.Value)
		if cf then
			applyClothesFromTemplate(player, cf)
		end
	end

	local function onCharacter(char)
		char.Archivable = true
		-- record original outfit (to support UNEQUIP)
		recordOriginalClothes(player)

		-- Immediate attempt
		applyIfEquipped()

		-- Robust multi-layer application to combat Roblox appearance overwrites
		local conn
		conn = player.CharacterAppearanceLoaded:Connect(function(_char)
			if _char ~= char then return end
			if conn then conn:Disconnect() end
			applyIfEquipped()
		end)

		-- Sequence of retries for maximum reliability
		task.defer(applyIfEquipped)
		task.delay(0.2, applyIfEquipped)
		task.delay(0.5, applyIfEquipped)
		task.delay(1, applyIfEquipped)
		task.delay(2, applyIfEquipped)
	end

	if player.Character then
		onCharacter(player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
end)


game.Players.PlayerRemoving:Connect(saveData)
game:BindToClose(function()
	for i, player in pairs(game.Players:GetPlayers()) do
		saveData(player)
	end
end)


game.ReplicatedStorage.Remotes:WaitForChild("CharacterShopRE").OnServerEvent:Connect(function(player, character, instruction)

	-- Expected argument order from client: (player, characterName, instruction)
	if typeof(character) ~= "string" or typeof(instruction) ~= "string" then
		return
	end
	if instruction ~= "buy" and instruction ~= "use" and instruction ~= "equip" and instruction ~= "unequip" then
		return
	end

	local charsFolder = game.ReplicatedStorage:WaitForChild("CharactersFolder")
	local charRequested = charsFolder:FindFirstChild(character)
	if not charRequested then return end

	if instruction == "buy" then
		if not player.OwnedCharacters:FindFirstChild(character) then
			charRequested:Clone().Parent = player.OwnedCharacters
		end
		return
	end

	-- explicit equip
	if instruction == "equip" then
		if not player.OwnedCharacters:FindFirstChild(character) then
			warn("CharacterShopRE: equip denied, not owned:", player.Name, character)
			return
		end
		player.EquippedCharacter.Value = character
		if applyClothesFromTemplate(player, charRequested) then
			warn("Clothes EQUIPPED for", player.Name, character)
		end
		return
	end

	-- explicit unequip
	if instruction == "unequip" then
		if player.EquippedCharacter.Value == character or player.EquippedCharacter.Value ~= "" then
			player.EquippedCharacter.Value = ""
			restoreOriginalClothes(player)
			warn("Clothes UNEQUIPPED for", player.Name)
		end
		return
	end

	-- legacy toggle: "use"
	if instruction == "use" then
		warn("CharacterShopRE: use received for", player.Name, character)
		if player.OwnedCharacters:FindFirstChild(character) then
			if player.EquippedCharacter.Value == character then
				player.EquippedCharacter.Value = ""
				restoreOriginalClothes(player)
				warn("Clothes UNEQUIPPED for", player.Name)
			else
				player.EquippedCharacter.Value = character
				applyClothesFromTemplate(player, charRequested)
				warn("Clothes EQUIPPED for", player.Name, character)
			end
		else
			warn("CharacterShopRE: use denied, not owned:", player.Name, character)
		end
		return
	end	
end)