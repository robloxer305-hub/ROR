local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CaseSpinController = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CaseSpinController")
)

CaseSpinController.bind(script)