local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Uis = game:GetService("UserInputService")

local SettingsModule
do
	local ok, mod = pcall(function()
		return require(RS.Modules:WaitForChild("Settings"))
	end)
	if ok then
		SettingsModule = mod
	else
		SettingsModule = require(RS.Modules:WaitForChild("Grip&CarrySettings"))
	end
end

Uis.InputBegan:Connect(function(Key,Typing)
	if Typing then
		return
	end

	if Key.KeyCode == SettingsModule.InputSettings.PickUp then
		RS.Remotes.Carry:FireServer()
	end

	if Key.KeyCode == SettingsModule.InputSettings.Grip then
		RS.Remotes.Grip:FireServer()
	end
end)

if Uis.TouchEnabled then
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	local mobileGui = pg:FindFirstChild("MobileGUI")
	if mobileGui then
		local frame = mobileGui:FindFirstChild("MobileFrame")
		if frame then
			local carryBtn = frame:FindFirstChild("Carry")
			local gripBtn = frame:FindFirstChild("Grip")
			if carryBtn and carryBtn:IsA("GuiButton") then
				carryBtn.Activated:Connect(function()
					RS.Remotes.Carry:FireServer()
				end)
			end
			if gripBtn and gripBtn:IsA("GuiButton") then
				gripBtn.Activated:Connect(function()
					RS.Remotes.Grip:FireServer()
				end)
			end
		end
	end
end