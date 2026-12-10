local dss = game:GetService("DataStoreService")
local codesDS = dss:GetDataStore("CODES DATA STORE") -- Keeps using DataStoreService for Global Limits

local rs = game:GetService("ReplicatedStorage"):WaitForChild("CodesReplicatedStorage")
local re = rs:WaitForChild("RemoteEvent")
local trialTimerRE = rs:FindFirstChild("TrialTimerRE")
if not trialTimerRE or not trialTimerRE:IsA("RemoteEvent") then
	if trialTimerRE and not trialTimerRE:IsA("RemoteEvent") then trialTimerRE:Destroy() end
	trialTimerRE = Instance.new("RemoteEvent")
	trialTimerRE.Name = "TrialTimerRE"
	trialTimerRE.Parent = rs
end
local codes = require(rs:WaitForChild("CodesModule"))
local tools = rs:WaitForChild("Styles")

local fireServerDebounce = {}
local activeTrials = {}
local styleHistory = {}

-- --- PROFILE SERVICE SETUP ---

local ServerScriptService = game:GetService("ServerScriptService")
local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

local ProfileStore = ProfileService.GetProfileStore(
	"PlayerCodesProfile", 
	{
		Yen = 0,
		Spins = 0,
		LuckySpins = 0,
		Tools = {},
		Redeemed = {},
		Trial = nil,
		StyleHistory = {}
	}
)

local profiles = {}

----------------------------------------------------------------
-- 100% RELIABLE TOOL REPLACER (FIXED)
----------------------------------------------------------------
local function buildToolRewardsNameSet()
	local set = {}
	for _, t in ipairs(tools:GetChildren()) do
		if t:IsA("Tool") then
			set[t.Name] = true
		end
	end
	return set
end

local function purgeBySet(container, nameSet)
	if not container then return end
	for _, tool in ipairs(container:GetChildren()) do
		if tool:IsA("Tool") and nameSet[tool.Name] then
			tool:Destroy()
		end
	end
end

local function ensureHistory(plr, styleName)
	if not styleHistory[plr] then styleHistory[plr] = {} end
	local hist = styleHistory[plr]
	if tools:FindFirstChild(styleName) and hist[styleName] == nil then
		hist[styleName] = os.time()
	end
end

-- Forward declaration so startTrial can call it
local replaceTool

----------------------------------------------------------------
-- TRIAL STYLE SUPPORT
----------------------------------------------------------------
local function getCurrentStyleName(plr)
	local nameSet = buildToolRewardsNameSet()
	-- Prefer Backpack, then Character, then StarterGear
	local bp = plr:FindFirstChild("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and nameSet[t.Name] then return t.Name end
		end
	end
	if plr.Character then
		for _, t in ipairs(plr.Character:GetChildren()) do
			if t:IsA("Tool") and nameSet[t.Name] then return t.Name end
		end
	end
	for _, t in ipairs(plr.StarterGear:GetChildren()) do
		if t:IsA("Tool") and nameSet[t.Name] then return t.Name end
	end
	return nil
end

local function clearAllStyles(plr)
	local nameSet = buildToolRewardsNameSet()
	purgeBySet(plr.Character, nameSet)
	purgeBySet(plr:FindFirstChild("Backpack"), nameSet)
	purgeBySet(plr.StarterGear, nameSet)
end

local function collectCurrentStyles(plr)
	-- Snapshot of current owned styles from StarterGear (priority order: iteration order)
	local names = {}
	for _, child in ipairs(plr.StarterGear:GetChildren()) do
		if child:IsA("Tool") and tools:FindFirstChild(child.Name) then
			table.insert(names, child.Name)
		end
	end
	return names
end

local function choosePreferredStyle(list)
	if typeof(list) ~= "table" then return nil end
	for _, name in ipairs(list) do
		if tools:FindFirstChild(name) then
			return name
		end
	end
	return nil
end

local function startTrial(plr, toolName, seconds, previousOverride)
	-- Cancel any existing trial
	local prevTrial = activeTrials[plr]
	if prevTrial then prevTrial.cancelled = true end

	local previousList = collectCurrentStyles(plr)
	local previous = previousOverride or getCurrentStyleName(plr) or choosePreferredStyle(previousList)
	local endAt = os.time() + math.max(0, math.floor(seconds))
	local token = { cancelled = false, previous = previous, previousList = previousList, tool = toolName, endAt = endAt }
	activeTrials[plr] = token

	-- Apply trial tool now
	ensureHistory(plr, toolName)
	replaceTool(plr, toolName)
	-- Notify client to start local HUD timer
	trialTimerRE:FireClient(plr, "START", toolName, token.endAt)

	-- Live-update the tool's tooltip with remaining trial time
	task.spawn(function()
		while not token.cancelled do
			local remaining = token.endAt - os.time()
			if remaining <= 0 then break end
			local bp = plr:FindFirstChild("Backpack")
			if not bp then task.wait(1.5); continue end
			local inst = bp:FindFirstChild(toolName)
			if inst and inst:IsA("Tool") then
				local mins = math.floor(remaining / 60)
				local secs = remaining % 60
				pcall(function()
					inst.ToolTip = string.format("Trial: %dm %02ds left", mins, secs)
				end)
			end
			-- Only update roughly every 2s to minimize overhead
			task.wait(2)
		end
		-- Clear tooltip when done/cancelled
		local bp2 = plr:FindFirstChild("Backpack")
		if bp2 then
			local inst2 = bp2:FindFirstChild(toolName)
			if inst2 and inst2:IsA("Tool") then
				inst2.ToolTip = ""
			end
		end
	end)

	-- Schedule restore
	task.spawn(function()
		local remaining = token.endAt - os.time()
		if remaining > 0 then task.wait(remaining) end
		if token.cancelled then return end
		if not game.Players:FindFirstChild(plr.Name) then return end
		-- Restore previous style by priority
		local restore = nil
		if token.previous and tools:FindFirstChild(token.previous) then
			restore = token.previous
		else
			restore = choosePreferredStyle(token.previousList)
		end
		if restore then
			replaceTool(plr, restore)
		else
			clearAllStyles(plr)
		end
		-- End trial
		if activeTrials[plr] == token then
			activeTrials[plr] = nil
		end
	end)
end


replaceTool = function(plr, toolName)
	local canon = tools:FindFirstChild(toolName)
	if not canon then return end

	-- Unequip to stop engine churn
	local humanoid = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then pcall(function() humanoid:UnequipTools() end) end

	-- Record history for this style
	ensureHistory(plr, toolName)

	-- Build set of ALL ToolRewards names and purge them from live containers and starter
	local nameSet = buildToolRewardsNameSet()
	purgeBySet(plr.Character, nameSet)
	purgeBySet(plr:FindFirstChild("Backpack"), nameSet)
	purgeBySet(plr.StarterGear, nameSet)

	-- Short settle, then enforce ONLY the requested tool in Backpack
	task.delay(0.05, function()
		local backpack = plr:FindFirstChild("Backpack") or plr
		-- Purge any ToolRewards-named leftovers again, then add canonical
		purgeBySet(backpack, nameSet)
		if not backpack:FindFirstChild(toolName) then
			canon:Clone().Parent = backpack
		end
	end)

	-- Keep StarterGear synced (future spawns): ensure only requested tool from ToolRewards
	canon:Clone().Parent = plr.StarterGear
end

----------------------------------------------------------------
-- SYNC STARTERGAR TO BACKPACK ON SPAWN
----------------------------------------------------------------
local function syncStarterGearToBackpack(plr)
	local backpack = plr:FindFirstChild("Backpack")
	if not backpack then return end

	for _, item in ipairs(plr.StarterGear:GetChildren()) do
		if item:IsA("Tool") and tools:FindFirstChild(item.Name) then
			-- delete duplicates in backpack
			for _, t in ipairs(backpack:GetChildren()) do
				if t:IsA("Tool") and t.Name == item.Name then
					t:Destroy()
				end
			end
			-- clone fresh copy
			tools[item.Name]:Clone().Parent = backpack
		end
	end
end

----------------------------------------------------------------
-- SAVE SYSTEM
----------------------------------------------------------------

local function syncToProfile(plr)
	local profile = profiles[plr.UserId]
	if not profile then return end

	-- 1. Yen & Spins
	local ls = plr:FindFirstChild("leaderstats")
	if ls then
		local yenVal = ls:FindFirstChild("Yen")
		if yenVal then profile.Data.Yen = yenVal.Value end

		local spinsVal = ls:FindFirstChild("Spins")
		if spinsVal then profile.Data.Spins = spinsVal.Value end

		local luckyVal = ls:FindFirstChild("LuckySpins")
		if luckyVal then profile.Data.LuckySpins = luckyVal.Value end
	end

	-- 2. Tools & Trials
	local codeTools = {}
	local trial = activeTrials[plr]
	local trialData = nil
	if trial then
		local remaining = trial.endAt - os.time()
		if remaining > 0 then
			-- Persist previous style in Tools, and store Trial to resume on join
			if trial.previous and tools:FindFirstChild(trial.previous) then
				table.insert(codeTools, trial.previous)
			end
			trialData = { Tool = trial.tool, EndAt = trial.endAt }
		else
			-- Trial expired just now; fallback to previous Tools scan
			for _, child in pairs(plr.StarterGear:GetChildren()) do
				if tools:FindFirstChild(child.Name) then
					table.insert(codeTools, child.Name)
				end
			end
		end
		-- Cancel active trial object (since we are leaving/saving)
		trial.cancelled = true
		activeTrials[plr] = nil
	else
		for _, child in pairs(plr.StarterGear:GetChildren()) do
			if tools:FindFirstChild(child.Name) then
				table.insert(codeTools, child.Name)
			end
		end
	end
	profile.Data.Tools = codeTools
	profile.Data.Trial = trialData

	-- 3. Redeemed Codes
	local redeemedCodes = {}
	local rc = plr:FindFirstChild("REDEEMED CODES")
	if rc then
		for _, value in pairs(rc:GetChildren()) do
			table.insert(redeemedCodes, value.Name)
		end
	end
	profile.Data.Redeemed = redeemedCodes

	-- 4. Style History
	profile.Data.StyleHistory = styleHistory[plr] or {}
end


function saveData(plr)
	-- Redundant for ProfileService since we sync on remove, but kept for logic consistency if called elsewhere
	syncToProfile(plr)
end

game.Players.PlayerRemoving:Connect(function(plr)
	local profile = profiles[plr.UserId]
	if profile then
		syncToProfile(plr)
		profile:Release()
	end
	profiles[plr.UserId] = nil
	styleHistory[plr] = nil
	activeTrials[plr] = nil
end)

game:BindToClose(function()
	-- ProfileService handles auto-save on close usually, but we ensure profiles are released.
	-- If running in Studio, ProfileService might hold.
	for _, plr in pairs(game.Players:GetPlayers()) do
		local profile = profiles[plr.UserId]
		if profile then
			syncToProfile(plr)
			profile:Release()
		end
	end
end)

----------------------------------------------------------------
-- PLAYER ADDED
----------------------------------------------------------------
game.Players.PlayerAdded:Connect(function(plr)
	local profile = ProfileStore:LoadProfileAsync("User_" .. plr.UserId)

	if profile ~= nil then
		profile:AddUserId(plr.UserId)
		profile:Reconcile()

		profile:ListenToRelease(function()
			profiles[plr.UserId] = nil
			if plr:IsDescendantOf(game.Players) then
				plr:Kick("Profile released")
			end
		end)

		if plr:IsDescendantOf(game.Players) then
			profiles[plr.UserId] = profile
			local plrData = profile.Data

			-- leaderstats creation removed

			-- Load style history into memory
			if typeof(plrData.StyleHistory) == "table" then
				styleHistory[plr] = plrData.StyleHistory
			else
				styleHistory[plr] = {}
			end

			-- Resume trial first if present and still valid; otherwise load saved tools
			local resumedTrial = false
			if plrData.Trial and plrData.Trial.Tool and type(plrData.Trial.EndAt) == "number" then
				local remain = plrData.Trial.EndAt - os.time()
				if remain > 0 and tools:FindFirstChild(plrData.Trial.Tool) then
					-- Determine saved previous from Tools list
					local previousSaved = nil
					if typeof(plrData.Tools) == "table" then
						for _, name in ipairs(plrData.Tools) do
							if tools:FindFirstChild(name) then
								previousSaved = name
								break
							end
						end
					end
					startTrial(plr, plrData.Trial.Tool, remain, previousSaved)
					resumedTrial = true
				end
			end

			if not resumedTrial then
				local preferred = choosePreferredStyle(plrData.Tools)
				if preferred then
					replaceTool(plr, preferred)
				else
					clearAllStyles(plr)
				end
			end

			local redeemedFolder = Instance.new("Folder")
			redeemedFolder.Name = "REDEEMED CODES"

			if plrData.Redeemed then
				for _, redeemedCode in pairs(plrData.Redeemed) do
					local value = Instance.new("StringValue")
					value.Name = redeemedCode
					value.Parent = redeemedFolder
				end
			end

			redeemedFolder.Parent = plr

			plr.CharacterAdded:Connect(function()
				task.wait(0.1)
				syncStarterGearToBackpack(plr)
			end)
		else
			profile:Release()
		end
	else
		plr:Kick("Data load failed")
	end
end)

----------------------------------------------------------------
-- GIVE REWARD
----------------------------------------------------------------
function giveReward(plr, code)
	local redeemedFolder = plr:WaitForChild("REDEEMED CODES", 5)
	if not redeemedFolder then return end -- Safety check

	local redeemedValue = Instance.new("StringValue")
	redeemedValue.Name = code
	redeemedValue.Parent = redeemedFolder

	re:FireClient(plr, "SUCCESS", "Successfully redeemed!")

	for _, reward in pairs(codes[code].reward) do
		if type(reward) == "string" then
			local splitReward = string.split(reward, " ")
			local rewardAmount = tonumber(splitReward[1])
			local rewardType = splitReward[2]

			local profile = profiles[plr.UserId]
			if rewardAmount and rewardType and profile then
				if profile.Data[rewardType] ~= nil then
					profile.Data[rewardType] += rewardAmount
				end
			end

			-- Also update leaderstats if they exist (for visibility)
			local ls = plr:FindFirstChild("leaderstats")
			if rewardAmount and rewardType and ls then
				local stat = ls:FindFirstChild(rewardType)
				if stat then
					stat.Value += rewardAmount
				end
			end

		elseif reward:IsA("Tool") then
			local trialSeconds = tonumber(codes[code] and codes[code].trialSeconds)
			if trialSeconds and trialSeconds > 0 then
				startTrial(plr, reward.Name, trialSeconds)
			else
				replaceTool(plr, reward.Name)
			end
		end
	end

	-- Immediate sync to profile for safety
	syncToProfile(plr)
end

----------------------------------------------------------------
-- REDEEM EVENT
----------------------------------------------------------------
re.OnServerEvent:Connect(function(plr, instruction, value)

	if not fireServerDebounce[plr] then
		fireServerDebounce[plr] = true

		if instruction == "REDEEM CODE" then
			local codeInfo = codes[value]

			if not codeInfo then
				re:FireClient(plr, "ERROR", "Code not found!")

			else
				if (codeInfo.expiresAt and os.time() > codeInfo.expiresAt) then
					re:FireClient(plr, "ERROR", "Code has expired!")

				else
					if (not codeInfo.repeatable and plr["REDEEMED CODES"]:FindFirstChild(value)) then
						re:FireClient(plr, "ERROR", "Already redeemed!")

					else
						local maxRedeems = codeInfo.maxRedeems

						if maxRedeems then
							local getSucc, codeData = pcall(function()
								return codesDS:GetAsync(value)
							end)

							if not getSucc then
								re:FireClient(plr, "ERROR", "Something went wrong.. Try again.")

							else
								if not codeData then 
									codeData = 0 
								end

								if codeData < maxRedeems then
									local setSucc = pcall(function()
										codesDS:SetAsync(value, codeData + 1)
									end)

									if setSucc then
										giveReward(plr, value)

									else
										re:FireClient(plr, "ERROR", "Something went wrong.. Try again.")
									end

								else
									re:FireClient(plr, "ERROR", "Code redeemed by other players.")
								end
							end

						else
							giveReward(plr, value)
						end
					end
				end
			end
		end

		task.wait(1)
		fireServerDebounce[plr] = false
	end
end)
