local TweenService = game:GetService("TweenService")

local TextColorCycler = {}

function TextColorCycler.bind(
	textObject: TextLabel | TextButton,
	palette: {Color3},
	duration: number?
): () -> ()
	if #palette == 0 then
		return function() end
	end

	duration = duration or 1
	local index = 1
	textObject.TextColor3 = palette[index]
	local currentTween: Tween?
	local stopped = false

	local function cycle()
		if stopped then
			return
		end

		local nextIndex = index % #palette + 1
		currentTween = TweenService:Create(textObject, TweenInfo.new(
			duration,
			Enum.EasingStyle.Linear,
			Enum.EasingDirection.InOut
		), {
			TextColor3 = palette[nextIndex],
		})
		currentTween:Play()
		currentTween.Completed:Connect(function()
			index = nextIndex
			cycle()
		end)
	end

	cycle()

	return function()
		stopped = true
		if currentTween then
			currentTween:Cancel()
		end
	end
end

return table.freeze(TextColorCycler)
