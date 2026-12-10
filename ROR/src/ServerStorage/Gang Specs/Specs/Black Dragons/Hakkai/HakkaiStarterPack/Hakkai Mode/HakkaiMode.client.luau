local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModeToolActivation = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModeToolActivation")
)

ModeToolActivation.bindCurrentScript(script)
