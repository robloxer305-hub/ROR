--[[ 
Fixed Menu Script
Original by coolcapidog
Respawn-safe rewrite
]]

------------------------------------ Settings
local SettingsEnabled = true
local CreditsEnabled = true
local DayClockTime = 14
local NightClockTime = 18
------------------------------------ Settings

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local MenuCam = workspace:WaitForChild("MenuCam", 60)

if not MenuCam then
	warn("MenuCam not found. Menu aborted.")
	return
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end

------------------------------------------------
-- STATE
------------------------------------------------
local hasStartedGame = false
local Process = false
local isShopOpen = false
local isStyleOpen = false

------------------------------------------------
-- CAMERA / BLUR
------------------------------------------------
MenuCam.Transparency = 1

local BlurEffect = Instance.new("BlurEffect")
BlurEffect.Size = 0
BlurEffect.Parent = Lighting

------------------------------------------------
-- GUI REFERENCES
------------------------------------------------
local MenuGui = script.Parent
local BlackFrame = MenuGui:WaitForChild("Black")

------------------------------------------------
-- TWEENS
------------------------------------------------
local Black = TweenService:Create(
	BlackFrame,
	TweenInfo.new(2, Enum.EasingStyle.Linear),
	{Transparency = 0}
)

local UnBlack = TweenService:Create(
	BlackFrame,
	TweenInfo.new(2, Enum.EasingStyle.Linear),
	{Transparency = 1}
)

local Blur = TweenService:Create(
	BlurEffect,
	TweenInfo.new(2, Enum.EasingStyle.Linear),
	{Size = 20}
)

local UnBlur = TweenService:Create(
	BlurEffect,
	TweenInfo.new(1, Enum.EasingStyle.Linear),
	{Size = 0}
)

------------------------------------------------
-- GUI VISIBILITY HANDLING
------------------------------------------------
-- List of names of ScreenGuis to IGNORE (force them to stay hidden/visible? No, just skip them)
-- e.g. "LoadingScreen"
local IgnoreGuiList = {}

local function toggleOtherGuis(visible)
	local playerGui = Player:FindFirstChild("PlayerGui")
	if not playerGui then return end

	for _, gui in pairs(playerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui ~= MenuGui then
			-- Check ignore list
			local isIgnored = false
			for _, ignoredName in pairs(IgnoreGuiList) do
				if gui.Name == ignoredName then
					isIgnored = true
					break
				end
			end

			if not isIgnored then
				gui.Enabled = visible
			end
		end
	end
end

------------------------------------------------
-- INITIAL MENU SETUP (FIRST SPAWN ONLY)
------------------------------------------------
local function setupMenu()
	-- Reset State for Respawn
	hasStartedGame = false
	Process = false
	isShopOpen = false
	isStyleOpen = false

	-- Reset Visuals
	BlackFrame.Transparency = 1
	BlurEffect.Size = 0 -- Default no blur until sub-menu opens

	-- Reset Camera & GUI
	Camera.CameraType = Enum.CameraType.Scriptable
	Camera.CFrame = MenuCam.CFrame
	MenuGui.Enabled = true

	-- Ensure sub-menus are closed visually
	MenuGui.ShopFrame.Position = UDim2.new(0.25,0,-0.9,0)
	MenuGui.StyleFrame.Position = UDim2.new(0.25,0,-0.9,0)

	-- HIDE other GUIs when menu is active
	toggleOtherGuis(false)
end

setupMenu()

------------------------------------------------
-- SETTINGS VISIBILITY
------------------------------------------------
if not SettingsEnabled then
	MenuGui.ShopButton.Visible = false
end

if not CreditsEnabled then
	MenuGui.StyleButton.Visible = false
end

------------------------------------------------
-- MUSIC
------------------------------------------------
MenuGui.GameMusic.Playing = true

------------------------------------------------
-- SHOP BUTTON
------------------------------------------------
MenuGui.ShopButton.MouseButton1Click:Connect(function()
	if Process then return end
	Process = true

	if not isShopOpen then
		MenuGui.ShopFrame:TweenPosition(UDim2.new(0.25,0,0.1,0),"Out","Quad",1)
		Blur:Play()
		isShopOpen = true
	else
		MenuGui.ShopFrame:TweenPosition(UDim2.new(0.25,0,-0.9,0),"Out","Quad",1)
		UnBlur:Play()
		isShopOpen = false
	end

	task.wait(1)
	Process = false
end)

------------------------------------------------
-- STYLE BUTTON
------------------------------------------------
MenuGui.StyleButton.MouseButton1Click:Connect(function()
	if Process then return end
	Process = true

	if not isStyleOpen then
		MenuGui.StyleFrame:TweenPosition(UDim2.new(0.25,0,0.1,0),"Out","Quad",1)
		Blur:Play()
		isStyleOpen = true
	else
		MenuGui.StyleFrame:TweenPosition(UDim2.new(0.25,0,-0.9,0),"Out","Quad",1)
		UnBlur:Play()
		isStyleOpen = false
	end

	task.wait(1)
	Process = false
end)

------------------------------------------------
-- EXIT BUTTONS
------------------------------------------------
MenuGui.StyleFrame.ExitButton.MouseButton1Click:Connect(function()
	if Process then return end
	Process = true
	MenuGui.StyleFrame:TweenPosition(UDim2.new(0.25,0,-0.9,0),"Out","Quad",1)
	UnBlur:Play()
	isStyleOpen = false
	task.wait(1)
	Process = false
end)

MenuGui.ShopFrame.ExitButton.MouseButton1Click:Connect(function()
	if Process then return end
	Process = true
	MenuGui.ShopFrame:TweenPosition(UDim2.new(0.25,0,-0.9,0),"Out","Quad",1)
	UnBlur:Play()
	isShopOpen = false
	task.wait(1)
	Process = false
end)

------------------------------------------------
-- PLAY BUTTON (CRITICAL FIX)
------------------------------------------------
MenuGui.PlayButton.MouseButton1Click:Connect(function()
	if Process then return end
	Process = true

	hasStartedGame = true

	Black:Play()
	task.wait(3)

	Camera.CameraType = Enum.CameraType.Custom
	MenuGui.Enabled = false
	BlurEffect.Size = 0

	-- SHOW other GUIs (HUD, Health, etc) when game starts
	toggleOtherGuis(true)

	Process = false
end)

------------------------------------------------
-- RESPAWN HANDLING (FIXED)
------------------------------------------------
Player.CharacterAdded:Connect(function()
	-- Always setup menu on respawn
	setupMenu()
end)
