local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- RemoteEvents (create if missing)
local toggleEvent = ReplicatedStorage:FindFirstChild("ToggleAutoRun")
if not toggleEvent then
	toggleEvent = Instance.new("RemoteEvent")
	toggleEvent.Name = "ToggleAutoRun"
	toggleEvent.Parent = ReplicatedStorage
end

local setSettingEvent = ReplicatedStorage:FindFirstChild("SetPlayerSetting")
if not setSettingEvent then
	setSettingEvent = Instance.new("RemoteEvent")
	setSettingEvent.Name = "SetPlayerSetting"
	setSettingEvent.Parent = ReplicatedStorage
end

-- --- PROFILE SERVICE SETUP ---

local ServerScriptService = game:GetService("ServerScriptService")
local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

-- Default Settings
local DEFAULTS = {
	AutoRun = false,
	FastMode = false,
	WindEnabled = true,
	Rain = true,
}

local ProfileStore = ProfileService.GetProfileStore(
	"PlayerSettingsProfile", 
	DEFAULTS -- ProfileService automatically merges defaults (Reconcile)
)

local profiles = {}

local function applyAttributes(player, settings)
	-- settings is profile.Data
	for k, v in pairs(settings) do
		if typeof(v) == "boolean" or typeof(v) == "number" or typeof(v) == "string" then
			player:SetAttribute(k, v)
		end
	end
end

-- Sync attributes back to profile just in case (e.g. on leave)
local function syncToProfile(player)
	local profile = profiles[player.UserId]
	if not profile then return end

	-- We only sync specific known keys or keys already in data to avoid pollution
	for k, v in pairs(profile.Data) do
		local attr = player:GetAttribute(k)
		if attr ~= nil and typeof(attr) == typeof(v) then
			profile.Data[k] = attr
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	local profile = ProfileStore:LoadProfileAsync("User_" .. player.UserId)
	if profile ~= nil then
		profile:AddUserId(player.UserId)
		profile:Reconcile() -- Merges missing defaults

		profile:ListenToRelease(function()
			profiles[player.UserId] = nil
			if player:IsDescendantOf(Players) then
				player:Kick("Profile released")
			end
		end)

		if player:IsDescendantOf(Players) then
			profiles[player.UserId] = profile

			-- Apply to attributes
			applyAttributes(player, profile.Data)

		else
			profile:Release()
		end
	else
		player:Kick("Data load failed")
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local profile = profiles[player.UserId]
	if profile then
		syncToProfile(player)
		profile:Release()
	end
	profiles[player.UserId] = nil
end)

-- Back-compat: ToggleAutoRun only affects the AutoRun setting
toggleEvent.OnServerEvent:Connect(function(player, desired)
	local profile = profiles[player.UserId]
	if not profile then return end

	local current = player:GetAttribute("AutoRun") == true
	local nextValue = (typeof(desired) == "boolean") and desired or (not current)

	profile.Data.AutoRun = nextValue
	player:SetAttribute("AutoRun", nextValue)
end)

-- Generic: set or toggle any boolean setting
-- Usage from client: SetPlayerSetting:FireServer("SettingName", true/false) or SetPlayerSetting:FireServer("SettingName") to toggle
setSettingEvent.OnServerEvent:Connect(function(player, key, desired)
	if typeof(key) ~= "string" or key == "" then return end

	local profile = profiles[player.UserId]
	if not profile then return end

	-- Security: verify key exists in schema (defaults) to prevents arbitrary data injection
	if DEFAULTS[key] == nil and profile.Data[key] == nil then
		return 
	end

	if desired ~= nil then	
		profile.Data[key] = desired
		player:SetAttribute(key, desired)
		return
	end

	local currentAttr = player:GetAttribute(key)
	if typeof(currentAttr) == "boolean" then
		local nextValue = not currentAttr
		profile.Data[key] = nextValue
		player:SetAttribute(key, nextValue)
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		local profile = profiles[player.UserId]
		if profile then
			syncToProfile(player)
			profile:Release()
		end
	end
end)
