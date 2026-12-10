-- Dash_Local (NO GUI)
-- Put this in StarterPlayerScripts (or your existing dash LocalScript location)

local DashKeyBinds = { Enum.KeyCode.Q }

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local Debris            = game:GetService("Debris")
local TweenService      = game:GetService("TweenService")

-- Modules
local LimbTrail = require(ReplicatedStorage:WaitForChild("Modules1").LimbTrail)

local player    = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid  = character:WaitForChild("Humanoid")
local rootPart  = character:WaitForChild("HumanoidRootPart")
local camera    = workspace.CurrentCamera

-- Config --
local DASH_POWER      = 75
local DASH_TIME       = 0.2
local DASH_COOLDOWN   = 2
local ROCK_SPAWN_TIME = 0.45
local ROCK_COUNT      = 15

-- Sound config (set DASH_SOUND_ID or provide ReplicatedStorage.Asset1.DashSound)
local DASH_SOUND_ID              = "rbxassetid://72014632956520"  -- e.g., "rbxassetid://123456789"; if nil, tries Asset1.DashSound
local DASH_SOUND_VOLUME          = 1
local DASH_SOUND_PLAYBACK_SPEED  = 1.1

-- Steering config (shift-lock turning behavior)
local MAX_TURN_DEG_PER_SEC = 540   -- cap turn speed for smooth arcs
local TURN_BIAS_GAIN       = 10    -- higher = more responsive to target direction

-- Plays the dash sound from Asset1.DashSound if available, otherwise uses DASH_SOUND_ID
local function playDashSound()
	local soundParent = rootPart
	local sound
	local okAsset1, asset1 = pcall(function()
		return ReplicatedStorage:FindFirstChild("Asset1")
	end)
	if okAsset1 and asset1 and asset1:FindFirstChild("DashSound") then
		sound = asset1.DashSound:Clone()
	elseif DASH_SOUND_ID then
		sound = Instance.new("Sound")
		sound.SoundId = DASH_SOUND_ID
	end
	if not sound then return end
	sound.Name = "DashSound"
	sound.Volume = DASH_SOUND_VOLUME
	sound.PlaybackSpeed = DASH_SOUND_PLAYBACK_SPEED
	sound.Parent = soundParent
	sound:Play()
	Debris:AddItem(sound, 2)
end

-- Animations loader --
local function createAnim(id)
	local a = Instance.new("Animation")
	a.AnimationId = "rbxassetid://"..id
	return humanoid:FindFirstChild("Animator"):LoadAnimation(a)
end

local DashAnims = {}
pcall(function()
	DashAnims.Forward  = createAnim("75533605197214")
	DashAnims.Backward = createAnim("85661038090897")
	DashAnims.Left     = createAnim("77405094179203")
	DashAnims.Right    = createAnim("110558646147945")
end)

local function GetDashAnimation(isShiftLock)
	if not isShiftLock then
		if DashAnims.Forward then DashAnims.Forward:Play() end
		return
	end
	local W = UserInputService:IsKeyDown(Enum.KeyCode.W)
	local S = UserInputService:IsKeyDown(Enum.KeyCode.S)
	local D = UserInputService:IsKeyDown(Enum.KeyCode.D)
	local A = UserInputService:IsKeyDown(Enum.KeyCode.A)

	if W then
		if DashAnims.Forward then DashAnims.Forward:Play() end
	elseif S then
		if DashAnims.Backward then DashAnims.Backward:Play() end
		return "Backwards"
	elseif D then
		if DashAnims.Right then DashAnims.Right:Play() end
	elseif A then
		if DashAnims.Left then DashAnims.Left:Play() end
	else
		if DashAnims.Forward then DashAnims.Forward:Play() end
	end
end

local function spawnRocks(parent, size, offset, rayHeight, duration)
	local function newRock(dir)
		local p = Instance.new("Part")
		p.Size       = Vector3.new(0,0,0)
		p.Anchored   = true
		p.CanCollide = false
		p.CFrame     = parent.CFrame * CFrame.new(dir, 0, 0)

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { workspace.Lives, character }
		params.IgnoreWater = true

		local result = workspace:Raycast(p.Position, Vector3.new(0, -rayHeight, 0), params)
		if result then
			p.Color    = result.Instance.Color
			p.Material = result.Instance.Material
			p.Position = result.Position
			p.Parent   = workspace:FindFirstChild("FX") or workspace
			TweenService:Create(p, TweenInfo.new(0.25), { Size = Vector3.new(size, size, size) }):Play()
			delay(duration, function()
				TweenService:Create(p, TweenInfo.new(0.5), { Size = Vector3.new(0,0,0) }):Play()
				Debris:AddItem(p, 0.6)
			end)
		else
			p:Destroy()
		end
	end

	newRock(offset)
	newRock(-offset)
end

local isDashing = false
local lastDashTime = 0

-- Helpers for planar steering (XZ only)
local function flattenXZ(v)
	local f = v * Vector3.new(1,0,1)
	if f.Magnitude < 1e-5 then return Vector3.new(0,0,0) end
	return f
end

local function yawOf(dir)
	return math.atan2(dir.X, dir.Z)
end

local function dirFromYaw(y)
	return Vector3.new(math.sin(y), 0, math.cos(y))
end

local function stepYawTowards(currentDir, targetDir, dt)
	local cur = flattenXZ(currentDir).Unit
	local tgt = flattenXZ(targetDir).Unit
	local curYaw = yawOf(cur)
	local tgtYaw = yawOf(tgt)
	local delta = tgtYaw - curYaw
	-- wrap to [-pi, pi]
	delta = (delta + math.pi) % (2*math.pi) - math.pi
	local maxStep = math.rad(MAX_TURN_DEG_PER_SEC) * dt
	local step = math.clamp(delta, -maxStep, maxStep)
	-- add responsiveness bias
	step = step + math.clamp(delta * TURN_BIAS_GAIN * dt, -maxStep, maxStep)
	local newYaw = curYaw + step
	return dirFromYaw(newYaw)
end

local function dashDirection(inputDir, localDir)
	-- Build a camera-aligned frame flattened on Y
	local camPos = camera.CFrame.Position
	local flatLook = (camera.CFrame.LookVector * Vector3.new(1,0,1))
	if flatLook.Magnitude < 1e-4 then flatLook = Vector3.new(0,0,-1) end
	flatLook = flatLook.Unit
	local flatCam = CFrame.lookAt(camPos, camPos + flatLook)

	if not localDir then
		return flatCam:VectorToObjectSpace(inputDir)
	else
		local cf2 = flatCam * CFrame.new(localDir)
		return (cf2.Position - flatCam.Position).Unit
	end
end

-- Dash core (NO GUI calls here)
local function doDash(moveDir)
	-- Cooldown gate
	local now = os.clock()
	if (now - lastDashTime) < DASH_COOLDOWN then return end
	-- Movement gate (pressing while standing still does nothing by design)
	if moveDir.Magnitude == 0 then return end
	-- Short-lived re-entry guard for the current frame
	if isDashing then return end
	isDashing = true
	task.defer(function() isDashing = false end)
	lastDashTime = now

	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(50e3, 0, 50e3)
	bv.Velocity = moveDir.Unit * DASH_POWER
	bv.Parent = rootPart
	Debris:AddItem(bv, DASH_TIME)

	-- Play dash sound
	playDashSound()

	for _, limb in ipairs({"Left Arm","Right Arm","Left Leg","Right Leg"}) do
		if character:FindFirstChild(limb) then
			LimbTrail.bigtrail(character[limb], 0.25)
		end
	end

	local okRing = pcall(function() return ReplicatedStorage.Asset1.Ring end)
	if okRing then
		local ring = ReplicatedStorage.Asset1.Ring:Clone()
		ring.Size   = Vector3.new(0,0,0)
		ring.Parent = workspace:FindFirstChild("Visuals") or workspace
		Debris:AddItem(ring, 0.5)
		ring.CFrame = CFrame.new(rootPart.Position, rootPart.Position + humanoid.MoveDirection) * CFrame.new(0,0,1)
		TweenService:Create(ring, TweenInfo.new(0.2), { Size = Vector3.new(14,14,0.25), Transparency = 1 }):Play()
	end

	local delayPer    = ROCK_SPAWN_TIME / ROCK_COUNT
	local speedFactor = 1
	coroutine.wrap(function()
		for i = 1, ROCK_COUNT do
			spawnRocks(rootPart, 0.5, 1.75, 5, ROCK_SPAWN_TIME)
			task.wait(delayPer)
			if i > ROCK_COUNT * 0.66 then
				speedFactor = 0.2
			elseif i > ROCK_COUNT * 0.33 then
				speedFactor = 0.5
			end
			if bv and bv.Parent then
				bv.Velocity = moveDir.Unit * DASH_POWER * speedFactor
			end
		end
	end)()

	local shiftLock = (UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter)
	local dirFlag = GetDashAnimation(shiftLock)
	if dirFlag == "Backwards" then
		-- optional extension
	end

	if shiftLock then
		humanoid.AutoRotate = false
		local dir = flattenXZ(moveDir).Unit
		local conn = RunService.Heartbeat:Connect(function(dt)
			if not (bv and bv.Parent) then return end
			-- Target direction: prefer current movement; fallback to camera forward
			local desired = flattenXZ(humanoid.MoveDirection)
			if desired.Magnitude < 1e-3 then
				local camFlat = flattenXZ(camera.CFrame.LookVector)
				if camFlat.Magnitude > 0 then desired = camFlat else desired = dir end
			end
			-- Smoothly rotate toward target with turn rate limit
			dir = stepYawTowards(dir, desired, dt)
			bv.Velocity = dir * DASH_POWER * speedFactor
		end)
		task.delay(DASH_TIME, function()
			if conn then conn:Disconnect() end
			humanoid.AutoRotate = true
		end)
	else
		humanoid.AutoRotate = true
	end
end

-- Input listener (only dash input)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.UserInputType == Enum.UserInputType.Keyboard and table.find(DashKeyBinds, input.KeyCode) then
		-- use humanoid.MoveDirection so dash only happens if player is moving (same behavior as before)
		doDash(humanoid.MoveDirection)
	end
end)
