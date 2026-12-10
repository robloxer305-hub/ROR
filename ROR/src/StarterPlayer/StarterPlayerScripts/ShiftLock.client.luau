local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local UserGameSettings = UserSettings():GetService("UserGameSettings")

script.Parent:WaitForChild("PlayerModule"):WaitForChild("CameraModule"):WaitForChild("MouseLockController"):WaitForChild("BoundKeys").Value = "LeftControl"

if UIS.TouchEnabled then
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	local mobileGui = pg:FindFirstChild("MobileGUI")
	if mobileGui then
		local frame = mobileGui:FindFirstChild("MobileFrame")
		if frame then
			local container = frame:FindFirstChild("MobileButtons") or frame
			local shiftBtn = container:FindFirstChild("ShiftLock")
			if shiftBtn and shiftBtn:IsA("GuiButton") then
				local shiftLockOn = false
				shiftBtn.Activated:Connect(function()
					shiftLockOn = not shiftLockOn
					if shiftLockOn then
						UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
						UserGameSettings.RotationType = Enum.RotationType.CameraRelative
					else
						UIS.MouseBehavior = Enum.MouseBehavior.Default
						UserGameSettings.RotationType = Enum.RotationType.MovementRelative
					end
				end)
			end
		end
	end
end

