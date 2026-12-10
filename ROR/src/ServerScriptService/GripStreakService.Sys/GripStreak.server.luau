local Players = game:GetService("Players")

local function createGripBillboard(character, streakValue)
	local head = character:WaitForChild("Head")

	-- Cleanup old billboard if it exists
	local old = head:FindFirstChild("GripBillboard")
	if old then
		old:Destroy()
	end

	-- Create Billboard
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GripBillboard"
	billboard.Size = UDim2.new(4, 0, 1.5, 0) -- Scaled size (Studs), scales with distance like world objects
	billboard.StudsOffset = Vector3.new(0, 4.5, 0) -- Raised to clear Group Overhead (2.2 + height)
	billboard.AlwaysOnTop = true
	billboard.Parent = head

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(1, 0, 1, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.TextScaled = true
	textLabel.Font = Enum.Font.Michroma
	textLabel.TextColor3 = Color3.fromRGB(170, 0, 0)
	textLabel.TextStrokeTransparency = 0
	textLabel.Parent = billboard

	local function update(val)
		local count = tonumber(val) or 0
		billboard.Enabled = count > 0
		textLabel.Text = tostring(count)
	end

	-- Initial update
	update(streakValue.Value)

	streakValue.Changed:Connect(update)
end

local function setupPlayer(player)
	-- Handle race condition where leaderstats might already exist or be added later
	local leaderstats = player:WaitForChild("leaderstats", 10)
	if not leaderstats then return end -- Should handle this better? But usually essential. Warn?

	local grips = leaderstats:WaitForChild("Grips", 10)
	if not grips then return end

	-- Create a separate Streak value that resets on death
	-- Check if it already exists to avoid duplicates in edge cases
	local streak = player:FindFirstChild("GripStreak")
	if not streak then
		streak = Instance.new("IntValue")
		streak.Name = "GripStreak"
		streak.Value = 0
		streak.Parent = player
	end

	-- Track Grips increments to add to streak
	local lastGrips = grips.Value
	grips.Changed:Connect(function(newGrips)
		-- Only count increment if:
		-- 1. Value increased
		-- 2. Player has a character (avoids initial data load spikes)
		if newGrips > lastGrips and player.Character then
			streak.Value += (newGrips - lastGrips)
		end
		lastGrips = newGrips
	end)

	-- Highest Killstreak Logic
	local highest = leaderstats:WaitForChild("HighestKillstreak", 5) -- Check if user created it
	if highest then
		-- Update Highest if Current > Highest
		streak.Changed:Connect(function(currentStreak)
			if currentStreak > highest.Value then
				highest.Value = currentStreak
			end
		end)
	end

	local function onCharacterAdded(character)
		createGripBillboard(character, streak)

		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			streak.Value = 0
		end)
	end

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

-- Initialize for existing players
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function() setupPlayer(player) end)
end

-- Initialize for new players
Players.PlayerAdded:Connect(setupPlayer)
