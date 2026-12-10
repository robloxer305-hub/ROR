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

			local char = repl.PreviewCharacter:Clone()
			char.Parent = btn.EmotePreview

			local hrp = char.HumanoidRootPart
			cam.CFrame = CFrame.new(hrp.Position + hrp.CFrame.LookVector * 5, hrp.Position)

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
				char2.Parent = workspace

				local loadedAnim2 = char2.Humanoid:LoadAnimation(emote)
				loadedAnim2.Looped = true
				loadedAnim2:Play()

				wModel2.Parent = sFrame.SelectedEmoteFrame.EmotePreview
				char2.Parent = wModel2

				local hrp2 = char2.HumanoidRootPart
				cam2.CFrame = CFrame.new(hrp2.Position + hrp2.CFrame.LookVector * 5.2, hrp2.Position)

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
			re:FireServer(emoteN)
			sFrame.SelectedEmoteFrame.BuyButton.Text = "OWNED"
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
