local Players = game:GetService("Players")
local player = Players.LocalPlayer

local trialTimerRE = game:GetService("ReplicatedStorage"):FindFirstChild("TrialTimerRE")
local trialGui = script.Parent:FindFirstChild("TrialTimerLabel")
if not trialGui then
	trialGui = Instance.new("TextLabel")
	trialGui.Name = "TrialTimerLabel"
	trialGui.Parent = script.Parent
	trialGui.AnchorPoint = Vector2.new(1,1)
	trialGui.Position = UDim2.new(1,-20,1,-20)
	trialGui.Size = UDim2.new(0,180,0,36)
	trialGui.BackgroundTransparency = 1
	trialGui.TextColor3 = Color3.fromRGB(255,255,255)
	trialGui.TextScaled = true
	trialGui.Visible = false
	trialGui.ZIndex = 10

	-- Add UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(0, 0, 0)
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

local trialUpdater = nil
local function stopTrialUI()
	if trialUpdater then
		task.cancel(trialUpdater)
		trialUpdater = nil
	end
	trialGui.Visible = false
end

if trialTimerRE then
	trialTimerRE.OnClientEvent:Connect(function(kind, toolName, endAt)
		if kind == "START" and type(endAt) == "number" and type(toolName) == "string" then
			stopTrialUI()
			trialGui.Visible = true
			trialUpdater = task.spawn(function()
				while true do
					local now = os.time()
					local remaining = math.max(0, endAt - now)
					trialGui.Text = toolName .. " Trial: " .. tostring(remaining) .. "s"
					if remaining <= 0 then
						break
					end
					task.wait(1)
				end
				stopTrialUI()
			end)
		elseif kind == "STOP" then
			stopTrialUI()
		end
	end)
end

