
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local button = script.Parent

local settingsGui = player.PlayerGui:WaitForChild("Match")
local settingsFrame = settingsGui:WaitForChild("MatchSys")

-- Blur setup
local blur = Lighting:FindFirstChild("SettingsBlur")
if not blur then
	blur = Instance.new("BlurEffect")
	blur.Name = "SettingsBlur"
	blur.Size = 0
	blur.Parent = Lighting
end

-- Positions
local hiddenPos = UDim2.fromScale(0.5, -0.5)
local shownPos = UDim2.fromScale(0.5, 0.5)

settingsFrame.Visible = false
settingsFrame.Position = hiddenPos

-- Tweens
local openTweenInfo = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local closeTweenInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

local function openSettings()
	settingsFrame.Visible = true

	TweenService:Create(settingsFrame, openTweenInfo, {
		Position = shownPos
	}):Play()

	TweenService:Create(blur, openTweenInfo, {
		Size = 18
	}):Play()
end

local function closeSettings()
	local frameTween = TweenService:Create(settingsFrame, closeTweenInfo, {
		Position = hiddenPos
	})

	frameTween:Play()
	TweenService:Create(blur, closeTweenInfo, {
		Size = 0
	}):Play()

	frameTween.Completed:Once(function()
		settingsFrame.Visible = false
	end)
end

button.MouseButton1Click:Connect(function()
	if settingsFrame.Visible then
		closeSettings()
	else
		openSettings()
	end
end)
