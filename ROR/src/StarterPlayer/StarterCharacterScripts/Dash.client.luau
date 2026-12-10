local player = game.Players.LocalPlayer

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local replicated = game:GetService("ReplicatedStorage")

-- Wait for initial character
local function getCharacter()
	if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
		return player.Character
	end
	player.CharacterAdded:Wait()
	task.wait() -- wait one frame for parts to load
	return player.Character
end

local character = getCharacter()
local Humanoid = character:WaitForChild("Humanoid", 5)

player.CharacterAdded:Connect(function(newChar)
	character = newChar
	Humanoid = newChar:WaitForChild("Humanoid", 5)
end)

local DashModule = require(replicated.Modules.Dash)

local setting = {
	defaultDash = "S",
	DashCD = false,
	DashTimer = 3,
}

local keyMappings = {
	[Enum.KeyCode.W] = "W",
	[Enum.KeyCode.S] = "S",
	[Enum.KeyCode.D] = "D",
	[Enum.KeyCode.A] = "A",
}

local holding = setting.defaultDash

local function getHoldingFromMoveDirection()
	if not Humanoid then return setting.defaultDash end
	local md = Humanoid.MoveDirection
	if md.Magnitude < 0.15 then
		return setting.defaultDash
	end

	local cam = workspace.CurrentCamera
	if not cam then
		return setting.defaultDash
	end

	local forward = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
	local right = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
	if forward.Magnitude < 0.01 or right.Magnitude < 0.01 then
		return setting.defaultDash
	end
	forward = forward.Unit
	right = right.Unit

	local move = Vector3.new(md.X, 0, md.Z)
	if move.Magnitude < 0.01 then
		return setting.defaultDash
	end
	move = move.Unit

	local f = move:Dot(forward)
	local r = move:Dot(right)

	if math.abs(f) >= math.abs(r) then
		return (f >= 0) and "W" or "S"
	else
		return (r >= 0) and "D" or "A"
	end
end

local function VisualCD(output)
	local mainUI = player.PlayerGui:FindFirstChild("HUD")
	if not mainUI then return end
	local CooldownList = mainUI:FindFirstChild("Cooldowns")
	if not CooldownList then return end

	local Time = output["Time"]
	local frameTemplate = replicated:FindFirstChild("CooldownFrame")
	if not frameTemplate then return end

	local frame = frameTemplate:Clone()
	frame.Parent = CooldownList
	frame.TextName.Text = output["Name"]
	frame.Time.Text = Time

	task.spawn(function()
		repeat task.wait(1) frame.Time.Text = tostring(tonumber(frame.Time.Text) - 1) until tonumber(frame.Time.Text) <= 0
		frame:Destroy()
	end)
end

local function tryDash(dir)
	if not character or character:GetAttribute("BeingCarried") then return end
	if setting.DashCD then return end
	if not DashModule.CanDash(character) then return end

	setting.DashCD = true
	VisualCD({Name = "Dash", Time = setting.DashTimer})
	DashModule.DashDirection(character, dir)
	task.delay(setting.DashTimer, function()
		setting.DashCD = false
	end)
end

local function bindMobileDashButton()
	if not UIS.TouchEnabled then return end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local mobileGui = pg:FindFirstChild("MobileGUI")
	if not mobileGui then return end
	local frame = mobileGui:FindFirstChild("MobileFrame")
	if not frame then return end
	local dashBtn = frame:FindFirstChild("Dash")
	if not (dashBtn and dashBtn:IsA("GuiButton")) then return end

	dashBtn.Activated:Connect(function()
		tryDash(getHoldingFromMoveDirection())
	end)
end

bindMobileDashButton()

UIS.InputBegan:Connect(function(input, typing)
	if typing then return end
	if character:GetAttribute("BeingCarried") then return end

	local shiftlock = UIS.MouseBehavior == Enum.MouseBehavior.LockCenter and UserSettings():GetService("UserGameSettings").RotationType ~= Enum.RotationType.MovementRelative

	if keyMappings[input.KeyCode] then
		holding = shiftlock and keyMappings[input.KeyCode] or nil
	end

	if input.KeyCode == Enum.KeyCode.Q and not setting.DashCD then
		tryDash(holding)
	end
end)
