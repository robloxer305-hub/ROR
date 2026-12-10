local Players = game:GetService("Players")

local AbilityStateController = {}

local function getJumpState(humanoid: Humanoid): boolean
	local useJumpPower = true
	local ok = pcall(function()
		useJumpPower = humanoid.UseJumpPower
	end)
	return ok and useJumpPower or true
end

local function applyFreeze(humanoid: Humanoid)
	if not humanoid or humanoid.Parent == nil then
		return
	end

	local character = humanoid.Parent
	if not character:IsA("Model") then
		return
	end
	if humanoid:GetAttribute("_AbilityBusyActive") == true then
		return
	end

	humanoid:SetAttribute("_AbilityBusyActive", true)
	humanoid:SetAttribute("_AbilityBusyOrigWalkSpeed", humanoid.WalkSpeed)
	humanoid:SetAttribute("_AbilityBusyOrigAutoRotate", humanoid.AutoRotate)

	local useJumpPower = getJumpState(humanoid)
	humanoid:SetAttribute("_AbilityBusyUseJumpPower", useJumpPower)
	if useJumpPower then
		humanoid:SetAttribute("_AbilityBusyOrigJump", humanoid.JumpPower)
	else
		humanoid:SetAttribute("_AbilityBusyOrigJump", humanoid.JumpHeight)
	end

	humanoid.WalkSpeed = 0
	humanoid.AutoRotate = false
	if useJumpPower then
		humanoid.JumpPower = 0
	else
		humanoid.JumpHeight = 0
	end

	local disabled = character:FindFirstChild("Disabled")
	if not disabled then
		disabled = Instance.new("BoolValue")
		disabled.Name = "Disabled"
		disabled.Value = true
		disabled:SetAttribute("_AbilityBusy", true)
		disabled.Parent = character
	end
end

local function clearFreeze(humanoid: Humanoid)
	if not humanoid or humanoid.Parent == nil then
		return
	end

	local character = humanoid.Parent
	if not character:IsA("Model") then
		return
	end
	if humanoid:GetAttribute("_AbilityBusyActive") ~= true then
		return
	end

	humanoid:SetAttribute("_AbilityBusyActive", false)

	local originalWalkSpeed = humanoid:GetAttribute("_AbilityBusyOrigWalkSpeed")
	local originalAutoRotate = humanoid:GetAttribute("_AbilityBusyOrigAutoRotate")
	local useJumpPower = humanoid:GetAttribute("_AbilityBusyUseJumpPower")
	local originalJump = humanoid:GetAttribute("_AbilityBusyOrigJump")

	if typeof(originalWalkSpeed) == "number" and originalWalkSpeed > 0 then
		humanoid.WalkSpeed = originalWalkSpeed
	else
		humanoid.WalkSpeed = 16
	end
	if typeof(originalAutoRotate) == "boolean" then
		humanoid.AutoRotate = originalAutoRotate
	end

	if typeof(originalJump) == "number" then
		if useJumpPower == false then
			humanoid.JumpHeight = originalJump > 0 and originalJump or 7.2
		else
			humanoid.JumpPower = originalJump > 0 and originalJump or 50
		end
	end

	local disabled = character:FindFirstChild("Disabled")
	if disabled and disabled:IsA("BoolValue") and disabled:GetAttribute("_AbilityBusy") == true then
		disabled:Destroy()
	end
end

local function syncCharacter(character: Model)
	if not character or not character:IsA("Model") then
		return
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local function sync()
		if character:GetAttribute("AbilityBusy") == true then
			applyFreeze(humanoid)
		else
			clearFreeze(humanoid)
		end
	end

	character:GetAttributeChangedSignal("AbilityBusy"):Connect(sync)
	sync()
end

function AbilityStateController.attachCharacter(character: Model)
	syncCharacter(character)
end

function AbilityStateController.start()
	for _, player in ipairs(Players:GetPlayers()) do
		player.CharacterAdded:Connect(syncCharacter)
		if player.Character then
			syncCharacter(player.Character)
		end
	end

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(syncCharacter)
		if player.Character then
			syncCharacter(player.Character)
		end
	end)

	workspace.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("Humanoid") then
			syncCharacter(descendant.Parent)
		end
	end)

	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("Humanoid") then
			syncCharacter(descendant.Parent)
		end
	end
end

return table.freeze(AbilityStateController)
