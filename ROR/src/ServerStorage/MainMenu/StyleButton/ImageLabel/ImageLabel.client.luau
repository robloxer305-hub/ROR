-- LocalScript under your ImageLabel
local RunService = game:GetService("RunService")
local imgLabel   = script.Parent
local speed      = 90       -- degrees per second

-- Reset rotation
imgLabel.Rotation = 0

-- Every frame, bump the Rotation
RunService.RenderStepped:Connect(function(dt)
	imgLabel.Rotation = (imgLabel.Rotation + speed * dt) % 360
end)
