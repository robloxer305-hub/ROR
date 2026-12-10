-- StarterPlayerScripts/GangClient.client.lua
-- Minimal UI for basics: create gang, invite by userId, accept/decline, leave, disband.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local UIHelpers = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UIHelpers"))

local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not Remotes then
	Remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
end


-- Theme and styling helpers for a sleek look
local Theme = {
	Bg = Color3.fromRGB(24, 24, 28),
	Header = Color3.fromRGB(34, 34, 40),
	Panel = Color3.fromRGB(30, 30, 35),
	Accent = Color3.fromRGB(0, 170, 255),
	AccentHover = Color3.fromRGB(20, 190, 255),
	Stroke = Color3.fromRGB(60, 60, 70),
	Text = Color3.fromRGB(230, 230, 235),
	Subtext = Color3.fromRGB(190, 190, 200),
}

-- Forward declarations for ranks editing
local selectedRankId = nil
local editHint -- assigned after UI is built

local function addCorner(instance, radius)
	UIHelpers.addCorner(instance, radius)
end

local function addStroke(instance, color, thickness, transparency)
	UIHelpers.addStroke(instance, color or Theme.Stroke, thickness, transparency)
end

local function addShadow(parent)
	UIHelpers.addShadow(parent)
end

local function stylePanel(frameObj, isHeader)
	frameObj.BackgroundTransparency = 0
	frameObj.BackgroundColor3 = isHeader and Theme.Header or Theme.Panel
	addCorner(frameObj, isHeader and 10 or 12)
	addStroke(frameObj, Theme.Stroke, 1, 0.2)
end

local function styleButton(btn)
	btn.AutoButtonColor = true
	btn.BackgroundColor3 = Theme.Accent
	btn.TextColor3 = Theme.Text
	addCorner(btn, 8)
	addStroke(btn, Color3.fromRGB(0,0,0), 1, 0.7)
	-- hover
	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundColor3 = Theme.AccentHover}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundColor3 = Theme.Accent}):Play()
	end)
end

-- (moved) edit panel will be created after permission toggles

local function styleInput(tb)
	tb.BackgroundTransparency = 0
	tb.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
	tb.TextColor3 = Theme.Text
	tb.PlaceholderColor3 = Theme.Subtext
	addCorner(tb, 8)
	addStroke(tb, Theme.Stroke, 1, 0.35)
end
while not Remotes do
	task.wait(0.5)
	Remotes = ReplicatedStorage:FindFirstChild("Remotes")
end
local CreateGangRF = Remotes:WaitForChild("CreateGang")
local RespondInviteRF = Remotes:WaitForChild("RespondInvite")
local LeaveGangRF = Remotes:WaitForChild("LeaveGang")
local DisbandGangRF = Remotes:WaitForChild("DisbandGang")
local GangStateChangedRE = Remotes:WaitForChild("GangStateChanged")
local SetRankRF = Remotes:WaitForChild("SetRank")
local KickMemberRF = Remotes:WaitForChild("KickMember")
local CreateRankRF = Remotes:WaitForChild("CreateRank")
local DeleteRankRF = Remotes:WaitForChild("DeleteRank")
local UpdateConfigRF = Remotes:WaitForChild("UpdateGangConfig")
local InviteByUsernameRF = Remotes:WaitForChild("InviteByUsername")
local GetMyGangSummaryRF = Remotes:WaitForChild("GetMyGangSummary")
local GetMyGangMembersRF = Remotes:WaitForChild("GetMyGangMembers")
local GetMyGangRanksRF = Remotes:WaitForChild("GetMyGangRanks")
local GetPlayerGangStateRF = Remotes:WaitForChild("GetPlayerGangState")
local SetRankByUsernameRF = Remotes:FindFirstChild("SetRankByUsername") -- optional
local KickByUsernameRF = Remotes:FindFirstChild("KickByUsername") -- optional
local UpdateRankRF = Remotes:FindFirstChild("UpdateRank") or Remotes:WaitForChild("UpdateRank")
local InvitePromptRE = Remotes:FindFirstChild("InvitePrompt") or Remotes:WaitForChild("InvitePrompt")
local GenerateInviteCodeRF = Remotes:FindFirstChild("GenerateInviteCode") or Remotes:WaitForChild("GenerateInviteCode", 5)
local JoinByCodeRF = Remotes:FindFirstChild("JoinByCode") or Remotes:WaitForChild("JoinByCode", 5)

local player = Players.LocalPlayer
-- Simple rendering mode to guarantee visibility while we debug layout
local SIMPLE_MODE = false

-- Ensure text fits within its box by scaling with sensible bounds
local function ensureScaledText(ui, maxSize, minSize)
	if ui then
		UIHelpers.ensureScaledText(ui, maxSize, minSize)
	end
end

-- Quick-and-dirty UI
local gui = Instance.new("ScreenGui")
gui.Name = "GangUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9999
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- Keep ScreenGui enabled so existing buttons inside it are visible
gui.Enabled = true
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 760, 0, 520)
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.BackgroundTransparency = 0
frame.BackgroundColor3 = Theme.Bg
frame.Parent = gui
-- Start hidden; player opens via toggle button
frame.Visible = false
addCorner(frame, 16)
addStroke(frame, Theme.Stroke, 1, 0.4)
addShadow(frame)
local frameSizeConstraint = Instance.new("UISizeConstraint")
frameSizeConstraint.MinSize = Vector2.new(640, 440)
frameSizeConstraint.MaxSize = Vector2.new(900, 650)
frameSizeConstraint.Parent = frame

-- Top bar (title + tabs)
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 54)
header.BackgroundTransparency = 0
header.BackgroundColor3 = Theme.Header
header.Parent = frame
stylePanel(header, true)

-- Forward declare membership checker so invite prompt handler can reference it
local isPlayerInGang

-- Screen-space Invite Prompt (bottom-right popup)
do
	local activePrompt -- Frame/Screen UI
	local function destroyPrompt()
		if activePrompt then activePrompt:Destroy(); activePrompt = nil end
	end

	local function headForCharacter(char)
		if not char then return nil end
		return char:FindFirstChild("Head") or char:FindFirstChildWhichIsA("BasePart")
	end

	local function showInvitePrompt(data)
		-- data = { fromUserId, fromName, gangName, gangColor, expiresIn }
		destroyPrompt() 
		print("[Gang][Client] InvitePrompt received from", tostring(data and data.fromName))
		-- Create a screen-space panel at bottom-right of the main ScreenGui
		local rootGui = Instance.new("Frame")
		rootGui.Name = "GangInvitePrompt"
		rootGui.AnchorPoint = Vector2.new(1, 1)
		rootGui.Size = UDim2.new(0, 260, 0, 110)
		rootGui.Position = UDim2.new(1, -20, 1, -20)
		rootGui.BackgroundTransparency = 1
		rootGui.Parent = gui
		activePrompt = rootGui

		local container = Instance.new("Frame")
		container.Size = UDim2.new(1, 0, 1, 0)
		container.BackgroundColor3 = Theme.Panel
		container.BackgroundTransparency = 0.05
		container.ClipsDescendants = false
		container.ZIndex = 10
		container.Parent = rootGui
		addCorner(container, 10)
		addStroke(container, Theme.Stroke, 1, 0.5)

		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Size = UDim2.new(1, -10, 0, 24)
		title.Position = UDim2.new(0, 5, 0, 5)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Font = Enum.Font.GothamBold
		title.TextScaled = true
		title.TextColor3 = Theme.Text
		title.TextTransparency = 0
		title.Text = string.format("%s invited you", tostring(data.fromName or "Player"))
		title.ZIndex = 11
		title.Parent = container
		ensureScaledText(title, 18, 12)

		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Size = UDim2.new(1, -10, 0, 20)
		sub.Position = UDim2.new(0, 5, 0, 33)
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Font = Enum.Font.Gotham
		sub.TextScaled = true
		-- Use higher contrast to avoid appearing blank on some themes
		sub.TextColor3 = Theme.Text
		sub.TextTransparency = 0
		local gname = tostring(data.gangName or "Unknown")
		sub.Text = "Gang: " .. gname
		sub.ZIndex = 11
		sub.Parent = container
		ensureScaledText(sub, 16, 11)

		local buttons = Instance.new("Frame")
		buttons.BackgroundTransparency = 1
		buttons.Size = UDim2.new(1, -10, 0, 32)
		buttons.Position = UDim2.new(0, 5, 1, -38)
		buttons.ZIndex = 12
		buttons.Parent = container

		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.Padding = UDim.new(0, 8)
		layout.Parent = buttons

		local accept = Instance.new("TextButton")
		accept.Size = UDim2.new(0.5, -4, 1, 0)
		accept.Text = "Accept"
		accept.TextColor3 = Theme.Text
		accept.TextTransparency = 0
		accept.ZIndex = 13
		accept.Parent = buttons
		styleButton(accept)
		ensureScaledText(accept, 18, 12)

		local decline = Instance.new("TextButton")
		decline.Size = UDim2.new(0.5, -4, 1, 0)
		decline.Text = "Decline"
		decline.TextColor3 = Theme.Text
		decline.TextTransparency = 0
		decline.ZIndex = 13
		decline.Parent = buttons
		styleButton(decline)
		ensureScaledText(decline, 18, 12)

		accept.MouseButton1Click:Connect(function()
			destroyPrompt()
			pcall(function()
				RespondInviteRF:InvokeServer(true)
			end)
		end)
		decline.MouseButton1Click:Connect(function()
			destroyPrompt()
			pcall(function()
				RespondInviteRF:InvokeServer(false)
			end)
		end)

		-- Auto-destroy on timeout or character change
		local ttl = tonumber(data.expiresIn) or 15
		task.delay(ttl, function()
			destroyPrompt()
		end)
		player.CharacterAdded:Connect(function()
			destroyPrompt()
		end)
	end

	if InvitePromptRE then
		InvitePromptRE.OnClientEvent:Connect(function(data)
			-- show prompt only if not already in a gang (use live check)
			if isPlayerInGang() then return end
			print("[Gang][Client] InvitePrompt event fired")
			showInvitePrompt(type(data) == "table" and data or {})
		end)
	end
end

-- Expose toggle helpers so existing UI buttons can control visibility
-- Determine if player is in a gang, fetching from server if needed
function isPlayerInGang()
	-- Prefer cached summary when available
	if cachedGangSummary ~= nil then
		hasGang = true
		return true
	end
	-- Try a lightweight state check
	if GetPlayerGangStateRF then
		local ok, state = pcall(function()
			return GetPlayerGangStateRF:InvokeServer()
		end)
		if ok and typeof(state) == "table" then
			hasGang = state.hasGang == true
			return hasGang
		end
	end
	-- Fallback: try summary
	if GetMyGangSummaryRF then
		local ok2, r1, summary = pcall(function()
			return GetMyGangSummaryRF:InvokeServer()
		end)
		if ok2 and r1 and summary then
			cachedGangSummary = summary
			hasGang = true
			return true
		end
	end
	hasGang = hasGang and true or false
	return hasGang
end

local function defaultPageName()
	if isPlayerInGang() then return "Manage" end
	return "Home"
end

local currentVisible = false
local function SafeSetVisibility(show)
	currentVisible = show and true or false
	if currentVisible and frame then
		frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	end
	-- If the full visibility helper exists later in the file, use it
	if type(setVisibility) == "function" then
		setVisibility(currentVisible)
		if currentVisible and type(showPage) == "function" then
			-- Ensure a page is visible (default depends on membership)
			local pn = defaultPageName()
			pcall(function() showPage(pn) end)
		end
		return
	end
	-- Fallback early in construction
	if frame then frame.Visible = currentVisible end
	if header then header.Visible = currentVisible end
	if content then content.Visible = currentVisible end
	if statusBar then statusBar.Visible = currentVisible end
	if currentVisible and type(showPage) == "function" then
		local pn = defaultPageName()
		pcall(function() showPage(pn) end)
	end
end
local function SetGangUIVisible(v)
	SafeSetVisibility(v)
end
local function ToggleGangUI()
	SafeSetVisibility(not (frame and frame.Visible))
end
_G.GangUI = {
	Toggle = ToggleGangUI,
	Show = function() SetGangUIVisible(true) end,
	Hide = function() SetGangUIVisible(false) end,
}

-- Wire an external StarterGui button (user-provided) to toggle the Gang UI
-- We do NOT create any button here. We just listen for one named "GangButton"
-- or with Attribute GangToggle = true under PlayerGui and hook it up.
local function isToggleCandidate(inst)
	if not inst or not inst.Parent then return false end
	if inst:IsA("TextButton") or inst:IsA("ImageButton") then
		if inst:GetAttribute("GangToggle") == true then return true end
		if string.lower(inst.Name) == "gangbutton" or string.lower(inst.Name) == "gang" then return true end
	end
	return false
end

local function wireButton(btn)
	if not btn or btn:GetAttribute("GangUIWired") then return end
	btn:SetAttribute("GangUIWired", true)
	if btn:IsA("TextButton") or btn:IsA("ImageButton") then
		btn.MouseButton1Click:Connect(function()
			if _G.GangUI and _G.GangUI.Toggle then _G.GangUI.Toggle() end
		end)
	end
end

local function findAndWireExternalButton()
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return end
	for _, d in ipairs(pg:GetDescendants()) do
		if isToggleCandidate(d) then wireButton(d) end
	end
end

-- Initial attempt (after one frame so PlayerGui has cloned StarterGui)
task.defer(findAndWireExternalButton)
-- React to future additions
player:WaitForChild("PlayerGui").DescendantAdded:Connect(function(d)
	if isToggleCandidate(d) then wireButton(d) end
end)

-- Look for an existing `Bar` ScreenGui and `gangbutton` inside it (do NOT create one)
local function ensureBarToggleButton()
	local pg = player:FindFirstChild("PlayerGui") or player:WaitForChild("PlayerGui")
	if not pg then return end
	local bar = pg:FindFirstChild("Bar")
	if not bar then
		return
	end
	-- find existing candidate (case-insensitive common names)
	local btn = bar:FindFirstChild("gangbutton") or bar:FindFirstChild("GangButton") or bar:FindFirstChild("gang")
	if not btn then return end
	pcall(function() btn:SetAttribute("GangToggle", true) end)
	wireButton(btn)
end

-- Defer wiring so PlayerGui is ready; will not create anything
task.defer(ensureBarToggleButton)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 260, 1, 0)
title.Position = UDim2.new(0, 14, 0, 0)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextScaled = true
title.Text = "Gang System"
title.TextColor3 = Color3.fromRGB(230,230,230)
title.Parent = header

local tabs = Instance.new("Frame")
-- Place tabs between title and close
tabs.Position = UDim2.new(0, 290, 0, 0)
tabs.Size = UDim2.new(1, -330, 1, 0)
tabs.BackgroundTransparency = 1
tabs.Parent = header

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabs

local function makeTabButton(text)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 100, 1, -14)
	b.Position = UDim2.new(0, 0, 0, 7)
	b.BackgroundColor3 = Theme.Accent
	b.AutoButtonColor = true
	b.Text = text
	b.TextScaled = true
	b.TextColor3 = Theme.Text
	b.ZIndex = 2
	b.Parent = tabs
	b.TextTruncate = Enum.TextTruncate.AtEnd
	do
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = 20
		c.MinTextSize = 11
		c.Parent = b
	end
	styleButton(b)
	return b
end

local function makeRow(parent, height)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, height or 32)
	row.Parent = parent
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Left
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Padding = UDim.new(0, 6)
	lay.Parent = row
	return row
end

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -22, 1, -88)
content.Position = UDim2.new(0, 11, 0, 66)
content.BackgroundTransparency = 0
content.ClipsDescendants = false
content.BackgroundColor3 = Theme.Panel
content.Parent = frame
stylePanel(content, false)

-- Drag header to move window
do
	local dragging = false
	local dragStart
	local startPos
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	header.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			if dragging and dragStart and startPos then
				local delta = input.Position - dragStart
				frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end
	end)
end

local pages = Instance.new("Folder")
pages.Name = "Pages"
pages.Parent = content

-- Client state
local hasGang = false
local isRefreshing = false -- debounce for the Refresh button

-- Initialize membership state on boot
task.spawn(function()
	local ok, state = pcall(function()
		return GetPlayerGangStateRF:InvokeServer()
	end)
	if ok and typeof(state) == "table" then
		hasGang = state.hasGang == true
	end
end)

-- Header Close button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 32, 0, 28)
closeBtn.Position = UDim2.new(1, -36, 0, 4)
closeBtn.BackgroundColor3 = Theme.Accent
closeBtn.Text = "X"
closeBtn.TextScaled = true
closeBtn.TextColor3 = Theme.Text
closeBtn.ZIndex = 3
closeBtn.Parent = header
ensureScaledText(closeBtn, 18, 10)
styleButton(closeBtn)

local statusBar = Instance.new("TextLabel")
statusBar.Size = UDim2.new(1, -22, 0, 22)
statusBar.Position = UDim2.new(0, 11, 1, -26)
statusBar.BackgroundTransparency = 1
statusBar.TextXAlignment = Enum.TextXAlignment.Left
statusBar.Text = "Status: Ready"
statusBar.TextColor3 = Theme.Subtext
statusBar.Parent = frame

local function setStatus(msg)
	local text = tostring(msg)
	text = text:gsub("[Cc]ash", "Yen")
	statusBar.Text = "Status: " .. text
end

-- Create pages
local pageHome = Instance.new("ScrollingFrame")
pageHome.Name = "Home"
pageHome.Size = UDim2.new(1, -12, 1, -12)
pageHome.Position = UDim2.new(0, 6, 0, 6)
pageHome.CanvasSize = UDim2.new(0,0,0,0)
pageHome.AutomaticCanvasSize = Enum.AutomaticSize.Y
pageHome.BackgroundTransparency = 1
pageHome.ScrollBarThickness = 6
pageHome.Parent = pages

local pageInvites = pageHome:Clone(); pageInvites.Name = "Invites"; pageInvites.Parent = pages
local pageManage = pageHome:Clone(); pageManage.Name = "Manage"; pageManage.Parent = pages
local pageConfig = pageHome:Clone(); pageConfig.Name = "Config"; pageConfig.Parent = pages

local function layoutFor(container)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = container
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Vertical
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Padding = UDim.new(0, 6)
	lay.Parent = container
end
layoutFor(pageHome)
layoutFor(pageInvites)
layoutFor(pageManage)
layoutFor(pageConfig)

local function sectionLabel(text, parent)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 22)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = text
	l.TextColor3 = Theme.Text
	l.Parent = parent
	l.TextScaled = true
	ensureScaledText(l, 18, 12)
	return l
end

-- Home page controls (Create gang)
sectionLabel("Create Gang", pageHome)
local homeRow = makeRow(pageHome, 34)
local nameBox = Instance.new("TextBox")
nameBox.PlaceholderText = "Gang Name"
nameBox.Size = UDim2.new(1, -160, 1, 0)
nameBox.Text = ""
nameBox.Parent = homeRow
ensureScaledText(nameBox, 18, 10)
styleInput(nameBox)

local createBtn = Instance.new("TextButton")
createBtn.Size = UDim2.new(0, 150, 1, 0)
createBtn.Text = "Create (5000 Yen)"
createBtn.Parent = homeRow
ensureScaledText(createBtn, 18, 10)
styleButton(createBtn)

-- Join by code UI (visible on Home when not in a gang)
local joinRow = makeRow(pageHome, 34)
local joinCodeBox = Instance.new("TextBox")
joinCodeBox.PlaceholderText = "Invite code or link"
joinCodeBox.Size = UDim2.new(1, -160, 1, 0)
joinCodeBox.Text = ""
joinCodeBox.Parent = joinRow
ensureScaledText(joinCodeBox, 18, 10)
styleInput(joinCodeBox)

local joinCodeBtn = Instance.new("TextButton")
joinCodeBtn.Size = UDim2.new(0, 150, 1, 0)
joinCodeBtn.Text = "Join by Code"
joinCodeBtn.Parent = joinRow
ensureScaledText(joinCodeBtn, 18, 10)
styleButton(joinCodeBtn)

-- Invites page controls
sectionLabel("Invites", pageInvites)
local invRow1 = makeRow(pageInvites, 34)
local inviteBox = Instance.new("TextBox")
inviteBox.PlaceholderText = "Invite Username"
inviteBox.Size = UDim2.new(1, -332, 1, 0)
inviteBox.Parent = invRow1
inviteBox.Text = ""
ensureScaledText(inviteBox, 18, 10)
styleInput(inviteBox)

-- Dropdown to pick current players in server
local pickBtn = Instance.new("TextButton")
pickBtn.Size = UDim2.new(0, 160, 1, 0)
pickBtn.Text = "Pick Player"
pickBtn.Parent = invRow1
styleButton(pickBtn)
ensureScaledText(pickBtn, 18, 12)

local dropdown = Instance.new("Frame")
dropdown.Size = UDim2.new(0, 260, 0, 200)
dropdown.Position = UDim2.new(0, 6, 0, 40)
dropdown.Visible = false
dropdown.BackgroundColor3 = Theme.Panel
dropdown.BackgroundTransparency = 0.05
dropdown.Parent = pageInvites
addCorner(dropdown, 8)
addStroke(dropdown, Theme.Stroke, 1, 0.5)

local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.ScrollBarThickness = 6
list.Size = UDim2.new(1, -8, 1, -8)
list.Position = UDim2.new(0, 4, 0, 4)
list.Parent = dropdown

local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Vertical
listLayout.Padding = UDim.new(0, 6)
listLayout.Parent = list

local function refreshDropdown()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, -4, 0, 28)
			b.Text = plr.Name
			b.Parent = list
			styleButton(b)
			ensureScaledText(b, 18, 12)
			b.MouseButton1Click:Connect(function()
				inviteBox.Text = plr.Name
				dropdown.Visible = false
			end)
		end
	end
end

pickBtn.MouseButton1Click:Connect(function()
	if dropdown.Visible then
		dropdown.Visible = false
	else
		refreshDropdown()
		dropdown.Visible = true
	end
end)

Players.PlayerAdded:Connect(function()
	if dropdown.Visible then refreshDropdown() end
end)
Players.PlayerRemoving:Connect(function()
	if dropdown.Visible then refreshDropdown() end
end)

local inviteBtn = Instance.new("TextButton")
inviteBtn.Size = UDim2.new(0, 160, 1, 0)
inviteBtn.Text = "Invite"
inviteBtn.Parent = invRow1
ensureScaledText(inviteBtn, 18, 10)
styleButton(inviteBtn)

-- Second row for invite actions (display premade invite code)
local invRow2 = makeRow(pageInvites, 34)
local invRow3 = makeRow(pageInvites, 34)
-- Removed Accept/Decline buttons from Invites tab; invite responses are handled via the popup prompt

-- Manage page controls
sectionLabel("Membership", pageManage)
local memRow = makeRow(pageManage, 34)
local leaveBtn = Instance.new("TextButton")
leaveBtn.Size = UDim2.new(0, 140, 1, 0)
leaveBtn.Text = "Leave"
leaveBtn.Parent = memRow
ensureScaledText(leaveBtn, 18, 10)
styleButton(leaveBtn)

local disbandBtn = Instance.new("TextButton")
disbandBtn.Size = UDim2.new(0, 180, 1, 0)
disbandBtn.Text = "Disband (Leader)"
disbandBtn.Parent = memRow
ensureScaledText(disbandBtn, 18, 10)
styleButton(disbandBtn)

local inviteCodeDisplay = Instance.new("TextLabel")
inviteCodeDisplay.Size = UDim2.new(0.7, -8, 1, 0)
inviteCodeDisplay.BackgroundTransparency = 1
inviteCodeDisplay.TextXAlignment = Enum.TextXAlignment.Left
inviteCodeDisplay.Font = Enum.Font.Gotham
inviteCodeDisplay.TextScaled = true
inviteCodeDisplay.Text = "Invite code: (none)"
inviteCodeDisplay.TextColor3 = Theme.Subtext
inviteCodeDisplay.Parent = invRow2
ensureScaledText(inviteCodeDisplay, 14, 10)
inviteCodeDisplay.Visible = false

local copyCodeBtn = Instance.new("TextButton")
copyCodeBtn.Size = UDim2.new(0.28, -8, 1, 0)
copyCodeBtn.Text = "Copy"
copyCodeBtn.Parent = invRow2
ensureScaledText(copyCodeBtn, 14, 10)
styleButton(copyCodeBtn)
copyCodeBtn.Visible = false

copyCodeBtn.MouseButton1Click:Connect(function()
	local text = tostring(inviteCodeDisplay.Text or "")
	local code = text:match("Invite code:%s*(.+)") or text
	-- Try setclipboard if available
	local ok, err = pcall(function() setclipboard(code) end)
	if ok then
		setStatus("Code copied to clipboard")
		return
	end
	-- Fallback: show a small popup with the code and instruction to copy manually
	local popup = Instance.new("Frame")
	popup.Size = UDim2.new(0, 360, 0, 80)
	popup.Position = UDim2.new(0.5, -180, 0.5, -40)
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.BackgroundColor3 = Color3.fromRGB(45,45,45)
	popup.BorderSizePixel = 0
	popup.Parent = gui
	addCorner(popup, 8)
	addStroke(popup, Theme.Stroke, 1, 0.3)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 0, 40)
	label.Position = UDim2.new(0, 8, 0, 8)
	label.BackgroundTransparency = 1
	label.Text = "Invite code: " .. tostring(code)
	label.TextColor3 = Theme.Text
	label.Font = Enum.Font.Gotham
	label.TextScaled = true
	label.Parent = popup

	local okBtn = Instance.new("TextButton")
	okBtn.Size = UDim2.new(0, 120, 0, 28)
	okBtn.Position = UDim2.new(1, -128, 1, -36)
	okBtn.AnchorPoint = Vector2.new(0, 0)
	okBtn.Text = "OK"
	okBtn.Parent = popup
	styleButton(okBtn)
	okBtn.MouseButton1Click:Connect(function()
		popup:Destroy()
	end)
	setStatus("Press Ctrl+C to copy the code")
end)

sectionLabel("Rank & Kick", pageManage)
local rankRow1 = makeRow(pageManage, 30)
local setRankUserBox = Instance.new("TextBox")
setRankUserBox.PlaceholderText = "Target Username"
setRankUserBox.Size = UDim2.new(0.5, -3, 1, 0)
setRankUserBox.Parent = rankRow1
setRankUserBox.Text = ""
ensureScaledText(setRankUserBox, 18, 10)
styleInput(setRankUserBox)

local setRankRankBox = Instance.new("TextBox")
setRankRankBox.PlaceholderText = "RankId (e.g. Admin)"
setRankRankBox.Size = UDim2.new(0.5, -127, 1, 0)
setRankRankBox.Parent = rankRow1
setRankRankBox.Text = ""
ensureScaledText(setRankRankBox, 18, 10)
styleInput(setRankRankBox)

local setRankBtn = Instance.new("TextButton")
setRankBtn.Size = UDim2.new(0, 140, 1, 0)
setRankBtn.Text = "Set Rank"
setRankBtn.Parent = rankRow1
ensureScaledText(setRankBtn, 18, 10)
styleButton(setRankBtn)

local rankRow2 = makeRow(pageManage, 30)
local kickUserBox = Instance.new("TextBox")
kickUserBox.PlaceholderText = "Kick Username"
kickUserBox.Size = UDim2.new(1, -146, 1, 0)
kickUserBox.Parent = rankRow2
kickUserBox.Text = ""
ensureScaledText(kickUserBox, 18, 10)
styleInput(kickUserBox)

local kickBtn = Instance.new("TextButton")
kickBtn.Size = UDim2.new(0, 160, 1, 0)
kickBtn.Text = "Kick"
kickBtn.Parent = rankRow2
ensureScaledText(kickBtn, 18, 10)
styleButton(kickBtn)

-- Members list section
sectionLabel("Members", pageManage)
local membersHeader = makeRow(pageManage, 30)
local membersHint = Instance.new("TextLabel")
membersHint.Size = UDim2.new(1, -220, 1, 0)
membersHint.BackgroundTransparency = 1
membersHint.TextXAlignment = Enum.TextXAlignment.Left
membersHint.Font = Enum.Font.Gotham
membersHint.TextScaled = true
membersHint.Text = "Select to prefill username; Kick to remove"
membersHint.TextColor3 = Theme.Subtext
membersHint.Parent = membersHeader
ensureScaledText(membersHint, 16, 10)
local membersSearch = Instance.new("TextBox")
membersSearch.PlaceholderText = "Search username"
membersSearch.Size = UDim2.new(0, 110, 1, 0)
membersSearch.Text = ""
membersSearch.Parent = membersHeader
ensureScaledText(membersSearch, 16, 10)
styleInput(membersSearch)
local membersRefreshBtn = Instance.new("TextButton")
membersRefreshBtn.Size = UDim2.new(0, 100, 1, 0)
membersRefreshBtn.Text = "Refresh"
membersRefreshBtn.Parent = membersHeader
ensureScaledText(membersRefreshBtn, 18, 10)
styleButton(membersRefreshBtn)

local membersListSF = Instance.new("ScrollingFrame")
membersListSF.Size = UDim2.new(1, 0, 0, 240)
membersListSF.BackgroundTransparency = 0
membersListSF.BackgroundColor3 = Theme.Panel
membersListSF.BorderSizePixel = 0
membersListSF.AutomaticCanvasSize = Enum.AutomaticSize.Y
membersListSF.CanvasSize = UDim2.new(0,0,0,0)
membersListSF.ScrollBarThickness = 6
membersListSF.Parent = pageManage
stylePanel(membersListSF, false)
local membersLayout = Instance.new("UIListLayout")
membersLayout.Padding = UDim.new(0, 6)
membersLayout.FillDirection = Enum.FillDirection.Vertical
membersLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
membersLayout.SortOrder = Enum.SortOrder.LayoutOrder
membersLayout.Parent = membersListSF

-- cache ranks for dropdown
local cachedRanks = {}
local rankNameById = {}
-- Forward declares so earlier code can reference later locals
local refreshGangSummary
local renderMembers
local addMemberRow
local updateGangAccess
local function refreshRanks()
	local ok, r1, r2 = pcall(function()
		return GetMyGangRanksRF:InvokeServer()
	end)
	if ok and r1 then
		cachedRanks = r2 or {}
		rankNameById = {}
		for _, r in ipairs(cachedRanks) do
			rankNameById[r.id] = r.name or r.id
		end
		-- If members are already on screen, update their labels
		if type(currentMembers) == "table" and #currentMembers > 0 then
			task.defer(function()
				renderMembers(membersSearch and membersSearch.Text or "")
			end)
		end
	else
		-- Keep previous cache to avoid blank labels; do not spam the user
		-- with "Join a gang first" if server temporarily rejects.
	end
end

local function clearMembers()
	for _, ch in ipairs(membersListSF:GetChildren()) do
		if not ch:IsA("UIListLayout") then ch:Destroy() end
	end
end

local currentMembers = {}
local cachedGangSummary = nil -- { id, name, color, ownerUserId, memberCount }

refreshGangSummary = function()
	local ok, r1, r2 = pcall(function()
		return GetMyGangSummaryRF:InvokeServer()
	end)
	if ok and r1 then
		cachedGangSummary = r2
	else
		cachedGangSummary = nil
	end
end

local function refreshInviteCode()
	if not hasGang then
		inviteCodeDisplay.Text = "Invite code: (none)"
		inviteCodeDisplay.Visible = false
		return
	end
	if not GetMyGangSummaryRF then
		inviteCodeDisplay.Text = "Invite code: (none)"
		inviteCodeDisplay.Visible = false
		return
	end
	local ok, r1, summary = pcall(function()
		return GetMyGangSummaryRF:InvokeServer()
	end)
	if ok and r1 and type(summary) == "table" then
		local code = summary.inviteCode or summary.code or summary.invite or summary.invite_code
		if code and tostring(code) ~= "" then
			inviteCodeDisplay.Text = "Invite code: " .. tostring(code)
			inviteCodeDisplay.Visible = true
			if copyCodeBtn then copyCodeBtn.Visible = true end
		else
			inviteCodeDisplay.Text = "Invite code: (none)"
			inviteCodeDisplay.Visible = true
			if copyCodeBtn then copyCodeBtn.Visible = false end
		end
	else
		inviteCodeDisplay.Text = "Invite code: (none)"
		inviteCodeDisplay.Visible = false
		if copyCodeBtn then copyCodeBtn.Visible = false end
	end
end
renderMembers = function(filterText)
	clearMembers()
	local ft = string.lower(filterText or "")
	-- Ensure we have rank names before rendering if possible
	if not cachedGangSummary then
		refreshGangSummary()
	end
	if next(rankNameById) == nil then
		refreshRanks()
	end
	-- Removed header row (Username/Rank) for a cleaner members list
	if type(addMemberRow) ~= "function" then
		-- Defer rendering until functions are initialized, then try again once
		task.spawn(function()
			local t0 = os.clock()
			while type(addMemberRow) ~= "function" and (os.clock() - t0) < 2 do
				task.wait()
			end
			if type(addMemberRow) == "function" then
				renderMembers(filterText)
			end
		end)
		return
	end
	local shown = 0
	for _, entry in ipairs(currentMembers) do
		local ustr = tostring(entry.username or "")
		local ustrLower = string.lower(ustr)
		if ft == "" or string.find(ustrLower, ft, 1, true) then
			local ok, err = pcall(function()
				addMemberRow(entry)
			end)
			if ok then
				shown = shown + 1
			else
				setStatus("Row error: " .. tostring(err))
			end
		end
	end
	if shown == 0 then
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -8, 0, 24)
		lbl.BackgroundTransparency = 1
		lbl.TextScaled = true
		lbl.Text = (ft ~= "" and "No members match your search") or "No members"
		lbl.TextColor3 = Color3.fromRGB(180,180,180)
		lbl.Parent = membersListSF
	end
	setStatus("Rendered rows: " .. tostring(shown))
end

addMemberRow = function(entry)
	local row = Instance.new("Frame")
	row.Name = "MemberRow"
	row.Size = UDim2.new(1, -6, 0, 40)
	row.BackgroundTransparency = 0.2
	row.BackgroundColor3 = Color3.fromRGB(45,45,45)
	row.ClipsDescendants = false
	row.Parent = membersListSF

	-- Minimal single-line mode: render everything in one label
	if SIMPLE_MODE then
		local uname = tostring(entry.username or "?")
		local rankIdLocal = entry.rankId or entry.rank
		if rankIdLocal == nil or rankIdLocal == "" then rankIdLocal = "Member" end
		local rankDisplay = rankNameById[rankIdLocal] or rankIdLocal or "Member"
		if string.lower(tostring(rankDisplay)) == "owner" then
			rankDisplay = "Leader"
		end
		if cachedGangSummary and entry.userId == cachedGangSummary.ownerUserId then
			rankDisplay = "👑 " .. rankDisplay
		end
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -10, 1, 0)
		lbl.Position = UDim2.new(0, 6, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.Gotham
		lbl.TextScaled = true
		lbl.TextSize = 16
		ensureScaledText(lbl, 16, 10)
		local rendered = string.format("[%s] %s", tostring(rankDisplay), uname)
		lbl.Text = rendered
		lbl.TextColor3 = Color3.fromRGB(230,230,230)
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.TextWrapped = false
		lbl.Parent = row
		pcall(function()
			setStatus("SimpleRow: " .. rendered)
		end)
		return
	end

	local thumb = Instance.new("ImageLabel")
	thumb.Size = UDim2.new(0, 32, 0, 32)
	thumb.BackgroundTransparency = 1
	thumb.Position = UDim2.new(0, 4, 0, 0)
	thumb.Parent = row
	local okThumb, content = pcall(function()
		return Players:GetUserThumbnailAsync(entry.userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
	end)
	if okThumb then thumb.Image = content end

	local nameBtn = Instance.new("TextButton")
	-- Cap width so it won't overlap the right-aligned action buttons
	nameBtn.Size = UDim2.new(1, -376, 1, 0)
	nameBtn.Position = UDim2.new(0, 36, 0, 0)
	nameBtn.BackgroundTransparency = 1
	nameBtn.TextXAlignment = Enum.TextXAlignment.Left
	nameBtn.Font = Enum.Font.Gotham
	nameBtn.TextScaled = true
	nameBtn.TextSize = 16
	local uname = tostring(entry.username or "?")
	nameBtn.Text = uname
	nameBtn.TextColor3 = Color3.fromRGB(230,230,230)
	nameBtn.ZIndex = 1
	nameBtn.Parent = row
	nameBtn.TextTruncate = Enum.TextTruncate.AtEnd
	ensureScaledText(nameBtn, 20, 10)
	styleButton(nameBtn)

	-- Removed separate rank label to avoid overlap with enlarged action buttons
	local rankIdLocal = entry.rankId or entry.rank
	if rankIdLocal == nil or rankIdLocal == "" then rankIdLocal = "Member" end
	local rankDisplay = rankNameById[rankIdLocal] or rankIdLocal or "Member"
	if string.lower(tostring(rankDisplay)) == "owner" then
		rankDisplay = "Leader"
	end
	if cachedGangSummary and entry.userId == cachedGangSummary.ownerUserId then
		rankDisplay = "👑 " .. rankDisplay
	end
	-- Username left with inline Rank to keep layout compact
	-- Also append inline so it's unmissable
	nameBtn.Text = string.format("%s    %s", uname, tostring(rankDisplay))
	-- Debug: log one line per row so we know what's being rendered
	pcall(function()
		setStatus(string.format("Row: %s | Rank: %s", uname, tostring(rankDisplay)))
	end)

	local online = Instance.new("Frame")
	online.Size = UDim2.new(0, 10, 0, 10)
	online.Position = UDim2.new(0.49, -14, 0.5, -5)
	local isOnline = false
	do
		local uid = entry and entry.userId
		if typeof(uid) == "number" then
			local ok, plr = pcall(function()
				return Players:GetPlayerByUserId(uid)
			end)
			if ok and plr then isOnline = true end
		end
	end
	online.BackgroundColor3 = isOnline and Color3.fromRGB(0,200,0) or Color3.fromRGB(100,100,100)
	online.BorderSizePixel = 0
	online.ZIndex = 2
	online.Parent = row

	local setBtn = Instance.new("TextButton")
	setBtn.Size = UDim2.new(0, 90, 1, 0)
	setBtn.AnchorPoint = Vector2.new(1, 0)
	setBtn.Position = UDim2.new(1, -238, 0, 0)
	setBtn.Text = "Set"
	setBtn.Parent = row
	ensureScaledText(setBtn, 20, 10)
	styleButton(setBtn)

	local selectBtn = Instance.new("TextButton")
	selectBtn.Size = UDim2.new(0, 110, 1, 0)
	selectBtn.AnchorPoint = Vector2.new(1, 0)
	selectBtn.Position = UDim2.new(1, -122, 0, 0)
	selectBtn.Text = "Select"
	selectBtn.Parent = row
	ensureScaledText(selectBtn, 20, 10)
	styleButton(selectBtn)

	local kickBtnRow = Instance.new("TextButton")
	kickBtnRow.Size = UDim2.new(0, 110, 1, 0)
	kickBtnRow.AnchorPoint = Vector2.new(1, 0)
	kickBtnRow.Position = UDim2.new(1, -6, 0, 0)
	kickBtnRow.Text = "Kick"
	kickBtnRow.Parent = row
	ensureScaledText(kickBtnRow, 20, 10)
	styleButton(kickBtnRow)

	-- simple rank dropdown popup
	local popup
	local function closePopup()
		if popup then popup:Destroy(); popup = nil end
	end
	setBtn.MouseButton1Click:Connect(function()
		closePopup()
		refreshRanks()
		popup = Instance.new("Frame")
		popup.Size = UDim2.new(0, 140, 0, math.min(140, 22 * (#cachedRanks)))
		popup.Position = UDim2.new(0.6, 0, 1, 2)
		popup.BackgroundColor3 = Theme.Panel
		popup.BorderSizePixel = 0
		popup.Parent = row
		stylePanel(popup, false)
		local sf = Instance.new("ScrollingFrame")
		sf.Size = UDim2.new(1, 0, 1, 0)
		sf.CanvasSize = UDim2.new(0,0,0,0)
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.ScrollBarThickness = 4
		sf.BackgroundTransparency = 1
		sf.Parent = popup
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 2)
		lay.FillDirection = Enum.FillDirection.Vertical
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Parent = sf
		for _, r in ipairs(cachedRanks) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, -4, 0, 20)
			b.Position = UDim2.new(0, 2, 0, 0)
			b.Text = tostring(r.name)
			b.Parent = sf
			ensureScaledText(b, 16, 10)
			styleButton(b)
			b.MouseButton1Click:Connect(function()
				closePopup()
				-- We already know the member's userId; use the userId-based RF to avoid username lookups
				local ok, a1, a2 = pcall(function()
					return SetRankRF:InvokeServer(entry.userId, r.id)
				end)
				if not ok then setStatus("Set rank failed") return end
				local okSrv, detail = a1, a2
				if okSrv then
					-- Update label with display name and crown if owner
					local display = (rankNameById[r.id] or r.id)
					if string.lower(tostring(display)) == "owner" then
						display = "Leader"
					end
					if cachedGangSummary and entry.userId == cachedGangSummary.ownerUserId then
						display = "👑 " .. display
					end
					-- Update inline text on the username button (no separate rank label exists)
					nameBtn.Text = string.format("%s    %s", uname, display)
					setStatus("Set rank to " .. r.id .. " for " .. entry.username)
				else
					setStatus(detail or "Set rank failed")
				end
			end)
		end
	end)

	selectBtn.MouseButton1Click:Connect(function()
		setRankUserBox.Text = entry.username
		kickUserBox.Text = entry.username
		setStatus("Selected " .. entry.username)
	end)

	local kickConfirm = false
	kickBtnRow.MouseButton1Click:Connect(function()
		if not kickConfirm then
			kickConfirm = true
			kickBtnRow.Text = "Confirm?"
			task.delay(2, function()
				kickConfirm = false
				if kickBtnRow and kickBtnRow.Parent then kickBtnRow.Text = "Kick" end
			end)
			return
		end
		kickConfirm = false
		kickBtnRow.Text = "Kick"
		local ok, r1, r2
		if KickByUsernameRF then
			ok, r1, r2 = pcall(function()
				return KickByUsernameRF:InvokeServer(entry.username)
			end)
		else
			ok, r1, r2 = pcall(function()
				return KickMemberRF:InvokeServer(entry.userId)
			end)
		end
		if not ok then setStatus("Kick failed") return end
		local okSrv, detail = r1, r2
		setStatus(okSrv and ("Kicked " .. entry.username) or (detail or "Kick failed"))
		if okSrv then
			task.delay(0.2, function() membersRefreshBtn:Activate() end)
		end
	end)
end

local function refreshMembers()
	clearMembers()
	-- Ensure we know the owner for highlighting and ordering
	refreshGangSummary()
	local ok, r1, r2 = pcall(function()
		return GetMyGangMembersRF:InvokeServer()
	end)
	if not ok then
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -8, 0, 24)
		lbl.BackgroundTransparency = 1
		lbl.TextScaled = true
		lbl.Text = "Unable to fetch members"
		lbl.TextColor3 = Color3.fromRGB(220,120,120)
		lbl.Parent = membersListSF
		return
	end
	local okSrv, list = r1, r2
	if not okSrv then
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -8, 0, 24)
		lbl.BackgroundTransparency = 1
		lbl.TextScaled = true
		lbl.Text = tostring(list or "Not in a gang")
		lbl.TextColor3 = Color3.fromRGB(220,120,120)
		lbl.Parent = membersListSF
		return
	end
	-- Normalize list into an array in case the server returns a dictionary
	local arr = {}
	if type(list) == "table" then
		for _, v in pairs(list) do
			if type(v) == "table" then table.insert(arr, v) end
		end
	end
	-- Put owner first, then others alphabetically (server may already sort)
	local ownerId = cachedGangSummary and cachedGangSummary.ownerUserId or nil
	if ownerId then
		pcall(function()
			table.sort(arr, function(a, b)
				local aIsOwner = a.userId == ownerId
				local bIsOwner = b.userId == ownerId
				if aIsOwner ~= bIsOwner then return aIsOwner end
				return string.lower(tostring(a.username or "")) < string.lower(tostring(b.username or ""))
			end)
		end)
	end
	currentMembers = arr
	setStatus("Members fetched: " .. tostring(#currentMembers))
	if SIMPLE_MODE then
		-- Direct simple rendering path
		clearMembers()
		local shown = 0
		for _, entry in ipairs(currentMembers) do
			local ok = pcall(function()
				addMemberRow(entry)
			end)
			if ok then shown = shown + 1 end
		end
		if shown == 0 and #currentMembers > 0 then
			-- Force minimal labels so we see something even if row builder failed
			local count = 0
			for _, m in ipairs(currentMembers) do
				count += 1
				local uname = tostring(m.username or "?")
				local rid = m.rankId or m.rank or "Member"
				local rdisplay = rankNameById[rid] or rid
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -8, 0, 24)
				lbl.BackgroundTransparency = 1
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextScaled = false
				lbl.TextSize = 16
				lbl.TextColor3 = Color3.fromRGB(220,220,220)
				lbl.Text = string.format("[%s] %s", tostring(rdisplay), uname)
				lbl.Parent = membersListSF
				if count >= 10 then break end
			end
			setStatus("Fallback simple rows shown")
		else
			setStatus("Rendered rows: " .. tostring(shown))
		end
		return
	end
	if type(addMemberRow) ~= "function" then
		-- UI not ready yet; schedule render once ready
		task.spawn(function()
			local t0 = os.clock()
			while type(addMemberRow) ~= "function" and (os.clock() - t0) < 2 do
				task.wait()
			end
			if type(addMemberRow) == "function" then
				renderMembers("")
				-- Fallback if nothing rendered
				task.delay(0.2, function()
					local cnt = 0
					for _, ch in ipairs(membersListSF:GetChildren()) do
						if not ch:IsA("UIListLayout") and ch.Name == "MemberRow" then cnt = cnt + 1 end
					end
					if cnt == 0 and #currentMembers > 0 then
						-- Render minimal labels as fallback for diagnosis
						for i, m in ipairs(currentMembers) do
							if i > 5 then break end
							local lbl = Instance.new("TextLabel")
							lbl.Size = UDim2.new(1, -8, 0, 24)
							lbl.BackgroundTransparency = 1
							lbl.TextXAlignment = Enum.TextXAlignment.Left
							lbl.TextScaled = true
							lbl.TextColor3 = Color3.fromRGB(220,220,220)
							lbl.Text = tostring(m.username)
							lbl.Parent = membersListSF
						end
						setStatus("Fallback rows shown")
					end
				end)
			end
		end)
	else
		renderMembers("")
		-- Fallback if nothing rendered
		task.delay(0.2, function()
			local cnt = 0
			for _, ch in ipairs(membersListSF:GetChildren()) do
				if not ch:IsA("UIListLayout") and ch.Name == "MemberRow" then cnt = cnt + 1 end
			end
			if cnt == 0 and #currentMembers > 0 then
				for i, m in ipairs(currentMembers) do
					if i > 5 then break end
					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.new(1, -8, 0, 24)
					lbl.BackgroundTransparency = 1
					lbl.TextXAlignment = Enum.TextXAlignment.Left
					lbl.TextScaled = true
					lbl.TextColor3 = Color3.fromRGB(220,220,220)
					lbl.Text = tostring(m.username)
					lbl.Parent = membersListSF
				end
				setStatus("Fallback rows shown")
			end
		end)
	end
end
membersRefreshBtn.MouseButton1Click:Connect(function()
	if isRefreshing then return end
	isRefreshing = true
	local prevText = membersRefreshBtn.Text
	membersRefreshBtn.Text = "Refreshing..."
	membersRefreshBtn.AutoButtonColor = false
	task.spawn(function()
		if not hasGang and GetPlayerGangStateRF then
			pcall(function()
				GetPlayerGangStateRF:InvokeServer()
			end)
		end
		refreshGangSummary()
		-- Preserve current search text
		local searchText = membersSearch and membersSearch.Text or ""
		refreshMembers()
		-- Re-apply filter if not SIMPLE_MODE
		if not SIMPLE_MODE then
			renderMembers(searchText)
		end
		refreshRanks()
		membersRefreshBtn.Text = prevText
		membersRefreshBtn.AutoButtonColor = true
		isRefreshing = false
	end)
end)

-- Ensure rank names applied even if ranks arrived after members
task.defer(function()
	renderMembers(membersSearch and membersSearch.Text or "")
end)

membersSearch:GetPropertyChangedSignal("Text"):Connect(function()
	renderMembers(membersSearch.Text)
end)

-- Safe updater in case updateGangAccess isn't defined yet when early handlers run
local function safeUpdateGangAccess(v)
	if type(updateGangAccess) == "function" then
		updateGangAccess(v)
	else
		hasGang = v and true or false
	end
end

-- Config page controls
sectionLabel("Gang Configuration", pageConfig)

-- Add some padding
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 10)
padding.PaddingBottom = UDim.new(0, 10)
padding.PaddingLeft = UDim.new(0, 10)
padding.PaddingRight = UDim.new(0, 10)
padding.Parent = pageConfig

-- Gang Name Section
local nameSection = Instance.new("Frame")
nameSection.Size = UDim2.new(1, -20, 0, 80)
nameSection.Position = UDim2.new(0, 10, 0, 10)
nameSection.BackgroundTransparency = 1
nameSection.Parent = pageConfig

local nameLabel = Instance.new("TextLabel")
nameLabel.Size = UDim2.new(1, 0, 0, 20)
nameLabel.Position = UDim2.new(0, 0, 0, 0)
nameLabel.BackgroundTransparency = 1
nameLabel.Text = "Gang Name"
nameLabel.TextXAlignment = Enum.TextXAlignment.Left
nameLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
nameLabel.Font = Enum.Font.GothamMedium
nameLabel.TextSize = 14
nameLabel.Parent = nameSection

local nameRow = Instance.new("Frame")
nameRow.Size = UDim2.new(1, 0, 0, 40)
nameRow.Position = UDim2.new(0, 0, 0, 25)
nameRow.BackgroundTransparency = 1
nameRow.Parent = nameSection

local renameBox = Instance.new("TextBox")
renameBox.PlaceholderText = "Rename Gang Name"
renameBox.Size = UDim2.new(1, -150, 1, 0)
renameBox.Position = UDim2.new(0, 0, 0, 0)
renameBox.Parent = nameRow
ensureScaledText(renameBox, 16, 10)
styleInput(renameBox)
renameBox.Text = ""

local renameBtn = Instance.new("TextButton")
renameBtn.Size = UDim2.new(0, 140, 1, 0)
renameBtn.Position = UDim2.new(1, -140, 0, 0)
renameBtn.AnchorPoint = Vector2.new(1, 0)
renameBtn.Text = "Rename"
renameBtn.Parent = nameRow
ensureScaledText(renameBtn, 16, 10)
styleButton(renameBtn)

-- Color Settings Section
local colorSection = Instance.new("Frame")
colorSection.Size = UDim2.new(1, -20, 0, 120)
colorSection.Position = UDim2.new(0, 10, 0, 110)
colorSection.BackgroundTransparency = 1
colorSection.Parent = pageConfig

local colorLabel = Instance.new("TextLabel")
colorLabel.Size = UDim2.new(1, 0, 0, 20)
colorLabel.Position = UDim2.new(0, 0, 0, 0)
colorLabel.BackgroundTransparency = 1
colorLabel.Text = "Color Settings"
colorLabel.TextXAlignment = Enum.TextXAlignment.Left
colorLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
colorLabel.Font = Enum.Font.GothamMedium
colorLabel.TextSize = 14
colorLabel.Parent = colorSection

-- Gang Color Picker
local colorRow = Instance.new("Frame")
colorRow.Size = UDim2.new(1, 0, 0, 40)
colorRow.Position = UDim2.new(0, 0, 0, 25)
colorRow.BackgroundTransparency = 1
colorRow.Parent = colorSection

local colorPreview = Instance.new("Frame")
colorPreview.Size = UDim2.new(0, 30, 1, -8)
colorPreview.Position = UDim2.new(0, 0, 0.5, 0)
colorPreview.AnchorPoint = Vector2.new(0, 0.5)
colorPreview.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
colorPreview.BorderSizePixel = 1
colorPreview.BorderColor3 = Color3.fromRGB(80, 80, 80)
colorPreview.Parent = colorRow

local colorDisplay = Instance.new("TextLabel")
colorDisplay.Size = UDim2.new(1, -160, 1, 0)
colorDisplay.Position = UDim2.new(0, 40, 0, 0)
colorDisplay.BackgroundTransparency = 1
colorDisplay.Text = "Gang Color"
colorDisplay.TextXAlignment = Enum.TextXAlignment.Left
colorDisplay.TextColor3 = Color3.fromRGB(220, 220, 220)
colorDisplay.Font = Enum.Font.Gotham
colorDisplay.TextSize = 14
colorDisplay.Parent = colorRow

local colorBtn = Instance.new("TextButton")
colorBtn.Size = UDim2.new(0, 140, 1, 0)
colorBtn.Position = UDim2.new(1, 0, 0, 0)
colorBtn.AnchorPoint = Vector2.new(1, 0)
colorBtn.Text = "Change Color"
colorBtn.Parent = colorRow
ensureScaledText(colorBtn, 16, 10)
styleButton(colorBtn)

-- Rank Text Color Picker
local rankColorRow = Instance.new("Frame")
rankColorRow.Size = UDim2.new(1, 0, 0, 40)
rankColorRow.Position = UDim2.new(0, 0, 0, 60)
rankColorRow.BackgroundTransparency = 1
rankColorRow.Parent = colorSection

local rankColorPreview = Instance.new("Frame")
rankColorPreview.Size = UDim2.new(0, 30, 1, -8)
rankColorPreview.Position = UDim2.new(0, 0, 0.5, 0)
rankColorPreview.AnchorPoint = Vector2.new(0, 0.5)
rankColorPreview.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
rankColorPreview.BorderSizePixel = 1
rankColorPreview.BorderColor3 = Color3.fromRGB(80, 80, 80)
rankColorPreview.Parent = rankColorRow

local rankColorDisplay = Instance.new("TextLabel")
rankColorDisplay.Size = UDim2.new(1, -160, 1, 0)
rankColorDisplay.Position = UDim2.new(0, 40, 0, 0)
rankColorDisplay.BackgroundTransparency = 1
rankColorDisplay.Text = "Rank Text Color"
rankColorDisplay.TextXAlignment = Enum.TextXAlignment.Left
rankColorDisplay.TextColor3 = Color3.fromRGB(220, 220, 220)
rankColorDisplay.Font = Enum.Font.Gotham
rankColorDisplay.TextSize = 14
rankColorDisplay.Parent = rankColorRow

local rankColorBtn = Instance.new("TextButton")
rankColorBtn.Size = UDim2.new(0, 140, 1, 0)
rankColorBtn.Position = UDim2.new(1, 0, 0, 0)
rankColorBtn.AnchorPoint = Vector2.new(1, 0)
rankColorBtn.Text = "Change Color"
rankColorBtn.Parent = rankColorRow
ensureScaledText(rankColorBtn, 16, 10)
styleButton(rankColorBtn)

-- Function to show color picker
local function showColorPicker(currentColor, callback)
	-- Create a simple color picker popup
	local popup = Instance.new("Frame")
	popup.Size = UDim2.new(0, 300, 0, 200)
	popup.Position = UDim2.new(0.5, -150, 0.5, -100)
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	popup.BorderSizePixel = 0
	popup.ZIndex = 10

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 30)
	title.BackgroundTransparency = 1
	title.Text = "Select Color"
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.Parent = popup

	local colorPicker = Instance.new("Frame")
	colorPicker.Size = UDim2.new(1, -20, 0, 120)
	colorPicker.Position = UDim2.new(0, 10, 0, 40)
	colorPicker.BackgroundColor3 = Color3.new(1, 1, 1)
	colorPicker.BorderSizePixel = 1
	colorPicker.BorderColor3 = Color3.fromRGB(100, 100, 100)
	colorPicker.Parent = popup
	colorPicker.Active = true
	colorPicker.ZIndex = 11
	-- Add a horizontal rainbow gradient so the picker isn't blank
	local hueGradient = Instance.new("UIGradient")
	hueGradient.Rotation = 0
	hueGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
		ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
		ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
		ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
		ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
		ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
		ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
	})
	hueGradient.Parent = colorPicker
	-- Overlay a vertical black gradient to control value (brightness)
	local valueOverlay = Instance.new("Frame")
	valueOverlay.Size = UDim2.new(1, 0, 1, 0)
	valueOverlay.Position = UDim2.new(0, 0, 0, 0)
	valueOverlay.BackgroundTransparency = 0
	valueOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
	valueOverlay.BorderSizePixel = 0
	valueOverlay.Parent = colorPicker
	valueOverlay.Active = true
	valueOverlay.ZIndex = 12
	local valueGrad = Instance.new("UIGradient")
	valueGrad.Rotation = 90 -- top to bottom
	valueGrad.Color = ColorSequence.new(Color3.new(0,0,0), Color3.new(0,0,0))
	valueGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), -- top fully transparent
		NumberSequenceKeypoint.new(1, 0), -- bottom opaque
	})
	valueGrad.Parent = valueOverlay

	local colorPreview = Instance.new("Frame")
	colorPreview.Size = UDim2.new(0, 40, 0, 40)
	colorPreview.Position = UDim2.new(0.5, -20, 0, 170)
	colorPreview.BackgroundColor3 = currentColor or Color3.new(1, 1, 1)
	colorPreview.BorderSizePixel = 1
	colorPreview.BorderColor3 = Color3.fromRGB(100, 100, 100)
	colorPreview.Parent = popup
	colorPreview.ZIndex = 13

	local function updateColor(h, s, v)
		local color = Color3.fromHSV(h, s, v)
		colorPreview.BackgroundColor3 = color
		return color
	end

	-- Simple color picker implementation
	local conn1, conn2
	local function handleInputBegan(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			local x = (input.Position.X - colorPicker.AbsolutePosition.X) / colorPicker.AbsoluteSize.X
			local y = (input.Position.Y - colorPicker.AbsolutePosition.Y) / colorPicker.AbsoluteSize.Y
			x = math.clamp(x, 0, 1)
			y = math.clamp(y, 0, 1)
			-- Hue from X, Value from Y; Saturation fixed at 1
			local color = updateColor(x, 1, 1 - y)

			local moveConnection
			local releaseConnection

			local function onMove(moveInput)
				local x = (moveInput.Position.X - colorPicker.AbsolutePosition.X) / colorPicker.AbsoluteSize.X
				local y = (moveInput.Position.Y - colorPicker.AbsolutePosition.Y) / colorPicker.AbsoluteSize.Y
				x = math.clamp(x, 0, 1)
				y = math.clamp(y, 0, 1)
				color = updateColor(x, 1, 1 - y)
			end

			local function onRelease()
				moveConnection:Disconnect()
				releaseConnection:Disconnect()
				if conn1 then conn1:Disconnect() end
				if conn2 then conn2:Disconnect() end
				callback(color)
				popup:Destroy()
			end

			moveConnection = game:GetService("UserInputService").InputChanged:Connect(function(moveInput)
				if moveInput.UserInputType == Enum.UserInputType.MouseMovement then
					onMove(moveInput)
				end
			end)

			releaseConnection = game:GetService("UserInputService").InputEnded:Connect(function(releaseInput)
				if releaseInput.UserInputType == Enum.UserInputType.MouseButton1 then
					onRelease()
				end
			end)
		end
	end
	conn1 = colorPicker.InputBegan:Connect(handleInputBegan)
	conn2 = valueOverlay.InputBegan:Connect(handleInputBegan)

	-- Add cancel button
	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0, 120, 0, 30)
	cancelBtn.Position = UDim2.new(0.5, -130, 0, 220)
	cancelBtn.Text = "Cancel"
	cancelBtn.Parent = popup
	styleButton(cancelBtn)

	cancelBtn.MouseButton1Click:Connect(function()
		popup:Destroy()
	end)

	-- Add confirm button
	local confirmBtn = Instance.new("TextButton")
	confirmBtn.Size = UDim2.new(0, 120, 0, 30)
	confirmBtn.Position = UDim2.new(0.5, 10, 0, 220)
	confirmBtn.Text = "Confirm"
	confirmBtn.Parent = popup
	styleButton(confirmBtn)

	confirmBtn.MouseButton1Click:Connect(function()
		callback(colorPreview.BackgroundColor3)
		popup:Destroy()
	end)

	-- Parent the popup to the main ScreenGui so it renders on screen
	popup.Parent = gui
	return popup
end

-- Forward declaration for UI updater used below
local updateConfigUI

-- Function to update gang config
local function updateGangConfig(config)
	if not hasGang or not cachedGangSummary then 
		setStatus("You need to be in a gang to update settings")
		return false 
	end

	-- Convert Color3 to table for network transmission
	local configToSend = {}

	-- Handle color updates
	if config.color and typeof(config.color) == "Color3" then
		configToSend.color = {
			r = config.color.R,
			g = config.color.G,
			b = config.color.B
		}
	end

	-- Handle rank text color updates
	if config.rankTextColor and typeof(config.rankTextColor) == "Color3" then
		configToSend.rankTextColor = {
			r = config.rankTextColor.R,
			g = config.rankTextColor.G,
			b = config.rankTextColor.B
		}
	end

	-- Handle name updates
	if config.name and config.name ~= "" then
		configToSend.name = tostring(config.name):sub(1, 50) -- Limit name length
	end

	-- Don't send empty config
	if not next(configToSend) then
		setStatus("No changes to save")
		return false
	end

	-- Show loading state
	setStatus("Saving changes...")

	local success, result = pcall(function()
		return UpdateConfigRF:InvokeServer(configToSend)
	end)

	if success and result == true then
		-- Update local cache on success
		if config.color then 
			cachedGangSummary.color = config.color
		end
		if config.rankTextColor then 
			cachedGangSummary.rankTextColor = config.rankTextColor
		end
		if config.name then 
			cachedGangSummary.name = tostring(config.name):sub(1, 50)
		end

		-- Update UI to reflect changes
		updateConfigUI(cachedGangSummary)
		setStatus("Settings updated successfully", 3)
		return true
	else
		-- Show error message
		local errorMsg = "Failed to update settings"
		if not success then
			errorMsg = "Error: " .. tostring(result)
		elseif type(result) == "string" then
			errorMsg = result
		end
		setStatus(errorMsg)
		return false
	end
end

-- Update UI when gang data changes
updateConfigUI = function(gangData)
	if not gangData then return end

	-- Update color previews
	if gangData.color then
		colorPreview.BackgroundColor3 = gangData.color
	end

	if gangData.rankTextColor then
		rankColorPreview.BackgroundColor3 = gangData.rankTextColor
	end

	-- Update gang color preview
	if gangData.color then
		colorPreview.BackgroundColor3 = gangData.color
	end

	-- Update rank text color preview
	if gangData.rankTextColor then
		rankColorPreview.BackgroundColor3 = gangData.rankTextColor
	end
end

-- Connect rename button
renameBtn.MouseButton1Click:Connect(function()
	if not hasGang then 
		setStatus("Create or join a gang first")
		return 
	end

	local newName = renameBox.Text:gsub("^%s*(.-)%s*$", "%1")
	if #newName < 3 or #newName > 20 then
		setStatus("Name must be 3-20 characters")
		return
	end

	if updateGangConfig({ name = newName }) then
		renameBox.Text = ""
	end
end)

-- Connect gang color button
colorBtn.MouseButton1Click:Connect(function()
	if not hasGang then 
		setStatus("Create or join a gang first") 
		return 
	end

	showColorPicker(colorPreview.BackgroundColor3, function(newColor)
		if updateGangConfig({ color = newColor }) then
			colorPreview.BackgroundColor3 = newColor
		end
	end)
end)

-- Connect rank text color button
rankColorBtn.MouseButton1Click:Connect(function()
	if not hasGang then 
		setStatus("Create or join a gang first") 
		return 
	end

	showColorPicker(rankColorPreview.BackgroundColor3, function(newColor)
		if updateGangConfig({ rankTextColor = newColor }) then
			rankColorPreview.BackgroundColor3 = newColor
		end
	end)
end)

-- Initialize UI with current gang data when loaded
task.spawn(function()
	while true do
		if cachedGangSummary then
			updateConfigUI(cachedGangSummary)
		end
		task.wait(1)
	end
end)

-- Rank creation/deletion section (permissions)
sectionLabel("Ranks", pageManage)
-- Existing ranks header
local ranksHeader = makeRow(pageManage, 28)
local ranksHint = Instance.new("TextLabel")
ranksHint.Size = UDim2.new(1, -110, 1, 0)
ranksHint.BackgroundTransparency = 1
ranksHint.TextXAlignment = Enum.TextXAlignment.Left
ranksHint.Font = Enum.Font.Gotham
ranksHint.TextScaled = true
ranksHint.Text = "Existing Ranks"
ranksHint.TextColor3 = Theme.Subtext
ranksHint.Parent = ranksHeader
ensureScaledText(ranksHint, 16, 10)
local ranksRefreshBtn = Instance.new("TextButton")
ranksRefreshBtn.Size = UDim2.new(0, 100, 1, 0)
ranksRefreshBtn.Text = "Refresh"
ranksRefreshBtn.Parent = ranksHeader
ensureScaledText(ranksRefreshBtn, 18, 10)
styleButton(ranksRefreshBtn)

ranksListSF = Instance.new("ScrollingFrame")
ranksListSF.Size = UDim2.new(1, 0, 0, 120)
ranksListSF.BackgroundTransparency = 0
ranksListSF.BackgroundColor3 = Theme.Panel
ranksListSF.BorderSizePixel = 0
ranksListSF.AutomaticCanvasSize = Enum.AutomaticSize.Y
ranksListSF.CanvasSize = UDim2.new(0,0,0,0)
ranksListSF.ScrollBarThickness = 6
ranksListSF.Parent = pageManage
stylePanel(ranksListSF, false)
local ranksLayout = Instance.new("UIListLayout")
ranksLayout.Padding = UDim.new(0, 6)
ranksLayout.FillDirection = Enum.FillDirection.Vertical
ranksLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
ranksLayout.SortOrder = Enum.SortOrder.LayoutOrder
ranksLayout.Parent = ranksListSF

local function clearRanksList()
	for _, ch in ipairs(ranksListSF:GetChildren()) do
		if not ch:IsA("UIListLayout") then ch:Destroy() end
	end
end

local function renderRankList()
	clearRanksList()
	if type(cachedRanks) ~= "table" then return end
	table.sort(cachedRanks, function(a, b)
		return string.lower((a.name or a.id)) < string.lower((b.name or b.id))
	end)
	for _, r in ipairs(cachedRanks) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, 32)
		row.BackgroundTransparency = 0
		row.BackgroundColor3 = Theme.Panel
		row.Parent = ranksListSF
		stylePanel(row, true)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(0.46, -6, 1, 0)
		nameLbl.Position = UDim2.new(0, 6, 0, 0)
		nameLbl.BackgroundTransparency = 1
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.Font = Enum.Font.Gotham
		nameLbl.TextScaled = true
		nameLbl.Text = tostring(r.name or r.id)
		nameLbl.TextColor3 = Theme.Text
		nameLbl.Parent = row
		ensureScaledText(nameLbl, 16, 10)

		local idLbl = Instance.new("TextLabel")
		idLbl.Size = UDim2.new(0.24, -6, 1, 0)
		idLbl.Position = UDim2.new(0.46, 0, 0, 0)
		idLbl.BackgroundTransparency = 1
		idLbl.TextXAlignment = Enum.TextXAlignment.Left
		idLbl.Font = Enum.Font.Gotham
		idLbl.TextScaled = true
		idLbl.Text = "(" .. tostring(r.id) .. ")"
		idLbl.TextColor3 = Theme.Subtext
		idLbl.Parent = row
		ensureScaledText(idLbl, 16, 10)

		local editBtn = Instance.new("TextButton")
		editBtn.Size = UDim2.new(0, 90, 1, 0)
		editBtn.AnchorPoint = Vector2.new(1, 0)
		editBtn.Position = UDim2.new(1, -198, 0, 0)
		editBtn.Text = "Edit"
		editBtn.Parent = row
		ensureScaledText(editBtn, 16, 10)
		styleButton(editBtn)

		local deleteBtn = Instance.new("TextButton")
		deleteBtn.Size = UDim2.new(0, 110, 1, 0)
		deleteBtn.AnchorPoint = Vector2.new(1, 0)
		deleteBtn.Position = UDim2.new(1, -6, 0, 0)
		deleteBtn.Text = "Delete"
		deleteBtn.Parent = row
		ensureScaledText(deleteBtn, 16, 10)
		styleButton(deleteBtn)
		if r.id == "Leader" then
			deleteBtn.AutoButtonColor = false
			deleteBtn.Active = false
			deleteBtn.Selectable = false
			deleteBtn.TextTransparency = 0.3
			deleteBtn.BackgroundColor3 = Color3.fromRGB(60,60,60)
		end

		editBtn.MouseButton1Click:Connect(function()
			if not hasGang then setStatus("Join a gang first") return end
			if not r or not r.id then return end
			-- set selection into edit panel
			selectedRankId = r.id
			editHint.Text = "Editing: " .. tostring(r.name or r.id)
			editHint.TextColor3 = Theme.Text
			newRankNameBox.Text = tostring(r.name or r.id)
			-- set toggles
			local perms = r.perms or {}
			for k, v in pairs(permToggles) do
				local state = perms[k] == true
				v.value = state
				v.button.Text = k .. (state and ": ON" or ": OFF")
				v.button.BackgroundColor3 = state and Theme.Accent or Color3.fromRGB(60,60,60)
			end
		end)

		deleteBtn.MouseButton1Click:Connect(function()
			if not hasGang then setStatus("Join a gang first") return end
			if r.id == "Leader" then setStatus("Cannot delete Leader") return end
			local ok, a1, a2 = pcall(function()
				return DeleteRankRF:InvokeServer(r.id)
			end)
			if not ok then setStatus("Delete failed") return end
			if a1 then
				setStatus("Rank deleted")
				if selectedRankId == r.id then
					selectedRankId = nil
					editHint.Text = "Select a rank to edit"
				end
				refreshRanks()
				renderRankList()
			else
				setStatus(a2 or "Delete failed")
			end
		end)
	end
end

ranksRefreshBtn.MouseButton1Click:Connect(function()
	if not hasGang then setStatus("Join a gang first") return end
	refreshRanks()
	renderRankList()
end)
local rankEditRow1 = makeRow(pageManage, 30)
local newRankIdBox = Instance.new("TextBox")
newRankIdBox.PlaceholderText = "New RankId (e.g. Admin2)"
newRankIdBox.Size = UDim2.new(0.5, -3, 1, 0)
newRankIdBox.Parent = rankEditRow1
newRankIdBox.Text = ""
ensureScaledText(newRankIdBox, 18, 10)
styleInput(newRankIdBox)

local newRankNameBox = Instance.new("TextBox")
newRankNameBox.PlaceholderText = "Display Name (optional)"
newRankNameBox.Size = UDim2.new(0.5, -127, 1, 0)
newRankNameBox.Parent = rankEditRow1
newRankNameBox.Text = ""
ensureScaledText(newRankNameBox, 18, 10)
styleInput(newRankNameBox)

local createRankBtn = Instance.new("TextButton")
createRankBtn.Size = UDim2.new(0, 120, 1, 0)
createRankBtn.Text = "Create Rank"
createRankBtn.Parent = rankEditRow1
ensureScaledText(createRankBtn, 18, 10)
styleButton(createRankBtn)

local permKeys = {"invite","kick","promote","demote","editRanks","editConfig","disband"}
local permToggles = {}
local permRow = makeRow(pageManage, 28)
for _, key in ipairs(permKeys) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 92, 1, 0)
	btn.Text = key .. ": OFF"
	btn.AutoButtonColor = true
	btn.Parent = permRow
	ensureScaledText(btn, 16, 10)
	styleButton(btn)
	permToggles[key] = {button = btn, value = false}
	btn.MouseButton1Click:Connect(function()
		local state = not permToggles[key].value
		permToggles[key].value = state
		btn.Text = key .. (state and ": ON" or ": OFF")
		btn.BackgroundColor3 = state and Theme.Accent or Theme.Panel
	end)
end

-- Edit panel for selected rank
editHint = Instance.new("TextLabel")
editHint.Size = UDim2.new(1, -6, 0, 20)
editHint.BackgroundTransparency = 1
editHint.TextXAlignment = Enum.TextXAlignment.Left
editHint.Font = Enum.Font.Gotham
editHint.TextScaled = true
editHint.TextColor3 = Theme.Subtext
editHint.Text = "Select a rank to edit"
editHint.Parent = pageManage
ensureScaledText(editHint, 16, 10)

local actionsRow = makeRow(pageManage, 30)
local saveEditBtn = Instance.new("TextButton")
saveEditBtn.Size = UDim2.new(0, 140, 1, 0)
saveEditBtn.Text = "Save Changes"
saveEditBtn.Parent = actionsRow
ensureScaledText(saveEditBtn, 18, 10)
styleButton(saveEditBtn)

local cancelEditBtn = Instance.new("TextButton")
cancelEditBtn.Size = UDim2.new(0, 120, 1, 0)
cancelEditBtn.Text = "Cancel Edit"
cancelEditBtn.Parent = actionsRow
ensureScaledText(cancelEditBtn, 18, 10)
styleButton(cancelEditBtn)

cancelEditBtn.MouseButton1Click:Connect(function()
	selectedRankId = nil
	editHint.Text = "Select a rank to edit"
	newRankNameBox.Text = ""
	for k, v in pairs(permToggles) do
		v.value = false
		v.button.Text = k .. ": OFF"
		v.button.BackgroundColor3 = Color3.fromRGB(60,60,60)
	end
end)

saveEditBtn.MouseButton1Click:Connect(function()
	if not hasGang then setStatus("Join a gang first") return end
	if not selectedRankId then setStatus("Select a rank to edit") return end
	if selectedRankId == "Leader" then setStatus("Cannot edit Leader") return end
	local perms = {}
	for k, v in pairs(permToggles) do perms[k] = v.value == true end
	local ok, r1, r2 = pcall(function()
		return UpdateRankRF:InvokeServer(selectedRankId, newRankNameBox.Text, perms)
	end)
	if not ok then setStatus("Update failed") return end
	if r1 then
		setStatus("Rank updated")
		refreshRanks()
		renderRankList()
	else
		setStatus(r2 or "Update failed")
	end
end)

local rankEditRow2 = makeRow(pageManage, 30)
local deleteRankIdBox = Instance.new("TextBox")
deleteRankIdBox.PlaceholderText = "Delete RankId"
deleteRankIdBox.Size = UDim2.new(1, -126, 1, 0)
deleteRankIdBox.Parent = rankEditRow2
deleteRankIdBox.Text = ""
ensureScaledText(deleteRankIdBox, 18, 10)
styleInput(deleteRankIdBox)

local deleteRankBtn = Instance.new("TextButton")
deleteRankBtn.Size = UDim2.new(0, 120, 1, 0)
deleteRankBtn.Text = "Delete Rank"
deleteRankBtn.Parent = rankEditRow2
ensureScaledText(deleteRankBtn, 18, 10)
styleButton(deleteRankBtn)

local tabInvites = makeTabButton("Invites")
local tabManage = makeTabButton("Manage")
local tabConfig = makeTabButton("Config")

local currentPage: Instance
local function showPage(name)
	for _, p in ipairs(pages:GetChildren()) do
		p.Visible = (p.Name == name)
	end
	currentPage = pages:FindFirstChild(name)
end

-- Gate tabs by gang membership (use existing hasGang declared earlier)
local function setTabEnabled(button: TextButton, enabled: boolean)
	button.AutoButtonColor = enabled
	button.Active = enabled
	button.Selectable = enabled
	button.TextTransparency = enabled and 0 or 0.3
	button.BackgroundColor3 = enabled and Color3.fromRGB(50,50,50) or Color3.fromRGB(40,40,40)
end

local function updateGangAccess(inGang: boolean)
	hasGang = inGang and true or false
	-- Show tabs only when in a gang
	setTabEnabled(tabInvites, hasGang)
	setTabEnabled(tabManage, hasGang)
	setTabEnabled(tabConfig, hasGang)
	-- Tabs are only visible when in a gang
	tabInvites.Visible = hasGang
	tabManage.Visible = hasGang
	tabConfig.Visible = hasGang
	-- Force pre-gang page when not in a gang
	if not hasGang then
		showPage("Home")
	end

	-- Show/hide join-by-code row on Home
	if type(joinRow) == "table" or type(joinRow) == "userdata" or joinRow ~= nil then
		pcall(function() joinRow.Visible = not hasGang end)
	end
	-- Show invite code display under Invites only when in a gang
	if inviteCodeDisplay then
		inviteCodeDisplay.Visible = hasGang
	end
end

tabInvites.MouseButton1Click:Connect(function()
	if not hasGang then setStatus("Create or join a gang to use Invites") return end
	showPage("Invites")
	refreshInviteCode()
end)
tabManage.MouseButton1Click:Connect(function()
	if not hasGang and GetPlayerGangStateRF then
		local ok, res = pcall(function()
			return GetPlayerGangStateRF:InvokeServer()
		end)
		-- ignore result here to avoid calling access updater before it's defined
	end
	if not hasGang then setStatus("Create or join a gang to Manage"); return end
	showPage("Manage")
	refreshGangSummary()
	refreshRanks()
	renderRankList()
	refreshMembers()
end)
tabConfig.MouseButton1Click:Connect(function()
	if not hasGang then setStatus("Create or join a gang to Configure") return end
	showPage("Config")
end)
showPage("Home")

local function setVisibility(show)
	frame.Visible = show
	header.Visible = show
	if tabs then tabs.Visible = show end
	content.Visible = show
	statusBar.Visible = show
	if show and type(showPage) == "function" then
		-- Ensure a page is selected when showing the UI (Manage if in gang, else Home)
		local pn = defaultPageName()
		pcall(function() showPage(pn) end)
	end
end

closeBtn.MouseButton1Click:Connect(function()
	setVisibility(false)
end)


-- If some external code flips only frame.Visible, normalize full UI state
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	if frame.Visible then
		setVisibility(true)
	end
end)

-- Finalize visibility: default hidden unless an early external toggle already requested show
setVisibility(currentVisible)

-- Apply text size constraints across the UI for consistent scaling
local function applyTextConstraints(root)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			if not d:FindFirstChildOfClass("UITextSizeConstraint") then
				local c = Instance.new("UITextSizeConstraint")
				c.MinTextSize = 12
				c.MaxTextSize = 20
				c.Parent = d
			end
		end
	end
end

applyTextConstraints(frame)

createBtn.MouseButton1Click:Connect(function()
	-- Trim whitespace and collapse multiple spaces
	local raw = tostring(nameBox.Text or "")
	local name = raw:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	if #name < 3 then
		setStatus("Enter a valid name (min 3 chars)")
		return
	end
	-- Optional: basic allowed characters guard (letters/numbers/spaces)
	if not name:match("^[%w ]+$") then
		setStatus("Only letters, numbers, spaces")
		return
	end
	createBtn.Active = false
	local ok, res1, res2 = pcall(function()
		return CreateGangRF:InvokeServer(name, Color3.fromRGB(0, 255, 128))
	end)
	createBtn.Active = true
	if not ok then setStatus("Failed to create") return end
	local okSrv, detail = res1, res2
	if okSrv then
		setStatus("Created")
		updateGangAccess(true)
		-- Immediately navigate and refresh so no rejoin is needed
		showPage("Manage")
		refreshGangSummary()
		refreshRanks()
		renderRankList()
		refreshMembers()
	else
		setStatus(detail or "Failed")
	end
end)

joinCodeBtn.MouseButton1Click:Connect(function()
	local codeRaw = tostring(joinCodeBox.Text or "")
	local code = codeRaw:gsub("^%s+",""):gsub("%s+$","")
	if code == "" then setStatus("Enter an invite code") return end
	if not JoinByCodeRF then setStatus("Server doesn't support code joins") return end
	setStatus("Joining...")
	local ok, res1, res2 = pcall(function()
		return JoinByCodeRF:InvokeServer(code)
	end)
	if not ok then setStatus("Join failed") return end
	local okSrv, detail = res1, res2
	if okSrv then
		setStatus("Joined gang")
		updateGangAccess(true)
		showPage("Manage")
		refreshGangSummary()
		refreshRanks()
		refreshMembers()
	else
		setStatus(detail or "Join failed")
	end
end)

setRankBtn.MouseButton1Click:Connect(function()
	local rid = setRankRankBox.Text
	local uname = setRankUserBox.Text
	if uname == "" or rid == "" then setStatus("Enter username + rankId") return end
	local ok, r1, r2
	-- If input looks like a userId, prefer the userId RF directly
	local uid = tonumber(uname)
	if uid then
		ok, r1, r2 = pcall(function()
			return SetRankRF:InvokeServer(uid, rid)
		end)
	else
		-- Try resolve to a known member from currentMembers
		local resolvedUid
		local needle = string.lower(uname)
		if type(currentMembers) == "table" then
			for _, m in ipairs(currentMembers) do
				local mu = tostring(m.username or "")
				if string.lower(mu) == needle then
					resolvedUid = tonumber(m.userId)
					break
				end
			end
		end
		if resolvedUid then
			ok, r1, r2 = pcall(function()
				return SetRankRF:InvokeServer(resolvedUid, rid)
			end)
		elseif SetRankByUsernameRF then
			ok, r1, r2 = pcall(function()
				return SetRankByUsernameRF:InvokeServer(uname, rid)
			end)
		else
			setStatus("Enter numeric UserId or select from members list")
			return
		end
	end
	if not ok then setStatus("SetRank failed") return end
	local okSrv, detail = r1, r2
	setStatus(okSrv and "Rank set" or (detail or "SetRank failed"))
end)

kickBtn.MouseButton1Click:Connect(function()
	local uname = kickUserBox.Text
	if uname == "" then setStatus("Enter username") return end
	local ok, r1, r2
	-- Prefer numeric userId when possible
	local uid = tonumber(uname)
	if uid then
		ok, r1, r2 = pcall(function()
			return KickMemberRF:InvokeServer(uid)
		end)
	else
		-- Try resolve to known member
		local resolvedUid
		local needle = string.lower(uname)
		if type(currentMembers) == "table" then
			for _, m in ipairs(currentMembers) do
				local mu = tostring(m.username or "")
				if string.lower(mu) == needle then
					resolvedUid = tonumber(m.userId)
					break
				end
			end
		end
		if resolvedUid then
			ok, r1, r2 = pcall(function()
				return KickMemberRF:InvokeServer(resolvedUid)
			end)
		elseif KickByUsernameRF then
			ok, r1, r2 = pcall(function()
				return KickByUsernameRF:InvokeServer(uname)
			end)
		else
			setStatus("Enter numeric UserId or select from members list")
			return
		end
	end
	if not ok then setStatus("Kick failed") return end
	local okSrv, detail = r1, r2
	setStatus(okSrv and "Kicked" or (detail or "Kick failed"))
end)

createRankBtn.MouseButton1Click:Connect(function()
	if not hasGang then setStatus("Create or join a gang first") return end
	local rid = newRankIdBox.Text
	local dname = newRankNameBox.Text
	if rid == "" then setStatus("Enter RankId") return end
	-- collect perms
	local perms = {}
	for k, v in pairs(permToggles) do
		perms[k] = v.value == true
	end
	local ok, r1, r2 = pcall(function()
		return CreateRankRF:InvokeServer(rid, dname, perms)
	end)
	if not ok then setStatus("Create rank failed") return end
	local okSrv, detail = r1, r2
	if okSrv then
		setStatus("Rank created")
		-- reset inputs and toggles
		newRankIdBox.Text = ""
		newRankNameBox.Text = ""
		for k, v in pairs(permToggles) do
			v.value = false
			v.button.Text = k .. ": OFF"
			v.button.BackgroundColor3 = Color3.fromRGB(60,60,60)
		end
		refreshRanks()
		renderRankList()
	else
		setStatus(detail or "Create rank failed")
	end
end)

local deleteConfirm = false
deleteRankBtn.MouseButton1Click:Connect(function()
	if not hasGang then setStatus("Create or join a gang first") return end
	local rid = deleteRankIdBox.Text
	if rid == "" then setStatus("Enter RankId to delete") return end
	if not deleteConfirm then
		deleteConfirm = true
		deleteRankBtn.Text = "Confirm?"
		task.delay(2, function()
			deleteConfirm = false
			if deleteRankBtn and deleteRankBtn.Parent then deleteRankBtn.Text = "Delete Rank" end
		end)
		return
	end
	deleteConfirm = false
	deleteRankBtn.Text = "Delete Rank"
	local ok, r1, r2 = pcall(function()
		return DeleteRankRF:InvokeServer(rid)
	end)
	if not ok then setStatus("Delete rank failed") return end
	local okSrv, detail = r1, r2
	setStatus(okSrv and "Rank deleted" or (detail or "Delete rank failed"))
	if okSrv then refreshRanks(); renderRankList() end
end)


inviteBtn.MouseButton1Click:Connect(function()
	local uname = inviteBox.Text
	if uname == "" then setStatus("Enter username") return end
	local ok, r1, r2 = pcall(function()
		return InviteByUsernameRF:InvokeServer(uname)
	end)
	if not ok then setStatus("Invite failed") return end
	local okSrv, detail = r1, r2
	if not okSrv then
		setStatus(detail or "Invite failed")
		return
	end
	setStatus("Invited " .. tostring(uname))
end)

-- genInviteBtn was removed; invite code is now a premade value shown by `refreshInviteCode()`

leaveBtn.MouseButton1Click:Connect(function()
	local ok, res1, res2 = pcall(function()
		return LeaveGangRF:InvokeServer()
	end)
	if not ok then setStatus("Cannot leave") return end
	local okSrv, detail = res1, res2
	if okSrv then
		setStatus("Left gang")
		updateGangAccess(false)
	else
		setStatus(detail or "Cannot leave")
	end
end)

local disbandConfirm = false
disbandBtn.MouseButton1Click:Connect(function()
	if not disbandConfirm then
		disbandConfirm = true
		disbandBtn.Text = "Confirm?"
		task.delay(2, function()
			disbandConfirm = false
			if disbandBtn and disbandBtn.Parent then disbandBtn.Text = "Disband (Leader)" end
		end)
		return
	end
	disbandConfirm = false
	disbandBtn.Text = "Disband (Leader)"
	local ok, res1, res2 = pcall(function()
		return DisbandGangRF:InvokeServer()
	end)
	if not ok then setStatus("Cannot disband") return end
	local okSrv, detail = res1, res2
	if okSrv then
		setStatus("Disbanded")
		updateGangAccess(false)
	else
		setStatus(detail or "Cannot disband")
	end
end)

-- generateInviteBtn removed; invite code shown from gang summary via `refreshInviteCode()`

-- Listen to updates (for future UI enrichment)
GangStateChangedRE.OnClientEvent:Connect(function(payload)
	if payload and payload.type == "PlayerGang" and payload.userId == player.UserId then
		setStatus("Gang updated")
		-- If server provides gang presence, honor it
		if payload.hasGang ~= nil then
			updateGangAccess(payload.hasGang)
		elseif payload.gangId ~= nil then
			updateGangAccess(payload.gangId ~= nil)
		end
		-- Refresh the invite code when gang membership changes
		if payload and payload.userId == player.UserId then
			refreshInviteCode()
		end
		if hasGang and currentPage and currentPage.Name == "Manage" then
			refreshMembers()
			refreshRanks()
		end
	end
end)

-- Try to fetch initial gang state if RF exists
task.defer(function()
	if GetPlayerGangStateRF then
		local ok, res = pcall(function()
			return GetPlayerGangStateRF:InvokeServer()
		end)
		if ok then
			if typeof(res) == "boolean" then
				updateGangAccess(res)
			elseif typeof(res) == "table" and res.hasGang ~= nil then
				updateGangAccess(res.hasGang)
			elseif typeof(res) == "table" and res.gangId ~= nil then
				updateGangAccess(res.gangId ~= nil)
			end
			-- Refresh invite code UI when we detect we have a gang
			if isPlayerInGang() then
				pcall(refreshInviteCode)
			end
		end
	end
end)