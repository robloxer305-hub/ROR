--[[
Awakening Mode System with Global Freeze & Shared Cutscene

Overview:
- When a player awakens:
  1. Freeze all players (disable movement & strip Tools).
  2. Apply VFX to awakener.
  3. Fire cutscene event to all clients with awakener's UserId.
  4. Clients run a camera sequence: awakener sees their own face cutscene; others see camera follow awakener.
  5. After freeze duration, unfreeze all and give awakener a speed boost.
  6. Manage Active/Cooldown flags.
]]

----------------------------------------
-- ServerScript (ServerScriptService) --
----------------------------------------

-- Configuration
local FREEZE_DURATION    = 6
local AWAKENING_DURATION = 60
local COOLDOWN_DURATION  = 120
local SPEED_BOOST        = 24

-- Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local Debris            = game:GetService("Debris")

-- Folders & Events
local modesFolder     = ReplicatedStorage:WaitForChild("Modes")
local izanaModeFolder = modesFolder:WaitForChild("Kazutora Mode")
local activateEvent   = izanaModeFolder:WaitForChild("ActivateAwakening")
local cutsceneEvent   = izanaModeFolder:WaitForChild("PlayAwakenFaceCutscene")

-- Effect Model
local effectModel = izanaModeFolder:WaitForChild("Kazutora")

-- Stores frozen player state
local frozenData = {}

local globalActivation = false
local globalFrozen = false
local freezeConnections = {}
local awakenOriginalSpeeds = {}

-- Apply VFX to awakener
local function applyEffects(character)
	for _, part in ipairs(effectModel:GetChildren()) do
		if part:IsA("BasePart") then
			local target = character:FindFirstChild(part.Name)
			if target then
				for _, obj in ipairs(part:GetChildren()) do
					if obj:IsA("ParticleEmitter") or obj:IsA("Attachment") or obj:IsA("PointLight") then
						local fx = obj:Clone()
						fx.Parent = target
						if fx:IsA("ParticleEmitter") then fx.Enabled = true end
						Debris:AddItem(fx, AWAKENING_DURATION)
					end
				end
			end
		end
	end
end

-- Freeze all players (disable movement, remove Tools)
local function freezeAll()
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				frozenData[player.UserId] = {
					walkSpeed  = hum.WalkSpeed,
					jumpPower  = hum.JumpPower,
					autoRotate = hum.AutoRotate,
				}
				hum.WalkSpeed  = 0
				hum.JumpPower  = 0
				hum.AutoRotate = false
				if not freezeConnections[player.UserId] then
					freezeConnections[player.UserId] = player.CharacterAdded:Connect(function(newChar)
						if globalFrozen and newChar then
							local h = newChar:FindFirstChildOfClass("Humanoid")
							if h then
								h.WalkSpeed = 0
								h.JumpPower = 0
								h.AutoRotate = false
							end
						end
					end)
				end
			end
		end
	end
end

-- Unfreeze all players and restore movement
local function unfreezeAll()
	for userId, data in pairs(frozenData) do
		local player = Players:GetPlayerByUserId(userId)
		if player and player.Character then
			local hum = player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed  = data.walkSpeed
				hum.JumpPower  = data.jumpPower
				hum.AutoRotate = data.autoRotate
			end
		end
		frozenData[userId] = nil
	end
	globalFrozen = false
	for uid, conn in pairs(freezeConnections) do
		if conn then conn:Disconnect() end
		freezeConnections[uid] = nil
	end
end

-- Activation Logic
activateEvent.OnServerEvent:Connect(function(player)
	if globalActivation then return end
	local char     = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if player:GetAttribute("AwakeningActive") or player:GetAttribute("AwakeningCooldown") then return end
	globalActivation = true
	awakenOriginalSpeeds[player.UserId] = humanoid.WalkSpeed
	player:SetAttribute("AwakeningActive", true)
	player:SetAttribute("AwakeningCooldown", true)

	globalFrozen = true
	freezeAll()
	applyEffects(char)

	-- Fire cutscene with awakener's UserId
	cutsceneEvent:FireAllClients(player.UserId)

	task.delay(FREEZE_DURATION, function()
		unfreezeAll()
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then h.WalkSpeed = SPEED_BOOST end
	end)

	task.delay(AWAKENING_DURATION, function()
		player:SetAttribute("AwakeningActive", false)
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local saved = awakenOriginalSpeeds[player.UserId]
		if h and saved then
			h.WalkSpeed = saved
		end
		awakenOriginalSpeeds[player.UserId] = nil
	end)

	task.delay(COOLDOWN_DURATION, function()
		player:SetAttribute("AwakeningCooldown", false)
		globalActivation = false
	end)
end)