local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local frame = script.Parent:WaitForChild("AbilityName")
local cooldownTime = 20
local cooldownActive = false

-- Cooldown overlay
local overlay = Instance.new("Frame")
overlay.Size = UDim2.new(1,0,1,0)
overlay.AnchorPoint = Vector2.new(0,0)
overlay.Position = UDim2.new(0,0,0,0)
overlay.BackgroundColor3 = Color3.fromRGB(0,0,0)
overlay.BackgroundTransparency = 0.4
overlay.ZIndex = 2
overlay.Visible = false
overlay.Parent = frame

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 20)
corner.Parent = overlay

-- Cooldown function
local function startCooldown()
	if cooldownActive then return end
	cooldownActive = true
	overlay.Visible = true
	overlay.Size = UDim2.new(1,0,1,0)

	local tween = TweenService:Create(
		overlay,
		TweenInfo.new(cooldownTime, Enum.EasingStyle.Linear),
		{Size = UDim2.new(0,0,1,0)}
	)
	tween:Play()

	tween.Completed:Connect(function()
		overlay.Visible = false
		cooldownActive = false
	end)
end

-- Activate with R key
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.G then
		startCooldown()
	end
end)
