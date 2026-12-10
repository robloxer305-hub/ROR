local player = game.Players.LocalPlayer
local spinsLabel = script.Parent

local function updateSpins()
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local spins = leaderstats:FindFirstChild("LuckySpins")
		if spins then
			spinsLabel.Text = "LuckySpins " .. spins.Value

			-- Update the label whenever spins change
			spins:GetPropertyChangedSignal("Value"):Connect(function()
				spinsLabel.Text = "LuckySpins " .. spins.Value
			end)
		end
	end
end

-- Wait for leaderstats to load
if player:FindFirstChild("leaderstats") then
	updateSpins()
else
	player.ChildAdded:Connect(function(child)
		if child.Name == "leaderstats" then
			updateSpins()
		end
	end)
end
