local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextColorCycler = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TextColorCycler")
)

TextColorCycler.bind(script.Parent, {
	Color3.fromRGB(255, 0, 0),
	Color3.fromRGB(255, 64, 64),
	Color3.fromRGB(128, 0, 128),
	Color3.fromRGB(64, 64, 255),
	Color3.fromRGB(0, 0, 255),
}, 1)
