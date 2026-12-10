-- LocalScript under your ImageLabel
local TweenService = game:GetService("TweenService")
local imgLabel     = script.Parent

-- orange → yellow family
local palette = {
	Color3.fromRGB(255, 102,   0),  -- dark orange
	Color3.fromRGB(255, 140,   0),  -- orange
	Color3.fromRGB(255, 165,   0),  -- light orange
	Color3.fromRGB(255, 215,   0),  -- gold
	Color3.fromRGB(255, 255,   0),  -- yellow
}

local function cycleImage(idx)
	local nextIdx = idx % #palette + 1
	local info = TweenInfo.new(
		1,                        -- 1 second per transition
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.InOut,
		0,                        -- no repeats here (we’ll loop manually)
		false                     -- no reverse
	)
	local goal = { ImageColor3 = palette[nextIdx] }
	local tw = TweenService:Create(imgLabel, info, goal)
	tw:Play()
	tw.Completed:Connect(function()
		cycleImage(nextIdx)
	end)
end

-- initialize and start
imgLabel.ImageColor3 = palette[1]
cycleImage(1)
