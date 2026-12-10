local ServerStorage = game:GetService("ServerStorage")

local service = require(
	ServerStorage:WaitForChild("ModuleScripts"):WaitForChild("CaseRewardService")
)

service.bindLegacyRemotes()
