local open = script.Parent:WaitForChild("CodeButtonFrame"):WaitForChild("CodeButtonFrameBG"):WaitForChild("CodeButton")
open.Visible = true
local frame = script.Parent:WaitForChild("CodeFrame")
frame.Visible = false
local close = frame:WaitForChild("CloseButtonFrame"):WaitForChild("CloseButton")
local succ = frame:WaitForChild("Success")
succ.Text = ""
local redeem = frame:WaitForChild("RedeemButtonFrame"):WaitForChild("RedeemButtonFrameBG"):WaitForChild("RedeemButton")
local enterCode = frame:WaitForChild("CodeBoxFrame"):WaitForChild("CodeBoxFrameBG"):WaitForChild("CodeBox")

local rs = game:GetService("ReplicatedStorage"):WaitForChild("CodesReplicatedStorage")
local re = rs:WaitForChild("RemoteEvent")
local trialTimerRE = rs:WaitForChild("TrialTimerRE")
local codes = require(rs:WaitForChild("CodesModule"))

local fireServerDebounce = false

local messageCode = 0

function success(message)
	succ.Text = message
	succ.TextColor3 = Color3.fromRGB(43, 247, 77)

	local generatedCode = math.random(0, 1000000)
	messageCode = generatedCode

	task.wait(2)
	if (generatedCode == messageCode) then
		succ.Text = ""
	end
end
function err(message)
	succ.Text = message
	succ.TextColor3 = Color3.fromRGB(235, 43, 43)

	local generatedCode = math.random(0, 1000000)
	messageCode = generatedCode

	task.wait(2)
	if (generatedCode == messageCode) then
		succ.Text = ""
	end
end

redeem.MouseButton1Click:Connect(function()

	local enteredCode = enterCode.Text
	if string.len(enteredCode) > 0 then

		local codeInfo = codes[enteredCode]

		if not codeInfo then
			err("Code not found!")

		else
			if (codeInfo.expiresAt and os.time() > codeInfo.expiresAt) then
				err("Code has expired!")

			else
				if (not codeInfo.repeatable and game.Players.LocalPlayer["REDEEMED CODES"]:FindFirstChild(enteredCode)) then
					err("Already redeemed!")

				else
					if not fireServerDebounce then
						fireServerDebounce = true

						re:FireServer("REDEEM CODE", enteredCode)
						task.wait(1)

						fireServerDebounce = false
					end
				end
			end
		end

	else
		err("Enter a code!")
	end
end)

re.OnClientEvent:Connect(function(instruction, value)
	if (instruction == "SUCCESS") then
		success(value)
	elseif (instruction == "ERROR") then
		err(value)
	end
end)

local player = game.Players.LocalPlayer
local trialGui = script.Parent:FindFirstChild("TrialTimerLabel")
if not trialGui then
	trialGui = Instance.new("TextLabel")
	trialGui.Name = "TrialTimerLabel"
	trialGui.Parent = script.Parent
	trialGui.AnchorPoint = Vector2.new(1,1)
	trialGui.Position = UDim2.new(1,-20,1,-20)
	trialGui.Size = UDim2.new(0,180,0,36)
	trialGui.BackgroundTransparency = 1
	trialGui.BackgroundColor3 = Color3.fromRGB(0,0,0)
	trialGui.TextColor3 = Color3.fromRGB(255,255,255)
	trialGui.TextScaled = true
	trialGui.Visible = false
	trialGui.ZIndex = 10
	-- Add UIStroke --
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(0,0,0)
	stroke.Thickness = 2
	stroke.Parent = trialGui

	-- Add UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(115, 115, 115))
	})
	gradient.Rotation = 90 -- change for angle
	gradient.Parent = trialGui
end

local trialRunning = false
local function stopTrialUI()
	trialRunning = false
	trialGui.Visible = false
end

trialTimerRE.OnClientEvent:Connect(function(kind, toolName, endAt)
	if kind == "START" and type(endAt) == "number" and type(toolName) == "string" then
		stopTrialUI()
		trialRunning = true
		task.spawn(function()
			while trialRunning do
				local ch = player.Character
				local equipped = false
				if ch then
					local tool = ch:FindFirstChild(toolName)
					equipped = tool ~= nil
				end
				local remaining = endAt - os.time()
				if remaining <= 0 then break end
				if equipped then
					local mins = math.floor(remaining/60)
					local secs = remaining % 60
					trialGui.Text = string.format("%s Trial: %dm %02ds", toolName, mins, secs)
					trialGui.Visible = true
				else
					trialGui.Visible = false
				end
				task.wait(1)
			end
			trialGui.Visible = false
			trialRunning = false
		end)
	elseif kind == "END" then
		stopTrialUI()
	end
end)

local isOpen = false
local openSequenceHappening = false

local function openFrame()
	frame.Visible = true
end

local function closeFrame()
	frame.Visible = false
end

open.MouseButton1Click:Connect(function()
	if not openSequenceHappening then
		isOpen = not isOpen
		openSequenceHappening = true
		if isOpen then
			openFrame()
		else
			closeFrame()
		end
		openSequenceHappening = false
	end
end)

close.MouseButton1Click:Connect(function()
	if not openSequenceHappening then
		isOpen = false
		openSequenceHappening = true
		closeFrame()
		openSequenceHappening = false
	end
end)