local repl = game.ReplicatedStorage:WaitForChild("EmotesReplicatedStorage")
local re = repl:WaitForChild("RE")
local allEmotes = repl:WaitForChild("Emotes")

-- Reference to Shop Frame
local sFrame = script.Parent:WaitForChild("ShopFrame")

-- Hide unnecessary UI on start
sFrame.Visible = false
sFrame.SelectedEmoteFrame.Visible = false

-- Player and currency reference
local player = game.Players.LocalPlayer
local cash = player:WaitForChild("leaderstats"):WaitForChild("Yen")

local function resolveEmoteAnimation(emote)
	if not emote then
		return nil
	end

	if emote:IsA("Animation") then
		return emote
	end

	local r6 = emote:FindFirstChild("R6")
	if r6 then
		if r6:IsA("Animation") then
			return r6
		end
		local animInR6 = r6:FindFirstChildWhichIsA("Animation", true)
		if animInR6 then
			return animInR6
		end
	end

	local directAnim = emote:FindFirstChildWhichIsA("Animation", true)
	if directAnim then
		return directAnim
	end

	local function valueToAnimId(v)
		if not v then
			return nil
		end
		local raw = nil
		if v:IsA("StringValue") then
			raw = v.Value
		elseif v:IsA("IntValue") or v:IsA("NumberValue") then
			raw = tostring(v.Value)
		end
		if not raw or raw == "" then
			return nil
		end
		local s = tostring(raw)
		if s:find("rbxassetid://") then
			return s
		end
		local id = s:match("%d+")
		if id then
			return "rbxassetid://" .. id
		end
		return nil
	end

	local idValue = emote:FindFirstChild("AnimationId", true) or emote:FindFirstChild("AnimId", true) or emote:FindFirstChild("Animation", true)
	local animId = valueToAnimId(idValue)
	if animId then
		local a = Instance.new("Animation")
		a.AnimationId = animId
		return a
	end

	return nil
end

local function getAnimationId(animationObj)
	if not animationObj or not animationObj:IsA("Animation") then
		return nil
	end
	local id = animationObj.AnimationId
	if typeof(id) ~= "string" or id == "" then
		return nil
	end
	local normalized = id
	if not normalized:find("rbxassetid://") then
		local digits = normalized:match("%d+")
		if digits then
			normalized = "rbxassetid://" .. digits
		end
	end
	return normalized
end

-- Resolve template for the shop select button
local selectTemplate = script:FindFirstChild("SelectEmoteButton") or repl:FindFirstChild("SelectEmoteButton")
if not selectTemplate then
	-- Build a minimal SelectEmoteButton with required children
	local tb = Instance.new("TextButton")
	tb.Name = "SelectEmoteButton"
	tb.Size = UDim2.new(0, 140, 0, 140)
	tb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	tb.Text = ""
	tb.AutoButtonColor = true
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromHex("#D9D9D9")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#737373"))
	}
	gradient.Rotation = 90
	gradient.Parent = tb


	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "EmoteName"
	nameLabel.AnchorPoint = Vector2.new(0, 0)
	nameLabel.Position = UDim2.new(0, 8, 0, 1)
	nameLabel.Size = UDim2.new(1, -16, 0, 24)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextColor3 = Color3.fromRGB(0, 0, 0)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextXAlignment = Enum.TextXAlignment.Center
	nameLabel.TextScaled = true
	nameLabel.Parent = tb
	nameLabel.ZIndex = 2

	local BG = Instance.new("Frame")
	BG.Name = "BGFrame"
	BG.AnchorPoint = Vector2.new(0, 1)
	BG.Position = UDim2.new(0, 8, 1, -8)
	BG.Size = UDim2.new(0, 125, 0, 125)
	BG.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	BG.BorderSizePixel = 0
	BG.Parent = tb

	selectTemplate = tb
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromHex("#737373")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#000000"))
	}
	gradient.Rotation = 90
	gradient.Parent = BG

	local preview = Instance.new("ViewportFrame")
	preview.Name = "EmotePreview"
	preview.AnchorPoint = Vector2.new(0, 1)
	preview.Position = UDim2.new(0, 10, 1, -10)
	preview.Size = UDim2.new(0, 125, 0, 125)
	preview.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	preview.BorderSizePixel = 0
	preview.Parent = tb
	preview.BackgroundTransparency = 1

	selectTemplate = tb

end

-- Function to build the emote shop
local function createShop()
	for _, child in pairs(sFrame.EmotesScroller:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local btns = {}

	for _, emote in pairs(allEmotes:GetChildren()) do
		if emote:FindFirstChild("PRICE") then
			local btn = selectTemplate:Clone()
			local emoteN = emote.Name
			btn.EmoteName.Text = emoteN

			local cam = Instance.new("Camera")
			cam.Parent = btn.EmotePreview
			btn.EmotePreview.CurrentCamera = cam

			local wModel = Instance.new("WorldModel")
			wModel.Parent = btn.EmotePreview

			local char = repl.PreviewCharacter:Clone()

			-- IMPORTANT: Reset anchoring state.
			local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart

			for _, part in pairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					part.Anchored = false
					part.CanCollide = false
					part.Massless = true
				end
			end

			if hrp and hrp:IsA("BasePart") then
				hrp.Anchored = true
			end

			char.Parent = wModel

			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				if hum.RigType ~= Enum.HumanoidRigType.R6 then
					warn("PreviewCharacter Humanoid is not R6; emote preview may not play correctly.")
				end
				local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
				local resolved = resolveEmoteAnimation(emote)
				local animId = getAnimationId(resolved)
				if animId then
					local previewAnim = char:FindFirstChild("PreviewAnim")
					if not previewAnim or not previewAnim:IsA("Animation") then
						previewAnim = Instance.new("Animation")
						previewAnim.Name = "PreviewAnim"
						previewAnim.Parent = char
					end
					previewAnim.AnimationId = animId

					local loadedAnim = animator:LoadAnimation(previewAnim)
					loadedAnim.Looped = true
					loadedAnim:Play(0)
				else
					warn("Emote preview: couldn't resolve animation id for emote:", emote.Name)
				end
			end

			if hrp then
				cam.CFrame = CFrame.new(hrp.Position + hrp.CFrame.LookVector * 5, hrp.Position)
			end

			local price = emote.PRICE.Value

			btn.MouseButton1Click:Connect(function()
				sFrame.SelectedEmoteFrame.EmoteName.Text = emoteN

				-- Show price in PriceLabel if it exists
				local priceLabel = sFrame.SelectedEmoteFrame:FindFirstChild("PriceLabel")
				if priceLabel then
					priceLabel.Text = "$" .. tostring(price)
				end

				-- Button only shows BUY or OWNED here
				if not player.Emotes:FindFirstChild(emoteN) then
					sFrame.SelectedEmoteFrame.BuyButton.Text = "BUY"
				else
					sFrame.SelectedEmoteFrame.BuyButton.Text = "OWNED"
				end

				sFrame.SelectedEmoteFrame.EmotePreview:ClearAllChildren()

				local cam2 = Instance.new("Camera")
				cam2.Parent = sFrame.SelectedEmoteFrame.EmotePreview
				sFrame.SelectedEmoteFrame.EmotePreview.CurrentCamera = cam2

				local wModel2 = Instance.new("WorldModel")
				local char2 = repl.PreviewCharacter:Clone()

				-- IMPORTANT: Reset anchoring state.
				-- 1. Unanchor everything so Motor6Ds can move parts
				-- 2. Anchor only RootPart to keep character in place
				local hrp2 = char2:FindFirstChild("HumanoidRootPart") or char2.PrimaryPart

				for _, part in pairs(char2:GetDescendants()) do
					if part:IsA("BasePart") then
						part.Anchored = false
						part.CanCollide = false
						part.Massless = true
					end
				end

				if hrp2 and hrp2:IsA("BasePart") then
					hrp2.Anchored = true
				end

				wModel2.Parent = sFrame.SelectedEmoteFrame.EmotePreview
				char2.Parent = wModel2

				local hum = char2:FindFirstChildOfClass("Humanoid")
				if hum then
					if hum.RigType ~= Enum.HumanoidRigType.R6 then
						warn("PreviewCharacter Humanoid is not R6; emote preview may not play correctly.")
					end
					local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
					local resolved = resolveEmoteAnimation(emote)
					local animId = getAnimationId(resolved)
					if animId then
						local previewAnim = char2:FindFirstChild("PreviewAnim")
						if not previewAnim or not previewAnim:IsA("Animation") then
							previewAnim = Instance.new("Animation")
							previewAnim.Name = "PreviewAnim"
							previewAnim.Parent = char2
						end
						previewAnim.AnimationId = animId

						local loadedAnim2 = animator:LoadAnimation(previewAnim)
						loadedAnim2.Looped = true
						loadedAnim2:Play(0)
					else
						warn("No valid R6 animation found for emote: " .. emote.Name)
					end
				end

				if hrp2 then
					cam2.CFrame = CFrame.new(hrp2.Position + hrp2.CFrame.LookVector * 5.2, hrp2.Position)
				end

				sFrame.SelectedEmoteFrame.Visible = true
			end)

			table.insert(btns, btn)
		end
	end

	table.sort(btns, function(a, b)
		local aPrice = allEmotes[a.EmoteName.Text].PRICE.Value
		local bPrice = allEmotes[b.EmoteName.Text].PRICE.Value
		return aPrice < bPrice or aPrice == bPrice and a.EmoteName.Text < b.EmoteName.Text
	end)

	for _, btn in pairs(btns) do
		btn.Parent = sFrame.EmotesScroller
	end
end

createShop()
allEmotes.ChildAdded:Connect(createShop)
allEmotes.ChildRemoved:Connect(createShop)

-- Purchase logic
sFrame.SelectedEmoteFrame.BuyButton.MouseButton1Click:Connect(function()
	if sFrame.SelectedEmoteFrame.BuyButton.Text ~= "OWNED" then
		local emoteN = sFrame.SelectedEmoteFrame.EmoteName.Text
		local emotePrice = allEmotes[emoteN].PRICE.Value
		if cash.Value >= emotePrice then
			sFrame.SelectedEmoteFrame.BuyButton.Text = "BUYING..."
			re:FireServer(emoteN)
			task.delay(1.25, function()
				if sFrame.SelectedEmoteFrame.EmoteName.Text == emoteN and not player.Emotes:FindFirstChild(emoteN) then
					sFrame.SelectedEmoteFrame.BuyButton.Text = "BUY"
				end
			end)
		else
			-- Not enough funds: temporarily show NOT ENOUGH then revert to BUY
			sFrame.SelectedEmoteFrame.BuyButton.Text = "NOT ENOUGH"
			task.delay(1.25, function()
				-- Revert only if still looking at same emote and not owned yet
				if sFrame.SelectedEmoteFrame.EmoteName.Text == emoteN and sFrame.SelectedEmoteFrame.BuyButton.Text ~= "OWNED" then
					sFrame.SelectedEmoteFrame.BuyButton.Text = "BUY"
				end
			end)
		end
	end
end)

player:WaitForChild("Emotes").ChildAdded:Connect(function(child)
	if sFrame.SelectedEmoteFrame.Visible and sFrame.SelectedEmoteFrame.EmoteName.Text == child.Name then
		sFrame.SelectedEmoteFrame.BuyButton.Text = "OWNED"
	end
end)
