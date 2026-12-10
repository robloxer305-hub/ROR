local ServerScriptService = game:GetService("ServerScriptService")
local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

local saving = script["Saving"]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local savingEnabled = saving and saving:IsA("BoolValue") and saving.Value == true

local AUTOSAVE_INTERVAL_SECONDS = 60

local DEBOUNCED_SAVE_DELAY_SECONDS = 10

local SCHEMA_VERSION = 1
local PRUNE_UNKNOWN_KEYS = false

local SHARE_ACROSS_PLACES = false

local RENAMED_KEYS = {}
local MIGRATIONS = {}

local loadedPlayers = {}
local savingPlayers = {}

local sessionInfo = {}

local saveDebounce = {}

local profileStore = ProfileService.GetProfileStore(
	"Data#" .. script.DataVersion.Value,
	{
		__SchemaVersion = SCHEMA_VERSION,
	}
)

local profiles = {}

local function keyNamespace()
	if SHARE_ACROSS_PLACES then
		return tostring(game.GameId)
	end
	return tostring(game.GameId)..":"..tostring(game.PlaceId)
end

local function playerKey(plr)
	return "u_"..tostring(plr.UserId).."_v_"..tostring(script.DataVersion.Value)
end

local function lockKey(plr)
	return keyNamespace()..":"..tostring(plr.UserId).."_Lock"
end

local function legacyPlayerKey(plr)
	return plr.UserId.."'s' Data"
end

local function buildValidStatKeySet()
	local set = {}
	for _, folder in pairs(script:GetChildren()) do
		if folder:IsA("Folder") then
			for _, item in pairs(folder:GetChildren()) do
				if item:IsA("ValueBase") then
					set[item.Name.." "..folder.Name] = true
				end
			end
		end
	end
	return set
end

local function isFiniteNumber(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function sanitizeValueForStat(value, statObject)
	if not statObject or not statObject:IsA("ValueBase") then
		return nil
	end
	if statObject:IsA("BoolValue") then
		if type(value) == "boolean" then
			return value
		end
		return nil
	end
	if statObject:IsA("StringValue") then
		if type(value) == "string" then
			return value
		end
		return nil
	end
	if statObject:IsA("IntValue") then
		if isFiniteNumber(value) then
			return math.floor(value)
		end
		return nil
	end
	if statObject:IsA("NumberValue") then
		if isFiniteNumber(value) then
			return value
		end
		return nil
	end
	return nil
end

local function applyMigrations(data)
	if type(data) ~= "table" then
		return data
	end

	local version = data.__SchemaVersion
	if type(version) ~= "number" then
		version = 0
	end

	for oldKey, newKey in pairs(RENAMED_KEYS) do
		if data[oldKey] ~= nil and data[newKey] == nil then
			data[newKey] = data[oldKey]
			data[oldKey] = nil
		end
	end

	for v = version + 1, SCHEMA_VERSION do
		local fn = MIGRATIONS[v]
		if type(fn) == "function" then
			local ok, out = pcall(fn, data)
			if ok and type(out) == "table" then
				data = out
			end
		end
	end

	data.__SchemaVersion = SCHEMA_VERSION
	return data
end

local function hasAnyStatKeys(data)
	if type(data) ~= "table" then
		return false
	end
	for k, _ in pairs(data) do
		if type(k) == "string" and k:sub(1, 2) ~= "__" then
			return true
		end
	end
	return false
end

local function create_table(plr)
	local player_stats = {}
	for _, folder in pairs(script:GetChildren()) do
		if folder:IsA("Folder") then
			local playerFolder = plr:FindFirstChild(folder.Name)
			if playerFolder and playerFolder:IsA("Folder") then
				for _, stat in pairs(playerFolder:GetChildren()) do
					if stat:IsA("ValueBase") then
						player_stats[stat.Name.." "..folder.Name] = stat.Value
					end
				end
			end
		end
	end
	return player_stats
end

local function savePlayer(plr, force)
	local userId = plr.UserId
	local info = sessionInfo[userId]
	if not info then
		return
	end
	if not info.SavingEnabledAtJoin then
		return
	end
	if info.IsLeaving and not force then
		return
	end
	if not loadedPlayers[userId] then
		warn("Skipping save for "..plr.Name.." (data did not load successfully)")
		return
	end
	local profile = profiles[userId]
	if not profile then
		return
	end
	if savingPlayers[userId] then
		return
	end
	savingPlayers[userId] = true

	local statsSnapshot = create_table(plr)
	local now = os.time()
	local validKeySet = PRUNE_UNKNOWN_KEYS and buildValidStatKeySet() or nil

	local data = profile.Data
	if type(data) ~= "table" then
		data = {}
		profile.Data = data
	end

	data.__SchemaVersion = SCHEMA_VERSION
	data.__UpdatedAt = now
	data.__JobId = game.JobId
	data.__SessionId = info.SessionId

	if validKeySet then
		for k in pairs(data) do
			if type(k) == "string" and k:sub(1, 2) ~= "__" and not validKeySet[k] then
				data[k] = nil
			end
		end
	end

	for k, v in pairs(statsSnapshot) do
		if v ~= nil then
			data[k] = v
		end
	end

	local ok, err = pcall(function()
		profile:Save()
	end)
	if not ok then
		warn("Failed to save data for "..plr.Name..": "..tostring(err))
	end

	savingPlayers[userId] = nil
end

local function attachDirtyListeners(plr)
	local userId = plr.UserId
	local function onValueChanged()
		local info = sessionInfo[userId]
		if not info or info.IsLeaving or not loadedPlayers[userId] then
			return
		end
		info.Dirty = true
		if saveDebounce[userId] then
			return
		end
		saveDebounce[userId] = true
		task.spawn(function()
			task.wait(DEBOUNCED_SAVE_DELAY_SECONDS)
			saveDebounce[userId] = nil
			local stillInfo = sessionInfo[userId]
			if not stillInfo or stillInfo.IsLeaving or not loadedPlayers[userId] then
				return
			end
			if stillInfo.Dirty then
				stillInfo.Dirty = false
				savePlayer(plr, false)
			end
		end)
	end

	for _, folder in pairs(script:GetChildren()) do
		if folder:IsA("Folder") then
			local playerFolder = plr:FindFirstChild(folder.Name)
			if playerFolder and playerFolder:IsA("Folder") then
				for _, item in pairs(playerFolder:GetChildren()) do
					if item:IsA("ValueBase") then
						item.Changed:Connect(onValueChanged)
					end
				end
			end
		end
	end
end

Players.PlayerAdded:Connect(function(plr)
	local userId = plr.UserId
	local savingEnabledAtJoin = savingEnabled
	sessionInfo[userId] = {
		SessionId = HttpService:GenerateGUID(false),
		SavingEnabledAtJoin = savingEnabledAtJoin,
		IsLeaving = false,
		Dirty = false,
	}

	local profile
	local data
	local loadSucceeded = false
	if savingEnabledAtJoin then
		local key = playerKey(plr)
		profile = profileStore:LoadProfileAsync(key, "ForceLoad")
		if not profile then
			warn("CRITICAL: data load failed for "..plr.Name..". Saves disabled this session to prevent overwrite.")
		else
			loadSucceeded = true
			profile:AddUserId(userId)
			profile:Reconcile()
			profile:ListenToRelease(function()
				profiles[userId] = nil
				loadedPlayers[userId] = nil
				savingPlayers[userId] = nil
				sessionInfo[userId] = nil
				saveDebounce[userId] = nil
				if plr and plr.Parent then
					plr:Kick("Your data profile was released. Please rejoin.")
				end
			end)
			profiles[userId] = profile
			data = profile.Data
		end
	end

	if loadSucceeded and not hasAnyStatKeys(data) then
		local legacyProfile = profileStore:LoadProfileAsync(legacyPlayerKey(plr), "ForceLoad")
		if legacyProfile then
			legacyProfile:AddUserId(userId)
			legacyProfile:Reconcile()
			local legacyData = legacyProfile.Data
			if hasAnyStatKeys(legacyData) then
				local copied = {}
				for k, v in pairs(legacyData) do
					copied[k] = v
				end
				profile.Data = copied
				data = profile.Data
			end
			legacyProfile:Release()
		end
	end
	if loadSucceeded and data ~= nil and type(data) ~= "table" then
		warn("Invalid datastore payload for "..plr.Name..". Expected table, got "..typeof(data))
		data = {}
		profile.Data = data
	end
	if loadSucceeded and type(data) == "table" then
		data = applyMigrations(data)
		profile.Data = data
	end

	for _, folder in pairs(script:GetChildren()) do
		if folder:IsA("Folder") then
			local fc = folder:Clone()
			fc.Parent = plr

			if savingEnabledAtJoin and type(data) == "table" then
				for _, item in pairs(fc:GetChildren()) do
					if item:IsA("ValueBase") then
						local statKey = item.Name.." "..folder.Name
						local raw = data[statKey]
						local sanitized = sanitizeValueForStat(raw, item)
						if sanitized ~= nil then
							item.Value = sanitized
						elseif raw ~= nil then
							warn("Invalid value for "..plr.Name.." key="..statKey.." expected="..item.ClassName.." got="..typeof(raw))
						end
					end
				end
			end
		end
	end

	if savingEnabledAtJoin and loadSucceeded then
		loadedPlayers[userId] = true
		attachDirtyListeners(plr)
	elseif savingEnabledAtJoin and not loadSucceeded then
		warn("CRITICAL: data load failed for "..plr.Name..". Saves disabled this session to prevent overwrite.")
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	local info = sessionInfo[plr.UserId]
	if info then
		info.IsLeaving = true
	end
	savePlayer(plr, true)
	local profile = profiles[plr.UserId]
	if profile then
		profiles[plr.UserId] = nil
		profile:Release()
	end
	loadedPlayers[plr.UserId] = nil
	savingPlayers[plr.UserId] = nil
	sessionInfo[plr.UserId] = nil
	saveDebounce[plr.UserId] = nil
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL_SECONDS)
		for _, plr in ipairs(Players:GetPlayers()) do
			local info = sessionInfo[plr.UserId]
			if info and info.SavingEnabledAtJoin and not info.IsLeaving then
				savePlayer(plr, false)
			end
		end
	end
end)

game:BindToClose(function()
	local anySaving = false
	for _, plr in ipairs(Players:GetPlayers()) do
		local info = sessionInfo[plr.UserId]
		if info and info.SavingEnabledAtJoin then
			anySaving = true
			break
		end
	end
	if not anySaving then
		return
	end
	if RunService:IsStudio() then
		return
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		local info = sessionInfo[plr.UserId]
		if info then
			info.IsLeaving = true
		end
		savePlayer(plr, true)
		local profile = profiles[plr.UserId]
		if profile then
			profiles[plr.UserId] = nil
			profile:Release()
		end
	end
end)
