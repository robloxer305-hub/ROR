local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextColorCycler = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TextColorCycler")
)

TextColorCycler.bind(script.Parent, {
	Color3.fromRGB(255, 102, 0),
	Color3.fromRGB(255, 140, 0),
	Color3.fromRGB(255, 165, 0),
	Color3.fromRGB(255, 215, 0),
	Color3.fromRGB(255, 255, 0),
}, 1)
