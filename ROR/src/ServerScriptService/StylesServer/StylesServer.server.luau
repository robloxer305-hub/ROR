local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local CaseRemotes = ReplicatedStorage:FindFirstChild("CaseRemotes") or Instance.new("Folder")
CaseRemotes.Name = "CaseRemotes"
CaseRemotes.Parent = ReplicatedStorage

local GetSlotsRF = CaseRemotes:FindFirstChild("GetSlotsRF")
if not GetSlotsRF or not GetSlotsRF:IsA("RemoteFunction") then
	if GetSlotsRF and not GetSlotsRF:IsA("RemoteFunction") then GetSlotsRF:Destroy() end
	GetSlotsRF = Instance.new("RemoteFunction")
	GetSlotsRF.Name = "GetSlotsRF"
	GetSlotsRF.Parent = CaseRemotes
end

local SaveSlotRF = CaseRemotes:FindFirstChild("SaveSlotRF")
if not SaveSlotRF or not SaveSlotRF:IsA("RemoteFunction") then
	if SaveSlotRF and not SaveSlotRF:IsA("RemoteFunction") then SaveSlotRF:Destroy() end
	SaveSlotRF = Instance.new("RemoteFunction")
	SaveSlotRF.Name = "SaveSlotRF"
	SaveSlotRF.Parent = CaseRemotes
end

local GetSlotOwnershipRF = CaseRemotes:FindFirstChild("GetSlotOwnershipRF")
if not GetSlotOwnershipRF or not GetSlotOwnershipRF:IsA("RemoteFunction") then
	if GetSlotOwnershipRF and not GetSlotOwnershipRF:IsA("RemoteFunction") then GetSlotOwnershipRF:Destroy() end
	GetSlotOwnershipRF = Instance.new("RemoteFunction")
	GetSlotOwnershipRF.Name = "GetSlotOwnershipRF"
	GetSlotOwnershipRF.Parent = CaseRemotes
end

local RequestUnlockSlotRF = CaseRemotes:FindFirstChild("RequestUnlockSlotRF")
if not RequestUnlockSlotRF or not RequestUnlockSlotRF:IsA("RemoteFunction") then
	if RequestUnlockSlotRF and not RequestUnlockSlotRF:IsA("RemoteFunction") then RequestUnlockSlotRF:Destroy() end
	RequestUnlockSlotRF = Instance.new("RemoteFunction")
	RequestUnlockSlotRF.Name = "RequestUnlockSlotRF"
	RequestUnlockSlotRF.Parent = CaseRemotes
end

local GetActiveSlotRF = CaseRemotes:FindFirstChild("GetActiveSlotRF")
if not GetActiveSlotRF or not GetActiveSlotRF:IsA("RemoteFunction") then
	if GetActiveSlotRF and not GetActiveSlotRF:IsA("RemoteFunction") then GetActiveSlotRF:Destroy() end
	GetActiveSlotRF = Instance.new("RemoteFunction")
	GetActiveSlotRF.Name = "GetActiveSlotRF"
	GetActiveSlotRF.Parent = CaseRemotes
end

local SetActiveSlotRF = CaseRemotes:FindFirstChild("SetActiveSlotRF")
if not SetActiveSlotRF or not SetActiveSlotRF:IsA("RemoteFunction") then
	if SetActiveSlotRF and not SetActiveSlotRF:IsA("RemoteFunction") then SetActiveSlotRF:Destroy() end
	SetActiveSlotRF = Instance.new("RemoteFunction")
	SetActiveSlotRF.Name = "SetActiveSlotRF"
	SetActiveSlotRF.Parent = CaseRemotes
end

local SlotOwnershipUpdated = CaseRemotes:FindFirstChild("SlotOwnershipUpdated")
if not SlotOwnershipUpdated or not SlotOwnershipUpdated:IsA("RemoteEvent") then
	if SlotOwnershipUpdated and not SlotOwnershipUpdated:IsA("RemoteEvent") then SlotOwnershipUpdated:Destroy() end
	SlotOwnershipUpdated = Instance.new("RemoteEvent")
	SlotOwnershipUpdated.Name = "SlotOwnershipUpdated"
	SlotOwnershipUpdated.Parent = CaseRemotes
end

local GetItemRE = CaseRemotes:FindFirstChild("GetItem")
if not GetItemRE or not GetItemRE:IsA("RemoteEvent") then
	if GetItemRE and not GetItemRE:IsA("RemoteEvent") then GetItemRE:Destroy() end
	GetItemRE = Instance.new("RemoteEvent")
	GetItemRE.Name = "GetItem"
	GetItemRE.Parent = CaseRemotes
end

local ToolsFolder = ServerStorage:FindFirstChild("Tools")
local SLOT_GAMEPASSES = { [2] = 1651164731, [3] = 1650489614, [4] = 1651162719 }

-- Caches
local ownershipCache = {}
local lastRequestAt = {}
local THROTTLE_SECONDS = 0.5

-- Note: In ProfileService, we can just use profile.Data directly or map these to it.
-- We will store the profiles here.
local profiles = {}

-- Server-only bindable for admin tools to grant next locked slot (2..4)
local AdminGrantNextSlotBF = ServerStorage:FindFirstChild("AdminGrantNextSlot")
if not AdminGrantNextSlotBF or not AdminGrantNextSlotBF:IsA("BindableFunction") then
	if AdminGrantNextSlotBF and not AdminGrantNextSlotBF:IsA("BindableFunction") then AdminGrantNextSlotBF:Destroy() end
	AdminGrantNextSlotBF = Instance.new("BindableFunction")
	AdminGrantNextSlotBF.Name = "AdminGrantNextSlot"
	AdminGrantNextSlotBF.Parent = ServerStorage
end

-- Server-only bindable for admin debugging of slot ownership/grants
local AdminDebugSlotStateBF = ServerStorage:FindFirstChild("AdminDebugSlotState")
if not AdminDebugSlotStateBF or not AdminDebugSlotStateBF:IsA("BindableFunction") then
	if AdminDebugSlotStateBF and not AdminDebugSlotStateBF:IsA("BindableFunction") then AdminDebugSlotStateBF:Destroy() end
	AdminDebugSlotStateBF = Instance.new("BindableFunction")
	AdminDebugSlotStateBF.Name = "AdminDebugSlotState"
	AdminDebugSlotStateBF.Parent = ServerStorage
end

-- --- PROFILE SERVICE SETUP ---

local ServerScriptService = game:GetService("ServerScriptService")
local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

local ProfileStore = ProfileService.GetProfileStore(
	"StyleSlotsProfile", 
	{
		Slots = {nil, nil, nil, nil},
		ActiveSlot = 1,
		Granted = { ["2"]=false, ["3"]=false, ["4"]=false }
	}
)

local function isCreator(plr)
	if game.CreatorType == Enum.CreatorType.User then
		return plr.UserId == game.CreatorId
	end
	return false
end

-- Get profile data safely
local function getData(plr)
	local profile = profiles[plr.UserId]
	if profile then return profile.Data end
	return nil
end

local function computeOwnership(plr)
	local result = { [2]=false,[3]=false,[4]=false }
	for i = 2,4 do
		local id = SLOT_GAMEPASSES[i]
		if id and id > 0 then
			if isCreator(plr) then
				result[i] = true
			else
				local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, plr.UserId, id)
				result[i] = ok and owned or false
			end
		else
			-- No gamepass configured -> treat as free/unlocked
			result[i] = true
		end
	end

	-- Merge in any server-granted ownership (persisted in Profile)
	local data = getData(plr)
	if data and data.Granted then
		for i = 2,4 do
			if data.Granted[tostring(i)] == true then
				result[i] = true
			end
		end
	end

	return result
end

local function setAttributes(plr, ownedTbl)
	for i = 2,4 do
		plr:SetAttribute("Slot"..i.."Owned", ownedTbl[i] == true)
	end
end

local function ownsSlot(plr, index)
	if index == 1 then return true end
	if isCreator(plr) then return true end

	local data = getData(plr)
	if data and data.Granted and data.Granted[tostring(index)] == true then
		return true
	end

	local cached = ownershipCache[plr.UserId]
	if cached and cached[index] ~= nil then return cached[index] == true end

	local id = SLOT_GAMEPASSES[index]
	if id and id > 0 then
		local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, plr.UserId, id)
		return ok and owned
	end
	return true
end

AdminGrantNextSlotBF.OnInvoke = function(targetPlr)
	if typeof(targetPlr) ~= "Instance" or not targetPlr:IsA("Player") then return nil end
	local ownedTbl = ownershipCache[targetPlr.UserId]
	if not ownedTbl then
		ownedTbl = computeOwnership(targetPlr)
	end
	local granted
	for i = 2, 4 do
		if ownedTbl[i] ~= true then
			ownedTbl[i] = true
			granted = i
			break
		end
	end
	if granted then
		ownershipCache[targetPlr.UserId] = ownedTbl
		setAttributes(targetPlr, ownedTbl)
		SlotOwnershipUpdated:FireClient(targetPlr, ownedTbl)

		-- Persist the grant
		local profile = profiles[targetPlr.UserId]
		if profile then
			profile.Data.Granted[tostring(granted)] = true
		end
	end
	return granted
end

local function onPlayerAdded(plr)
	local profile = ProfileStore:LoadProfileAsync("User_" .. plr.UserId)
	if profile ~= nil then
		profile:AddUserId(plr.UserId)
		profile:Reconcile()

		profile:ListenToRelease(function()
			profiles[plr.UserId] = nil
			-- Check if player is still there, maybe kick
			if plr:IsDescendantOf(Players) then
				plr:Kick("Profile released")
			end
		end)

		if plr:IsDescendantOf(Players) then
			profiles[plr.UserId] = profile

			-- Data loaded!

			-- 1. Ownership / Granted
			local ownedTbl = computeOwnership(plr)
			ownershipCache[plr.UserId] = ownedTbl
			setAttributes(plr, ownedTbl)
			SlotOwnershipUpdated:FireClient(plr, ownedTbl)

			-- 2. Active Slot logic
			local active = profile.Data.ActiveSlot
			local picked
			if type(active) == "number" and active >= 1 and active <= 4 then
				picked = active
			else
				-- fallback
				local s = profile.Data.Slots
				for i = 1,4 do
					if s[i] ~= nil then
						picked = i
						break
					end
				end
				picked = picked or 1
			end

			-- Validate ownership
			if not ownsSlot(plr, picked) then
				local s = profile.Data.Slots
				local alt
				for i=1,4 do
					if ownsSlot(plr, i) and s[i] ~= nil then alt = i break end
				end
				if not alt then
					for i=1,4 do
						if ownsSlot(plr, i) then alt = i break end
					end
				end
				picked = alt or 1
			end

			profile.Data.ActiveSlot = picked
			plr:SetAttribute("ActiveSlot", picked)

		else
			profile:Release()
		end
	else
		plr:Kick("Data load failed")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end

Players.PlayerRemoving:Connect(function(plr)
	local profile = profiles[plr.UserId]
	if profile then
		profile:Release()
	end
	profiles[plr.UserId] = nil
	ownershipCache[plr.UserId] = nil
end)


GetSlotsRF.OnServerInvoke = function(plr)
	local data = getData(plr)
	if not data then return {nil,nil,nil,nil} end

	-- Sanitize
	local s = data.Slots
	if typeof(s) ~= "table" then
		s = {nil,nil,nil,nil}
		data.Slots = s
	end
	for i=1,4 do if s[i] == nil then s[i] = nil end end
	return s
end

SaveSlotRF.OnServerInvoke = function(plr, index, item)
	if type(index) ~= "number" or index < 1 or index > 4 then return false end
	if not ownsSlot(plr, index) then return false end
	if item ~= nil then
		if type(item) ~= "table" or type(item.Name) ~= "string" or type(item.Rarity) ~= "string" then
			return false
		end
	end

	local profile = profiles[plr.UserId]
	if not profile then return false end

	-- We might need to ensure Slots table exists if Reconcile missed it (unlikely)
	if not profile.Data.Slots then profile.Data.Slots = {nil,nil,nil,nil} end

	profile.Data.Slots[index] = item
	return true
end

GetSlotOwnershipRF.OnServerInvoke = function(plr)
	local ownedTbl = computeOwnership(plr)
	ownershipCache[plr.UserId] = ownedTbl
	return ownedTbl
end

RequestUnlockSlotRF.OnServerInvoke = function(plr, index)
	if type(index) ~= "number" or index < 2 or index > 4 then
		return { owned=false, prompted=false }
	end
	if ownsSlot(plr, index) then
		local cached = ownershipCache[plr.UserId] or { [2]=false,[3]=false,[4]=false }
		cached[index] = true
		ownershipCache[plr.UserId] = cached
		setAttributes(plr, cached)
		SlotOwnershipUpdated:FireClient(plr, cached)
		return { owned=true, prompted=false }
	end
	local id = SLOT_GAMEPASSES[index]
	if not id or id <= 0 then
		-- Free unlock = Server Grant
		local cached = ownershipCache[plr.UserId] or { [2]=false,[3]=false,[4]=false }
		cached[index] = true
		ownershipCache[plr.UserId] = cached

		-- Persist
		local profile = profiles[plr.UserId]
		if profile then
			profile.Data.Granted[tostring(index)] = true
		end

		setAttributes(plr, cached)
		SlotOwnershipUpdated:FireClient(plr, cached)
		return { owned=true, prompted=false }
	end
	pcall(function()
		MarketplaceService:PromptGamePassPurchase(plr, id)
	end)
	return { owned=false, prompted=true }
end

GetActiveSlotRF.OnServerInvoke = function(plr)
	local data = getData(plr)
	if not data then return 1 end

	local idx = data.ActiveSlot
	if type(idx) == "number" and idx >= 1 and idx <= 4 then
		return idx
	end
	-- Fallback/Recovery
	local chosen = 1
	if data.Slots then
		for i=1,4 do
			if data.Slots[i] ~= nil then
				chosen = i
				break
			end
		end
	end
	data.ActiveSlot = chosen
	plr:SetAttribute("ActiveSlot", chosen)
	return chosen
end

SetActiveSlotRF.OnServerInvoke = function(plr, index)
	if type(index) ~= "number" or index < 1 or index > 4 then return false end
	if not ownsSlot(plr, index) then return false end

	local profile = profiles[plr.UserId]
	if not profile then return false end

	profile.Data.ActiveSlot = index
	plr:SetAttribute("ActiveSlot", index)
	return true
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, gamePassId, wasPurchased)
	if not plr or not wasPurchased then return end
	local updated
	for i=2,4 do
		if SLOT_GAMEPASSES[i] == gamePassId then
			local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, plr.UserId, gamePassId)
			if ok and owned then
				local cached = ownershipCache[plr.UserId] or { [2]=false,[3]=false,[4]=false }
				cached[i] = true
				ownershipCache[plr.UserId] = cached
				setAttributes(plr, cached)
				SlotOwnershipUpdated:FireClient(plr, cached)
				updated = true
			end
			break
		end
	end
	if not updated then
		local ownedTbl = computeOwnership(plr)
		ownershipCache[plr.UserId] = ownedTbl
		setAttributes(plr, ownedTbl)
		SlotOwnershipUpdated:FireClient(plr, ownedTbl)
	end
end)

GetItemRE.OnServerEvent:Connect(function(plr, item, rarity)
	local userId = plr.UserId
	local now = os.clock()
	if lastRequestAt[userId] and (now - lastRequestAt[userId]) < THROTTLE_SECONDS then
		return
	end
	lastRequestAt[userId] = now
	if not ToolsFolder then return end
	local UnboxedTool = ToolsFolder:FindFirstChild(item)
	if not UnboxedTool then return end
	local toolNamesToRemove = {}
	for _, t in ipairs(ToolsFolder:GetChildren()) do
		if t:IsA("Tool") then
			toolNamesToRemove[t.Name] = true
		end
	end
	local function purge(container)
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and toolNamesToRemove[child.Name] then
				child:Destroy()
			end
		end
	end
	local backpack = plr:FindFirstChild("Backpack")
	if backpack then purge(backpack) end
	if plr.Character then purge(plr.Character) end
	task.wait(0.05)
	backpack = plr:FindFirstChild("Backpack") or plr
	if not backpack:FindFirstChild(item) then
		local Clone = UnboxedTool:Clone()
		Clone:SetAttribute("Origin", "Case")
		Clone.Parent = backpack
	end
end)
