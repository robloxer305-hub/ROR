local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GangShoutToolController = {}

function GangShoutToolController.bind(sourceScript: LuaSourceContainer, eventName: string)
	local tool = sourceScript.Parent
	if not tool or not tool:IsA("Tool") then
		return function() end
	end

	local gangShouts = ReplicatedStorage:WaitForChild("GangShouts")
	local shoutEvent = gangShouts:WaitForChild(eventName)
	local cooldownSeconds = 120

	if tool:GetAttribute("Cooldown") == nil then
		tool:SetAttribute("Cooldown", 0)
	end
	if tool:GetAttribute("CooldownEnd") == nil then
		tool:SetAttribute("CooldownEnd", 0)
	end

	local debounce = false
	local function onCooldown(): boolean
		local cooldown = tool:GetAttribute("Cooldown")
		local cooldownEnd = tool:GetAttribute("CooldownEnd")
		return type(cooldown) == "number"
			and type(cooldownEnd) == "number"
			and cooldownEnd - os.clock() > 0
	end

	local function trigger()
		if debounce or onCooldown() then
			return
		end

		debounce = true
		tool:SetAttribute("Cooldown", cooldownSeconds)
		tool:SetAttribute("CooldownEnd", os.clock() + cooldownSeconds)

		if shoutEvent:IsA("RemoteEvent") then
			shoutEvent:FireServer()
		end

		task.delay(0.5, function()
			debounce = false
		end)
	end

	local activateAbility = tool:FindFirstChild("ActivateAbility")
	if not activateAbility then
		activateAbility = Instance.new("BindableEvent")
		activateAbility.Name = "ActivateAbility"
		activateAbility.Parent = tool
	end

	local connections = {}
	if activateAbility:IsA("BindableEvent") then
		table.insert(connections, activateAbility.Event:Connect(trigger))
	end
	table.insert(connections, tool.Equipped:Connect(trigger))
	table.insert(connections, tool.Activated:Connect(trigger))

	return function()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end
end

return table.freeze(GangShoutToolController)
