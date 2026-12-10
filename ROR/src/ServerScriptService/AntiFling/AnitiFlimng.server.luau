-- Anti-Fling Server Script
-- Prevents players from being flung by excessive velocity
-- Place this as a ServerScript in ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RuntimeScheduler = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RuntimeScheduler")
)

-- Maximum safe velocity magnitude
local MAX_VELOCITY = 40 -- studs per second
local MAX_VERTICAL_VELOCITY = 80 -- studs per second (slightly higher for jumps)

-- Track players being monitored
local monitoredPlayers = {}

local function clampVelocity(character)
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local bodyVelocity = hrp:FindFirstChildOfClass("BodyVelocity")
	if bodyVelocity then
		-- If there's a BodyVelocity, let it handle movement but clamp if excessive
		local vel = bodyVelocity.Velocity
		local magnitude = vel.Magnitude

		if magnitude > MAX_VELOCITY then
			-- Clamp horizontal velocity
			local horizontalVel = Vector3.new(vel.X, 0, vel.Z)
			if horizontalVel.Magnitude > MAX_VELOCITY then
				horizontalVel = horizontalVel.Unit * MAX_VELOCITY
			end
			-- Clamp vertical velocity separately
			local verticalVel = math.clamp(vel.Y, -MAX_VERTICAL_VELOCITY, MAX_VERTICAL_VELOCITY)
			bodyVelocity.Velocity = horizontalVel + Vector3.new(0, verticalVel, 0)
		end
	else
		-- No BodyVelocity, clamp the HRP's actual velocity
		local vel = hrp.AssemblyLinearVelocity
		local magnitude = vel.Magnitude

		if magnitude > MAX_VELOCITY then
			local horizontalVel = Vector3.new(vel.X, 0, vel.Z)
			if horizontalVel.Magnitude > MAX_VELOCITY then
				horizontalVel = horizontalVel.Unit * MAX_VELOCITY
			end
			local verticalVel = math.clamp(vel.Y, -MAX_VERTICAL_VELOCITY, MAX_VERTICAL_VELOCITY)
			hrp.AssemblyLinearVelocity = horizontalVel + Vector3.new(0, verticalVel, 0)
		end
	end
end

local function startMonitoring(player)
	if monitoredPlayers[player] then return end

	local unsubscribe = RuntimeScheduler.every(1 / 20, function()
		local character = player.Character
		if not character or not character:FindFirstChild("HumanoidRootPart") then
			stopMonitoring(player)
			return false
		end

		clampVelocity(character)
		return true
	end)

	monitoredPlayers[player] = unsubscribe
end

local function stopMonitoring(player)
	local connection = monitoredPlayers[player]
	if connection then
		connection()
		monitoredPlayers[player] = nil
	end
end

-- Auto-monitor all players
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		startMonitoring(player)
	end)

	if player.Character then
		startMonitoring(player)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	stopMonitoring(player)
end)

-- Monitor existing players
for _, player in ipairs(Players:GetPlayers()) do
	if player.Character then
		startMonitoring(player)
	end
	player.CharacterAdded:Connect(function()
		startMonitoring(player)
	end)
end

