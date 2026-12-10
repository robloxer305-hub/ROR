local TweenService = game:GetService("TweenService")

local button = script.Parent

-- Explicit reference (recommended)
-- Update these to match your UI hierarchy
local player = game.Players.LocalPlayer
local gui = player.PlayerGui:WaitForChild("Bar")
local containerFrame = gui:WaitForChild("Bar") -- holds all buttons/frames

-- Positions
local originalPos = UDim2.new(0.045, 0, 0.5, 0)
local movedPos = UDim2.new(-0.045, 0, 0.5, 0)

containerFrame.Position = originalPos

local tweenInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local isMoved = false

button.MouseButton1Click:Connect(function()
	isMoved = not isMoved

	local targetPos = isMoved and movedPos or originalPos

	TweenService:Create(
		containerFrame,
		tweenInfo,
		{ Position = targetPos }
	):Play()
end)
