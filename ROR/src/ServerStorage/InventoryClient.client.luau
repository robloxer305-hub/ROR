local repl = game.ReplicatedStorage:WaitForChild("EmotesReplicatedStorage")
local TweenService = game:GetService("TweenService")
local allEmotes = repl:WaitForChild("Emotes")

-- Opening and closing the Inventory UI
local iFrame = script.Parent:WaitForChild("InventoryFrame")
iFrame.BackgroundTransparency = 1 -- keep background fully transparent
iFrame.ClipsDescendants = false

-- Hide legacy InventoryButton if it exists; switch to keybind-only toggle
local iBtn = script.Parent:FindFirstChild("InventoryButton")
if iBtn and iBtn:IsA("GuiButton") then
	iBtn.Visible = false
	-- disconnect any existing connections by cloning (safe way) and destroying original
	-- Optional: if you still want to keep it for dev, comment the next two lines
	local clone = iBtn:Clone()
	clone.Parent = iBtn.Parent
	iBtn:Destroy()
	iBtn = clone
	iBtn.Visible = false
end

-- Close button remains functional
if iFrame:FindFirstChild("CloseButton") then
	iFrame.CloseButton.MouseButton1Click:Connect(function()
		iFrame.Visible = false
	end)
end

-- Create a dim overlay once to match sleek feel
local overlay = iFrame:FindFirstChild("OverlayDim")
if not overlay then
	overlay = Instance.new("Frame")
	overlay.Name = "OverlayDim"
	overlay.BackgroundColor3 = Color3.new(0,0,0)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.AnchorPoint = Vector2.new(0.5, 0.5)
	overlay.Position = UDim2.fromScale(0.5, 0.5)
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 1 -- behind the wheel
	overlay.Visible = false
	overlay.Parent = iFrame
end

-- Keybind configuration for toggling the Emote Wheel
local UserInputService = game:GetService("UserInputService")
local TOGGLE_KEY: Enum.KeyCode = Enum.KeyCode.G -- change if you prefer another key

-- State (moved up so toggleInventory can access them)
local pages = {}
local currentPage = 1
local slotButtons = {}
local tracksByName = {}
local currentTrack: AnimationTrack? = nil

local function toggleInventory()
	if not iFrame.Visible then
		iFrame.Visible = true
		local wheelObj = iFrame:FindFirstChild("WheelFrame")
		if wheelObj and wheelObj:IsA("GuiObject") then
			-- No background dim to avoid black look
			overlay.Visible = false
			-- Ensure UIScale exists
			local uiScale = wheelObj:FindFirstChildOfClass("UIScale")
			if not uiScale then
				uiScale = Instance.new("UIScale")
				uiScale.Parent = wheelObj
			end

			-- Cache original transparency values once (top-level only)
			local function cacheTransparency(obj)
				if obj:IsA("TextLabel") or obj:IsA("TextButton") then
					if obj:GetAttribute("_origTextT") == nil then obj:SetAttribute("_origTextT", obj.TextTransparency) end
					obj.TextTransparency = 1
					if obj:GetAttribute("_origBGt") == nil then obj:SetAttribute("_origBGt", obj.BackgroundTransparency) end
					obj.BackgroundTransparency = 1
				elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
					if obj:GetAttribute("_origImgT") == nil then obj:SetAttribute("_origImgT", obj.ImageTransparency or 0) end
					if obj.ImageTransparency ~= nil then obj.ImageTransparency = 1 end
					if obj:GetAttribute("_origBGt") == nil then obj:SetAttribute("_origBGt", obj.BackgroundTransparency) end
					obj.BackgroundTransparency = 1
				elseif obj:IsA("ViewportFrame") then
					if obj:GetAttribute("_origBGt") == nil then obj:SetAttribute("_origBGt", obj.BackgroundTransparency) end
					obj.BackgroundTransparency = 1
				end
				local stroke = obj:FindFirstChildOfClass("UIStroke")
				if stroke then
					if stroke:GetAttribute("_origST") == nil then stroke:SetAttribute("_origST", stroke.Transparency) end
					stroke.Transparency = 1
				end
			end

			local function restoreTransparency(obj)
				if obj:IsA("TextLabel") or obj:IsA("TextButton") then
					local o = obj:GetAttribute("_origTextT"); if o ~= nil then obj.TextTransparency = o else obj.TextTransparency = 0 end
					local b = obj:GetAttribute("_origBGt"); if b ~= nil then obj.BackgroundTransparency = b end
				elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
					local i = obj:GetAttribute("_origImgT"); if i ~= nil and obj.ImageTransparency ~= nil then obj.ImageTransparency = i end
					local b = obj:GetAttribute("_origBGt"); if b ~= nil then obj.BackgroundTransparency = b end
				elseif obj:IsA("ViewportFrame") then
					local b = obj:GetAttribute("_origBGt"); if b ~= nil then obj.BackgroundTransparency = b end
				end
				local stroke = obj:FindFirstChildOfClass("UIStroke")
				if stroke then
					local s = stroke:GetAttribute("_origST"); if s ~= nil then stroke.Transparency = s end
				end
				for _, ch in ipairs(obj:GetChildren()) do restoreTransparency(ch) end
			end

			cacheTransparency(wheelObj)
			uiScale.Scale = 0.85

			-- Play scale tween
			TweenService:Create(uiScale, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()

			-- Staggered fade-in with ordered sequence: Title/Page/Nav then slots one-by-one
			local ordered = {}
			local titleObj = wheelObj:FindFirstChild("Title")
			local pageObj = wheelObj:FindFirstChild("PageLabel")
			local prevObj = wheelObj:FindFirstChild("PrevButton")
			local nextObj = wheelObj:FindFirstChild("NextButton")
			if titleObj then table.insert(ordered, titleObj) end
			if pageObj then table.insert(ordered, pageObj) end
			if prevObj then table.insert(ordered, prevObj) end
			if nextObj then table.insert(ordered, nextObj) end
			-- Append slot buttons in order
			for _, b in ipairs(slotButtons or {}) do
				if b and b.Parent == wheelObj then
					-- Cache original offsets (assuming 0.5 scale anchors) and move to center for fly-in
					if b:GetAttribute("_ox") == nil then b:SetAttribute("_ox", b.Position.X.Offset) end
					if b:GetAttribute("_oy") == nil then b:SetAttribute("_oy", b.Position.Y.Offset) end
					b.Position = UDim2.new(0.5, 0, 0.5, 0)
					table.insert(ordered, b)
				end
			end
			-- Fallback: if nothing collected, use children
			if #ordered == 0 then
				ordered = wheelObj:GetChildren()
				table.sort(ordered, function(a,b) return a.Name < b.Name end)
			end
			for i, ch in ipairs(ordered) do
				task.delay(0.05 * (i-1), function()
					local tweens = {}
					if (ch:IsA("TextLabel") or ch:IsA("TextButton")) then
						-- start hidden, then reveal
						ch.TextTransparency = 1
						ch.BackgroundTransparency = 1
						table.insert(tweens, TweenService:Create(ch, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = ch:GetAttribute("_origTextT") or 0 }))
						table.insert(tweens, TweenService:Create(ch, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = ch:GetAttribute("_origBGt") or 0 }))
					elseif (ch:IsA("ImageLabel") or ch:IsA("ImageButton")) then
						-- start hidden bg (and image if applicable), then reveal
						if ch.ImageTransparency ~= nil then ch.ImageTransparency = 1 end
						ch.BackgroundTransparency = 1
						if ch.ImageTransparency ~= nil then
							table.insert(tweens, TweenService:Create(ch, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = ch:GetAttribute("_origImgT") or 0 }))
						end
						table.insert(tweens, TweenService:Create(ch, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = ch:GetAttribute("_origBGt") or 0 }))
						-- Add per-slot pop scale
						local scale = ch:FindFirstChildOfClass("UIScale")
						if not scale then scale = Instance.new("UIScale"); scale.Parent = ch end
						scale.Scale = 0.7
						table.insert(tweens, TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }))
						-- Fly from center to original position
						local ox = ch:GetAttribute("_ox")
						local oy = ch:GetAttribute("_oy")
						if ox ~= nil and oy ~= nil then
							table.insert(tweens, TweenService:Create(ch, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, ox, 0.5, oy) }))
						end
					elseif ch:IsA("ViewportFrame") then
						ch.BackgroundTransparency = 1
						table.insert(tweens, TweenService:Create(ch, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = ch:GetAttribute("_origBGt") or 1 }))
					end
					local stroke = ch:FindFirstChildOfClass("UIStroke")
					if stroke then
						stroke.Transparency = 1
						table.insert(tweens, TweenService:Create(stroke, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = stroke:GetAttribute("_origST") or 0 }))
					end
					for _, tw in ipairs(tweens) do tw:Play() end
				end)
			end
		end
	else
		-- Closing animation
		local wheelObj = iFrame:FindFirstChild("WheelFrame")
		if wheelObj and wheelObj:IsA("GuiObject") then
			local uiScale = wheelObj:FindFirstChildOfClass("UIScale")
			if not uiScale then uiScale = Instance.new("UIScale"); uiScale.Parent = wheelObj end
			local closeTween = TweenService:Create(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.95 })
			closeTween:Play()

			-- Fade out direct children quickly
			for _, ch in ipairs(wheelObj:GetChildren()) do
				if ch:IsA("TextLabel") or ch:IsA("TextButton") then
					TweenService:Create(ch, TweenInfo.new(0.14, Enum.EasingStyle.Linear), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
				elseif ch:IsA("ImageLabel") or ch:IsA("ImageButton") then
					if ch.ImageTransparency ~= nil then
						TweenService:Create(ch, TweenInfo.new(0.14, Enum.EasingStyle.Linear), { ImageTransparency = 1, BackgroundTransparency = 1 }):Play()
					else
						TweenService:Create(ch, TweenInfo.new(0.14, Enum.EasingStyle.Linear), { BackgroundTransparency = 1 }):Play()
					end
				elseif ch:IsA("ViewportFrame") then
					TweenService:Create(ch, TweenInfo.new(0.14, Enum.EasingStyle.Linear), { BackgroundTransparency = 1 }):Play()
				end
				local stroke = ch:FindFirstChildOfClass("UIStroke")
				if stroke then
					TweenService:Create(stroke, TweenInfo.new(0.14, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
				end
			end

			task.delay(0.19, function()
				iFrame.Visible = false
				-- Ensure overlay stays hidden
				overlay.Visible = false
				-- restore visuals for next open
				if wheelObj then
					for _, ch in ipairs(wheelObj:GetChildren()) do
						-- restore per-child using cached attributes if present
						if ch:IsA("TextLabel") or ch:IsA("TextButton") then
							local oT = ch:GetAttribute("_origTextT"); if oT ~= nil then ch.TextTransparency = oT else ch.TextTransparency = 0 end
							local oB = ch:GetAttribute("_origBGt"); if oB ~= nil then ch.BackgroundTransparency = oB else ch.BackgroundTransparency = 0 end
						elseif ch:IsA("ImageLabel") or ch:IsA("ImageButton") then
							local oI = ch:GetAttribute("_origImgT"); if oI ~= nil and ch.ImageTransparency ~= nil then ch.ImageTransparency = oI end
							local oB = ch:GetAttribute("_origBGt"); if oB ~= nil then ch.BackgroundTransparency = oB else ch.BackgroundTransparency = 0 end
						elseif ch:IsA("ViewportFrame") then
							local oB = ch:GetAttribute("_origBGt"); if oB ~= nil then ch.BackgroundTransparency = oB end
						end
						local s = ch:FindFirstChildOfClass("UIStroke")
						if s then local oS = s:GetAttribute("_origST"); if oS ~= nil then s.Transparency = oS end end
					end
					uiScale.Scale = 1
				end
			end)
		else
			iFrame.Visible = false
			overlay.Visible = false
		end
	end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == TOGGLE_KEY then
		-- Prevent toggling while typing in a text box
		if UserInputService:GetFocusedTextBox() then return end
		toggleInventory()
	end
end)

iFrame.Visible = false

-- Emotes inventory
local player = game.Players.LocalPlayer
local emotesF = player:WaitForChild("Emotes")

-- Emote Wheel configuration
local SLOTS_PER_PAGE = 6
local WHEEL_RADIUS = 220 -- base desired radius
local SLOT_SIZE = UDim2.new(0, 96, 0, 96) -- slot button size
local SLOT_MARGIN = 16 -- extra arc spacing to avoid intersection
local WHEEL_PADDING = 180 -- extra frame padding around the circle

-- Character/Animator
local function getAnimator()
	local char = player.Character or player.CharacterAdded:Wait()
	local humanoid = char:WaitForChild("Humanoid")
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	return animator
end

-- Build or fetch animation track
local function getTrack(animator: Animator, emote: Animation)
	local name = emote.Name
	local track = tracksByName[name]
	if not track then
		track = animator:LoadAnimation(emote)
		track.Priority = Enum.AnimationPriority.Action
		tracksByName[name] = track
	end
	return track
end

-- Stop the current playing track
local function stopCurrent()
	if currentTrack and currentTrack.IsPlaying then
		currentTrack:Stop()
	end
	currentTrack = nil
end

-- Play an emote by name
local function playEmoteByName(emoteName: string)
	local emote = emotesF:FindFirstChild(emoteName)
	if not emote or not emote:IsA("Animation") then return end
	local animator = getAnimator()
	local track = getTrack(animator, emote)
	if track.IsPlaying then
		track:Stop()
		currentTrack = nil
	else
		stopCurrent()
		track:Play()
		currentTrack = track
	end
end

-- Gather and sort owned emotes
local function getOwnedList()
	local list = {}
	for _, emote in ipairs(emotesF:GetChildren()) do
		if emote:IsA("Animation") then
			table.insert(list, emote)
		end
	end
	table.sort(list, function(a, b) return a.Name < b.Name end)
	return list
end

-- Build pages from owned emotes
local function buildPages()
	pages = {}
	local owned = getOwnedList()
	local page = {}
	for i, emote in ipairs(owned) do
		table.insert(page, emote)
		if #page == SLOTS_PER_PAGE then
			table.insert(pages, page)
			page = {}
		end
	end
	if #page > 0 then table.insert(pages, page) end
	if #pages == 0 then pages = { { } } end
	currentPage = math.clamp(currentPage, 1, #pages)
end

-- UI: Wheel container and controls
local wheel = iFrame:FindFirstChild("WheelFrame")
if not wheel then
	wheel = Instance.new("Frame")
	wheel.Name = "WheelFrame"
	wheel.AnchorPoint = Vector2.new(0.5, 0.5)
	wheel.Position = UDim2.fromScale(0.5, 0.42)
	wheel.Size = UDim2.new(0, WHEEL_RADIUS * 2 + 160, 0, WHEEL_RADIUS * 2 + 160)
	wheel.BackgroundTransparency = 1
	wheel.ZIndex = 10
	wheel.Parent = iFrame

	local pageLbl = Instance.new("TextLabel")
	pageLbl.Name = "PageLabel"
	pageLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	pageLbl.Position = UDim2.new(0.5, 0, 0.5, 0)
	pageLbl.Size = UDim2.new(0, 140, 0, 32)
	pageLbl.BackgroundColor3 = Color3.fromRGB(34, 36, 44)
	pageLbl.BackgroundTransparency = 1
	pageLbl.Text = "Page 1/1"
	pageLbl.Font = Enum.Font.GothamMedium
	pageLbl.TextScaled = true
	pageLbl.TextColor3 = Color3.fromRGB(220, 225, 240)
	pageLbl.TextStrokeTransparency = 0.6
	pageLbl.ZIndex = 12
	pageLbl.Parent = wheel
	-- No visual container around page label; text only

	local prev = Instance.new("TextButton")
	prev.Name = "PrevButton"
	prev.AnchorPoint = Vector2.new(0.5, 0.5)
	prev.Position = UDim2.new(0.5, -128, 0.5, 0)
	prev.Size = UDim2.new(0, 100, 0, 32)
	prev.Text = "⟨ Prev"
	prev.Font = Enum.Font.GothamSemibold
	prev.TextScaled = true
	prev.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
	prev.TextColor3 = Color3.fromRGB(225, 230, 245)
	prev.TextStrokeTransparency = 0.6
	prev.AutoButtonColor = true
	prev.ZIndex = 12
	prev.Parent = wheel
	local prevCorner = Instance.new("UICorner"); prevCorner.CornerRadius = UDim.new(0, 10); prevCorner.Parent = prev
	local prevStroke = Instance.new("UIStroke"); prevStroke.Thickness = 1.5; prevStroke.Color = Color3.fromRGB(90, 100, 140); prevStroke.Parent = prev
	local prevGrad = Instance.new("UIGradient"); prevGrad.Color = ColorSequence.new{ ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 80, 120)), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 50, 80))}; prevGrad.Rotation = 90; prevGrad.Parent = prev

	local nextB = Instance.new("TextButton")
	nextB.Name = "NextButton"
	nextB.AnchorPoint = Vector2.new(0.5, 0.5)
	nextB.Position = UDim2.new(0.5, 128, 0.5, 0)
	nextB.Size = UDim2.new(0, 100, 0, 32)
	nextB.Text = "Next ⟩"
	nextB.Font = Enum.Font.GothamSemibold
	nextB.TextScaled = true
	nextB.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
	nextB.TextColor3 = Color3.fromRGB(225, 230, 245)
	nextB.TextStrokeTransparency = 0.6
	nextB.AutoButtonColor = true
	nextB.ZIndex = 12
	nextB.Parent = wheel
	local nextCorner = Instance.new("UICorner"); nextCorner.CornerRadius = UDim.new(0, 10); nextCorner.Parent = nextB
	local nextStroke = Instance.new("UIStroke"); nextStroke.Thickness = 1.5; nextStroke.Color = Color3.fromRGB(90, 100, 140); nextStroke.Parent = nextB
	local nextGrad = Instance.new("UIGradient"); nextGrad.Color = ColorSequence.new{ ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 80, 120)), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 50, 80))}; nextGrad.Rotation = 90; nextGrad.Parent = nextB
end

local pageLabel: TextLabel = wheel:WaitForChild("PageLabel")
local prevButton: TextButton = wheel:WaitForChild("PrevButton")
local nextButton: TextButton = wheel:WaitForChild("NextButton")

-- Enforce centered placement even if pre-existing
pageLabel.AnchorPoint = Vector2.new(0.5, 0.5)
pageLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
prevButton.AnchorPoint = Vector2.new(0.5, 0.5)
prevButton.Position = UDim2.new(0.5, -128, 0.5, 0)
nextButton.AnchorPoint = Vector2.new(0.5, 0.5)
nextButton.Position = UDim2.new(0.5, 128, 0.5, 0)

-- Ensure wheel sits higher even if it already existed
wheel.Position = UDim2.fromScale(0.5, 0.42)

-- Ensure no title accent remains (for existing instances)
do
	local existingAccent = wheel:FindFirstChild("TitleAccent")
	if existingAccent then existingAccent:Destroy() end
	local existingTitle = wheel:FindFirstChild("Title")
	if existingTitle then existingTitle:Destroy() end
	-- Safety: hide any Frame children (prevents stray BGs behind title)
	for _, ch in ipairs(wheel:GetChildren()) do
		if ch:IsA("Frame") then
			ch.BackgroundTransparency = 1
			ch.Visible = false
		end
	end
	-- Enforce plain text-only title if it already exists
	local existingTitle = wheel:FindFirstChild("Title")
	if existingTitle and existingTitle:IsA("TextLabel") then
		existingTitle.BackgroundTransparency = 1
		existingTitle.TextStrokeTransparency = 1
	end
end

-- Render current page: place buttons around a circle
local function clearSlots()
	for _, b in ipairs(slotButtons) do
		if b and b.Destroy then b:Destroy() end
	end
	slotButtons = {}
end

local function renderPage()
	clearSlots()
	local page = pages[currentPage] or {}
	local count = math.max(#page, 1)
	pageLabel.Text = string.format("Page %d/%d", currentPage, #pages)

	-- Compute a radius that guarantees no overlap for given count and slot size
	local slotDiameter = SLOT_SIZE.X.Offset -- assuming square
	local radius = WHEEL_RADIUS
	if count > 1 then
		local angle = math.pi * 2 / count
		-- chord length c = 2 * r * sin(angle/2) >= slotDiameter + SLOT_MARGIN
		local needed = (slotDiameter + SLOT_MARGIN) / (2 * math.sin(angle / 2))
		if needed > radius then radius = needed end
	else
		-- single button: place a bit away from center
		radius = math.max(radius, slotDiameter)
	end

	-- Update wheel frame to comfortably contain the new radius
	wheel.Size = UDim2.new(0, radius * 2 + WHEEL_PADDING, 0, radius * 2 + WHEEL_PADDING)

	-- Create slots in circular layout with animated previews
	for i, emote in ipairs(page) do
		local theta = (i-1)/math.max(count,1) * math.pi * 2
		local x = math.cos(theta) * radius
		local y = math.sin(theta) * radius

		-- Proportional slot size based on available arc (no overlap)
		local angle = math.pi * 2 / count
		local maxChord = 2 * radius * math.sin(angle/2)
		local slotSizePx = math.clamp(math.floor(maxChord - SLOT_MARGIN), 72, 160)

		local btn = Instance.new("ImageButton")
		btn.Name = emote.Name
		btn.Size = UDim2.new(0, slotSizePx, 0, slotSizePx)
		btn.AnchorPoint = Vector2.new(0.5, 0.5)
		btn.Position = UDim2.new(0.5, x, 0.5, y)
		btn.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
		btn.AutoButtonColor = true
		btn.ZIndex = 11
		btn.Parent = wheel

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, math.floor(slotSizePx/6))
		corner.Parent = btn

		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1.5
		stroke.Color = Color3.fromRGB(90, 100, 140)
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = btn

		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new{
			ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 80, 120)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 50, 80))
		}
		grad.Rotation = 90
		grad.Transparency = NumberSequence.new{
			NumberSequenceKeypoint.new(0, 0.65),
			NumberSequenceKeypoint.new(1, 0.65)
		}
		grad.Parent = btn

		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 6)
		padding.PaddingBottom = UDim.new(0, 6)
		padding.PaddingLeft = UDim.new(0, 6)
		padding.PaddingRight = UDim.new(0, 6)
		padding.Parent = btn

		-- ViewportFrame preview with animated character
		local vp = Instance.new("ViewportFrame")
		vp.Name = "Preview"
		vp.BackgroundTransparency = 1
		vp.Size = UDim2.fromScale(1, 1)
		vp.AnchorPoint = Vector2.new(0.5, 0.5)
		vp.Position = UDim2.fromScale(0.5, 0.5)
		vp.Ambient = Color3.fromRGB(255,255,255)
		vp.LightDirection = Vector3.new(-1, -1, -1)
		vp.ZIndex = 11
		vp.Parent = btn

		local cam = Instance.new("Camera")
		cam.Parent = vp
		vp.CurrentCamera = cam

		local wModel = Instance.new("WorldModel")
		wModel.Parent = vp

		local char = repl.PreviewCharacter and repl.PreviewCharacter:Clone()
		if char then
			char.Parent = wModel
			local hrp = char:WaitForChild("HumanoidRootPart", 1)
			local h = char:FindFirstChildOfClass("Humanoid")
			if hrp and h and emote:IsA("Animation") then
				local t = h:LoadAnimation(emote)
				t.Looped = true
				t.Priority = Enum.AnimationPriority.Core
				t:Play(0.1, 1, 1)

				-- Camera framing based on slot size
				local dist = math.max(4, slotSizePx / 28)
				cam.CFrame = CFrame.new(hrp.Position + hrp.CFrame.LookVector * dist, hrp.Position)
			end
		end

		btn.Activated:Connect(function()
			playEmoteByName(emote.Name)
		end)

		table.insert(slotButtons, btn)
	end
end

-- Page navigation
local function gotoPage(n)
	if #pages == 0 then return end
	currentPage = (n - 1) % #pages + 1
	renderPage()
end

prevButton.MouseButton1Click:Connect(function()
	gotoPage(currentPage - 1)
end)

nextButton.MouseButton1Click:Connect(function()
	gotoPage(currentPage + 1)
end)

-- Keyboard shortcuts (1..8 to activate slots; Q/E to page)
local UIS = game:GetService("UserInputService")
UIS.InputBegan:Connect(function(input, gp)
	if gp or not iFrame.Visible then return end
	if input.KeyCode == Enum.KeyCode.Q then
		gotoPage(currentPage - 1)
	elseif input.KeyCode == Enum.KeyCode.E then
		gotoPage(currentPage + 1)
	else
		-- Number keys
		local idx = nil
		if input.KeyCode == Enum.KeyCode.One then idx = 1
		elseif input.KeyCode == Enum.KeyCode.Two then idx = 2
		elseif input.KeyCode == Enum.KeyCode.Three then idx = 3
		elseif input.KeyCode == Enum.KeyCode.Four then idx = 4
		elseif input.KeyCode == Enum.KeyCode.Five then idx = 5
		elseif input.KeyCode == Enum.KeyCode.Six then idx = 6
		elseif input.KeyCode == Enum.KeyCode.Seven then idx = 7
		elseif input.KeyCode == Enum.KeyCode.Eight then idx = 8 end
		if idx then
			local page = pages[currentPage] or {}
			local emote = page[idx]
			if emote then
				playEmoteByName(emote.Name)
			end
		end
	end
end)

-- Rebuild wheel when ownership changes
local function refreshWheel()
	buildPages()
	renderPage()
end

emotesF.ChildAdded:Connect(refreshWheel)
emotesF.ChildRemoved:Connect(refreshWheel)

-- Initial build
refreshWheel()
