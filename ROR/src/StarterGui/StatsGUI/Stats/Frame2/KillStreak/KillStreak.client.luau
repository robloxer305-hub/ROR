local player = game.Players.LocalPlayer
local stats = player:WaitForChild("leaderstats")
local hks = stats:WaitForChild("HighestKillstreak") -- Ensure this name matches your leaderstats exactly
local label = script.Parent

local function update()
	label.Text = "BestStreak: " .. tostring(hks.Value)
end

-- Update the UI whenever the value changes on the leaderboard
hks:GetPropertyChangedSignal("Value"):Connect(update)

-- Run immediately so it doesn't start blank
update()