local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RotatingUIGradient = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RotatingUIGradient")
)

RotatingUIGradient.bind(script.Parent, 50, ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 102, 0)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 140, 0)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 165, 0)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 215, 0)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 255, 0)),
}))
