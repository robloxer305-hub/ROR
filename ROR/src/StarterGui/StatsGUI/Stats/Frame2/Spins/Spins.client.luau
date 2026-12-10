local player = game.Players.LocalPlayer
local stats = player:WaitForChild("leaderstats")
local spins = stats:WaitForChild("Spins")
local label = script.Parent

local function update()
	label.Text = "Spins: " .. tostring(spins.Value)
end

spins:GetPropertyChangedSignal("Value"):Connect(update)
update()