-- LocalScript inside ScreenGui
local showPopupEvent = game.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShowPopup")
local TweenService = game:GetService("TweenService")

local function makeLabel(parent, text, color, size, pos)
	local lbl = Instance.new("TextLabel")
	lbl.Size = size or UDim2.new(0, 320, 0, 36)
	lbl.Position = pos or UDim2.new(0.5, 0, 0.5, 0)
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.BackgroundTransparency = 1
	lbl.Text = text or ""
	lbl.TextColor3 = color or Color3.new(1,1,1)
	lbl.Font = Enum.Font.Michroma
	lbl.TextScaled = true
	lbl.TextTransparency = 1
	lbl.Parent = parent
	return lbl
end

local function showStacked(parent, msgs, duration, positions)
	-- positions may be:
	-- 1) nil -> use default center offsets
	-- 2) a table of UDim2 -> use exact positions per message
	-- 3) msgs entries may contain .pos = UDim2 -> those take precedence
	local defaultCenterY = 0.45
	local defaultOffsets = {-22, 10}

	local labels = {}
	for i, entry in ipairs(msgs) do
		local text, color = nil, nil
		if type(entry) == "table" then
			text = entry.text or entry[1] or ""
			color = entry.color or entry[2] or Color3.fromRGB(255,255,255)
		else
			text = tostring(entry)
			color = Color3.fromRGB(255,255,255)
		end

		-- determine position: entry.pos -> positions[i] -> fallback computed pos
		local posUDim
		if type(entry) == "table" and entry.pos and typeof(entry.pos) == "UDim2" then
			posUDim = entry.pos
		elseif type(positions) == "table" and positions[i] and typeof(positions[i]) == "UDim2" then
			posUDim = positions[i]
		else
			-- compute fallback stacked center using default offsets (in pixels)
			local yOffset = defaultOffsets[i] or (10 * (i-1))
			posUDim = UDim2.new(0.5, 0, defaultCenterY, yOffset)
		end

		table.insert(labels, makeLabel(parent, text, color, UDim2.new(0, 320, 0, 36), posUDim))
	end

	for _, lbl in ipairs(labels) do
		TweenService:Create(lbl, TweenInfo.new(0.25), {TextTransparency = 0}):Play()
	end

	task.wait(duration or 2)

	for _, lbl in ipairs(labels) do
		TweenService:Create(lbl, TweenInfo.new(0.35), {TextTransparency = 1}):Play()
	end
	task.wait(0.4)

	for _, lbl in ipairs(labels) do
		lbl:Destroy()
	end
end

local function showSingle(parent, message, duration, color, position)
	local posUDim = UDim2.new(0.5, 0, 0.85, 0)
	if typeof(position) == "UDim2" then
		posUDim = position
	elseif typeof(position) == "string" then
		if position == "Top" then posUDim = UDim2.new(0.5, 0, 0.12, 0)
		elseif position == "Center" then posUDim = UDim2.new(0.5, 0, 0.45, 0)
		elseif position == "Bottom" then posUDim = UDim2.new(0.5, 0, 0.85, 0)
		end
	end

	local lbl = makeLabel(parent, message, color, UDim2.new(0, 320, 0, 36), posUDim)
	TweenService:Create(lbl, TweenInfo.new(0.25), {TextTransparency = 0}):Play()
	task.wait(duration or 2)
	TweenService:Create(lbl, TweenInfo.new(0.35), {TextTransparency = 1}):Play()
	task.wait(0.4)
	lbl:Destroy()
end

showPopupEvent.OnClientEvent:Connect(function(payload, duration, color, position)
	-- payload = string or table
	-- position = nil | string | UDim2 | table of UDim2 (used per-msg)
	if type(payload) == "table" then
		-- use positions table if provided
		showStacked(script.Parent, payload, duration, position)
	else
		showSingle(script.Parent, tostring(payload), duration, color, position)
	end
end)
