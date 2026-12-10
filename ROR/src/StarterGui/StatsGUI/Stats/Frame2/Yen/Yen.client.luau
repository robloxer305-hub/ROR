local player = game.Players.LocalPlayer
local stats = player:WaitForChild("leaderstats")
local yen = stats:WaitForChild("Yen")
local label = script.Parent

local function update()
	label.Text = "Yen: " .. tostring(yen.Value)
end

yen:GetPropertyChangedSignal("Value"):Connect(update)
update()