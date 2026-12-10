local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AbilityToolController = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AbilityToolController")
)

AbilityToolController.bind(script, {
	cooldown = 8,
	animationName = "JawBreaker",
})