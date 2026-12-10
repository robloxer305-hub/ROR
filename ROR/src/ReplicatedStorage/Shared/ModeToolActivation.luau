local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModeToolActivation = {}

local DEFAULT_COOLDOWN_SECONDS = 120

function ModeToolActivation.bind(tool: Tool, cooldownSeconds: number?)
	if not tool or not tool:IsA("Tool") then
		return function() end
	end

	cooldownSeconds = cooldownSeconds or DEFAULT_COOLDOWN_SECONDS

	if tool:GetAttribute("Cooldown") == nil then
		tool:SetAttribute("Cooldown", 0)
	end
	if tool:GetAttribute("CooldownEnd") == nil then
		tool:SetAttribute("CooldownEnd", 0)
	end

	local modesFolder = ReplicatedStorage:WaitForChild("Modes")
	local modeFolder = modesFolder:FindFirstChild(tool.Name)
	local activateEvent = modeFolder and modeFolder:FindFirstChild("ActivateAwakening")

	local debounce = false
	local function onCooldown(): boolean
		local cooldown = tool:GetAttribute("Cooldown")
		local cooldownEnd = tool:GetAttribute("CooldownEnd")
		if type(cooldown) == "number" and type(cooldownEnd) == "number" then
			return cooldownEnd - os.clock() > 0
		end
		return false
	end

	local function trigger()
		if debounce or onCooldown() then
			return
		end

		debounce = true
		tool:SetAttribute("Cooldown", cooldownSeconds)
		tool:SetAttribute("CooldownEnd", os.clock() + cooldownSeconds)

		if activateEvent and activateEvent:IsA("RemoteEvent") then
			activateEvent:FireServer()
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

	local connections = {
		activateAbility:IsA("BindableEvent") and activateAbility.Event:Connect(trigger),
		tool.Equipped:Connect(trigger),
		tool.Activated:Connect(trigger),
	}

	return function()
		for _, connection in ipairs(connections) do
			if connection then
				connection:Disconnect()
			end
		end
	end
end

function ModeToolActivation.bindCurrentScript(currentScript: LuaSourceContainer): () -> ()
	local tool = currentScript.Parent
	if not tool or not tool:IsA("Tool") then
		return function() end
	end
	return ModeToolActivation.bind(tool)
end

return table.freeze(ModeToolActivation)
