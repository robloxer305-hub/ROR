local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GangShoutToolController = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GangShoutToolController")
)

GangShoutToolController.bind(script, "
BlackDragonShoutEvent
")