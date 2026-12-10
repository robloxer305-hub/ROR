local Players = game:GetService("Players")

local BASE_EXP_REQUIRED = 100
local EXP_GROWTH_RATE = 1.25
local MAX_LEVEL = 100

local LevelSystem = {}

local LevelUpEvent = Instance.new("BindableEvent")
local ExpChangedEvent = Instance.new("BindableEvent")
LevelSystem.OnLevelUp = LevelUpEvent.Event
LevelSystem.OnExpChanged = ExpChangedEvent.Event

LevelSystem.Config = {
	BaseExpRequired = BASE_EXP_REQUIRED,
	ExpGrowthRate = EXP_GROWTH_RATE,
	MaxLevel = MAX_LEVEL,
	StartLevel = 1,
}

-- --- PROFILE SERVICE SETUP ---

local ServerScriptService = game:GetService("ServerScriptService")
local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

local ProfileStore = ProfileService.GetProfileStore(
	"LevelSystemProfile", 
	{
		Level = 1,
		Exp = 0
	}
)

local profiles = {}

local function getExpRequired(level)
	return math.floor(BASE_EXP_REQUIRED * (EXP_GROWTH_RATE ^ (level - 1)))
end

function LevelSystem.GetExpRequired(level)
	return getExpRequired(level)
end

local function getStats(player)
	local stats = player:FindFirstChild("Stats")
	if not stats then return end
	local exp = stats:FindFirstChild("Exp")
	local level = stats:FindFirstChild("Level")
	if not exp or not level then return end
	return stats, exp, level
end

function LevelSystem.InitializePlayer(player)
	local stats = player:FindFirstChild("Stats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "Stats"
		stats.Parent = player
	end
	local exp = stats:FindFirstChild("Exp")
	if not exp then
		exp = Instance.new("IntValue")
		exp.Name = "Exp"
		exp.Value = 0
		exp.Parent = stats
	end
	local level = stats:FindFirstChild("Level")
	if not level then
		level = Instance.new("IntValue")
		level.Name = "Level"
		level.Value = LevelSystem.Config.StartLevel
		level.Parent = stats
	end
	return stats, exp, level
end

function LevelSystem.GetStats(player)
	return getStats(player)
end

function LevelSystem.GetProgress(player)
	local _, exp, level = getStats(player)
	if not exp or not level then return end
	local required = getExpRequired(level.Value)
	local percent = 0
	if required > 0 then
		percent = math.clamp(exp.Value / required, 0, 1)
	end
	return exp.Value, required, percent
end

-- Sync IntValues back to Profile
local function syncToProfile(player)
	local profile = profiles[player.UserId]
	if not profile then return end

	local _, exp, level = getStats(player)
	if exp and level then
		profile.Data.Exp = exp.Value
		profile.Data.Level = level.Value
	end
end

function LevelSystem.LoadPlayer(player)
	local profile = ProfileStore:LoadProfileAsync("User_" .. player.UserId)
	if profile ~= nil then
		profile:AddUserId(player.UserId)
		profile:Reconcile()

		profile:ListenToRelease(function()
			profiles[player.UserId] = nil
			if player:IsDescendantOf(Players) then
				player:Kick("Profile released")
			end
		end)

		if player:IsDescendantOf(Players) then
			profiles[player.UserId] = profile

			-- Initialize Stats Folder
			local stats, exp, level = LevelSystem.InitializePlayer(player)

			-- Load data from Profile
			local newLevel = tonumber(profile.Data.Level) or LevelSystem.Config.StartLevel
			local newExp = tonumber(profile.Data.Exp) or 0

			level.Value = math.clamp(math.floor(newLevel), 1, MAX_LEVEL)
			exp.Value = math.max(0, math.floor(newExp))

			if level.Value >= MAX_LEVEL then
				exp.Value = 0
			end

			-- Sync explicit initial state back to profile just in case of clamps
			profile.Data.Level = level.Value
			profile.Data.Exp = exp.Value

			ExpChangedEvent:Fire(player, exp.Value, level.Value)
			warn(player.Name .. " stats loaded via ProfileService.")

			-- Listen for manual changes to IntValues? 
			-- The functions below modify IntValues AND Profile, but external scripts might modify IntValues directly.
			-- Ideally, external scripts should calls API methods. 
			-- Unlike other systems, we won't auto-bind ValueChanged to Profile update to avoid loops, 
			-- but we rely on the API access methods below.

		else
			profile:Release()
		end
	else
		player:Kick("Data load failed")
	end
end

-- Save is handled automatically, but we can call this to force sync if needed
function LevelSystem.SavePlayer(player)
	syncToProfile(player)
end

function LevelSystem.AddExp(player, amount)
	if typeof(amount) ~= "number" then return end
	if amount <= 0 then return end

	local _, exp, level = getStats(player)
	if not exp or not level then return end

	exp.Value += math.floor(amount)
	while level.Value < MAX_LEVEL and exp.Value >= getExpRequired(level.Value) do
		exp.Value -= getExpRequired(level.Value)
		level.Value += 1
		LevelUpEvent:Fire(player, level.Value)
		warn(player.Name .. " leveled up to " .. level.Value)
	end
	if level.Value >= MAX_LEVEL then
		exp.Value = 0
	end

	ExpChangedEvent:Fire(player, exp.Value, level.Value)

	-- Update Profile
	local profile = profiles[player.UserId]
	if profile then
		profile.Data.Exp = exp.Value
		profile.Data.Level = level.Value
	end
end

function LevelSystem.SetExp(player, newExp)
	if typeof(newExp) ~= "number" then return end

	local _, exp, level = getStats(player)
	if not exp or not level then return end

	exp.Value = math.max(0, math.floor(newExp))
	while level.Value < MAX_LEVEL and exp.Value >= getExpRequired(level.Value) do
		exp.Value -= getExpRequired(level.Value)
		level.Value += 1
		LevelUpEvent:Fire(player, level.Value)
		warn(player.Name .. " leveled up to " .. level.Value)
	end
	if level.Value >= MAX_LEVEL then
		exp.Value = 0
	end

	ExpChangedEvent:Fire(player, exp.Value, level.Value)

	-- Update Profile
	local profile = profiles[player.UserId]
	if profile then
		profile.Data.Exp = exp.Value
		profile.Data.Level = level.Value
	end
end

function LevelSystem.SetLevel(player, newLevel, keepOverflow)
	if typeof(newLevel) ~= "number" then return end

	local _, exp, level = getStats(player)
	if not exp or not level then return end

	local previous = level.Value
	level.Value = math.clamp(math.floor(newLevel), 1, MAX_LEVEL)

	if not keepOverflow or level.Value >= MAX_LEVEL then
		exp.Value = 0
	end

	if level.Value > previous then
		LevelUpEvent:Fire(player, level.Value)
		warn(player.Name .. " leveled up to " .. level.Value)
	end

	ExpChangedEvent:Fire(player, exp.Value, level.Value)

	-- Update Profile
	local profile = profiles[player.UserId]
	if profile then
		profile.Data.Exp = exp.Value
		profile.Data.Level = level.Value
	end
end

function LevelSystem.AddLevels(player, deltaLevels)
	if typeof(deltaLevels) ~= "number" then return end
	local _, _, level = getStats(player)
	if not level then return end
	LevelSystem.SetLevel(player, level.Value + math.floor(deltaLevels), true)
end

Players.PlayerAdded:Connect(function(player)
	LevelSystem.LoadPlayer(player)
end)

Players.PlayerRemoving:Connect(function(player)
	local profile = profiles[player.UserId]
	if profile then
		syncToProfile(player) -- last sync
		profile:Release()
	end
	profiles[player.UserId] = nil
end)

game:BindToClose(function()
	for _, plr in ipairs(Players:GetPlayers()) do
		local profile = profiles[plr.UserId]
		if profile then
			syncToProfile(plr)
			profile:Release()
		end
	end
end)

return LevelSystem
