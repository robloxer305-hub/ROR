local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RotatingUIGradient = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RotatingUIGradient")
)

RotatingUIGradient.bind(script.Parent, 45, ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(  0,  80,   0)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB( 34, 139,  34)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB( 60, 179,  34)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(144, 238, 144)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(152, 251, 152)),
}))
