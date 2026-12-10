local RunService = game:GetService("RunService")

local RotatingUIGradient = {}

function RotatingUIGradient.bind(
	guiObject: GuiObject,
	speed: number,
	colorSequence: ColorSequence
): () -> ()
	local existing = guiObject:FindFirstChildOfClass("UIGradient")
	local gradient = existing or Instance.new("UIGradient")
	if not existing then
		gradient.Parent = guiObject
	end
	gradient.Color = colorSequence
	gradient.Rotation = 0

	local connection = RunService.RenderStepped:Connect(function(deltaTime)
		gradient.Rotation = (gradient.Rotation + speed * deltaTime) % 360
	end)

	return function()
		connection:Disconnect()
	end
end

return table.freeze(RotatingUIGradient)
