-- LocalScript inside the TextLabel
-- Displays player's current level

local player = game.Players.LocalPlayer
local stats = player:WaitForChild("Stats")
local level = stats:WaitForChild("Level")
local label = script.Parent

label.Text = " " .. level.Value

level:GetPropertyChangedSignal("Value"):Connect(function()
	label.Text = " " .. level.Value
end)
