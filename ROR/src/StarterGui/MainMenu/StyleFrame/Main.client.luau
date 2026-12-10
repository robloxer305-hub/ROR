local Player = game.Players.LocalPlayer
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CaseRemotes = ReplicatedStorage:WaitForChild("CaseRemotes")
local GetSlotsRF = CaseRemotes:WaitForChild("GetSlotsRF")
local SaveSlotRF = CaseRemotes:WaitForChild("SaveSlotRF")
local GetSlotOwnershipRF = CaseRemotes:WaitForChild("GetSlotOwnershipRF")
local GetActiveSlotRF = CaseRemotes:WaitForChild("GetActiveSlotRF")
local SetActiveSlotRF = CaseRemotes:WaitForChild("SetActiveSlotRF")
local RequestUnlockSlotRF = CaseRemotes:WaitForChild("RequestUnlockSlotRF")
local SlotOwnershipUpdatedRE = CaseRemotes:WaitForChild("SlotOwnershipUpdated")
local cooldown = 1
local debounce = false

local Tool = {
	{Name = "Combat", Rarity = "Common"},
	{Name = "Karate", Rarity = "Rare"},
	{Name = "Acrobatic", Rarity = "Legendary"},
	{Name = "KungFu", Rarity = "Mythical"},
}

local SLOT_GAMEPASSES = { [2] = 1651164731, [3] = 1650489614, [4] = 1651162719 }
local OwnedPasses = {}
local ForcedOwned = {}

local function updateOwnershipForSlot(i)
	OwnedPasses[i] = false
	local id = SLOT_GAMEPASSES[i]
	if id and id > 0 then
		local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, Player.UserId, id)
		if ok and owned then
			OwnedPasses[i] = true
		end
	end
end

-- Resolve UnboxFrame labels early for reuse
local function getUnboxLabels()
	local unbox = script.Parent:FindFirstChild("UnboxFrame")
	if not unbox then return nil, nil end
	local nameFrame = unbox:FindFirstChild("StylesNameFrame")
	local rarityFrame = unbox:FindFirstChild("StylesRarityFrame")
	local itemLabel = nameFrame and nameFrame:FindFirstChild("ItemName")
	local rarityLabel = rarityFrame and rarityFrame:FindFirstChild("Rarity")
	return itemLabel, rarityLabel
end

-- React to server-pushed ownership updates
-- setupSlots is invoked after its definition at the bottom

local function isSlotUnlocked(i)
	if i == 1 then return true end
	-- Prefer server-pushed truth, then Player attributes, then legacy cache
	if ForcedOwned[i] == true then return true end
	local attr = Player:GetAttribute("Slot"..tostring(i).."Owned")
	if attr == true then return true end
	return OwnedPasses[i] == true
end

-- (listener moved below, after functions are defined)

-- (moved refreshOwnershipFromAttributes below, after UI helpers are defined)

local ToolTable = {
	-- Converted from weights (100,60,30,15) -> ~49%,29%,15%,7%
	{tool = Tool[1], Percent = 55},  -- Common
	{tool = Tool[2], Percent = 30},  -- Rare
	{tool = Tool[3], Percent = 10},  -- Legendary
	{tool = Tool[4], Percent = 5},   -- Mythical
}

-- Lucky spins exclude Common; increase weights for better odds
local ToolTableLucky = {
	-- Converted from weights (100,50,25) -> ~57%,29%,14%
	{tool = Tool[2], Percent = 60}, -- Rare
	{tool = Tool[3], Percent = 30}, -- Legendary
	{tool = Tool[4], Percent = 10}, -- Mythical
}

-- Weighted pick helpers used by both normal and lucky spins
local function returnWeight(ToolTable)
	local s = 0
	for _, entry in pairs(ToolTable) do
		if typeof(entry.Weight) == "number" then
			s = s + entry.Weight
		end
	end
	return s
end

local function returnPercentTotal(ToolTable)
	local s = 0
	for _, entry in pairs(ToolTable) do
		if typeof(entry.Percent) == "number" then
			s = s + entry.Percent
		end
	end
	return s
end

local function getRandomItem(ToolTable)
	-- Prefer percentage-based selection if provided
	local totalPercent = returnPercentTotal(ToolTable)
	if totalPercent and totalPercent > 0 then
		local r = math.random() * totalPercent
		local cumulative = 0
		for _, entry in ipairs(ToolTable) do
			local p = (typeof(entry.Percent) == "number") and entry.Percent or 0
			cumulative = cumulative + p
			if r <= cumulative then
				return entry.tool
			end
		end
	end
	-- Fallback to weights if Percent not configured
	local totalWeight = returnWeight(ToolTable)
	if totalWeight and totalWeight > 0 then
		local r = math.random(totalWeight)
		for _, entry in ipairs(ToolTable) do
			local w = (typeof(entry.Weight) == "number") and entry.Weight or 0
			if r <= w then
				return entry.tool
			else
				r = r - w
			end
		end
	end
end

local color = {
	{Rarity = "Common", Color = Color3.fromRGB(85, 85, 127)},
	{Rarity = "Rare", Color = Color3.fromRGB(85, 255, 255)},
	{Rarity = "Legendary", Color = Color3.fromRGB(170, 0, 255)},
	{Rarity = "Mythical", Color = Color3.fromRGB(255, 0, 0)},
}

local function getToolByName(name)
	for i, t in ipairs(Tool) do
		if t.Name == name then
			return t
		end
	end
end

local function setUnboxUI(name, rarity)
	local ui = script.Parent
	if not ui then return end
	local unbox = ui:FindFirstChild("UnboxFrame")
	if not unbox then return end
	local nameFrame = unbox:FindFirstChild("StylesNameFrame")
	local rarityFrame = unbox:FindFirstChild("StylesRarityFrame")
	local itemLabel = nameFrame and nameFrame:FindFirstChild("ItemName")
	local rarityLabel = rarityFrame and rarityFrame:FindFirstChild("Rarity")
	if itemLabel and rarityLabel then
		itemLabel.Text = name
		rarityLabel.Text = rarity
		for i, v in ipairs(color) do
			if v.Rarity == rarity then
				rarityLabel.TextColor3 = v.Color
				itemLabel.TextColor3 = v.Color
				break
			end
		end
	end
end

local function getCurrentStyle()
	local containers = {Player:FindFirstChild("Backpack"), Player.Character}
	for _, container in ipairs(containers) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") then
					local t = getToolByName(child.Name)
					if t then
						return t
					end
				end
			end
		end
	end
	return nil
end

local SavedSlots = {nil, nil, nil, nil}
local activeSlot = nil
local slotsInitialized = false
local lastSlotClickAt = 0
local SLOT_CLICK_COOLDOWN = 10 -- Changed from 0.6 to 10 seconds
local isSpinning = false -- NEW: Track spinning state
local pendingSpinData = nil -- Store pending spin data for confirmation

local function setSlotButtonText(index)
	local slotsFrame = script.Parent:FindFirstChild("SlotsFrame")
	local container = slotsFrame and slotsFrame:FindFirstChild("Slot"..index.."Frame")
	local btn = container and container:FindFirstChild("Slot"..index)
	if btn then
		if not isSlotUnlocked(index) and index > 1 then
			btn.Text = "Locked"
			btn.TextColor3 = Color3.new(1,1,1)
		elseif SavedSlots[index] then
			btn.Text = SavedSlots[index].Name
			local rarity = SavedSlots[index].Rarity
			for i, v in ipairs(color) do
				if v.Rarity == rarity then
					btn.TextColor3 = v.Color
					break
				end
			end
		else
			btn.Text = "Empty"
			btn.TextColor3 = Color3.new(1,1,1)
		end
	end
end

local function getSlotStatusLabel(index)
	local slotsFrame = script.Parent:FindFirstChild("SlotsFrame")
	if not slotsFrame then return nil end
	local container = slotsFrame:FindFirstChild("Slot"..index.."Frame")
	if not container then return nil end
	local btn = container:FindFirstChild("Slot"..index)
	local lbl
	if btn then
		lbl = btn:FindFirstChild("Equip/Equipped") or btn:FindFirstChild("Equip") or btn:FindFirstChild("Equipped")
	end
	if not lbl then
		lbl = container:FindFirstChild("Equip/Equipped") or container:FindFirstChild("Equip") or container:FindFirstChild("Equipped")
	end
	if lbl and lbl:IsA("TextLabel") then
		return lbl
	end
	return nil
end

-- Top-Screen Warning UI System
local function createWarningUI()
	local playerGui = Player:WaitForChild("PlayerGui")
	local existingUI = playerGui:FindFirstChild("StylesWarningUI")
	if existingUI then return existingUI end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "StylesWarningUI"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 100
	screenGui.Parent = playerGui

	local frame = Instance.new("Frame")
	frame.Name = "WarningFrame"
	frame.Size = UDim2.new(0, 500, 0, 80)
	frame.Position = UDim2.new(0.5, -250, 0, 20) -- Fixed visible position
	frame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = 0.1
	frame.Visible = false
	frame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Thickness = 2
	stroke.Transparency = 0.5
	stroke.Parent = frame

	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "MessageLabel"
	textLabel.Size = UDim2.new(1, -20, 1, -20)
	textLabel.Position = UDim2.new(0, 10, 0, 10)
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextSize = 20
	textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	textLabel.Text = ""
	textLabel.TextWrapped = true
	textLabel.Parent = frame

	return screenGui
end

local function showWarning(message, color, duration)
	local warningUI = createWarningUI()
	if not warningUI then return end

	local frame = warningUI:FindFirstChild("WarningFrame")
	local textLabel = frame and frame:FindFirstChild("MessageLabel")
	local stroke = frame and frame:FindFirstChild("UIStroke")

	if not frame or not textLabel then return end

	textLabel.Text = message
	if color then
		textLabel.TextColor3 = color
		if stroke then stroke.Color = color end
	end

	-- Position frame at visible location (no animation)
	frame.Position = UDim2.new(0.5, -250, 0, 20)

	-- Make sure the warning is visible
	warningUI.Enabled = true
	frame.Visible = true
	frame.BackgroundTransparency = 0.1
	textLabel.TextTransparency = 0
	if stroke then stroke.Transparency = 0.5 end

	-- Fade out after duration
	task.delay(duration or 3, function()
		if frame and frame.Parent then
			-- Smooth fade out
			local fadeSteps = 20
			local fadeIncrement = 1 / fadeSteps
			for i = 1, fadeSteps do
				if not frame or not frame.Parent then break end
				frame.BackgroundTransparency = 0.1 + (0.9 * i * fadeIncrement)
				textLabel.TextTransparency = i * fadeIncrement
				if stroke then stroke.Transparency = 0.5 + (0.5 * i * fadeIncrement) end
				task.wait(0.02)
			end
			-- Hide frame completely
			if frame and frame.Parent then
				frame.Visible = false
			end
		end
	end)
end

local function showSuccessSpin(styleName, rarity)
	local rarityColor = Color3.fromRGB(255, 255, 255)
	for i, v in ipairs(color) do
		if v.Rarity == rarity then
			rarityColor = v.Color
			break
		end
	end
	showWarning("✨ You spun: "..styleName.." ("..rarity..")!", rarityColor, 4)
end

local function showErrorWarning(message)
	showWarning("⚠️ "..message, Color3.fromRGB(255, 85, 85), 3)
end

local function showSlotCooldown(remaining)
	showWarning("⏱️ Slot cooldown: "..math.ceil(remaining).."s remaining", Color3.fromRGB(255, 170, 0), 2)
end

-- Confirmation Dialog System
local activeDialog = nil -- Track active dialog

local function createConfirmationDialog(message, onConfirm, onCancel)
	print("[DEBUG] createConfirmationDialog called with message:", message)
	local playerGui = Player:WaitForChild("PlayerGui")
	local existingDialog = playerGui:FindFirstChild("StylesConfirmDialog")
	if existingDialog then 
		print("[DEBUG] Destroying existing dialog")
		existingDialog:Destroy() 
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "StylesConfirmDialog"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 999  -- Very high priority
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.IgnoreGuiInset = true
	screenGui.Enabled = true
	screenGui.Parent = playerGui
	activeDialog = screenGui
	print("[DEBUG] Dialog created and parented to PlayerGui")

	-- Background dimmer
	local dimmer = Instance.new("Frame")
	dimmer.Name = "Dimmer"
	dimmer.Size = UDim2.new(1, 0, 1, 0)
	dimmer.Position = UDim2.new(0, 0, 0, 0)
	dimmer.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	dimmer.BackgroundTransparency = 0.3
	dimmer.BorderSizePixel = 0
	dimmer.ZIndex = 999
	dimmer.Visible = true
	dimmer.Parent = screenGui

	local frame = Instance.new("Frame")
	frame.Name = "DialogFrame"
	frame.Size = UDim2.new(0, 450, 0, 220)
	frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	frame.BorderSizePixel = 2
	frame.BorderColor3 = Color3.fromRGB(255, 170, 0)
	frame.ZIndex = 1000
	frame.Visible = true
	frame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 170, 0)
	stroke.Thickness = 4
	stroke.Parent = frame

	local messageLabel = Instance.new("TextLabel")
	messageLabel.Name = "Message"
	messageLabel.Size = UDim2.new(1, -40, 0, 110)
	messageLabel.Position = UDim2.new(0, 20, 0, 15)
	messageLabel.BackgroundTransparency = 1
	messageLabel.Font = Enum.Font.GothamBold
	messageLabel.TextSize = 16
	messageLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	messageLabel.Text = message
	messageLabel.TextWrapped = true
	messageLabel.TextYAlignment = Enum.TextYAlignment.Top
	messageLabel.ZIndex = 1001
	messageLabel.Visible = true
	messageLabel.Parent = frame

	local buttonContainer = Instance.new("Frame")
	buttonContainer.Name = "Buttons"
	buttonContainer.Size = UDim2.new(1, -40, 0, 55)
	buttonContainer.Position = UDim2.new(0, 20, 1, -70)
	buttonContainer.BackgroundTransparency = 1
	buttonContainer.ZIndex = 1001
	buttonContainer.Visible = true
	buttonContainer.Parent = frame

	local confirmBtn = Instance.new("TextButton")
	confirmBtn.Name = "Confirm"
	confirmBtn.Size = UDim2.new(0.48, 0, 1, 0)
	confirmBtn.Position = UDim2.new(0, 0, 0, 0)
	confirmBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
	confirmBtn.Font = Enum.Font.GothamBold
	confirmBtn.TextSize = 18
	confirmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	confirmBtn.Text = "✓ YES"
	confirmBtn.AutoButtonColor = true
	confirmBtn.ZIndex = 1002
	confirmBtn.Visible = true
	confirmBtn.Parent = buttonContainer

	local confirmCorner = Instance.new("UICorner")
	confirmCorner.CornerRadius = UDim.new(0, 8)
	confirmCorner.Parent = confirmBtn

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Name = "Cancel"
	cancelBtn.Size = UDim2.new(0.48, 0, 1, 0)
	cancelBtn.Position = UDim2.new(0.52, 0, 0, 0)
	cancelBtn.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
	cancelBtn.Font = Enum.Font.GothamBold
	cancelBtn.TextSize = 18
	cancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	cancelBtn.Text = "✗ NO"
	cancelBtn.AutoButtonColor = true
	cancelBtn.ZIndex = 1002
	cancelBtn.Visible = true
	cancelBtn.Parent = buttonContainer

	local cancelCorner = Instance.new("UICorner")
	cancelCorner.CornerRadius = UDim.new(0, 8)
	cancelCorner.Parent = cancelBtn

	local dialogClosed = false

	-- Failsafe: Auto-close after 30 seconds
	task.delay(30, function()
		if not dialogClosed and screenGui and screenGui.Parent then
			print("[DEBUG] Dialog timeout - auto-cancelling after 30 seconds")
			dialogClosed = true
			activeDialog = nil
			screenGui:Destroy()
			if onCancel then 
				task.spawn(function()
					onCancel()
				end)
			end
		end
	end)

	confirmBtn.MouseButton1Click:Connect(function()
		print("[DEBUG] YES button clicked")
		if dialogClosed then 
			print("[DEBUG] Dialog already closed, ignoring")
			return 
		end
		dialogClosed = true
		activeDialog = nil
		screenGui:Destroy()
		print("[DEBUG] Dialog destroyed, calling onConfirm")
		if onConfirm then 
			task.spawn(function()
				onConfirm()
			end)
		end
	end)

	cancelBtn.MouseButton1Click:Connect(function()
		print("[DEBUG] NO button clicked")
		if dialogClosed then 
			print("[DEBUG] Dialog already closed, ignoring")
			return 
		end
		dialogClosed = true
		activeDialog = nil
		screenGui:Destroy()
		print("[DEBUG] Dialog destroyed, calling onCancel")
		if onCancel then 
			task.spawn(function()
				onCancel()
			end)
		end
	end)

	-- Monitor if dialog gets destroyed externally
	screenGui.AncestryChanged:Connect(function()
		if not screenGui.Parent and not dialogClosed then
			print("[DEBUG] Dialog was destroyed externally! Auto-cancelling.")
			dialogClosed = true
			activeDialog = nil
			if onCancel then
				task.spawn(function()
					onCancel()
				end)
			end
		end
	end)

	print("[DEBUG] Dialog setup complete, waiting for user input")
	print("[DEBUG] Dialog visibility - ScreenGui:", screenGui.Enabled, "Frame:", frame.Visible, "Buttons:", confirmBtn.Visible, cancelBtn.Visible)

	-- Aggressive monitoring - check every frame and force visibility
	local connection
	local frameCount = 0
	connection = game:GetService("RunService").Heartbeat:Connect(function()
		frameCount = frameCount + 1

		if not screenGui or not screenGui.Parent then
			print("[DEBUG] CRITICAL: Dialog ScreenGui lost parent or destroyed!")
			connection:Disconnect()
			if not dialogClosed then
				print("[DEBUG] Auto-cancelling due to external destruction")
				dialogClosed = true
				activeDialog = nil
				if onCancel then
					task.spawn(onCancel)
				end
			end
			return
		end

		-- Force enable every frame
		if not screenGui.Enabled then
			if frameCount <= 5 then  -- Only print first 5 times to avoid spam
				print("[DEBUG] WARNING: ScreenGui.Enabled was set to false! Re-enabling... (frame", frameCount, ")")
			end
			screenGui.Enabled = true
		end

		if not frame.Visible then
			if frameCount <= 5 then
				print("[DEBUG] WARNING: Frame.Visible was set to false! Re-enabling... (frame", frameCount, ")")
			end
			frame.Visible = true
		end

		-- Ensure buttons stay visible
		if not confirmBtn.Visible then
			confirmBtn.Visible = true
		end
		if not cancelBtn.Visible then
			cancelBtn.Visible = true
		end
	end)

	-- Disconnect monitor when dialog closes
	local originalConfirmClick = confirmBtn.MouseButton1Click
	local originalCancelClick = cancelBtn.MouseButton1Click

	confirmBtn.MouseButton1Click:Connect(function()
		connection:Disconnect()
	end)

	cancelBtn.MouseButton1Click:Connect(function()
		connection:Disconnect()
	end)

	return screenGui
end

local function updateEquipStatus()
	-- Prefer server truth for ActiveSlot when available
	local serverActive = Player:GetAttribute("ActiveSlot")
	if type(serverActive) == "number" and serverActive >= 1 and serverActive <= 4 then
		activeSlot = serverActive
	end
	for i = 1, 4 do
		local lbl = getSlotStatusLabel(i)
		if lbl then
			if not isSlotUnlocked(i) and i > 1 then
				lbl.Text = "Locked"
				lbl.TextColor3 = Color3.new(1,1,1)
			else
				lbl.Text = (activeSlot == i) and "Equipped" or "Equip"
				lbl.TextColor3 = Color3.new(1,1,1)
			end
		end
	end
end

-- Now safe to react to server-pushed ownership updates
SlotOwnershipUpdatedRE.OnClientEvent:Connect(function(owned)
	if typeof(owned) ~= "table" then return end
	local changed = false
	for i = 2,4 do
		if owned[i] == true then
			if ForcedOwned[i] ~= true then changed = true end
			ForcedOwned[i] = true
			OwnedPasses[i] = true
			setSlotButtonText(i)
		end
	end
	if changed then updateEquipStatus() end
end)

-- Lucky Spin button support
local function bindLuckySpin(btn)
	if not (btn and btn:IsA("GuiButton")) then return end
	btn.MouseButton1Click:Connect(function()
		if debounce then 
			print("[DEBUG] Lucky spin blocked: debounce active")
			return 
		end
		debounce = true
		print("[DEBUG] Lucky spin button clicked")

		local stats = Player:FindFirstChild("leaderstats")
		local luckyVal = stats and stats:FindFirstChild("LuckySpins")
		if not luckyVal or luckyVal.Value < 1 then
			print("[DEBUG] Not enough lucky spins")
			showErrorWarning("Not enough Lucky Spins!")
			debounce = false
			return
		end

		-- Check if active slot has Legendary or Mythical
		if activeSlot and SavedSlots[activeSlot] and SavedSlots[activeSlot].Name and SavedSlots[activeSlot].Rarity then
			local currentRarity = SavedSlots[activeSlot].Rarity
			print("[DEBUG] Lucky spin - Active slot:", activeSlot, "Rarity:", currentRarity)
			if currentRarity == "Legendary" or currentRarity == "Mythical" then
				local rarityColor = Color3.fromRGB(255, 255, 255)
				for _, v in ipairs(color) do
					if v.Rarity == currentRarity then
						rarityColor = v.Color
						break
					end
				end
				local message = "⚠️ You have "..currentRarity.." style ("..SavedSlots[activeSlot].Name..") in slot "..activeSlot.."!\n\nSpinning will OVERWRITE it. Are you sure?"
				print("[DEBUG] Creating lucky spin confirmation dialog")
				createConfirmationDialog(message, function()
					print("[DEBUG] Player confirmed lucky spin overwrite")
					-- Player confirmed, proceed with lucky spin
					performLuckySpin()
				end, function()
					print("[DEBUG] Player cancelled lucky spin overwrite")
					-- Player cancelled
					showWarning("❌ Lucky Spin cancelled - "..currentRarity.." style is safe!", rarityColor, 3)
					debounce = false
					print("[DEBUG] Debounce reset after lucky cancel")
				end)
				return -- Exit after creating dialog
			end
		else
			print("[DEBUG] No legendary/mythical in lucky slot, proceeding")
		end

		-- No legendary/mythical in slot, proceed normally
		performLuckySpin()
	end)
end

function performLuckySpin()
	print("[DEBUG] performLuckySpin started")
	-- Mark as spinning
	isSpinning = true
	-- decrement on server and start animation
	game.ReplicatedStorage.CaseRemotes.BuyLuckyCase:FireServer(Player)
	local itemLabel, rarityLabel = getUnboxLabels()
	if rarityLabel then rarityLabel.TextColor3 = Color3.new(1,1,1) end
	if itemLabel then itemLabel.TextColor3 = Color3.new(1,1,1) end
	if itemLabel then itemLabel.Text = "None" end

	for count = 1,60 do
		local item = getRandomItem(ToolTableLucky)
		local rarity = item.Rarity
		local itemLabel, rarityLabel = getUnboxLabels()
		if itemLabel then itemLabel.Text = item.Name end
		if rarityLabel then rarityLabel.Text = item.Rarity end
		for i, v in ipairs(color) do
			if v.Rarity == rarity then
				if rarityLabel then rarityLabel.TextColor3 = v.Color end
				if itemLabel then itemLabel.TextColor3 = v.Color end
			end
		end
		task.wait(0.03)
	end

	local item = getRandomItem(ToolTableLucky)
	local name = item.Name
	local rarity = item.Rarity
	do
		local itemLabel, rarityLabel = getUnboxLabels()
		if rarityLabel then rarityLabel.Text = rarity end
		if itemLabel then itemLabel.Text = name end
	end

	game.ReplicatedStorage.CaseRemotes.GetItem:FireServer(name, rarity)

	if activeSlot then
		SavedSlots[activeSlot] = {Name = name, Rarity = rarity}
		setSlotButtonText(activeSlot)
		pcall(function()
			SaveSlotRF:InvokeServer(activeSlot, SavedSlots[activeSlot])
		end)
	end

	do
		local itemLabel, rarityLabel = getUnboxLabels()
		for i, v in ipairs(color) do
			if v.Rarity == rarity then
				if rarityLabel then rarityLabel.TextColor3 = v.Color end
				if itemLabel then itemLabel.TextColor3 = v.Color end
			end
		end
	end

	-- Show success notification
	showSuccessSpin(name, rarity)

	-- End spinning state
	isSpinning = false

	-- Short debounce for consecutive spins (1 second)
	task.wait(1)
	debounce = false
	print("[DEBUG] performLuckySpin completed, debounce reset after 1 second")
end

do
	local unbox = script.Parent:FindFirstChild("UnboxFrame")
	local luckyFrame = unbox and (unbox:FindFirstChild("LuckySpinsButtonFrame") or unbox:FindFirstChild("SpinsButtonFrame"))
	local luckyBtn
	if luckyFrame then
		luckyBtn = luckyFrame:FindFirstChild("LuckySpin") or luckyFrame:FindFirstChild("Lucky") or luckyFrame:FindFirstChild("LuckySpinButton")
		if not luckyBtn then
			for _, child in ipairs(luckyFrame:GetChildren()) do
				if child:IsA("TextButton") and string.find(string.lower(child.Name), "lucky") then
					luckyBtn = child
					break
				end
			end
		end
		if not luckyBtn then
			for _, child in ipairs(luckyFrame:GetChildren()) do
				if child:IsA("TextButton") then
					luckyBtn = child
					break
				end
			end
		end
	end
	if luckyBtn then
		bindLuckySpin(luckyBtn)
	elseif unbox then
		unbox.ChildAdded:Connect(function(ch)
			if ch.Name == "LuckySpinsButtonFrame" or ch.Name == "SpinsButtonFrame" then
				task.wait() -- allow its children to exist
				local frame = ch
				local btn = frame:FindFirstChild("LuckySpin") or frame:FindFirstChild("Lucky") or frame:FindFirstChild("LuckySpinButton")
				if not btn then
					for _, c in ipairs(frame:GetChildren()) do
						if c:IsA("GuiButton") and string.find(string.lower(c.Name), "lucky") then
							btn = c
							break
						end
					end
				end
				if not btn then
					for _, c in ipairs(frame:GetChildren()) do
						if c:IsA("GuiButton") then
							btn = c
							break
						end
					end
				end
				if btn then bindLuckySpin(btn) end
			end
		end)
	end
end

local function refreshOwnershipFromAttributes()
	local changed = false
	for i = 2,4 do
		local val = Player:GetAttribute("Slot"..i.."Owned")
		if val == true and OwnedPasses[i] ~= true then
			OwnedPasses[i] = true
			setSlotButtonText(i)
			changed = true
		end
	end
	if changed then updateEquipStatus() end
end

-- Now that helper functions exist, wire attribute syncing safely
Player.AttributeChanged:Connect(function(attr)
	if attr == "Slot2Owned" or attr == "Slot3Owned" or attr == "Slot4Owned" then
		refreshOwnershipFromAttributes()
	elseif attr == "ActiveSlot" then
		local val = Player:GetAttribute("ActiveSlot")
		if type(val) == "number" and val >= 1 and val <= 4 then
			activeSlot = val
			updateEquipStatus()
		end
	end
end)

local function applyRarityColor(rarity)
	for i, v in ipairs(color) do
		if v.Rarity == rarity then
			local unbox = script.Parent:FindFirstChild("UnboxFrame")
			if unbox then
				local nameFrame = unbox:FindFirstChild("StylesNameFrame")
				local rarityFrame = unbox:FindFirstChild("StylesRarityFrame")
				local itemLabel = nameFrame and nameFrame:FindFirstChild("ItemName")
				local rarityLabel = rarityFrame and rarityFrame:FindFirstChild("Rarity")
				if itemLabel then itemLabel.TextColor3 = v.Color end
				if rarityLabel then rarityLabel.TextColor3 = v.Color end
			end
			break
		end
	end
end

local function equipStyle(item)
	if not item or type(item) ~= "table" or not item.Name or not item.Rarity then
		return
	end
	setUnboxUI(item.Name, item.Rarity)
	local rs = game:GetService("ReplicatedStorage")
	local caseRemotes = rs:FindFirstChild("CaseRemotes")
	local getItem = caseRemotes and caseRemotes:FindFirstChild("GetItem")
	if getItem then
		getItem:FireServer(item.Name, item.Rarity)
	end
end

local function setupSlots()
	if slotsInitialized then return end
	local slotsFrame = script.Parent:WaitForChild("SlotsFrame")
	refreshOwnershipFromAttributes()
	-- Get true gamepass ownership from server for slots 2-4
	local ok, owned = pcall(function()
		return GetSlotOwnershipRF:InvokeServer()
	end)
	if ok and typeof(owned) == "table" then
		for i = 2,4 do
			OwnedPasses[i] = owned[i] == true
		end
	else
		for i = 2,4 do
			updateOwnershipForSlot(i)
		end
	end
	do
		local ok, data = pcall(function()
			return GetSlotsRF:InvokeServer()
		end)
		if ok and typeof(data) == "table" then
			SavedSlots = data
		end
	end
	do
		local attrActive = Player:GetAttribute("ActiveSlot")
		if type(attrActive) == "number" and attrActive >= 1 and attrActive <= 4 then
			activeSlot = attrActive
		else
			local okActive, serverActive = pcall(function()
				return GetActiveSlotRF:InvokeServer()
			end)
			if okActive and type(serverActive) == "number" and serverActive >= 1 and serverActive <= 4 then
				activeSlot = serverActive
			else
				-- leave activeSlot nil; UI will show all as Equip until server provides value
			end
		end
	end
	for i = 1, 4 do
		setSlotButtonText(i)
		local statusLbl = getSlotStatusLabel(i)
		if statusLbl then
			if not isSlotUnlocked(i) and i > 1 then
				statusLbl.Text = "Locked"
				statusLbl.TextColor3 = Color3.new(1,1,1)
			else
				statusLbl.Text = (activeSlot == i) and "Equipped" or "Equip"
				statusLbl.TextColor3 = Color3.new(1,1,1)
			end
		end
		local container = slotsFrame:FindFirstChild("Slot"..i.."Frame")
		local btn = container and container:FindFirstChild("Slot"..i)
		if btn then
			btn.MouseButton1Click:Connect(function()
				-- Prevent slot changes during spinning
				if isSpinning then
					showErrorWarning("Cannot change slots while spinning!")
					return
				end

				local now = os.clock()
				local timeSinceLastClick = now - lastSlotClickAt
				if timeSinceLastClick < SLOT_CLICK_COOLDOWN then
					local remaining = SLOT_CLICK_COOLDOWN - timeSinceLastClick
					showSlotCooldown(remaining)
					return
				end
				lastSlotClickAt = now
				if not isSlotUnlocked(i) and i > 1 then
					local ok, resp = pcall(function()
						return RequestUnlockSlotRF:InvokeServer(i)
					end)
					if not ok or typeof(resp) ~= "table" then return end
					if resp.owned == true then
						OwnedPasses[i] = true
						setSlotButtonText(i)
					end
				end
				local saved = SavedSlots[i]
				if saved and type(saved) == "table" and saved.Name and saved.Rarity then
					equipStyle(saved)
					activeSlot = i
					pcall(function()
						SetActiveSlotRF:InvokeServer(i)
					end)
					updateEquipStatus()
				else
					local current = getCurrentStyle()
					if current then
						-- Slot is empty, check if we should confirm overwrite
						if SavedSlots[i] and SavedSlots[i].Name then
							-- Slot has something, ask for confirmation
							local rarityColor = Color3.fromRGB(255, 255, 255)
							for _, v in ipairs(color) do
								if v.Rarity == SavedSlots[i].Rarity then
									rarityColor = v.Color
									break
								end
							end
							local message = "Overwrite slot "..i.." ("..SavedSlots[i].Name.." - "..SavedSlots[i].Rarity..") with "..current.Name.."?"
							createConfirmationDialog(message, function()
								SavedSlots[i] = current
								setSlotButtonText(i)
								pcall(function()
									SaveSlotRF:InvokeServer(i, current)
								end)
								equipStyle(current)
								activeSlot = i
								pcall(function()
									SetActiveSlotRF:InvokeServer(i)
								end)
								updateEquipStatus()
							end, function()
								showWarning("❌ Slot save cancelled", Color3.fromRGB(255, 170, 0), 2)
							end)
						else
							-- Slot is empty, just save
							SavedSlots[i] = current
							setSlotButtonText(i)
							pcall(function()
								SaveSlotRF:InvokeServer(i, current)
							end)
							equipStyle(current)
							activeSlot = i
							pcall(function()
								SetActiveSlotRF:InvokeServer(i)
							end)
							updateEquipStatus()
						end
					else
						-- no valid current style to save; ignore
					end
				end
			end)
		end
	end
	-- If the server restored a different active slot, just reflect it in UI (do not auto-equip tools to avoid duplicates)
	updateEquipStatus()
	-- Final pass to reflect server-owned slots immediately after UI exists
	refreshOwnershipFromAttributes()
	updateEquipStatus()
	-- Brief retry to reflect server ActiveSlot in case attribute/RF arrives slightly later
	task.spawn(function()
		for _ = 1, 4 do
			local attrActive = Player:GetAttribute("ActiveSlot")
			if type(attrActive) == "number" and attrActive >= 1 and attrActive <= 4 and activeSlot ~= attrActive then
				activeSlot = attrActive
				updateEquipStatus()
				break
			else
				local okA, srvActive = pcall(function()
					return GetActiveSlotRF:InvokeServer()
				end)
				if okA and type(srvActive) == "number" and srvActive >= 1 and srvActive <= 4 and activeSlot ~= srvActive then
					activeSlot = srvActive
					updateEquipStatus()
					break
				end
			end
			task.wait(0.25)
		end
	end)
	task.spawn(function()
		for _ = 1, 6 do -- ~3s total
			local ok2, owned2 = pcall(function()
				return GetSlotOwnershipRF:InvokeServer()
			end)
			if ok2 and typeof(owned2) == "table" then
				local changed = false
				for i2 = 2,4 do
					if owned2[i2] == true and OwnedPasses[i2] ~= true then
						OwnedPasses[i2] = true
						setSlotButtonText(i2)
						changed = true
					end
				end
				if changed then updateEquipStatus() end
			end
			task.wait(0.5)
		end
	end)
	slotsInitialized = true
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, gamePassId, wasPurchased)
	if plr ~= Player then return end
	if wasPurchased then
		-- Immediately unlock matching slot client-side for responsive UX
		for i = 2,4 do
			if SLOT_GAMEPASSES[i] == gamePassId then
				OwnedPasses[i] = true
				setSlotButtonText(i)
			end
		end
		updateEquipStatus()

		-- Then retry server ownership fetch to reflect backend propagation
		task.spawn(function()
			for _ = 1, 6 do -- ~3s total (6 * 0.5s)
				local ok, owned = pcall(function()
					return GetSlotOwnershipRF:InvokeServer()
				end)
				if ok and typeof(owned) == "table" then
					local changed = false
					for i = 2,4 do
						-- Only promote to true; do not demote in this live session
						if owned[i] == true and OwnedPasses[i] ~= true then
							OwnedPasses[i] = true
							setSlotButtonText(i)
							changed = true
						end
					end
					if changed then updateEquipStatus() end
					-- keep looping until we see server true or retries exhausted
				end
				task.wait(0.5)
			end
		end)
	end
end)

local function updateCurrentLabels()
	local current
	local containers = {Player:FindFirstChild("Backpack"), Player.Character}
	for _, container in ipairs(containers) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") then
					local t = getToolByName(child.Name)
					if t then
						current = t
						break
					end
				end
			end
			if current then break end
		end
	end

	if current then
		local ui = script.Parent
		if ui then
			local unbox = ui:FindFirstChild("UnboxFrame")
			if unbox then
				local nameFrame = unbox:FindFirstChild("StylesNameFrame")
				local rarityFrame = unbox:FindFirstChild("StylesRarityFrame")
				local itemLabel = nameFrame and nameFrame:FindFirstChild("ItemName")
				local rarityLabel = rarityFrame and rarityFrame:FindFirstChild("Rarity")
				if itemLabel and rarityLabel then
					itemLabel.Text = current.Name
					rarityLabel.Text = current.Rarity
					for i, v in ipairs(color) do
						if v.Rarity == current.Rarity then
							rarityLabel.TextColor3 = v.Color
							itemLabel.TextColor3 = v.Color
						end
					end
				end
			end
		end
	end
end

if Player:FindFirstChild("Backpack") then
	Player.Backpack.ChildAdded:Connect(updateCurrentLabels)
	Player.Backpack.ChildRemoved:Connect(updateCurrentLabels)
else
	Player.ChildAdded:Connect(function(child)
		if child.Name == "Backpack" then
			child.ChildAdded:Connect(updateCurrentLabels)
			child.ChildRemoved:Connect(updateCurrentLabels)
		end
	end)
end

if Player.Character then
	Player.Character.ChildAdded:Connect(updateCurrentLabels)
	Player.Character.ChildRemoved:Connect(updateCurrentLabels)
end

Player.CharacterAdded:Connect(function(character)
	character.ChildAdded:Connect(updateCurrentLabels)
	character.ChildRemoved:Connect(updateCurrentLabels)
	task.wait(0.2)
	updateCurrentLabels()
end)

updateCurrentLabels()
setupSlots()
slotsInitialized = true

local spinButton = (script.Parent:FindFirstChild("UnboxFrame") and script.Parent.UnboxFrame:FindFirstChild("SpinsButtonFrame") and script.Parent.UnboxFrame.SpinsButtonFrame:FindFirstChild("Spin")) or script.Parent:FindFirstChild("Spin")

spinButton.MouseButton1Click:Connect(function()
	if debounce then 
		print("[DEBUG] Spin blocked: debounce active")
		return 
	end
	debounce = true
	print("[DEBUG] Spin button clicked, debounce set to true")

	-- Check if leaderstats and Spins exist
	local stats = Player:FindFirstChild("leaderstats")
	local spinsVal = stats and stats:FindFirstChild("Spins")
	if not spinsVal or spinsVal.Value < 1 then
		print("[DEBUG] Not enough spins")
		showErrorWarning("Not enough Spins!")
		debounce = false
		return
	end

	-- Check if active slot has Legendary or Mythical
	if activeSlot and SavedSlots[activeSlot] and SavedSlots[activeSlot].Name and SavedSlots[activeSlot].Rarity then
		local currentRarity = SavedSlots[activeSlot].Rarity
		print("[DEBUG] Active slot:", activeSlot, "Rarity:", currentRarity)
		if currentRarity == "Legendary" or currentRarity == "Mythical" then
			local rarityColor = Color3.fromRGB(255, 255, 255)
			for _, v in ipairs(color) do
				if v.Rarity == currentRarity then
					rarityColor = v.Color
					break
				end
			end
			local message = "⚠️ You have "..currentRarity.." style ("..SavedSlots[activeSlot].Name..") in slot "..activeSlot.."!\n\nSpinning will OVERWRITE it. Are you sure?"
			print("[DEBUG] Creating confirmation dialog for", currentRarity)
			-- DON'T return here, let dialog handle flow
			createConfirmationDialog(message, function()
				print("[DEBUG] Player confirmed legendary/mythical overwrite")
				-- Player confirmed, proceed with spin
				performNormalSpin()
			end, function()
				print("[DEBUG] Player cancelled legendary/mythical overwrite")
				-- Player cancelled
				showWarning("❌ Spin cancelled - "..currentRarity.." style is safe!", rarityColor, 3)
				debounce = false
				print("[DEBUG] Debounce reset after cancel")
			end)
			return -- Exit after creating dialog
		end
	else
		print("[DEBUG] No legendary/mythical in active slot, proceeding with normal spin")
	end

	-- No legendary/mythical in slot, proceed normally
	performNormalSpin()
end)

function performNormalSpin()
	print("[DEBUG] performNormalSpin started")

	-- Mark as spinning
	isSpinning = true
	game.ReplicatedStorage.CaseRemotes.BuyCase:FireServer(Player)
	local itemLabel, rarityLabel = getUnboxLabels()
	if rarityLabel then rarityLabel.TextColor3 = Color3.new(1,1,1) end
	if itemLabel then itemLabel.TextColor3 = Color3.new(1,1,1) end
	if itemLabel then itemLabel.Text = "None" end

	for count = 1,60 do
		local item = getRandomItem(ToolTable)
		local rarity = item.Rarity
		local itemLabel, rarityLabel = getUnboxLabels()
		if itemLabel then itemLabel.Text = item.Name end
		if rarityLabel then rarityLabel.Text = item.Rarity end
		for i, v in ipairs(color) do
			if v.Rarity == rarity then
				if rarityLabel then rarityLabel.TextColor3 = v.Color end
				if itemLabel then itemLabel.TextColor3 = v.Color end
			end
		end
		task.wait(0.03)
	end

	local item = getRandomItem(ToolTable)
	local name = item.Name
	local rarity = item.Rarity
	do
		local itemLabel, rarityLabel = getUnboxLabels()
		if rarityLabel then rarityLabel.Text = rarity end
		if itemLabel then itemLabel.Text = name end
	end

	game.ReplicatedStorage.CaseRemotes.GetItem:FireServer(name, rarity)

	if activeSlot then
		SavedSlots[activeSlot] = {Name = name, Rarity = rarity}
		setSlotButtonText(activeSlot)
		pcall(function()
			SaveSlotRF:InvokeServer(activeSlot, SavedSlots[activeSlot])
		end)
	end

	local itemLabel, rarityLabel = getUnboxLabels()
	for i, v in ipairs(color) do
		if v.Rarity == rarity then
			if rarityLabel then rarityLabel.TextColor3 = v.Color end
			if itemLabel then itemLabel.TextColor3 = v.Color end
		end
	end

	-- Show success notification
	showSuccessSpin(name, rarity)

	-- End spinning state
	isSpinning = false

	-- Short debounce for consecutive spins (1 second)
	task.wait(1)
	debounce = false
	print("[DEBUG] performNormalSpin completed, debounce reset after 1 second")
end