local button = script.Parent
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local setSettingEvent = ReplicatedStorage:WaitForChild("SetPlayerSetting")

-- initial text
local function getValue()
	return player:GetAttribute("WindEnabled") == true
end

local function updateText()
	local on = getValue()
	button.Text = on and "ON" or "OFF"
	button.TextColor3 = on and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
end
updateText()

if player and player.GetAttributeChangedSignal then
	player:GetAttributeChangedSignal("WindEnabled"):Connect(updateText)
end

button.MouseButton1Click:Connect(function()
	if setSettingEvent then
		-- Toggle boolean setting on the server (persists and updates attribute)
		setSettingEvent:FireServer("WindEnabled")
	end
end)
