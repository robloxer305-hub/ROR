-- FORCE-OVERRIDE COMMAND PROMPT LOADING SCREEN

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-------------------------------------------------
-- NO CORE GUI INTERFERENCE
-------------------------------------------------
-- Removed CoreGUI override to avoid conflicts

-------------------------------------------------
-- UI CREATION (TOP PRIORITY)
-------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "FORCED_LOADING_GUI"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999999 -- beats ALL menus
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.Parent = playerGui

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bg.ZIndex = 999
bg.Parent = gui


local terminal = Instance.new("TextLabel")
terminal.Size = UDim2.new(1, -20, 1, -80)
terminal.Position = UDim2.new(0, 10, 0, 10)
terminal.BackgroundTransparency = 1
terminal.TextXAlignment = Enum.TextXAlignment.Left
terminal.TextYAlignment = Enum.TextYAlignment.Top
terminal.TextWrapped = true
terminal.TextSize = 18
terminal.Font = Enum.Font.Code
terminal.TextColor3 = Color3.fromRGB(0, 255, 0)
terminal.Text = ""
terminal.ZIndex = 1000
terminal.Parent = bg

-- Skip button
local skipButton = Instance.new("TextButton")
skipButton.Size = UDim2.new(0, 200, 0, 50)
skipButton.Position = UDim2.new(0.5, -100, 1, -60)
skipButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
skipButton.BorderColor3 = Color3.fromRGB(0, 255, 0)
skipButton.BorderSizePixel = 2
skipButton.TextColor3 = Color3.fromRGB(0, 255, 0)
skipButton.Font = Enum.Font.Code
skipButton.TextSize = 16
skipButton.Text = "[PRESS TO SKIP]"
skipButton.ZIndex = 1001
skipButton.Parent = bg

-------------------------------------------------
-- TERMINAL OUTPUT SYSTEM
-------------------------------------------------
local MAX_LINES = 40
local buffer = {}
local skipRequested = false

-- Define log function FIRST before using it
local function log(text)
	buffer[#buffer + 1] = text
	if #buffer > MAX_LINES then
		table.remove(buffer, 1)
	end
	terminal.Text = table.concat(buffer, "\n")
end

-- Skip button handler
skipButton.MouseButton1Click:Connect(function()
	skipRequested = true
	log("")
	log("[SKIP REQUESTED]")
	log("Aborting preload...")
end)

-------------------------------------------------
-- BOOT SEQUENCE
-------------------------------------------------
log("ROBLOX CLIENT BOOTLOADER")
log("Override mode: ENABLED")
log("UI lock: ACTIVE")
task.wait(0.2)

log("Scanning game assets...")
task.wait(0.15)

-------------------------------------------------
-- ASSET COLLECTION (ALL ASSETS)
-------------------------------------------------
local assets = {}
local BATCH_SIZE = 500 -- Load 500 assets at once for maximum speed

for _, obj in ipairs(game:GetDescendants()) do
	if obj:IsA("Decal")
		or obj:IsA("Texture")
		or obj:IsA("MeshPart")
		or obj:IsA("Sound")
		or obj:IsA("Animation")
		or obj:IsA("ImageLabel")
		or obj:IsA("ImageButton") then
		table.insert(assets, obj)
	end
end

log("Assets detected: "..#assets)
log("Loading in batches of "..BATCH_SIZE.." for maximum speed")
log("Preloading...")
log("")

-------------------------------------------------
-- PRELOAD LOOP (SUPER FAST BATCH LOADING)
-------------------------------------------------
local startTime = tick()
local i = 1

while i <= #assets do
	if skipRequested then break end

	-- Create batch
	local batch = {}
	local batchStart = i
	for b = 1, BATCH_SIZE do
		if i > #assets then break end
		table.insert(batch, assets[i])
		i = i + 1
	end

	-- Load entire batch at once
	pcall(function()
		ContentProvider:PreloadAsync(batch)
	end)

	-- Log the batch
	local percent = math.floor(((i - 1) / #assets) * 100)
	local assetNames = {}
	for idx = batchStart, math.min(i - 1, #assets) do
		if #assetNames < 3 then -- Show first 3 asset names
			table.insert(assetNames, assets[idx].Name)
		end
	end

	log(string.format(
		"[ OK ] %03d%% | Loaded batch: %d-%d/%d | %s...",
		percent,
		batchStart,
		math.min(i - 1, #assets),
		#assets,
		table.concat(assetNames, ", ")
		))
end

-------------------------------------------------
-- FINISH
-------------------------------------------------
log("")
if skipRequested then
	log("Loading skipped by user")
else
	log("Integrity check: PASSED")
end
log("Unlocking UI...")
task.wait(0.3)

-------------------------------------------------
-- BINARY MATRIX TRANSITION EFFECT
-------------------------------------------------
log("")
log("[INITIALIZING MATRIX PROTOCOL]")
task.wait(0.2)

-- Transform skip button to continue button
skipButton.Text = "[PRESS TO CONTINUE]"
skipButton.BackgroundColor3 = Color3.fromRGB(0, 40, 0)
skipButton.BorderColor3 = Color3.fromRGB(0, 255, 0)
local continuePressed = false

-- Clear terminal for effect
terminal.Text = ""

-- Create binary rain effect
local binaryContainer = Instance.new("Frame")
binaryContainer.Size = UDim2.fromScale(1, 1)
binaryContainer.BackgroundTransparency = 1
binaryContainer.ZIndex = 1000
binaryContainer.Parent = bg

local binaryLabels = {}
local COLUMNS = 40 -- More columns for denser effect
local columnWidth = 1 / COLUMNS

-- Create columns of falling binary with varying speeds
for col = 1, COLUMNS do
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(columnWidth, 0, 2, 0) -- Taller to show falling effect
	label.Position = UDim2.new((col - 1) * columnWidth, 0, -1, 0) -- Start above screen
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.TextWrapped = true
	label.TextSize = 14
	label.Font = Enum.Font.Code
	label.TextColor3 = Color3.fromRGB(0, 255, 0)
	label.Text = ""
	label.ZIndex = 1001
	label.ClipsDescendants = false
	label.Parent = binaryContainer

	-- Store with random speed for each column
	table.insert(binaryLabels, {
		label = label,
		speed = math.random(15, 40) / 100, -- Varying fall speeds
		offset = math.random(0, 100) / 100, -- Random starting offset
		length = math.random(15, 35) -- Length of binary trail
	})
end

-- Generate initial binary strings
for _, data in ipairs(binaryLabels) do
	local binaryString = ""
	for i = 1, data.length do
		binaryString = binaryString .. math.random(0, 1) .. "\n"
	end
	data.label.Text = binaryString
end

-- Animate binary rain with falling effect
local rainDuration = 3
local startRain = tick()

while tick() - startRain < rainDuration do
	for _, data in ipairs(binaryLabels) do
		-- Update position to create falling effect
		local elapsed = tick() - startRain
		local yPos = ((elapsed * data.speed + data.offset) % 2) - 1
		data.label.Position = UDim2.new((binaryLabels[_] == data and (_ - 1) or 0) * columnWidth, 0, yPos, 0)

		-- Randomly update some characters for flickering effect
		if math.random() > 0.7 then
			local binaryString = ""
			for i = 1, data.length do
				binaryString = binaryString .. math.random(0, 1) .. "\n"
			end
			data.label.Text = binaryString
		end

		-- Add gradient effect - brighter at top
		local brightness = math.floor(155 + (1 - math.abs(yPos)) * 100)
		data.label.TextColor3 = Color3.fromRGB(0, math.clamp(brightness, 100, 255), 0)
	end
	task.wait(0.03) -- Smooth animation
end

-- Flash effect - rapid binary flicker with full screen coverage
for flash = 1, 10 do
	for _, data in ipairs(binaryLabels) do
		local binaryString = ""
		for i = 1, data.length do
			binaryString = binaryString .. math.random(0, 1) .. "\n"
		end
		data.label.Text = binaryString

		-- Intensify colors during flash
		if flash % 2 == 0 then
			data.label.TextColor3 = Color3.fromRGB(0, 255, 100)
		else
			data.label.TextColor3 = Color3.fromRGB(0, 200, 0)
		end
	end

	-- Alternate background flash
	if flash % 2 == 0 then
		bg.BackgroundColor3 = Color3.fromRGB(0, 20, 0)
	else
		bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	end

	task.wait(0.08)
end

-- "ACCESS GRANTED" message with glitch effect
local accessLabel = Instance.new("TextLabel")
accessLabel.Size = UDim2.fromScale(1, 0.2)
accessLabel.Position = UDim2.fromScale(0, 0.4)
accessLabel.BackgroundTransparency = 1
accessLabel.TextSize = 48
accessLabel.Font = Enum.Font.Code
accessLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
accessLabel.Text = "ACCESS GRANTED"
accessLabel.ZIndex = 1002
accessLabel.Parent = bg

-- Glitch the access message
for glitch = 1, 6 do
	accessLabel.Position = UDim2.fromScale(math.random(-10, 10) / 200, 0.4 + math.random(-5, 5) / 100)
	accessLabel.TextColor3 = Color3.fromRGB(math.random(0, 255), 255, math.random(0, 255))
	task.wait(0.05)
end

accessLabel.Position = UDim2.fromScale(0, 0.4)
accessLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
task.wait(0.3)

-- Make continue button pulse and wait for player
skipButton.Text = ">>> PRESS TO ENTER GAME <<<"
skipButton.TextSize = 18

-- Pulsing animation
local pulseConnection
pulseConnection = RunService.RenderStepped:Connect(function()
	local pulse = (math.sin(tick() * 5) + 1) / 2 -- Oscillates between 0 and 1
	local brightness = math.floor(155 + (pulse * 100)) -- 155 to 255
	skipButton.BackgroundColor3 = Color3.fromRGB(0, brightness / 6, 0)
	skipButton.TextColor3 = Color3.fromRGB(0, brightness, 0)
end)

-- INFINITE BINARY RAIN - Continues forever while waiting
local rainConnection
rainConnection = RunService.RenderStepped:Connect(function()
	local currentTime = tick()

	for _, data in ipairs(binaryLabels) do
		-- Update position to create continuous falling effect
		local yPos = ((currentTime * data.speed + data.offset) % 2) - 1
		data.label.Position = UDim2.new((binaryLabels[_] == data and (_ - 1) or 0) * columnWidth, 0, yPos, 0)

		-- Randomly update some characters for flickering effect
		if math.random() > 0.85 then
			local binaryString = ""
			for i = 1, data.length do
				binaryString = binaryString .. math.random(0, 1) .. "\n"
			end
			data.label.Text = binaryString
		end

		-- Add gradient effect - brighter at top
		local brightness = math.floor(155 + (1 - math.abs(yPos)) * 100)
		data.label.TextColor3 = Color3.fromRGB(0, math.clamp(brightness, 100, 255), 0)
	end
end)

-- Update button handler for continue
skipButton.MouseButton1Click:Connect(function()
	continuePressed = true
end)

-- Wait for player to press continue
while not continuePressed do
	task.wait(0.1)
end

-- Stop all animations
if pulseConnection then
	pulseConnection:Disconnect()
end
if rainConnection then
	rainConnection:Disconnect()
end

skipButton.Visible = false

-- Smooth transition: Slow down the rain before stopping
local slowdownSteps = 20
for step = 1, slowdownSteps do
	local slowFactor = 1 - (step / slowdownSteps) -- Goes from 1 to 0
	local currentTime = tick()

	for _, data in ipairs(binaryLabels) do
		-- Gradually slow down the falling effect
		local yPos = ((currentTime * data.speed * slowFactor + data.offset) % 2) - 1
		data.label.Position = UDim2.new((binaryLabels[_] == data and (_ - 1) or 0) * columnWidth, 0, yPos, 0)

		-- Less frequent character updates as it slows
		if math.random() > (0.85 + step / 100) then
			local binaryString = ""
			for i = 1, data.length do
				binaryString = binaryString .. math.random(0, 1) .. "\n"
			end
			data.label.Text = binaryString
		end

		-- Maintain gradient effect
		local brightness = math.floor(155 + (1 - math.abs(yPos)) * 100)
		data.label.TextColor3 = Color3.fromRGB(0, math.clamp(brightness, 100, 255), 0)
	end

	task.wait(0.03)
end

-- Final fade out with green flash
local fadeSteps = 20 -- More steps for smoother fade
for step = 1, fadeSteps do
	local alpha = step / fadeSteps
	bg.BackgroundTransparency = alpha

	for _, data in ipairs(binaryLabels) do
		data.label.TextTransparency = alpha
	end

	accessLabel.TextTransparency = alpha

	-- Green flash intensity with smooth curve
	local greenIntensity = math.floor(255 * (1 - alpha) * (1 - alpha)) -- Quadratic easing
	bg.BackgroundColor3 = Color3.fromRGB(0, greenIntensity / 3, 0)

	task.wait(0.04) -- Slightly slower for smoother feel
end

-------------------------------------------------
-- CLEANUP
-------------------------------------------------
-- CoreGUI left untouched
gui:Destroy()
