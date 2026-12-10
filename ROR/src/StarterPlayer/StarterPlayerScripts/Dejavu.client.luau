-- LocalScript in StarterPlayerScripts

local player = game.Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()
local TweenService = game:GetService("TweenService")

-- ======= Sounds =======
local hoverSound = Instance.new("Sound")
hoverSound.SoundId = "rbxassetid://408524543"
hoverSound.Volume = 1
hoverSound.Parent = playerGui

local clickSound = Instance.new("Sound")
clickSound.SoundId = "rbxassetid://6042053626"
clickSound.Volume = 1
clickSound.Parent = playerGui

-- ======= Click Effect Container =======
local clickGui = Instance.new("ScreenGui")
clickGui.Name = "ClickEffects"
clickGui.ResetOnSpawn = false
clickGui.DisplayOrder = 9999
clickGui.Parent = playerGui

-- ======= Hover Border =======
local function createHoverBorder(button)
	if button:FindFirstChild("HoverStroke") then return end
	local border = Instance.new("UIStroke")
	border.Name = "HoverStroke"
	border.Color = Color3.new(1, 1, 1)
	border.Thickness = 1.5
	border.Parent = button
    border.Transparency = 0.5

	button.MouseLeave:Connect(function()
		border:Destroy()
	end)
end

-- ======= Click Effect =======
local function createClickEffect()
	local clickEffect = Instance.new("Frame")
	clickEffect.Size = UDim2.fromOffset(20, 20)
	clickEffect.Position = UDim2.fromOffset(mouse.X - 10, mouse.Y - 10)
	clickEffect.AnchorPoint = Vector2.new(0.5, 0.5)
	clickEffect.BackgroundColor3 = Color3.new(1, 1, 1)
	clickEffect.BorderSizePixel = 0
	clickEffect.BackgroundTransparency = 0.5
	clickEffect.ZIndex = 1000
	clickEffect.Parent = clickGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = clickEffect

	-- Animate scaling and transparency
	local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local goal = {Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1}
	local tween = TweenService:Create(clickEffect, tweenInfo, goal)
	tween:Play()
	tween.Completed:Connect(function()
		clickEffect:Destroy()
	end)
end

-- ======= Button Setup =======
local function setupButton(button)
	if button:GetAttribute("Connected") then return end
	button:SetAttribute("Connected", true)

	button.MouseEnter:Connect(function()
		hoverSound:Play()
		createHoverBorder(button)
	end)

	button.MouseButton1Click:Connect(function()
		clickSound:Play()
		createClickEffect()
	end)
end

-- ======= Scan UI =======
local function scan(container)
	for _, obj in ipairs(container:GetDescendants()) do
		if obj:IsA("TextButton") or obj:IsA("ImageButton") then
			setupButton(obj)
		end
	end
end

scan(playerGui)

playerGui.DescendantAdded:Connect(function(desc)
	if desc:IsA("TextButton") or desc:IsA("ImageButton") then
		setupButton(desc)
	end
end)
