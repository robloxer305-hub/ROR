local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextColorCycler = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TextColorCycler")
)

TextColorCycler.bind(script.Parent, {
	Color3.fromRGB(0, 100, 0),
	Color3.fromRGB(34, 139, 34),
	Color3.fromRGB(50, 205, 50),
	Color3.fromRGB(144, 238, 144),
}, 1)
