--// Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

--// Player
local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
local Camera = workspace.CurrentCamera

--// Settings
local LOCK_KEY = Enum.KeyCode.E
local LOCK_RANGE = 50
local CAMERA_ROTATION_SPEED = 5
local CHARACTER_ROTATION_SPEED = 5

--// State
local isLockedOn = false
local target = nil

--// Module Table
local LockOnModule = {}

--// Get Nearest Enemy or Dummy
local function getNearestTarget()
	local nearest = nil
	local shortestDistance = LOCK_RANGE

	-- Check all players (excluding self)
	for _, player in pairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
			local distance = (HumanoidRootPart.Position - player.Character.HumanoidRootPart.Position).Magnitude
			if distance < shortestDistance then
				nearest = player.Character
				shortestDistance = distance
			end
		end
	end

	-- Check all NPCs in workspace.Dummies
	local dummiesFolder = workspace:FindFirstChild("R6Dummies")
	if dummiesFolder then
		for _, npc in pairs(dummiesFolder:GetChildren()) do
			if npc:IsA("Model") and npc:FindFirstChild("HumanoidRootPart") and npc:FindFirstChild("Humanoid") then
				local distance = (HumanoidRootPart.Position - npc.HumanoidRootPart.Position).Magnitude
				if distance < shortestDistance then
					nearest = npc
					shortestDistance = distance
				end
			end
		end
	end

	return nearest
end

--// Camera and Character Rotation
local function updateLockOn(deltaTime)
	if not target or not target:FindFirstChild("HumanoidRootPart") then
		isLockedOn = false
		target = nil
		return
	end

	local targetHRP = target.HumanoidRootPart
	local direction = (targetHRP.Position - HumanoidRootPart.Position).Unit

	-- Calculate smooth lerp alpha
	local cameraAlpha = 1 - math.exp(-CAMERA_ROTATION_SPEED * deltaTime)
	local charAlpha = 1 - math.exp(-CHARACTER_ROTATION_SPEED * deltaTime)

	-- Rotate Camera
	local desiredCFrame = CFrame.new(Camera.CFrame.Position, targetHRP.Position)
	Camera.CFrame = Camera.CFrame:Lerp(desiredCFrame, cameraAlpha)

	-- Rotate Character
	local flatDirection = Vector3.new(direction.X, 0, direction.Z)
	local desiredRotation = CFrame.new(HumanoidRootPart.Position, HumanoidRootPart.Position + flatDirection)
	HumanoidRootPart.CFrame = HumanoidRootPart.CFrame:Lerp(desiredRotation, charAlpha)
end

--// Toggle Lock-On
local function toggleLockOn()
	if isLockedOn then
		isLockedOn = false
		target = nil
	else
		target = getNearestTarget()
		if target then
			isLockedOn = true
		end
	end
end

--// Input Handling
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == LOCK_KEY then
		toggleLockOn()
	end
end)

--// Update Loop
RunService.RenderStepped:Connect(function(deltaTime)
	if isLockedOn and target then
		updateLockOn(deltaTime)
	end
end)

return LockOnModule 