local Players = game:GetService("Players")
local player = Players.LocalPlayer
local stats = player:WaitForChild("leaderstats")
local yen = stats:WaitForChild("Yen")

local textLabel = script.Parent
local TweenService = game:GetService("TweenService")

textLabel.Text = yen.Value.."¥"
local lastValue = yen.Value

local function popup(amount)
	local popupLabel = Instance.new("TextLabel")
	popupLabel.Size = UDim2.new(0, 100, 0, 30)
	popupLabel.BackgroundTransparency = 1
	popupLabel.TextScaled = true
	popupLabel.Font = Enum.Font.GothamBold
	popupLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	popupLabel.Parent = textLabel
	popupLabel.ZIndex = (textLabel.ZIndex or 1) + 1

	-- Spawn popup at the center of the Yen text label
	popupLabel.Position = UDim2.fromScale(0.5, 0.1)

	if amount > 0 then
		popupLabel.Text = "+ "..amount.."¥"
		popupLabel.TextColor3 = Color3.fromRGB(0,255,0)
	else
		popupLabel.Text = amount.."¥"
		popupLabel.TextColor3 = Color3.fromRGB(255,0,0)
	end

	-- Float upward + fade
	local tween = TweenService:Create(popupLabel, TweenInfo.new(0.8), {
		Position = popupLabel.Position - UDim2.new(0, 0, 0, 25),
		TextTransparency = 1
	})
	tween:Play()

	task.delay(0.9, function()
		popupLabel:Destroy()
	end)
end

yen.Changed:Connect(function(newValue)
	textLabel.Text = newValue.."¥"
	local diff = newValue - lastValue
	if diff ~= 0 then
		popup(diff)
	end
	lastValue = newValue
end)
