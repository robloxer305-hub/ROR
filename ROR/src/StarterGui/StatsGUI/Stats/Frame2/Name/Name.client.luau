local Players = game:GetService("Players")
local player = Players.LocalPlayer
local textLabel = script.Parent

-- We use player.DisplayName to get their chosen nickname
-- If you want their actual username, use player.Name instead
textLabel.Text = "Name: " .. player.DisplayName