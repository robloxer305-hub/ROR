local UIHelpers = {}

function UIHelpers.addCorner(instance: GuiObject, radius: number?)
	local corner = instance:FindFirstChildOfClass("UICorner")
	if not corner then
		corner = Instance.new("UICorner")
		corner.Parent = instance
	end
	corner.CornerRadius = UDim.new(0, radius or 8)
	return corner
end

function UIHelpers.addStroke(
	instance: GuiObject,
	color: Color3?,
	thickness: number?,
	transparency: number?
): UIStroke
	local stroke = instance:FindFirstChildOfClass("UIStroke")
	if not stroke then
		stroke = Instance.new("UIStroke")
		stroke.Parent = instance
	end
	stroke.Color = color or Color3.fromRGB(60, 60, 70)
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0.15
	return stroke
end

function UIHelpers.addShadow(parent: GuiObject): ImageLabel
	local existing = parent:FindFirstChild("_Shadow")
	if existing and existing:IsA("ImageLabel") then
		return existing
	end

	local shadow = Instance.new("ImageLabel")
	shadow.Name = "_Shadow"
	shadow.BackgroundTransparency = 1
	shadow.Image = "rbxassetid://1316045217"
	shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
	shadow.ImageTransparency = 0.6
	shadow.ScaleType = Enum.ScaleType.Slice
	shadow.SliceCenter = Rect.new(10, 10, 118, 118)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Size = UDim2.new(1, 40, 1, 40)
	shadow.Position = UDim2.new(0.5, 0, 0.5, 6)
	shadow.ZIndex = math.max((parent.ZIndex or 1) - 1, 1)
	shadow.Parent = parent
	return shadow
end

function UIHelpers.ensureScaledText(
	instance: GuiObject,
	maxSize: number?,
	minSize: number?
): UITextSizeConstraint?
	if not (
		instance:IsA("TextLabel")
		or instance:IsA("TextButton")
		or instance:IsA("TextBox")
	) then
		return nil
	end

	instance.TextScaled = true
	local constraint = instance:FindFirstChildOfClass("UITextSizeConstraint")
	if not constraint then
		constraint = Instance.new("UITextSizeConstraint")
		constraint.Parent = instance
	end
	constraint.MaxTextSize = maxSize or 18
	constraint.MinTextSize = minSize or 10
	return constraint
end

return table.freeze(UIHelpers)
