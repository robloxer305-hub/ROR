-- LocalScript under your ImageLabel
local TweenService = game:GetService("TweenService")
local imgLabel     = script.Parent

-- shades of green
local greens = {
	Color3.fromRGB(  0, 100,   0),  -- dark green
	Color3.fromRGB( 34, 139,  34),  -- forest green
	Color3.fromRGB( 50, 205,  50),  -- lime green
	Color3.fromRGB(144, 238, 144),  -- light green
}

-- recursive helper to tween one color then the next
local function cycleGreens(idx)
	local nextIdx = idx % #greens + 1
	local info = TweenInfo.new(
		1,                      -- 1 second per transition
		Enum.EasingStyle.Linear
	)
	local goal = { ImageColor3 = greens[nextIdx] }

	local tw = TweenService:Create(imgLabel, info, goal)
	tw:Play()
	tw.Completed:Connect(function()
		cycleGreens(nextIdx)
	end)
end

-- start at the first green and kick off the loop
imgLabel.ImageColor3 = greens[1]
cycleGreens(1)
