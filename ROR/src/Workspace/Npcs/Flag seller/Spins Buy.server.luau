-- Get reference to the ProximityPrompt
local prompt = script.Parent:FindFirstChildOfClass("ProximityPrompt")
if not prompt then
	warn("No ProximityPrompt found in parent!")
	return
end

-- Define the cost and spin reward
local cost = 1
local spinReward = 1

-- Reference to ShowPopup RemoteEvent
local showPopupEvent = game.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShowPopup")

prompt.Triggered:Connect(function(player)
	-- Get the leaderstats folder for the player
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		warn("No leaderstats found for player " .. player.Name)
		return
	end

	-- Retrieve the Money and Spins stats
	local money = leaderstats:FindFirstChild("Yen")
	local spins = leaderstats:FindFirstChild("Spins")

	if money and spins then
		if money.Value >= cost then
			-- Deduct the money and award a spin
			money.Value = money.Value - cost
			spins.Value = spins.Value + spinReward
			print(player.Name .. " was charged " .. cost .. " Yen and awarded " .. spinReward .. " spin.")

			-- Fire popup messages
			local msgs = {
				{ text = "-" .. cost .. " Yen", color = Color3.fromRGB(255, 0, 0) },
				{ text = "+" .. spinReward .. " Spin", color = Color3.fromRGB(0, 170, 255) },
			}

			local positions = {
				UDim2.new(0.5, 0, 0.2, -10), -- Yen deduction
				UDim2.new(0.5, 0, 0.2, 15),  -- Spin reward
			}

			showPopupEvent:FireClient(player, msgs, 2.5, nil, positions)

		else
			print(player.Name .. " does not have enough money!")

			-- Optional: show popup for insufficient funds
			local msgs = {
				{ text = "Not enough Yen!", color = Color3.fromRGB(255, 0, 0) },
			}
			showPopupEvent:FireClient(player, msgs, 2.5)
		end
	else
		warn("Either 'Yen' or 'Spins' stat is missing for player " .. player.Name)
	end
end)