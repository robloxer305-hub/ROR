local button = script.Parent
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local toggleEvent = ReplicatedStorage:WaitForChild("ToggleAutoRun", 10)

-- initial text
local function getValue()
	return player:GetAttribute("AutoRun") == true
end

local function updateText()
	local on = getValue()
	button.Text = on and "ON" or "OFF"
	button.TextColor3 = on and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
end
updateText()

if player and player.GetAttributeChangedSignal then
	player:GetAttributeChangedSignal("AutoRun"):Connect(updateText)
end

button.MouseButton1Click:Connect(function()
	if toggleEvent then
		-- Let server handle toggle and persistence
		toggleEvent:FireServer()
	end
end)
