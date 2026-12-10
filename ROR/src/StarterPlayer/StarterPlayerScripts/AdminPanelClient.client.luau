-- LocalScript in StarterPlayerScripts | AdminPanelClient

local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local event = ReplicatedStorage:WaitForChild("AdminCommandEvent")
local statusFn = ReplicatedStorage:WaitForChild("AdminStatusQuery")
local autocompleteFn = ReplicatedStorage:WaitForChild("AdminAutocomplete")
local argHelpFn = ReplicatedStorage:WaitForChild("AdminArgHelp")
local systemMsgEvent = ReplicatedStorage:WaitForChild("AdminSystemMessageEvent")
local broadcastEvent = ReplicatedStorage:WaitForChild("AdminBroadcastEvent")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

--===== CREATE SIMPLE TOP TEXTBOX =====--

local screen = Instance.new("ScreenGui")
screen.Name = "AdminCommandPanel"
screen.ResetOnSpawn = false
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")

local box = Instance.new("TextBox")
box.Name = "CommandBox"
box.Size = UDim2.new(1, -10, 0, 36)        -- full width minus padding, height 36px
box.Position = UDim2.new(0, 5, 0, 10)     -- top-left with padding
box.BackgroundTransparency = 0.2           -- slight dark, still simple
box.BackgroundColor3 = Color3.fromRGB(20,20,20)
box.TextColor3 = Color3.new(1,1,1)
box.Text = ""
box.TextXAlignment = Enum.TextXAlignment.Left
box.PlaceholderText = "Enter command..."
box.MultiLine = false
box.ClearTextOnFocus = false
box.Visible = false
box.Parent = screen

-- suggestions are provided by server via AdminAutocomplete

local list = Instance.new("ScrollingFrame")
list.Name = "CommandSuggestions"
list.BackgroundTransparency = 0.1
list.BackgroundColor3 = Color3.fromRGB(25,25,25)
list.BorderSizePixel = 0
list.Size = UDim2.new(1, -10, 0, 120)
list.Position = UDim2.new(0, 5, 0, 50)
list.ScrollBarThickness = 4
list.Visible = false
list.ZIndex = 5
list.Parent = screen

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 2)
layout.FillDirection = Enum.FillDirection.Vertical
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

--===== INLINE CONSOLE UNDER BOX =====--
local console = Instance.new("ScrollingFrame")
console.Name = "CommandConsole"
console.BackgroundTransparency = 0.6
console.BackgroundColor3 = Color3.fromRGB(15,15,15)
console.BorderSizePixel = 0
console.Size = UDim2.new(1, -10, 0, 0)
console.Position = UDim2.new(0, 5, 0, 10) -- above the command box
console.ScrollBarThickness = 4
console.Visible = false
console.ZIndex = 3
console.Parent = screen

local consoleLayout = Instance.new("UIListLayout")
consoleLayout.Padding = UDim.new(0, 2)
consoleLayout.FillDirection = Enum.FillDirection.Vertical
consoleLayout.SortOrder = Enum.SortOrder.LayoutOrder
consoleLayout.Parent = console

--===== ANNOUNCEMENT OVERLAY =====--
local overlay = Instance.new("Frame")
overlay.Name = "AnnouncementOverlay"
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.Position = UDim2.new(0, 0, 0, 0)
overlay.AnchorPoint = Vector2.new(0, 0)
overlay.BackgroundColor3 = Color3.fromRGB(0,0,0)
overlay.BackgroundTransparency = 0.3
overlay.Visible = false
overlay.ZIndex = 10
overlay.Parent = screen

local overlayCorner = Instance.new("UICorner")
overlayCorner.CornerRadius = UDim.new(0, 8)
overlayCorner.Parent = overlay

local fromLabel = Instance.new("TextLabel")
fromLabel.Name = "FromLabel"
fromLabel.BackgroundTransparency = 1
fromLabel.Size = UDim2.new(1, -200, 0, 40)
fromLabel.Position = UDim2.new(0.5, 0, 0, 40)
fromLabel.AnchorPoint = Vector2.new(0.5, 0)
fromLabel.Font = Enum.Font.GothamBold
fromLabel.TextSize = 28
fromLabel.TextXAlignment = Enum.TextXAlignment.Center
fromLabel.TextColor3 = Color3.fromRGB(255,255,255)
fromLabel.ZIndex = 11
fromLabel.Parent = overlay

local msgLabel = Instance.new("TextLabel")
msgLabel.Name = "MsgLabel"
msgLabel.BackgroundTransparency = 1
msgLabel.Size = UDim2.new(1, -200, 0, 200)
msgLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
msgLabel.AnchorPoint = Vector2.new(0.5, 0.5)
msgLabel.Font = Enum.Font.Gotham
msgLabel.TextSize = 26
msgLabel.TextXAlignment = Enum.TextXAlignment.Center
msgLabel.TextYAlignment = Enum.TextYAlignment.Center
msgLabel.TextWrapped = true
msgLabel.TextColor3 = Color3.fromRGB(235,235,235)
msgLabel.ZIndex = 11
msgLabel.Parent = overlay

local function showAnnouncement(fromText, bodyText, opts)
	fromLabel.Text = tostring(fromText)
	msgLabel.Text = tostring(bodyText)
	-- apply optional styling
	if typeof(opts) == "table" then
		if opts.color and typeof(opts.color) == "Color3" then
			msgLabel.TextColor3 = opts.color
		else
			msgLabel.TextColor3 = Color3.fromRGB(235,235,235)
		end
		if opts.font and typeof(opts.font) == "string" then
			local f = Enum.Font[opts.font] or Enum.Font.Gotham
			msgLabel.Font = f
		else
			msgLabel.Font = Enum.Font.Gotham
		end
	else
		msgLabel.TextColor3 = Color3.fromRGB(235,235,235)
		msgLabel.Font = Enum.Font.Gotham
	end
	overlay.Visible = true
	overlay.BackgroundTransparency = 1
	-- fade in
	TweenService:Create(overlay, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0.3}):Play()
	-- auto-hide after a few seconds with fade out
	task.delay(4.5, function()
		if overlay.Visible then
			local tween = TweenService:Create(overlay, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {BackgroundTransparency = 1})
			tween:Play()
			tween.Completed:Wait()
			overlay.Visible = false
		end
	end)
end

-- Small announce helper hint
local announceHint = Instance.new("TextLabel")
announceHint.Name = "AnnounceHint"
announceHint.BackgroundTransparency = 1
announceHint.Size = UDim2.new(1, -10, 0, 20)
announceHint.Position = UDim2.new(0, 5, 0, 32)
announceHint.TextXAlignment = Enum.TextXAlignment.Left
announceHint.TextYAlignment = Enum.TextYAlignment.Center
announceHint.Font = Enum.Font.Code
announceHint.TextSize = 14
announceHint.TextColor3 = Color3.fromRGB(200,200,200)
announceHint.Text = "Tip: /announce [color=#FF0000|red] [font=Gotham] Your message"
announceHint.Visible = false
announceHint.ZIndex = 4
announceHint.Parent = screen

--===== ARG HELP POPOVER =====--
local argHelp = Instance.new("Frame")
argHelp.Name = "ArgHelp"
argHelp.BackgroundColor3 = Color3.fromRGB(25,25,25)
argHelp.BackgroundTransparency = 0.1
argHelp.Size = UDim2.new(0, 360, 0, 64)
argHelp.Position = UDim2.new(0, 5, 0, 50)
argHelp.Visible = false
argHelp.ZIndex = 6
argHelp.Parent = screen

local argCorner = Instance.new("UICorner")
argCorner.CornerRadius = UDim.new(0, 6)
argCorner.Parent = argHelp

local argTitle = Instance.new("TextLabel")
argTitle.BackgroundTransparency = 1
argTitle.Position = UDim2.new(0, 10, 0, 6)
argTitle.Size = UDim2.new(1, -20, 0, 18)
argTitle.Font = Enum.Font.GothamBold
argTitle.TextSize = 16
argTitle.TextColor3 = Color3.fromRGB(255,255,255)
argTitle.TextXAlignment = Enum.TextXAlignment.Left
argTitle.ZIndex = 7
argTitle.Parent = argHelp

local argSubtitle = Instance.new("TextLabel")
argSubtitle.BackgroundTransparency = 1
argSubtitle.Position = UDim2.new(0, 10, 0, 24)
argSubtitle.Size = UDim2.new(1, -20, 0, 16)
argSubtitle.Font = Enum.Font.Code
argSubtitle.TextSize = 14
argSubtitle.TextColor3 = Color3.fromRGB(200,200,200)
argSubtitle.TextXAlignment = Enum.TextXAlignment.Left
argSubtitle.ZIndex = 7
argSubtitle.Parent = argHelp

local argHint = Instance.new("TextLabel")
argHint.BackgroundTransparency = 1
argHint.Position = UDim2.new(0, 10, 0, 42)
argHint.Size = UDim2.new(1, -20, 0, 16)
argHint.Font = Enum.Font.Code
argHint.TextSize = 13
argHint.TextColor3 = Color3.fromRGB(180,180,180)
argHint.TextXAlignment = Enum.TextXAlignment.Left
argHint.TextTruncate = Enum.TextTruncate.AtEnd
argHint.ZIndex = 7
argHint.Text = ""
argHint.Parent = argHelp

local argExample = Instance.new("TextLabel")
argExample.BackgroundTransparency = 1
argExample.Position = UDim2.new(0, 10, 0, 58)
argExample.Size = UDim2.new(1, -20, 0, 16)
argExample.Font = Enum.Font.Code
argExample.TextSize = 13
argExample.TextColor3 = Color3.fromRGB(160,160,160)
argExample.TextXAlignment = Enum.TextXAlignment.Left
argExample.TextTruncate = Enum.TextTruncate.AtEnd
argExample.ZIndex = 7
argExample.Text = ""
argExample.Parent = argHelp

local function resizeArgHelp()
	local h = 44
	if argHint.Text ~= "" then h = h + 16 end
	if argExample.Text ~= "" then h = h + 16 end
	argHelp.Size = UDim2.new(0, 360, 0, h)
end

local pendingSuggestReq = 0
local pendingArgHelpReq = 0
local suggestionButtons = {}
local selectedIndex = nil
local function highlightSelection()
	for i, btn in ipairs(suggestionButtons) do
		if i == selectedIndex then
			btn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
		else
			btn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
		end
	end
end
local function renderSuggestions(query)
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextButton") or child:IsA("TextLabel") then child:Destroy() end
	end
	-- show loading indicator immediately to avoid blank state while waiting
	do
		local loading = Instance.new("TextLabel")
		loading.Size = UDim2.new(1, -8, 0, 24)
		loading.BackgroundTransparency = 1
		loading.TextColor3 = Color3.fromRGB(180,180,180)
		loading.TextXAlignment = Enum.TextXAlignment.Left
		loading.ZIndex = 6
		loading.Text = "Searching..."
		loading.Parent = list
		list.Visible = true
	end
	local thisRequest = tick()
	pendingSuggestReq = thisRequest
	-- throttle slight delay to batch rapid typing
	task.delay(0.08, function()
		if pendingSuggestReq ~= thisRequest then return end
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then child:Destroy() end
		end
		local txt = tostring(query or "")
		local results = {}
		local ok, out = pcall(function()
			return autocompleteFn:InvokeServer(txt)
		end)
		if ok and typeof(out) == "table" then results = out end
		local any = false
		suggestionButtons = {}
		selectedIndex = nil
		-- derive fragments: command fragment (after optional '/') and last arg fragment
		local trimmed = (txt:gsub("^%s+", ""))
		local firstSpace = string.find(trimmed, " ")
		local cmdPart = firstSpace and string.sub(trimmed, 1, firstSpace - 1) or trimmed
		local cmdFragment = cmdPart
		if string.sub(cmdFragment, 1, 1) == "/" then
			cmdFragment = string.sub(cmdFragment, 2)
		end
		cmdFragment = string.lower(cmdFragment or "")
		local argFragment = ""
		do
			local lastToken = trimmed:match("([^%s]+)$")
			-- if the text ends with a space, we're starting a new arg; keep empty to show all arg suggestions
			if lastToken then
				argFragment = string.lower(lastToken)
			else
				argFragment = ""
			end
		end
		local stageIsCommand = (firstSpace == nil)
		local matches = {}
		for _, s in ipairs(results) do
			local isTable = (typeof(s) == "table")
			local rawVal = isTable and s.value or s
			local val = tostring(rawVal or "")
			local kind = isTable and s.kind or nil
			local isCmd = (kind == "command") or (kind == nil and stageIsCommand)
			local needle = isCmd and cmdFragment or argFragment
			needle = needle or ""
			if needle == "" or string.find(string.lower(val), string.lower(needle), 1, true) ~= nil then
				table.insert(matches, s)
			end
		end
		if #matches == 0 and #results > 0 then
			for _, s in ipairs(results) do table.insert(matches, s) end
		end
		if #matches == 0 then
			local lab = Instance.new("TextLabel")
			lab.Size = UDim2.new(1, -8, 0, 24)
			lab.BackgroundTransparency = 1
			lab.TextColor3 = Color3.fromRGB(180,180,180)
			lab.TextXAlignment = Enum.TextXAlignment.Left
			lab.ZIndex = 6
			lab.Text = "No matches"
			lab.Parent = list
			list.Visible = true
		else
			for _, s in ipairs(matches) do
				any = true
				local btn = Instance.new("TextButton")
				btn.Size = UDim2.new(1, -8, 0, 28)
				btn.BackgroundColor3 = Color3.fromRGB(35,35,35)
				btn.BackgroundTransparency = 0
				btn.BorderSizePixel = 0
				btn.TextColor3 = Color3.new(1,1,1)
				btn.TextXAlignment = Enum.TextXAlignment.Left
				btn.ZIndex = 6
				btn.AutoButtonColor = true
				btn.RichText = true
				local label = s.value
				if s.hint and s.hint ~= "" then
					label = tostring(s.value) .. "  -  " .. tostring(s.hint)
				end
				local hintLower = string.lower(tostring(s.hint or ""))
				local isPlayer = (s.kind ~= "command") and (hintLower == "player")
				if isPlayer then
					btn.Text = tostring(s.value) .. "  -  [player]"
				else
					btn.Text = label
				end
				btn.Parent = list
				local function applySelection()
					list.Visible = false
					local isTable = (typeof(s) == "table")
					local val = tostring((isTable and s.value) or s or "")
					local kind = isTable and s.kind or nil
					local isCmd = (kind == "command") or (kind == nil and stageIsCommand)
					if isCmd then
						setBoxTextReplaceCommand(val)
					else
						setBoxTextReplaceLastArg(val)
					end
				end
				btn.Activated:Connect(applySelection)
				btn.MouseButton1Click:Connect(applySelection)
				-- subtle hover highlight
				btn.MouseEnter:Connect(function()
					if btn ~= suggestionButtons[selectedIndex or 0] then
						btn.BackgroundColor3 = Color3.fromRGB(45,45,45)
					end
					if isPlayer then
						btn.Text = string.format("<u>%s</u>", tostring(s.value) .. "  -  [player]")
					end
				end)
				btn.MouseLeave:Connect(function()
					if btn ~= suggestionButtons[selectedIndex or 0] then
						btn.BackgroundColor3 = Color3.fromRGB(35,35,35)
					end
					if isPlayer then
						btn.Text = tostring(s.value) .. "  -  [player]"
					end
				end)
				table.insert(suggestionButtons, btn)
			end
			list.Visible = any
		end
		-- no default selection; user can use arrow keys to select
		selectedIndex = nil
	end)
end

box:GetPropertyChangedSignal("Text"):Connect(function()
	if not box.Visible then return end
	renderSuggestions(box.Text)
	-- disable inline announce tip; tips are shown in Arg Help only
	announceHint.Visible = false
	-- fetch arg help metadata
	local thisRequest = tick()
	pendingArgHelpReq = thisRequest
	task.delay(0.08, function()
		if pendingArgHelpReq ~= thisRequest then return end
		local ok, info = pcall(function()
			return argHelpFn:InvokeServer(box.Text)
		end)
		if ok and type(info) == "table" then
			if info.arg then
				local argDef = info.arg
				local name = tostring(argDef.name or ("arg "..tostring(info.argIndex)))
				local typ = tostring(argDef.type or "string")
				local req = argDef.optional and "optional" or "required"
				argTitle.Text = "Argument: " .. name
				argSubtitle.Text = typ .. " • " .. req
				argHint.Text = tostring(info.hint or "")
				argExample.Text = tostring(info.example or "")
				resizeArgHelp()
				list.Position = UDim2.new(0, 5, 0, 50 + argHelp.Size.Y.Offset + 4)
				argHelp.Visible = true
			else
				-- command has no more args; show minimal help
				argTitle.Text = "Command: " .. tostring(info.command or "")
				argSubtitle.Text = tostring(info.format or "No arguments")
				argHint.Text = tostring(info.hint or "")
				argExample.Text = tostring(info.example or "")
				resizeArgHelp()
				list.Position = UDim2.new(0, 5, 0, 50 + argHelp.Size.Y.Offset + 4)
				argHelp.Visible = true
			end
		else
			argHelp.Visible = false
			list.Position = UDim2.new(0, 5, 0, 50)
		end
	end)
end)

box.Focused:Connect(function()
	renderSuggestions(box.Text)
end)

box.FocusLost:Connect(function(enter)
	-- Defer hiding to allow suggestion click handlers to run first
	task.defer(function()
		list.Visible = false
	end)
end)

local isOpen = false

-- command history
local history = {}
local historyIndex = nil

-- Keyboard handling: toggle panel, navigate suggestions, recall history
UIS.InputBegan:Connect(function(input, gp)
	if gp then return end

	if input.KeyCode == Enum.KeyCode.F2 then
		isOpen = not isOpen
		box.Visible = isOpen
		if isOpen then
			box:CaptureFocus()
		else
			box:ReleaseFocus()
			-- hide console and suggestions on close
			console.Visible = false
			console.CanvasSize = UDim2.new(0,0,0,0)
			console.Size = UDim2.new(1, -10, 0, 0)
			list.Visible = false
			list.Position = UDim2.new(0, 5, 0, 50)
			announceHint.Visible = false
			argHelp.Visible = false
		end
	elseif box.Visible and box:IsFocused() then
		-- keyboard navigation for suggestions or history
		if input.KeyCode == Enum.KeyCode.Down then
			if list.Visible and #suggestionButtons > 0 then
				selectedIndex = math.clamp((selectedIndex or 1) + 1, 1, #suggestionButtons)
				highlightSelection()
			else
				-- history forward
				if historyIndex ~= nil then
					historyIndex = math.min(#history, historyIndex + 1)
					box.Text = history[historyIndex] or ""
					box.CursorPosition = #box.Text + 1
				end
			end
		elseif input.KeyCode == Enum.KeyCode.Up then
			if list.Visible and #suggestionButtons > 0 then
				selectedIndex = math.clamp((selectedIndex or 1) - 1, 1, #suggestionButtons)
				highlightSelection()
			else
				-- history backward
				if #history > 0 then
					if historyIndex == nil then historyIndex = #history end
					historyIndex = math.max(1, historyIndex - 1)
					box.Text = history[historyIndex]
					box.CursorPosition = #box.Text + 1
				end
			end
		elseif input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
			if list.Visible and #suggestionButtons > 0 and selectedIndex ~= nil then
				local btn = suggestionButtons[selectedIndex]
				btn:Activate()
			end
		elseif input.KeyCode == Enum.KeyCode.Escape then
			list.Visible = false
		end
	end
end)

-- Send to server on Enter; record in history
box.FocusLost:Connect(function(enter)
	if enter and box.Text ~= "" then
		local out = box.Text
		-- do not echo normal commands to console; console is reserved for errors/warnings
		event:FireServer(out)
		box.Text = ""
		-- update history
		if out ~= "" then
			if history[#history] ~= out then
				table.insert(history, out)
			end
			historyIndex = nil
		end
	end
end)

--===== ADMIN GATING =====--

local isAdmin = false
pcall(function()
	isAdmin = statusFn:InvokeServer() == true
end)
box.Visible = false
screen.Enabled = isAdmin

--===== MESSAGE HANDLERS =====--

local function safeSystemMessage(text)
	local msg = tostring(text)
	local lower = string.lower(msg)
	local kind = "info"
	if string.find(lower, "error", 1, true) or string.find(lower, "unknown command", 1, true) or string.find(lower, "not authorized", 1, true) or string.find(lower, "insufficient", 1, true) then
		kind = "error"
	elseif string.find(lower, "warn", 1, true) or string.find(lower, "slow down", 1, true) then
		kind = "warn"
	end
	-- Do not show errors in console; only info/warn
	if kind ~= "error" then
		pushConsole(msg, kind)
	end
end

systemMsgEvent.OnClientEvent:Connect(function(msg)
	-- system messages are mostly for errors/warnings/info; only errors/warnings go to console now
	safeSystemMessage(msg)
end)

broadcastEvent.OnClientEvent:Connect(function(payload)
	-- structured payloads expected for announcements
	if typeof(payload) == "table" and payload.type == "announce" then
		showAnnouncement(payload.from or "Announcement", payload.text or "", { color = payload.color, font = payload.font })
	end
end)
