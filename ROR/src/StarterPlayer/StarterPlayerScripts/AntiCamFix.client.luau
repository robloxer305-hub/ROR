-- Anti Camera Break Watchdog
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RuntimeScheduler = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RuntimeScheduler")
)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local function fixCamera()
	local character = player.Character
	if not character then return end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	-- Restore camera if broken
	if camera.CameraType ~= Enum.CameraType.Custom
		or camera.CameraSubject ~= humanoid then

		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
	end
end

-- Fix on character spawn
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid", 5)
	task.wait()

	fixCamera()
end)

-- Continuous safety net (lightweight)
RuntimeScheduler.every(0.2, function()
	fixCamera()
	return true
end)
