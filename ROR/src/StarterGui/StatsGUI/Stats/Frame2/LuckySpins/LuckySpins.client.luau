local player = game.Players.LocalPlayer
local stats = player:WaitForChild("leaderstats")
local lucky = stats:WaitForChild("LuckySpins")
local label = script.Parent

local function update()
	label.Text = "Lucky Spins: " .. tostring(lucky.Value)
end

lucky:GetPropertyChangedSignal("Value"):Connect(update)
update()