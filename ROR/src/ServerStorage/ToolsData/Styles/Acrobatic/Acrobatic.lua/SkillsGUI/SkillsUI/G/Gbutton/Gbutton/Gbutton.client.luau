--// LocalScript inside your R skill button
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local button = script.Parent
local cooldownTime = 20
local cooldown = false

-- Add UI Corner to the button
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 20)
corner.Parent = button

-- Cooldown overlay (black background)
local cooldownOverlay = Instance.new("Frame")
cooldownOverlay.Size = UDim2.new(1,0,1,0)
cooldownOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
cooldownOverlay.BackgroundTransparency = 1
cooldownOverlay.Visible = false
cooldownOverlay.ZIndex = button.ZIndex + 1
cooldownOverlay.ClipsDescendants = true
cooldownOverlay.Parent = button

local overlayCorner = Instance.new("UICorner")
overlayCorner.CornerRadius = UDim.new(0, 20)
overlayCorner.Parent = cooldownOverlay

-- Blue cooldown fill
local cooldownFill = Instance.new("Frame")
cooldownFill.Size = UDim2.new(1,0,1,0)
cooldownFill.AnchorPoint = Vector2.new(0,1)
cooldownFill.Position = UDim2.new(0,0,1,0)
cooldownFill.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
cooldownFill.BackgroundTransparency = 0.5
cooldownFill.BorderSizePixel = 0
cooldownFill.ZIndex = cooldownOverlay.ZIndex + 1
cooldownFill.Parent = cooldownOverlay

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 20)
fillCorner.Parent = cooldownFill

-- Cooldown timer text
local timerLabel = Instance.new("TextLabel")
timerLabel.AnchorPoint = Vector2.new(0.5, 0.5)
timerLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
timerLabel.Size = UDim2.new(1, 0, 1, 0)
timerLabel.BackgroundTransparency = 1
timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
timerLabel.Font = Enum.Font.GothamBold
timerLabel.TextScaled = true
timerLabel.Visible = false
timerLabel.ZIndex = 200
timerLabel.Parent = cooldownOverlay

-- Cooldown animation
local function startCooldown()
	cooldown = true
	cooldownOverlay.Visible = true
	timerLabel.Visible = true
	cooldownFill.Size = UDim2.new(1,0,1,0)

	local tween = TweenService:Create(
		cooldownFill,
		TweenInfo.new(cooldownTime, Enum.EasingStyle.Linear),
		{Size = UDim2.new(1,0,0,0)}
	)
	tween:Play()

	-- Countdown text update
	task.spawn(function()
		for i = cooldownTime, 0, -1 do
			timerLabel.Text = tostring(i)
			task.wait(1)
		end
	end)

	tween.Completed:Connect(function()
		cooldown = false
		cooldownOverlay.Visible = false
		timerLabel.Visible = false
	end)
end

-- Input detection
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.G and not cooldown then
		startCooldown()
	end
end)
