local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RotatingUIGradient = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RotatingUIGradient")
)

RotatingUIGradient.bind(script.Parent, 60, ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 64, 64)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(128, 0, 128)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(64, 64, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(0, 0, 255)),
}))
