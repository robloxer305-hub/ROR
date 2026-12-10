-- Health Bar Script (ImageLabel)
-- Place this LocalScript inside the ImageLabel (the fill bar)

local Players = game:GetService("Players")
local player = Players.LocalPlayer

local bar = script.Parent
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local maxSize = bar.Size -- Full size of the bar

local function updateHealth()
	local healthPercent = humanoid.Health / humanoid.MaxHealth
	bar.Size = UDim2.new(
		maxSize.X.Scale * healthPercent,
		maxSize.X.Offset * healthPercent,
		maxSize.Y.Scale,
		maxSize.Y.Offset
	)
end

-- Update when health changes
humanoid.HealthChanged:Connect(updateHealth)

-- Update when max health changes (important for buffs)
humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(updateHealth)

-- Reset on respawn
player.CharacterAdded:Connect(function(char)
	character = char
	humanoid = char:WaitForChild("Humanoid")
	maxSize = bar.Size
	updateHealth()

	humanoid.HealthChanged:Connect(updateHealth)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(updateHealth)
end)

-- Initial update
updateHealth()
