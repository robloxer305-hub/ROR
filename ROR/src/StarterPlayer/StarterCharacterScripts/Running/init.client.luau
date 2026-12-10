-- Made by Vaporized (yt) - FIXED for smooth M1 combos (no animation breaking!)
-- Only modify the CONFIG section unless you know what you're doing.

local plr = game.Players.LocalPlayer
local Character = plr.Character or plr.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local RootPart = Character:WaitForChild("HumanoidRootPart")

-- Services
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CS = game:GetService("CollectionService")
local Camera = workspace.CurrentCamera

----------------- { CONFIGURATION } ---------------------
local config = {
	RunButtons = {Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift},
	RunningCooldown = 0.1,
	Speed = 24,
	RunJumpPower = 45,
	DefaultFieldOfView = 70,
	SprintFieldOfView = 100,
	CameraFOVSprintTime = 1,
	CameraFOVResetTime = 1,
	JumpCooldownEnabled = false,
	JumpCooldownTime = 1.5,
	RunEnabled = true,
	DustEnabled = true,
	DynamicDustColor = true,
	DustSpawnRate = 0.15,
	LinesEnabled = true,
	StopOnClimbing = true,
	CrouchingEnabled = false,
	BlockSpeed = 8
}
---------------------------------------------------------

-- Variables (Defined early for scope)
local originalSpeed = Humanoid.WalkSpeed
local originalJumpPower = Humanoid.JumpPower
local lastPosition = Character.PrimaryPart.Position
local notMoving = true
local isOnGround = true
local Jumped = false
local runDebounce = true
local dustDebounce = true
local jumpDebounce = true
local stateConn

-- Forward declare function slots
local Run, Stop

-- Utility Functions (Defined before any listeners use them)
local function isAttacking()
	return Character:GetAttribute("IsAttacking") == true
end

local function isBlocking()
	local val = Character:FindFirstChild("isBlocking") or plr:FindFirstChild("isBlocking")
	return val and val.Value == true
end

-- FIX: isStunned() now checks the CHARACTER attribute first (set directly by the
-- fixed Misc module), then falls back to the Player attribute, then the CS tag.
-- Previously it only checked Character:GetAttribute("Stunned") but the server
-- was setting the attribute on the Player object — so the check always returned
-- false and the CS tag (which replicates with a small delay) was the only guard,
-- creating a window where the player could walk out of the stun.
local function isStunned()
	if Character:GetAttribute("Stunned") == true then return true end
	if plr:GetAttribute("Stunned") == true then return true end
	if CS:HasTag(Character, "Stunned") then return true end
	return false
end

local function getAutoRun()
	return plr:GetAttribute("AutoRun") == true
end

local function isMovingForward()
	local md = Humanoid.MoveDirection
	if md.Magnitude <= 0.1 then return false end
	local camForward = Vector3.new(Camera.CFrame.LookVector.X, 0, Camera.CFrame.LookVector.Z)
	if camForward.Magnitude < 0.05 then return false end
	camForward = camForward.Unit
	local moveDir = Vector3.new(md.X, 0, md.Z).Unit
	return moveDir:Dot(camForward) > 0.05
end

-- Animations
local Animator = Humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", Humanoid)
local RunAnim = Animator:LoadAnimation(script:WaitForChild("Sprint"))
local JumpAnim = Animator:LoadAnimation(script:WaitForChild("Jump"))
RunAnim.Priority = Enum.AnimationPriority.Movement
JumpAnim.Priority = Enum.AnimationPriority.Movement

-- Stop function
Stop = function()
	if RootPart:GetAttribute("IsRunning") then
		RootPart:SetAttribute("IsRunning", false)
		RunAnim:Stop(0.2)
		if not isStunned() then
			Humanoid.WalkSpeed = originalSpeed
			Humanoid.JumpPower = originalJumpPower
		end
		TweenService:Create(Camera, TweenInfo.new(config.CameraFOVResetTime), {FieldOfView = config.DefaultFieldOfView}):Play()
	end
end

-- Run function
Run = function()
	if isAttacking() or isBlocking() or isStunned() then
		Stop()
		return
	end
	if not runDebounce then return end
	if not RootPart:GetAttribute("IsRunning") and RootPart:GetAttribute("RunEnabled") and isOnGround and isMovingForward() then
		runDebounce = false
		RootPart:SetAttribute("IsRunning", true)
		RunAnim:Play(0.2)
		Humanoid.WalkSpeed = config.Speed
		Humanoid.JumpPower = config.RunJumpPower
		TweenService:Create(Camera, TweenInfo.new(config.CameraFOVSprintTime), {FieldOfView = config.SprintFieldOfView}):Play()
		task.delay(config.RunningCooldown, function()
			runDebounce = true
		end)
	end
end

-- Attribute setup
local function setupAttributes()
	if RootPart:GetAttribute("IsRunning") == nil then
		RootPart:SetAttribute("IsRunning", false)
	end
	if RootPart:GetAttribute("RunEnabled") == nil then
		RootPart:SetAttribute("RunEnabled", config.RunEnabled)
	end
end
setupAttributes()

-- State handler
local function onStateChanged(_, newState)
	if newState == Enum.HumanoidStateType.Jumping then
		if not Jumped and RootPart:GetAttribute("IsRunning") then
			Jumped = true
			jumpDebounce = false
			RunAnim:Stop(0.2)
			JumpAnim:Play()
			if config.JumpCooldownEnabled then
				Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
				task.delay(config.JumpCooldownTime or 1, function()
					jumpDebounce = true
					Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
				end)
			end
		end
	elseif newState == Enum.HumanoidStateType.Landed then
		Jumped = false
		if RootPart:GetAttribute("IsRunning") and not RunAnim.IsPlaying then
			RunAnim:Play(0.2)
		end
	elseif newState == Enum.HumanoidStateType.Freefall then
		if RootPart:GetAttribute("IsRunning") then
			RunAnim:Stop(0.2)
		end
	end

	if RootPart:GetAttribute("IsRunning") then
		if newState == Enum.HumanoidStateType.Physics
			or newState == Enum.HumanoidStateType.Seated
			or newState == Enum.HumanoidStateType.Swimming
			or newState == Enum.HumanoidStateType.Dead
			or (config.StopOnClimbing and newState == Enum.HumanoidStateType.Climbing) then
			Stop()
		end
	end
end

-- Connections handler
local function bindConnections()
	if stateConn then stateConn:Disconnect() end
	stateConn = Humanoid.StateChanged:Connect(onStateChanged)

	Character:GetAttributeChangedSignal("IsAttacking"):Connect(function()
		if isAttacking() then
			if RootPart:GetAttribute("IsRunning") then
				Stop()
			end
		else
			if getAutoRun() and isMovingForward() and isOnGround and not isBlocking() and not isStunned() then
				task.delay(0.1, function()
					if not isAttacking() then
						Run()
					end
				end)
			end
		end
	end)

	-- FIX: Listen for the Stunned attribute on the CHARACTER directly.
	-- When the stun starts we immediately freeze the client-side speed;
	-- when it ends we restore it. This fires in the same frame as the
	-- server sets the attribute, with zero replication delay.
	Character:GetAttributeChangedSignal("Stunned"):Connect(function()
		if isStunned() then
			-- Stun just applied — freeze immediately on the client.
			if RootPart:GetAttribute("IsRunning") then
				Stop()
			end
			Humanoid.WalkSpeed = 0
			Humanoid.JumpPower = 0
		else
			-- Stun just lifted — restore speeds (only if not still attacking/blocking).
			if not isAttacking() and not isBlocking() then
				Humanoid.WalkSpeed = originalSpeed
				Humanoid.JumpPower = originalJumpPower
			end
		end
	end)
end
bindConnections()

-- Character update helper
local function rebindCharacter(newChar)
	Character = newChar
	Humanoid = newChar:WaitForChild("Humanoid")
	RootPart = newChar:WaitForChild("HumanoidRootPart")
	Animator = Humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", Humanoid)
	RunAnim = Animator:LoadAnimation(script:WaitForChild("Sprint"))
	JumpAnim = Animator:LoadAnimation(script:WaitForChild("Jump"))
	RunAnim.Priority = Enum.AnimationPriority.Movement
	JumpAnim.Priority = Enum.AnimationPriority.Movement
	originalSpeed = Humanoid.WalkSpeed
	originalJumpPower = Humanoid.JumpPower
	lastPosition = Character.PrimaryPart.Position

	setupAttributes()
	bindConnections()
end
plr.CharacterAdded:Connect(rebindCharacter)

-- UI/Input
local function bindMobileRunButton()
	if not UIS.TouchEnabled then return end
	local pg = plr:WaitForChild("PlayerGui")
	local mobileGui = pg:FindFirstChild("MobileGUI")
	if not mobileGui then return end
	local frame = mobileGui:FindFirstChild("MobileFrame")
	if not frame then return end
	local container = frame:FindFirstChild("MobileButtons") or frame
	local runBtn = container:FindFirstChild("Run") or container:FindFirstChild("Sprint")
	if not (runBtn and runBtn:IsA("GuiButton")) then return end

	runBtn.MouseButton1Down:Connect(function()
		if config.CrouchingEnabled and RootPart:GetAttribute("IsCrouching") then return end
		if isAttacking() then return end
		plr:SetAttribute("AutoRun", true)
		Run()
	end)
	runBtn.MouseButton1Up:Connect(function()
		plr:SetAttribute("AutoRun", false)
		Stop()
	end)
end
bindMobileRunButton()

UIS.InputBegan:Connect(function(input, isTyping)
	if isTyping then return end
	local runKey = false
	local runKeys = typeof(config.RunButtons) == "table" and config.RunButtons or {config.RunButtons}
	for _, key in runKeys do
		if input.KeyCode == key then runKey = true break end
	end

	if runKey then
		if isAttacking() then return end
		if config.CrouchingEnabled and RootPart:GetAttribute("IsCrouching") then return end
		if not RootPart:GetAttribute("IsRunning") then
			Run()
		else
			Stop()
		end
	end
end)

-- Heartbeat loop
RunService.Heartbeat:Connect(function()

	-- FIX: Stun is now handled in its own branch BEFORE the attacking branch.
	-- Previously both were merged into one `if isAttacking() or isStunned()` block
	-- that only called Stop() if sprinting and never explicitly set WalkSpeed = 0
	-- for a normally-walking player. That left a window where a stunned-but-walking
	-- player kept their full walk speed until the CS tag eventually replicated.
	if isStunned() then
		-- Hard-enforce zero movement on the client every frame while stunned.
		Humanoid.WalkSpeed = 0
		Humanoid.JumpPower = 0
		if RootPart:GetAttribute("IsRunning") then
			Stop()
		end
		return
	end

	if isAttacking() then
		-- Allow reduced movement speed during M1 combo, but stop a sprint.
		if Character:GetAttribute("M1Attacking") == true then
			Humanoid.WalkSpeed = 22
		end
		if RootPart:GetAttribute("IsRunning") then
			Stop()
		end
		return
	end

	if isBlocking() then
		if RootPart:GetAttribute("IsRunning") then
			Stop()
		end
		Humanoid.WalkSpeed = config.BlockSpeed
		return
	end

	if getAutoRun() and not RootPart:GetAttribute("IsRunning") and isOnGround and isMovingForward() then
		Run()
	end

	notMoving = Humanoid.MoveDirection.Magnitude < 0.1
	if notMoving and RootPart:GetAttribute("IsRunning") then
		Stop()
	end

	if RootPart:GetAttribute("IsRunning") and not isMovingForward() then
		Stop()
	end

	if RootPart:GetAttribute("IsRunning") and not RootPart:GetAttribute("RunEnabled") then
		Stop()
	end

	isOnGround = Humanoid.FloorMaterial ~= Enum.Material.Air

	-- Dust VFX
	if config.DustEnabled and isOnGround and RootPart:GetAttribute("IsRunning") and dustDebounce then
		dustDebounce = false
		local rayParams = RaycastParams.new()
		rayParams.FilterDescendantsInstances = {Character}
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		local rayResult = workspace:Raycast(RootPart.Position + Vector3.new(0, 1, 0), Vector3.new(0, -4.5, 0), rayParams)

		local dustTemplate = game.ReplicatedStorage:FindFirstChild("VFX") and game.ReplicatedStorage.VFX:FindFirstChild("Dust")
		if dustTemplate then
			local dust = dustTemplate:Clone()
			dust.Position = RootPart.Position + Vector3.new(0, -2.5, 0)
			dust.Parent = workspace.FX
			dust.Name = "RunDust"

			if config.DynamicDustColor and rayResult then
				local hitPart = rayResult.Instance
				if hitPart and hitPart:IsA("BasePart") then
					dust.Attachment.Dust.Color = ColorSequence.new{
						ColorSequenceKeypoint.new(0, hitPart.Color),
						ColorSequenceKeypoint.new(1, hitPart.Color)
					}
				end
			else
				dust.Attachment.Dust.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
			end

			dust.Attachment.Dust:Emit(1)
			game.Debris:AddItem(dust, 0.8)
			task.delay(config.DustSpawnRate, function() dustDebounce = true end)
		end
	end

	-- Lines VFX
	if config.LinesEnabled and RootPart:GetAttribute("IsRunning") then
		local currentPosition = Character.PrimaryPart.Position
		local lastGroundedPosition = Vector3.new(lastPosition.X, currentPosition.Y, lastPosition.Z)
		for i = 1, math.random(0,1) do
			local rp = Instance.new("Part")
			rp.Anchored = true
			rp.CanCollide = false
			rp.Name = "RunParticle"
			rp.Material = Enum.Material.SmoothPlastic
			rp.CanQuery = false
			rp.Size = Vector3.new(0.03, 0.03, math.random(175, 325)/100)
			local transparentValues = {0.5, 0.6, 0.7, 0.8}
			local colors = {
				Color3.fromRGB(107, 107, 107),
				Color3.fromRGB(175, 175, 175),
				Color3.fromRGB(148, 148, 148)
			}
			rp.Color = colors[math.random(1, #colors)]
			rp.Transparency = transparentValues[math.random(1, #transparentValues)]

			local dirCFrame = CFrame.new(lastGroundedPosition, Vector3.new(currentPosition.X, lastGroundedPosition.Y, currentPosition.Z))
			dirCFrame = dirCFrame * CFrame.new(0, -1.3, 1.5)
			rp.CFrame = dirCFrame * CFrame.new(math.random(-15, 15)/10, math.random(-2.5, 2.5), math.random(-2, 2))

			rp.Parent = workspace.FX
			game.Debris:AddItem(rp, 0.75)
			TweenService:Create(rp, TweenInfo.new(0.75), {
				Transparency = 1,
				Size = Vector3.new(0, 0, 0),
				CFrame = rp.CFrame * CFrame.new(0, 0, math.random(25, 40)/10)
			}):Play()
		end
	end

	lastPosition = Character.PrimaryPart.Position
end)