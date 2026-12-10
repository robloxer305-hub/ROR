local SetCoreRetries = 0
local MAX_RETRIES = 8
local COOLDOWN_TIME = 10

local player = game.Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

-- Function to create the floating timer UI
local function createTimerUI(parent)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ResetTimer"
	billboard.Size = UDim2.new(0, 100, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true

	local label = Instance.new("TextLabel")
	label.Parent = billboard
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.Font = Enum.Font.Michroma
	label.Text = ""

	billboard.Parent = parent
	return billboard, label
end

-- Core Reset Logic
local function bindReset()
	local success, err = pcall(function()
		game:GetService("StarterGui"):SetCore("ResetButtonCallback", false)
	end)

	if not success and SetCoreRetries < MAX_RETRIES then
		SetCoreRetries += 1
		task.wait(1)
		bindReset()
	elseif success then
		local resetBindable = Instance.new("BindableEvent")
		resetBindable.Event:Connect(function()
			startCustomReset()
		end)
		game:GetService("StarterGui"):SetCore("ResetButtonCallback", resetBindable)
	end
end

function startCustomReset()
	character = player.Character
	humanoid = character and character:FindFirstChild("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")

	if not humanoid or humanoid.Health <= 0 then return end
	if character:FindFirstChild("ResetTimer") then return end -- Prevent double-triggering

	local startHealth = humanoid.Health
	local isCancelled = false

	-- Create and setup the UI
	local billboard, label = createTimerUI(character)

	-- 1. Damage Detection
	local damageConnection = humanoid.HealthChanged:Connect(function(currentHealth)
		if currentHealth < startHealth then
			isCancelled = true
			label.Text = "CANCELLED (Damage)"
			label.TextColor3 = Color3.fromRGB(255, 0, 0)
		end
	end)

	-- 2. Movement Detection
	local moveConnection = humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
		if humanoid.MoveDirection.Magnitude > 0 then
			isCancelled = true
			label.Text = "CANCELLED (Movement)"
			label.TextColor3 = Color3.fromRGB(255, 0, 0)
		end
	end)

	-- Countdown Loop
	for i = COOLDOWN_TIME, 0, -0.1 do
		if isCancelled then break end
		label.Text = string.format("Resetting: %.1fs", i)
		task.wait(0.1)
	end

	-- Final Action
	damageConnection:Disconnect()
	moveConnection:Disconnect()

	if not isCancelled and humanoid.Health > 0 then
		humanoid.Health = 0
	else
		-- Remove UI after a short delay if it was cancelled
		task.wait(1)
	end

	billboard:Destroy()
end

-- Initial Setup
bindReset()
player.CharacterAdded:Connect(function(newChar)
	character = newChar
	humanoid = newChar:WaitForChild("Humanoid")
	bindReset()
end)