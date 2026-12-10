-- SERVICES --
local TS = game:GetService("TweenService")
local CS = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local PS = game:GetService("PhysicsService")
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")

-- FOLDERS --
local Modules = RS:WaitForChild("Modules")
local Remotes = RS:WaitForChild("Remotes")
local Hitboxes = RS:WaitForChild("Hitboxes")

local Sounds = RS:WaitForChild("Sounds")
local RunService = game:GetService("RunService")
-- VARIABLES --
local Player = Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local HRP = Character:WaitForChild("HumanoidRootPart")
local Tool = script.Parent

local equippedIdle 
local val = Character:WaitForChild("isBlocking")
local humanoid = Humanoid
local debs = false
local equiped = false
local currentAttackButton = nil -- "M1" or "M2" when that mouse button is active
local isAttacking = false -- Track if player is currently attacking
local isRecovering = false -- Track if player is unknocking/recovering
local runningConn -- Store the running connection to prevent stacking

-- Function to reset all animation states
local function resetAnimationStates()
	if equippedIdle and equippedIdle.IsPlaying then
		equippedIdle:Stop()
	end
	isAttacking = false
	val.Value = false
end

-- Function to initialize/reinitialize idle animation
local function initIdleAnimation()
	local currentHumanoid = Character and Character:FindFirstChild("Humanoid")
	if currentHumanoid then
		-- Clean up existing track if it exists
		if equippedIdle then
			pcall(function()
				equippedIdle:Stop()
				equippedIdle:Destroy()
			end)
			equippedIdle = nil
		end

		equippedIdle = currentHumanoid:LoadAnimation(script.Animations.Idle)
		equippedIdle.Priority = Enum.AnimationPriority.Movement
	end
end

-- Listen for character changes (respawn, etc.)
Player.CharacterAdded:Connect(function(newCharacter)
	wait(0.1) -- Small delay to ensure character is fully loaded
	-- Re-initialize the idle animation for the new character
	initIdleAnimation()
	-- Make sure we reset all animation states when character respawns
	resetAnimationStates()
	-- Ensure the idle animation doesn't start playing right away
	if equippedIdle and equippedIdle.IsPlaying then
		equippedIdle:Stop()
	end
end)

local attackRemote = script:WaitForChild("Attack")
local Equipped = script:WaitForChild("Equipped")

-- Listen for animation state reset events (e.g., when player gets unknocked)
local remotes = game.ReplicatedStorage:WaitForChild("Remotes")
local resetAnimEvent = remotes:FindFirstChild("ResetAnimationState")
if resetAnimEvent then
	resetAnimEvent.OnClientEvent:Connect(function()
		-- Reset animation states when player recovers from being knocked
		isRecovering = true
		resetAnimationStates()
		-- Aggressively stop EVERYTHING to ensure no orphaned idles persist
		local char = Player.Character
		local hum = char and char:FindFirstChild("Humanoid")
		if hum then
			for _, track in ipairs(hum:GetPlayingAnimationTracks()) do
				pcall(function() track:Stop(0) end)
			end
		end

		if equippedIdle then
			equippedIdle:Stop(0)
		end
		-- Re-unblock just in case
		attackRemote:FireServer("Unblock")

		task.delay(1, function()
			isRecovering = false
		end)
	end)
end

-- MODULES --
local skillsGuiTemplate = script:FindFirstChild("SkillsGUI")
local currentSkillsGui
local mobileConns = {}
-- Animation will be initialized when character is equipped

local function disconnectMobileConns()
	for _, c in ipairs(mobileConns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	mobileConns = {}
end

local function bindMobileButtons()
	if not UIS.TouchEnabled then return end
	local pg = Player:FindFirstChild("PlayerGui") or Player:WaitForChild("PlayerGui")
	local mobileGui = pg:FindFirstChild("MobileGUI")
	if not mobileGui then return end
	local frame = mobileGui:FindFirstChild("MobileFrame")
	if not frame then return end
	local container = frame:FindFirstChild("MobileButtons") or frame

	local attackBtn = container:FindFirstChild("Attack")
	local heavyBtn = container:FindFirstChild("heavy") or container:FindFirstChild("Heavy")
	local blockBtn = container:FindFirstChild("Block")
	local rBtn = container:FindFirstChild("R")
	local gBtn = container:FindFirstChild("G")

	if attackBtn and attackBtn:IsA("GuiButton") then
		table.insert(mobileConns, attackBtn.Activated:Connect(function()
			if Player.Character and Player.Character:FindFirstChild("PBSTUN") then return end
			if not Humanoid or Humanoid.Health <= 0 then return end

			local isKnocked = Character:GetAttribute("Knocked") == true
			local Disabled = Character and Character:FindFirstChild("Disabled")
			if Disabled and not isKnocked then return end

			isAttacking = true
			-- Stop idle animation when starting attack
			if equippedIdle then
				equippedIdle:Stop()
			end
			attackRemote:FireServer("Attack", false)

			coroutine.wrap(function()
				local noJumpValue = Instance.new("BoolValue")
				noJumpValue.Name = "noJump"
				noJumpValue.Parent = Character
				-- Reset attacking state after attack completes
				isAttacking = false
				game.Debris:AddItem(noJumpValue, 1.4)
			end)()
		end))
	end

	if heavyBtn and heavyBtn:IsA("GuiButton") then
		table.insert(mobileConns, heavyBtn.Activated:Connect(function()
			if Player.Character and Player.Character:FindFirstChild("PBSTUN") then return end
			if not Humanoid or Humanoid.Health <= 0 then return end

			local isKnocked = Character:GetAttribute("Knocked") == true
			local Disabled = Character and Character:FindFirstChild("Disabled")
			if Disabled and not isKnocked then return end

			isAttacking = true
			-- Stop idle animation when starting attack
			if equippedIdle then
				equippedIdle:Stop()
			end
			attackRemote:FireServer("M2", false)
			-- Reset attacking state after attack completes
			isAttacking = false
		end))
	end

	if blockBtn and blockBtn:IsA("GuiButton") then
		table.insert(mobileConns, blockBtn.MouseButton1Down:Connect(function()
			if Player.Character and Player.Character:FindFirstChild("PBSTUN") then return end
			if not Humanoid or Humanoid.Health <= 0 then return end

			local isKnocked = Character:GetAttribute("Knocked") == true
			local Disabled = Character and Character:FindFirstChild("Disabled")
			if Disabled and not isKnocked then return end

			val.Value = true
			-- Stop idle animation when starting to block
			if equippedIdle then
				equippedIdle:Stop()
			end
			attackRemote:FireServer("Block")
		end))

		table.insert(mobileConns, blockBtn.MouseButton1Up:Connect(function()
			attackRemote:FireServer("Unblock")
			val.Value = false
		end))
	end

	if rBtn and rBtn:IsA("GuiButton") then
		table.insert(mobileConns, rBtn.Activated:Connect(function()
			if Player.Character and Player.Character:FindFirstChild("PBSTUN") then return end
			if not Humanoid or Humanoid.Health <= 0 then return end

			local isKnocked = Character:GetAttribute("Knocked") == true
			local Disabled = Character and Character:FindFirstChild("Disabled")
			if Disabled and not isKnocked then return end

			isAttacking = true
			-- Stop idle animation when starting ability
			if equippedIdle then
				equippedIdle:Stop()
			end
			attackRemote:FireServer("AbilityR")
		end))
	end

	if gBtn and gBtn:IsA("GuiButton") then
		table.insert(mobileConns, gBtn.Activated:Connect(function()
			if Player.Character and Player.Character:FindFirstChild("PBSTUN") then return end
			if not Humanoid or Humanoid.Health <= 0 then return end

			local isKnocked = Character:GetAttribute("Knocked") == true
			local Disabled = Character and Character:FindFirstChild("Disabled")
			if Disabled and not isKnocked then return end

			isAttacking = true
			-- Stop idle animation when starting ability
			if equippedIdle then
				equippedIdle:Stop()
			end
			attackRemote:FireServer("AbilityG")
		end))
	end
end

Tool.Equipped:Connect(function()
	-- Update character and humanoid references
	Character = Tool.Parent
	Humanoid = Character:WaitForChild("Humanoid")
	HRP = Character:WaitForChild("HumanoidRootPart")
	val = Character:WaitForChild("isBlocking")

	-- Initialize or re-initialize the idle animation when equipping
	initIdleAnimation()

	-- Reset animation state when equipping
	if equippedIdle then
		equippedIdle:Stop()
	end

	-- Disconnect previous running connection if it exists
	if runningConn then
		runningConn:Disconnect()
		runningConn = nil
	end

	runningConn = Character.Humanoid.Running:Connect(function(speed)
		local isKnocked = Character:GetAttribute("Knocked")
		local isRecoveringAttribute = Character:GetAttribute("Recovering")

		if speed == 0 and Equipped.Value == true and not isAttacking and not val.Value and not isKnocked and not isRecovering and not isRecoveringAttribute then -- Walking, not attacking, not blocking, NOT KNOCKED, NOT RECOVERING
			if equippedIdle and not equippedIdle.IsPlaying then
				equippedIdle:Play()
			end
		else -- Moving, not equipped, attacking, blocking, KNOCKED, or RECOVERING
			if equippedIdle and equippedIdle.IsPlaying then
				equippedIdle:Stop()
			end
		end
	end)

	-- Fast-track stopping animations when attribute changes
	Character.AttributeChanged:Connect(function(attr)
		if (attr == "Knocked" and Character:GetAttribute("Knocked")) or (attr == "Recovering" and Character:GetAttribute("Recovering")) then
			if equippedIdle and equippedIdle.IsPlaying then
				equippedIdle:Stop()
			end
		end
	end)

	HRP = Character:WaitForChild("HumanoidRootPart")
	Humanoid = Character:WaitForChild("Humanoid")

	-- Reset animation states on character spawn/respawn
	isAttacking = false
	val.Value = false

	attackRemote:FireServer("Equip")
	attackRemote:FireServer("Unblock")
	val.Value = false
	currentAttackButton = nil
	bindMobileButtons()

	-- Hide Skills GUI
	local pg = Player:FindFirstChild("PlayerGui") or Player:WaitForChild("PlayerGui")
	if currentSkillsGui then
		currentSkillsGui:Destroy()
		currentSkillsGui = nil
	end
	-- Also remove any remaining duplicates by name
	for _, child in ipairs(pg:GetChildren()) do
		if child:IsA("ScreenGui") and child.Name == "SkillsGUI" then
			child:Destroy()
		end
	end

	-- Show Skills GUI (clone from under this LocalScript into PlayerGui)
	if skillsGuiTemplate and not UIS.TouchEnabled then
		-- Clean up any previous instance
		if currentSkillsGui and currentSkillsGui.Parent then
			currentSkillsGui:Destroy()
		end
		local pg = Player:FindFirstChild("PlayerGui") or Player:WaitForChild("PlayerGui")
		-- Remove any stale duplicates named SkillsGUI in PlayerGui
		for _, child in ipairs(pg:GetChildren()) do
			if child:IsA("ScreenGui") and child.Name == "SkillsGUI" then
				child:Destroy()
			end
		end
		currentSkillsGui = skillsGuiTemplate:Clone()
		currentSkillsGui.ResetOnSpawn = false
		currentSkillsGui.Enabled = true
		currentSkillsGui.Parent = pg
	end

end)

Tool.Unequipped:Connect(function()
	disconnectMobileConns()
	if runningConn then
		runningConn:Disconnect()
		runningConn = nil
	end

	if equippedIdle then
		equippedIdle:Stop()
		pcall(function() equippedIdle:Destroy() end)
		equippedIdle = nil
	end
	equiped = false
	resetAnimationStates()

	attackRemote:FireServer("Unequip")

	attackRemote:FireServer("Unblock")
	val.Value = false	
	currentAttackButton = nil

	-- Ensure Skills GUI is fully removed on unequip
	local pg = Player:FindFirstChild("PlayerGui") or Player:WaitForChild("PlayerGui")
	if currentSkillsGui then
		currentSkillsGui:Destroy()
		currentSkillsGui = nil
	end
	for _, child in ipairs(pg:GetChildren()) do
		if child:IsA("ScreenGui") and child.Name == "SkillsGUI" then
			child:Destroy()
		end
	end

end)

UIS.InputBegan:Connect(function(Input, isTyping)
	if isTyping then return end

	if Player.Character:FindFirstChild("PBSTUN") then return end

	if Input.UserInputType == Enum.UserInputType.MouseButton1 then
		-- If RMB is currently active, ignore LMB until it is released
		if currentAttackButton and currentAttackButton ~= "M1" then return end
		if not Humanoid then return end

		if Humanoid.Health > 0 then
			local isKnocked = Character:GetAttribute("Knocked") == true
			local Disabled = Character:FindFirstChild("Disabled")
			if not Disabled or isKnocked then
				currentAttackButton = "M1"

				-- Stop idle animation when starting attack
				if equippedIdle then
					equippedIdle:Stop()
				end
				attackRemote:FireServer("Attack", false)

				coroutine.wrap(function()
					local noJumpValue = Instance.new("BoolValue")
					noJumpValue.Name = "noJump"
					noJumpValue.Parent = Character
					-- Reset attacking state after attack completes
					isAttacking = false
					game.Debris:AddItem(noJumpValue, 1.4)
				end)()
			end
		end

	elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
		-- If LMB is currently active, ignore RMB until it is released
		if currentAttackButton and currentAttackButton ~= "M2" then return end
		if not Humanoid then return end
		if Humanoid.Health > 0 then
			local isKnocked = Character:GetAttribute("Knocked") == true
			local Disabled = Character:FindFirstChild("Disabled")
			if not Disabled or isKnocked then
				currentAttackButton = "M2"

				attackRemote:FireServer("M2", false)
				-- Reset attacking state after attack completes
				isAttacking = false
			end
		end

	elseif Input.KeyCode == Enum.KeyCode.R then
		if not Humanoid or Humanoid.Health <= 0 then return end
		local isKnocked = Character:GetAttribute("Knocked") == true
		local Disabled = Character:FindFirstChild("Disabled")
		if not Disabled or isKnocked then
			isAttacking = true
			-- Stop idle animation when starting ability
			if equippedIdle then
				equippedIdle:Stop()
			end
			attackRemote:FireServer("AbilityR")
			-- Reset attacking state after ability completes
			isAttacking = false
		end

	elseif Input.KeyCode == Enum.KeyCode.G then
		if not Humanoid or Humanoid.Health <= 0 then return end
		local isKnocked = Character:GetAttribute("Knocked") == true
		local Disabled = Character:FindFirstChild("Disabled")
		if not Disabled or isKnocked then
			isAttacking = true
			-- Stop idle animation when starting ability
			if equippedIdle then
				equippedIdle:Stop()
			end
			attackRemote:FireServer("AbilityG")
			-- Reset attacking state after ability completes
			isAttacking = false
		end

	elseif Input.KeyCode == Enum.KeyCode.F then
		if not Humanoid or Humanoid.Health <= 0 then return end
		local isKnocked = Character:GetAttribute("Knocked") == true
		local Disabled = Character:FindFirstChild("Disabled")
		if not Disabled or isKnocked then
			val.Value = true
			-- Stop idle animation when starting to block
			if equippedIdle then
				equippedIdle:Stop()
			end
			attackRemote:FireServer("Block")
		end

	end
end)

UIS.InputEnded:Connect(function(Input, isTyping)
	if isTyping then return end

	if Input.KeyCode == Enum.KeyCode.F then
		attackRemote:FireServer("Unblock")
		val.Value = false
		-- Idle animation might resume if player is stationary and not attacking
	end

	-- Reset current attack button when the corresponding mouse button is released
	if Input.UserInputType == Enum.UserInputType.MouseButton1 then
		if currentAttackButton == "M1" then
			currentAttackButton = nil
		end
	elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
		if currentAttackButton == "M2" then
			currentAttackButton = nil
		end
	end
end)