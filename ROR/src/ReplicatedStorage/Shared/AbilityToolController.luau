local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local AbilityToolController = {}

local function ensureSlotUI(tool: Tool)
	local slotGui = tool:FindFirstChild("ToolGui")
	if slotGui and slotGui:IsA("ScreenGui") then
		local back = slotGui:FindFirstChild("Back")
		return slotGui,
			back and back:FindFirstChild("Bar"),
			slotGui:FindFirstChild("Text")
	end

	slotGui = Instance.new("ScreenGui")
	slotGui.Name = "ToolGui"
	slotGui.ResetOnSpawn = false
	slotGui.Enabled = true
	slotGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	slotGui.DisplayOrder = 10
	slotGui.Parent = tool

	local cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.AnchorPoint = Vector2.new(0.5, 0.5)
	cover.Position = UDim2.fromScale(0.5, 0.5)
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = Color3.fromRGB(25, 120, 255)
	cover.BackgroundTransparency = 0.8
	cover.BorderSizePixel = 0
	cover.Parent = slotGui

	local coverText = Instance.new("TextLabel")
	coverText.Name = "CoverText"
	coverText.AnchorPoint = Vector2.new(0.5, 0.5)
	coverText.Position = UDim2.fromScale(0.5, 0.5)
	coverText.Size = UDim2.new(1, -6, 0, 16)
	coverText.BackgroundTransparency = 1
	coverText.Text = "READY"
	coverText.Font = Enum.Font.GothamBold
	coverText.TextScaled = true
	coverText.TextColor3 = Color3.fromRGB(255, 255, 255)
	coverText.Parent = slotGui

	local back = Instance.new("Frame")
	back.Name = "Back"
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -2)
	back.Size = UDim2.new(1, -4, 0, 10)
	back.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
	back.BorderSizePixel = 0
	back.Parent = slotGui

	local slotBar = Instance.new("Frame")
	slotBar.Name = "Bar"
	slotBar.AnchorPoint = Vector2.new(0, 0)
	slotBar.Position = UDim2.new(0, 0, 0, 0)
	slotBar.Size = UDim2.fromScale(1, 1)
	slotBar.BackgroundColor3 = Color3.fromRGB(50, 200, 255)
	slotBar.BorderSizePixel = 0
	slotBar.Parent = back

	local uiCornerBack = Instance.new("UICorner")
	uiCornerBack.CornerRadius = UDim.new(0, 3)
	uiCornerBack.Parent = back

	local uiCornerBar = Instance.new("UICorner")
	uiCornerBar.CornerRadius = UDim.new(0, 3)
	uiCornerBar.Parent = slotBar

	local slotText = Instance.new("TextLabel")
	slotText.Name = "Text"
	slotText.AnchorPoint = Vector2.new(0.5, 0)
	slotText.Position = UDim2.new(0.5, 0, 0, 2)
	slotText.Size = UDim2.new(1, -4, 0, 14)
	slotText.BackgroundTransparency = 1
	slotText.TextColor3 = Color3.fromRGB(255, 255, 255)
	slotText.TextScaled = true
	slotText.Font = Enum.Font.Gotham
	slotText.Text = "READY"
	slotText.Parent = slotGui

	return slotGui, slotBar, slotText
end

function AbilityToolController.bind(sourceScript: LuaSourceContainer, options: {
	cooldown: number?,
	animationName: string?,
})
	local player = Players.LocalPlayer
	local tool = sourceScript.Parent
	if not tool or not tool:IsA("Tool") then
		return function() end
	end

	local attackRemote = sourceScript:FindFirstChild("Attack")
	if not attackRemote then
		attackRemote = sourceScript:WaitForChild("Attack", 5)
	end

	local cooldown = options.cooldown or 8
	local animationName = options.animationName or "JawBreaker"
	local ready = true
	local humanoid: Humanoid?

	local character = player.Character
	if character then
		humanoid = character:FindFirstChildOfClass("Humanoid")
	end

	local function updateCharacter(newCharacter: Model)
		humanoid = newCharacter:FindFirstChildOfClass("Humanoid")
		task.delay(0.1, function()
			ensureSlotUI(tool)
		end)
	end

	if player.Character then
		updateCharacter(player.Character)
	end

	pcall(function()
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		tool:SetAttribute("IsAbility", true)
	end)

	local slotGui, slotBar, slotText

	local function mountOverlay()
		if tool.Parent == player:FindFirstChild("Backpack") then
			task.defer(function()
				slotGui, slotBar, slotText = ensureSlotUI(tool)
			end)
		end
	end

	mountOverlay()

	local function runCooldown(duration: number)
		slotGui, slotBar, slotText = ensureSlotUI(tool)
		if not slotGui or not slotBar then
			return
		end

		slotBar.Size = UDim2.fromScale(1, 1)
		if slotText then
			slotText.Text = string.format("%0.1fs", duration)
		end

		local started = time()
		local connection
		connection = RunService.Heartbeat:Connect(function()
			local elapsed = time() - started
			local remain = math.max(0, duration - elapsed)
			slotBar.Size = UDim2.fromScale(1 - math.clamp(elapsed / duration, 0, 1), 1)
			if slotText then
				slotText.Text = remain > 0 and string.format("%0.1fs", remain) or ""
			end
			if remain <= 0 and connection then
				connection:Disconnect()
			end
		end)
	end

	local function activate()
		if not humanoid or humanoid.Health <= 0 or not ready then
			return
		end

		local currentCharacter = player.Character
		if currentCharacter then
			if CollectionService:HasTag(currentCharacter, "Stunned") then
				return
			end
			if player:GetAttribute("Stunned") == true
				or currentCharacter:GetAttribute("AbilityBusy") == true
				or currentCharacter:FindFirstChild("Disabled")
			then
				return
			end
		end

		ready = false
		local animationFolder = sourceScript:FindFirstChild("Animations")
		local animationObject = animationFolder and animationFolder:FindFirstChild(animationName)
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = humanoid
		end
		if animator and animationObject and animationObject:IsA("Animation") then
			animator:LoadAnimation(animationObject):Play()
		end

		if attackRemote and attackRemote:IsA("RemoteEvent") then
			attackRemote:FireServer("Ability")
		end

		pcall(function()
			tool:SetAttribute("Cooldown", cooldown)
			tool:SetAttribute("CooldownEnd", os.clock() + cooldown)
		end)

		runCooldown(cooldown)
		task.delay(cooldown, function()
			ready = true
		end)
	end

	local activateAbility = tool:FindFirstChild("ActivateAbility")
	if not activateAbility then
		activateAbility = Instance.new("BindableEvent")
		activateAbility.Name = "ActivateAbility"
		activateAbility.Parent = tool
	end

	local connections = {}
	table.insert(connections, tool:GetPropertyChangedSignal("Parent"):Connect(mountOverlay))
	table.insert(connections, player.CharacterAdded:Connect(updateCharacter))
	table.insert(connections, tool.Equipped:Connect(function()
		local currentCharacter = player.Character
		local currentHumanoid = currentCharacter and currentCharacter:FindFirstChildOfClass("Humanoid")
		if currentHumanoid then
			currentHumanoid:UnequipTools()
		end
	end))
	if activateAbility:IsA("BindableEvent") then
		table.insert(connections, activateAbility.Event:Connect(activate))
	end

	task.defer(mountOverlay)

	return function()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end
end

return table.freeze(AbilityToolController)
