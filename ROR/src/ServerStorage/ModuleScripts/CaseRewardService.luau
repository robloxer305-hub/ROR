local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CaseRewardService = {}

local playerDebounce = {}

local function removeMatchingTools(player: Player, toolNames: {[string]: boolean})
	local containers = {}
	local backpack = player:FindFirstChild("Backpack")
	if backpack then
		table.insert(containers, backpack)
	end
	if player.Character then
		table.insert(containers, player.Character)
	end

	for _, container in ipairs(containers) do
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") and toolNames[tool.Name] then
				tool:Destroy()
			end
		end
	end
end

function CaseRewardService.bindRemote(remote: RemoteEvent?)
	if not remote or not remote:IsA("RemoteEvent") then
		return function() end
	end

	local tools = ServerStorage:WaitForChild("Tools")
	local connection = remote.OnServerEvent:Connect(function(player: Player, item: string)
		local userId = player.UserId
		if playerDebounce[userId] then
			return
		end

		playerDebounce[userId] = true
		task.delay(2, function()
			playerDebounce[userId] = nil
		end)

		if type(item) ~= "string" then
			return
		end

		local unboxedTool = tools:FindFirstChild(item)
		if not unboxedTool or not unboxedTool:IsA("Tool") then
			warn("Item not found in ServerStorage.Tools: " .. item)
			return
		end

		local toolNames = {}
		for _, tool in ipairs(tools:GetChildren()) do
			if tool:IsA("Tool") then
				toolNames[tool.Name] = true
			end
		end
		removeMatchingTools(player, toolNames)

		task.wait(0.1)
		local backpack = player:FindFirstChild("Backpack")
		if not backpack or backpack:FindFirstChild(item) then
			return
		end

		local clone = unboxedTool:Clone()
		clone:SetAttribute("Origin", "Case")
		clone.Parent = backpack
	end)

	return function()
		connection:Disconnect()
	end
end

function CaseRewardService.bindLegacyRemotes()
	local caseRemotes = ReplicatedStorage:FindFirstChild("CaseRemotes")
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")

	local disconnectors = {}
	if caseRemotes then
		table.insert(disconnectors, CaseRewardService.bindRemote(caseRemotes:FindFirstChild("GetItem")))
	end
	if remotes then
		table.insert(disconnectors, CaseRewardService.bindRemote(remotes:FindFirstChild("GetItem")))
	end

	return function()
		for _, disconnect in ipairs(disconnectors) do
			disconnect()
		end
	end
end

return table.freeze(CaseRewardService)
