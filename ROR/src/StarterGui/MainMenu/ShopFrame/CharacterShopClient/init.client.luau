local characters = game.ReplicatedStorage:WaitForChild("CharactersFolder")
local remoteEvent = game.ReplicatedStorage.Remotes:WaitForChild("CharacterShopRE")

local ownedCharacters = game.Players.LocalPlayer:WaitForChild("OwnedCharacters")

local leaderstats = game.Players.LocalPlayer:FindFirstChild("leaderstats")
local yenStat = leaderstats and leaderstats:FindFirstChild("Yen")

local shopFrame = script.Parent:FindFirstChild("CharachterShopFrame") or script.Parent:FindFirstChild("ShopFrame")
local scrollingBg = shopFrame and shopFrame:FindFirstChild("CharacterScrollingBackgroundFrame")
local characterScrollingFrame = scrollingBg and scrollingBg:FindFirstChild("CharacterScrollingFrame")


function setupGui(scrollingFrame, folder)

	local canvasPosition = scrollingFrame.CanvasPosition

	for i, child in pairs(scrollingFrame:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0)

	-- ensure a grid layout with square cells
	local grid = scrollingFrame:FindFirstChildOfClass("UIGridLayout")
	if not grid then
		local oldList = scrollingFrame:FindFirstChildOfClass("UIListLayout")
		if oldList then oldList:Destroy() end
		grid = Instance.new("UIGridLayout")
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.FillDirectionMaxCells = 0
		grid.CellPadding = UDim2.new(0, 4, 0, 4)
		grid.CellSize = UDim2.new(0, 145, 0, 145)
		grid.Parent = scrollingFrame
	end

	local frames = {}

	for i, character in pairs(folder:GetChildren()) do
		local newFrame = script.CharacterPreviewFrame:Clone()
		newFrame.CharacterNameLabel.Text = character.Name

		local camera = Instance.new("Camera", newFrame.CharacterViewportFrame)
		newFrame.CharacterViewportFrame.CurrentCamera = camera

		local characterModel = game.ReplicatedStorage.CharactersFolder[character.Name]:Clone()
		characterModel.Parent = newFrame.CharacterViewportFrame

		local hrp = characterModel:FindFirstChild("HumanoidRootPart") or characterModel.PrimaryPart or characterModel:FindFirstChild("UpperTorso") or characterModel:FindFirstChild("Torso")
		if hrp then
			camera.CFrame = CFrame.new(hrp.Position + hrp.CFrame.LookVector * 7, hrp.Position)
		end

		newFrame.ViewButton.MouseButton1Click:Connect(function()

			local viewerFrame = scrollingFrame.Parent.Parent.CharacterViewerFrame
			viewerFrame.CharacterNameLabel.Text = character.Name

			if viewerFrame:FindFirstChild("PriceLabel") then
				viewerFrame.PriceLabel.Text = "$" .. character.Price.Value
			end

			viewerFrame.CharacterViewportFrame:ClearAllChildren()

			local camera2 = camera:Clone()
			camera2.Parent = viewerFrame.CharacterViewportFrame
			viewerFrame.CharacterViewportFrame.CurrentCamera = camera2

			local characterModel2 = characterModel:Clone()
			characterModel2.Parent = viewerFrame.CharacterViewportFrame
			local hrp2 = characterModel2:FindFirstChild("HumanoidRootPart") or characterModel2.PrimaryPart or characterModel2:FindFirstChild("UpperTorso") or characterModel2:FindFirstChild("Torso")
			if hrp2 then
				camera2.CFrame = CFrame.new(hrp2.Position + hrp2.CFrame.LookVector * 7, hrp2.Position)
			end

			local button = viewerFrame:FindFirstChild("BuyButton")
			if button then
				local isOwned = ownedCharacters:FindFirstChild(character.Name) ~= nil
				local isEquipped = game.Players.LocalPlayer.EquippedCharacter.Value == character.Name
				button.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				if not isOwned then
					button.Text = "BUY"
				elseif isEquipped then
					button.Text = "UNEQUIP"
				else
					button.Text = "EQUIP"
				end
			end

			viewerFrame.Visible = true
		end)

		table.insert(frames, newFrame)
	end

	table.sort(frames, function(a, b)
		local aPrice = game.ReplicatedStorage.CharactersFolder[a.CharacterNameLabel.Text].Price.Value
		local bPrice = game.ReplicatedStorage.CharactersFolder[b.CharacterNameLabel.Text].Price.Value
		return aPrice < bPrice
	end)

	for i, frame in pairs(frames) do
		frame.Parent = scrollingFrame
		frame.LayoutOrder = i
	end

	local grid = scrollingFrame:FindFirstChildOfClass("UIGridLayout")
	if grid then
		scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, grid.AbsoluteContentSize.Y)
	end

	if scrollingFrame.Parent.Parent.CharacterViewerFrame.Visible == true then
		local vf = scrollingFrame.Parent.Parent.CharacterViewerFrame
		local button = vf:FindFirstChild("BuyButton")
		if button and vf.CharacterNameLabel.Text ~= "" then
			local name = vf.CharacterNameLabel.Text
			local isOwned = ownedCharacters:FindFirstChild(name) ~= nil
			local isEquipped = game.Players.LocalPlayer.EquippedCharacter.Value == name
			button.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			if not isOwned then
				button.Text = "BUY"
			elseif isEquipped then
				button.Text = "UNEQUIP"
			else
				button.Text = "EQUIP"
			end
		end
	end
	scrollingFrame.CanvasPosition = canvasPosition
end


if characterScrollingFrame then
	setupGui(characterScrollingFrame, characters)   
else
	warn("CharacterScrollingFrame not found under shop frame")
end


characters.ChildAdded:Connect(function()
	if characterScrollingFrame then
		setupGui(characterScrollingFrame, characters)
	end
end)
characters.ChildRemoved:Connect(function()
	if characterScrollingFrame then
		setupGui(characterScrollingFrame, characters)
	end
end)
ownedCharacters.ChildAdded:Connect(function()
	if characterScrollingFrame then
		setupGui(characterScrollingFrame, characters)
	end
end)
ownedCharacters.ChildRemoved:Connect(function()
	if characterScrollingFrame then
		setupGui(characterScrollingFrame, characters)
	end
end)
game.Players.LocalPlayer.EquippedCharacter.Changed:Connect(function()
	if characterScrollingFrame then
		setupGui(characterScrollingFrame, characters)
	end
end)


do
	local viewerFrame = shopFrame and shopFrame:FindFirstChild("CharacterViewerFrame")
	local buyButton = viewerFrame and viewerFrame:FindFirstChild("BuyButton")
	if buyButton then
		buyButton.MouseButton1Click:Connect(function()
			local vf = viewerFrame
			local charName = vf.CharacterNameLabel.Text
			if charName == "" then return end
			local isOwned = ownedCharacters:FindFirstChild(charName) ~= nil
			if isOwned then
				local isEquipped = game.Players.LocalPlayer.EquippedCharacter.Value == charName

				if isEquipped then
					remoteEvent:FireServer(charName, "unequip")
				else
					remoteEvent:FireServer(charName, "equip")
				end
			else
				local price = game.ReplicatedStorage.CharactersFolder[charName].Price.Value
				if yenStat and yenStat.Value >= price then
					buyButton.Text = "BUYING..."
					remoteEvent:FireServer(charName, "buy")
					task.delay(1.25, function()
						if buyButton and vf.CharacterNameLabel.Text == charName and not ownedCharacters:FindFirstChild(charName) then
							buyButton.Text = "BUY"
						end
					end)
				else
					if buyButton then
						buyButton.Text = "NOT ENOUGH"
						task.delay(1.25, function()
							if buyButton and vf.CharacterNameLabel.Text == charName and not ownedCharacters:FindFirstChild(charName) then
								buyButton.Text = "BUY"
							end
						end)
					end
					return
				end
			end
		end)
	else
		warn("BuyButton not found under CharacterViewerFrame")
	end
end

ownedCharacters.ChildAdded:Connect(function(child)
	if shopFrame and shopFrame:FindFirstChild("CharacterViewerFrame") and shopFrame.CharacterViewerFrame.Visible then
		local vf = shopFrame.CharacterViewerFrame
		local btn = vf:FindFirstChild("BuyButton")
		if btn and vf.CharacterNameLabel.Text == child.Name then
			btn.Text = "EQUIP"
		end
	end
end)


if shopFrame then
	shopFrame.Visible = false
	local viewerFrame = shopFrame:FindFirstChild("CharacterViewerFrame")
	if viewerFrame then
		viewerFrame.Visible = false
	end
else
	warn("Shop frame not found. Ensure it's named 'CharachterShopFrame' or 'ShopFrame'.")
end

if script.Parent:FindFirstChild("InventoryFrame") then
	script.Parent.InventoryFrame.Visible = false
	if script.Parent.InventoryFrame:FindFirstChild("CharacterViewerFrame") then
		script.Parent.InventoryFrame.CharacterViewerFrame.Visible = false
	end
end


if script.Parent:FindFirstChild("InventoryButton") then
	script.Parent.InventoryButton.Visible = false
	script.Parent.InventoryButton.Active = false
end


do
	local closeBtn = shopFrame and shopFrame:FindFirstChild("CloseButton")
	if closeBtn then
		closeBtn.MouseButton1Click:Connect(function()
			shopFrame.Visible = false
		end)
	end
end

if script.Parent:FindFirstChild("InventoryFrame") and script.Parent.InventoryFrame:FindFirstChild("CloseButton") then
	script.Parent.InventoryFrame.CloseButton.MouseButton1Click:Connect(function()
		script.Parent.InventoryFrame.Visible = false
	end)
end
