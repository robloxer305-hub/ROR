--[[
Awakening Mode ClientScript with Shared Cutscene
Handles both awakener and spectator perspectives showing front-facing view for both.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local Debris            = game:GetService("Debris")
local Players           = game:GetService("Players")

-- Constants
local FACE_TWEEN_TIME  = 3
local FACE_HOLD_TIME   = 2
local DIALOGUE_TEXT    = "Feel the power of Kazutora!"
local DIALOGUE_DISPLAY = 5

-- References
local modesFolder     = ReplicatedStorage:WaitForChild("Modes")
local izanaModeFolder = modesFolder:WaitForChild("Kazutora Mode")
local cutsceneEvent   = izanaModeFolder:WaitForChild("PlayAwakenFaceCutscene")
local animationObject = izanaModeFolder:WaitForChild("AwakeningAnimation")
local soundObject     = izanaModeFolder:WaitForChild("AwakeningSound")

local localPlayer = Players.LocalPlayer
local playerGui   = localPlayer:WaitForChild("PlayerGui")
local cam         = workspace.CurrentCamera

local RunService = game:GetService("RunService")

-- =========================
-- GUARANTEED CAMERA RESTORE (FIXED)
-- =========================
local function forceRestoreCamera()
	cam.CameraType = Enum.CameraType.Custom

	task.spawn(function()
		local char = localPlayer.Character or localPlayer.CharacterAdded:Wait()
		if not char then return end

		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
	end)
end

-- =========================
-- SAFE TWEEN WAIT
-- =========================
local function safeTweenWait(tween, timeout)
	local done = false

	local conn
	conn = tween.Completed:Connect(function()
		done = true
		conn:Disconnect()
	end)

	local elapsed = 0
	while not done and elapsed < timeout + 0.5 do
		elapsed += task.wait(0.05)
	end

	if conn then
		pcall(function() conn:Disconnect() end)
	end
end

-- =========================
-- SHOW DIALOGUE UI
-- =========================
local function showDialogue(text, duration)
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "AwakenDialogue"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.6, 0, 0.1, 0)
	label.Position = UDim2.new(0.2, 0, 0.8, 0)
	label.BackgroundTransparency = 0.5
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.SourceSansBold
	label.TextScaled = true
	label.Text = text
	label.Parent = screenGui

	task.delay(duration, function()
		if screenGui and screenGui.Parent then
			screenGui:Destroy()
		end
	end)
end

-- =========================
-- FRONT CUTSCENE (FULLY FIXED)
-- =========================
local function frontCutscene(head)
	if not head or not head.Parent then
		forceRestoreCamera()
		return
	end

	local interrupted = false

	local charConn = head.AncestryChanged:Connect(function()
		interrupted = true
	end)

	local respawnConn = localPlayer.CharacterAdded:Connect(function()
		interrupted = true
	end)

	local function cleanup()
		if charConn then charConn:Disconnect() end
		if respawnConn then respawnConn:Disconnect() end
		forceRestoreCamera()
	end

	local ok, err = pcall(function()
		cam.CameraType = Enum.CameraType.Scriptable

		local startCFrame = cam.CFrame

		local alpha = Instance.new("NumberValue")
		alpha.Value = 0

		local tweenIn = TweenService:Create(
			alpha,
			TweenInfo.new(FACE_TWEEN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Value = 1 }
		)

		local connection
		connection = RunService.RenderStepped:Connect(function()
			if interrupted or not head or not head.Parent then return end

			local frontPos = head.Position + head.CFrame.LookVector * 6 + Vector3.new(0, 2, 0)
			local target = CFrame.lookAt(frontPos, head.Position)

			cam.CFrame = startCFrame:Lerp(target, alpha.Value)
		end)

		tweenIn:Play()
		safeTweenWait(tweenIn, FACE_TWEEN_TIME)

		if interrupted then
			connection:Disconnect()
			return
		end

		task.wait(FACE_HOLD_TIME)

		if interrupted then
			connection:Disconnect()
			return
		end

		local tweenOut = TweenService:Create(
			alpha,
			TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Value = 0 }
		)

		tweenOut:Play()
		safeTweenWait(tweenOut, 1)

		connection:Disconnect()
	end)

	if not ok then
		warn("⚠️ frontCutscene error:", err)
	end

	cleanup()
end

-- =========================
-- AWAKENER CUTSCENE
-- =========================
local function playAwakenerCutscene(awakener)
	local char = awakener.Character or awakener.CharacterAdded:Wait()
	local head = char:WaitForChild("Head")
	local humanoid = char:WaitForChild("Humanoid")

	if soundObject:IsA("Sound") then
		local snd = soundObject:Clone()
		snd.Parent = head
		snd:Play()
		Debris:AddItem(snd, DIALOGUE_DISPLAY)
	end

	if animationObject:IsA("Animation") then
		local track = humanoid:LoadAnimation(animationObject)
		track:Play()

		task.delay(FACE_TWEEN_TIME + FACE_HOLD_TIME, function()
			if track.IsPlaying then
				track:Stop()
			end
		end)
	end

	showDialogue(DIALOGUE_TEXT, DIALOGUE_DISPLAY)
	frontCutscene(head)
end

-- =========================
-- SPECTATOR CUTSCENE
-- =========================
local function playSpectatorCutscene(awakener)
	local char = awakener.Character or awakener.CharacterAdded:Wait()
	local head = char:WaitForChild("Head")

	showDialogue(DIALOGUE_TEXT, DIALOGUE_DISPLAY)
	frontCutscene(head)
end

-- =========================
-- EVENT HANDLER
-- =========================
cutsceneEvent.OnClientEvent:Connect(function(awakenerId)
	local awakener = Players:GetPlayerByUserId(awakenerId)
	if not awakener then return end

	if localPlayer.UserId == awakenerId then
		playAwakenerCutscene(awakener)
	else
		playSpectatorCutscene(awakener)
	end
end)