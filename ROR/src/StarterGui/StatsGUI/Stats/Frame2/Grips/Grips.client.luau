local player = game.Players.LocalPlayer
local stats = player:WaitForChild("leaderstats")
local grips = stats:WaitForChild("Grips")
local label = script.Parent

local function update()
	label.Text = "Grips: " .. tostring(grips.Value)
end

-- Update every time the Grips value changes
grips:GetPropertyChangedSignal("Value"):Connect(update)

-- Run immediately to show the current value
update()