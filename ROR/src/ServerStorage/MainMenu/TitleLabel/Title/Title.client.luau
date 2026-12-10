-- LocalScript under your ImageLabel
local TweenService = game:GetService("TweenService")
local imgLabel     = script.Parent

-- lighter grey family
local greys = {
	Color3.fromRGB(150, 150, 150),  -- medium grey
	Color3.fromRGB(180, 180, 180),  -- light grey
	Color3.fromRGB(200, 200, 200),  -- silver
	Color3.fromRGB(220, 220, 220),  -- very light grey
	Color3.fromRGB(240, 240, 240),  -- almost white
}

local function cycleGrey(idx)
	local nextIdx = idx % #greys + 1
	local info = TweenInfo.new(
		1,                        -- 1 second per transition
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.InOut,
		0,                        -- loop manually
		false                     -- no reverse
	)
	local goal = { ImageColor3 = greys[nextIdx] }
	local tw = TweenService:Create(imgLabel, info, goal)
	tw:Play()
	tw.Completed:Connect(function()
		cycleGrey(nextIdx)
	end)
end

-- initialize and start
imgLabel.ImageColor3 = greys[1]
cycleGrey(1)
