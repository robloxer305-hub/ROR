--[[
Fixed Menu Script
Original by coolcapidog
Respawn-safe rewrite + MainmenuFrame fully hidden on sub-menus
+ Music stops when game starts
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
-- GUI REFERENCES
------------------------------------------------
local MenuGui = script.Parent
local BlackFrame = MenuGui:WaitForChild("Black")
local MainmenuFrame = MenuGui:WaitForChild("MainmenuFrame") 
local ButtonsContainer = MainmenuFrame:WaitForChild("Frame") 
local GameMusic = MenuGui:FindFirstChild("GameMusic") -- Reference to Music

------------------------------------------------
-- CAMERA / BLUR
------------------------------------------------
MenuCam.Transparency = 1

local function rebindCameraToCharacter()
	local character = Player.Character or Player.CharacterAdded:Wait()
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
	if not humanoid then
		warn("Failed to rebind camera: Humanoid missing")
		return
	end
	Camera.CameraType = Enum.CameraType.Custom
	Camera.CameraSubject = humanoid
end

local BlurEffect = Lighting:FindFirstChild("SettingsBlur")
if not BlurEffect then
	BlurEffect = Instance.new("BlurEffect")
	BlurEffect.Name = "SettingsBlur"
	BlurEffect.Size = 0
	BlurEffect.Enabled = true
	BlurEffect.Parent = Lighting
else
	BlurEffect.Enabled = true
end

------------------------------------------------
-- TWEENS
------------------------------------------------
local Black = TweenService:Create(BlackFrame, TweenInfo.new(2, Enum.EasingStyle.Linear), {Transparency = 0})
local UnBlack = TweenService:Create(BlackFrame, TweenInfo.new(2, Enum.EasingStyle.Linear), {Transparency = 1})

local openBlurInfo = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local closeBlurInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

------------------------------------------------
-- GUI VISIBILITY HANDLING
------------------------------------------------
local IgnoreGuiList = {
	"FORCED_LOADING_GUI"
}


local function toggleOtherGuis(visible)
	local playerGui = Player:FindFirstChild("PlayerGui")
	if not playerGui then return end
	for _, gui in pairs(playerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui ~= MenuGui then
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

Player.PlayerGui.ChildAdded:Connect(function(child)
	if not hasStartedGame and child:IsA("ScreenGui") and child ~= MenuGui then
		task.wait()
		child.Enabled = false
	end
end)

local function toggleMenuButtons(visible)
	if ButtonsContainer:FindFirstChild("PlayButton") then
		ButtonsContainer.PlayButton.Visible = visible
	end
	if ButtonsContainer:FindFirstChild("ShopButton") then
		ButtonsContainer.ShopButton.Visible = visible and SettingsEnabled
	end
	if ButtonsContainer:FindFirstChild("StyleButton") then
		ButtonsContainer.StyleButton.Visible = visible and CreditsEnabled
	end

	local title = ButtonsContainer:FindFirstChild("Title") or ButtonsContainer:FindFirstChild("TitleLabel")
		or MenuGui:FindFirstChild("Title") or MenuGui:FindFirstChild("TitleLabel")
	if title then
		title.Visible = visible
	end
end

local function setMainMenuVisibility(visible)
	MainmenuFrame.Visible = visible
end

------------------------------------------------
-- INITIAL MENU SETUP
------------------------------------------------
local function setupMenu()
	Process = false
	isShopOpen = false
	isStyleOpen = false

	BlackFrame.Transparency = 1
	BlurEffect.Size = 0
	BlurEffect.Enabled = true
	MenuGui.Enabled = true

	-- MUSIC START LOGIC --
	if GameMusic and not GameMusic.Playing then
		GameMusic:Play()
	end
	-----------------------

	Camera.CameraType = Enum.CameraType.Scriptable
	Camera.CFrame = MenuCam.CFrame

	if MenuGui:FindFirstChild("ShopFrame") then
		MenuGui.ShopFrame.Position = UDim2.new(0.25, 0, -0.9, 0)
	end
	if MenuGui:FindFirstChild("StyleFrame") then
		MenuGui.StyleFrame.Position = UDim2.new(0.5, 0, -0.5, 0)
	end

	setMainMenuVisibility(true)     
	toggleMenuButtons(true)         
	toggleOtherGuis(false)

	for i = 1, 10 do
		task.wait(0.1)
		if hasStartedGame then break end
		toggleOtherGuis(false)
	end
end

setupMenu()

------------------------------------------------
-- SETTINGS VISIBILITY
------------------------------------------------
if not SettingsEnabled and ButtonsContainer:FindFirstChild("ShopButton") then
	ButtonsContainer.ShopButton.Visible = false
end
if not CreditsEnabled and ButtonsContainer:FindFirstChild("StyleButton") then
	ButtonsContainer.StyleButton.Visible = false
end

------------------------------------------------
-- BUTTON CONNECTIONS
------------------------------------------------
if ButtonsContainer:FindFirstChild("ShopButton") then
	ButtonsContainer.ShopButton.MouseButton1Click:Connect(function()
		if Process then return end
		Process = true
		if not isShopOpen then
			setMainMenuVisibility(false)
			toggleMenuButtons(false)
			MenuGui.ShopFrame:TweenPosition(UDim2.new(0.25, 0, 0.1, 0), "Out", "Quad", 1)
			TweenService:Create(BlurEffect, openBlurInfo, {Size = 18}):Play()
			isShopOpen = true
		else
			MenuGui.ShopFrame:TweenPosition(UDim2.new(0.25, 0, -0.9, 0), "Out", "Quad", 1)
			TweenService:Create(BlurEffect, closeBlurInfo, {Size = 0}):Play()
			setMainMenuVisibility(true)
			toggleMenuButtons(true)
			isShopOpen = false
		end
		task.wait(1)
		Process = false
	end)
end

if ButtonsContainer:FindFirstChild("StyleButton") then
	ButtonsContainer.StyleButton.MouseButton1Click:Connect(function()
		if Process then return end
		Process = true
		if not isStyleOpen then
			setMainMenuVisibility(false)
			toggleMenuButtons(false)
			MenuGui.StyleFrame:TweenPosition(UDim2.new(0.5, 0, 0.5, 0), "Out", "Quad", 1)
			TweenService:Create(BlurEffect, openBlurInfo, {Size = 18}):Play()
			isStyleOpen = true
		else
			MenuGui.StyleFrame:TweenPosition(UDim2.new(0.5, 0, -0.5, 0), "Out", "Quad", 1)
			TweenService:Create(BlurEffect, closeBlurInfo, {Size = 0}):Play()
			setMainMenuVisibility(true)
			toggleMenuButtons(true)
			isStyleOpen = false
		end
		task.wait(1)
		Process = false
	end)
end

-- Exit buttons
if MenuGui.ShopFrame and MenuGui.ShopFrame:FindFirstChild("ExitButton") then
	MenuGui.ShopFrame.ExitButton.MouseButton1Click:Connect(function()
		if Process then return end
		Process = true
		MenuGui.ShopFrame:TweenPosition(UDim2.new(0.25, 0, -0.9, 0), "Out", "Quad", 1)
		TweenService:Create(BlurEffect, closeBlurInfo, {Size = 0}):Play()
		setMainMenuVisibility(true)
		toggleMenuButtons(true)
		isShopOpen = false
		task.wait(1)
		Process = false
	end)
end

if MenuGui.StyleFrame and MenuGui.StyleFrame:FindFirstChild("ExitButton") then
	MenuGui.StyleFrame.ExitButton.MouseButton1Click:Connect(function()
		if Process then return end
		Process = true
		MenuGui.StyleFrame:TweenPosition(UDim2.new(0.5, 0, -0.5, 0), "Out", "Quad", 1)
		TweenService:Create(BlurEffect, closeBlurInfo, {Size = 0}):Play()
		setMainMenuVisibility(true)
		toggleMenuButtons(true)
		isStyleOpen = false
		task.wait(1)
		Process = false
	end)
end

-- PLAY BUTTON
if ButtonsContainer:FindFirstChild("PlayButton") then
	ButtonsContainer.PlayButton.MouseButton1Click:Connect(function()
		if Process then return end
		Process = true
		hasStartedGame = true
		Black:Play()
		task.wait(3)

		-- MUSIC STOP LOGIC --
		if GameMusic then
			GameMusic:Stop()
		end
		----------------------

		rebindCameraToCharacter()
		MenuGui.Enabled = false
		BlurEffect.Size = 0
		toggleOtherGuis(true)
		Process = false
	end)
end

------------------------------------------------
-- RESPAWN HANDLING
------------------------------------------------
Player.CharacterAdded:Connect(function()
	if hasStartedGame then
		task.defer(rebindCameraToCharacter)
		return
	end
	setupMenu()
end)