local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RotatingUIGradient = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RotatingUIGradient")
)

RotatingUIGradient.bind(script.Parent, 40, ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(47, 47, 47)),
	ColorSequenceKeypoint.new(0.33, Color3.fromRGB(110, 110, 110)),
	ColorSequenceKeypoint.new(0.67, Color3.fromRGB(175, 175, 175)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(224, 224, 224)),
}))
