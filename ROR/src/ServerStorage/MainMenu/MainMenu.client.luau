--[[ Made by coolcapidog
Channel ->> https://www.youtube.com/c/coolcapidog
You can change the settings but you shouldn't change anything except settings.
]]
------------------------------------ Settings
local SettingsEnabled = true
local CreditsEnabled = true
local DayClockTime = 14
local NightClockTime = 18
------------------------------------ Settings

local Player = game.Players.LocalPlayer
local tweenService = game:GetService("TweenService")
local Char = Player.Character
local Camera = game.Workspace.CurrentCamera
local MenuCam = game.Workspace:WaitForChild("MenuCam", 60) -- waits up to 30 seconds
if not MenuCam then
	warn("MenuCam not found in Workspace after 60 seconds! Printing Workspace children:")
	for _, obj in ipairs(game.Workspace:GetChildren()) do
		print(obj.Name)
	end
	-- Optionally, you can return or stop the script here if MenuCam is critical
	return
end
local Process = false

if not game:IsLoaded() then
	game.Loaded:Wait()
end
MenuCam.Transparency = 1
Camera.CameraType = Enum.CameraType.Scriptable
Camera.CFrame = MenuCam.CFrame
local BlurEffect = Instance.new("BlurEffect")
BlurEffect.Size = 0
BlurEffect.Parent = game.Lighting

local Black = tweenService:Create(script.Parent:WaitForChild("Black") ,TweenInfo.new(2, 
	Enum.EasingStyle.Linear,
	Enum.EasingDirection.Out),
	{Transparency = 0})
local UnBlack = tweenService:Create(script.Parent:WaitForChild("Black") ,TweenInfo.new(2, 
	Enum.EasingStyle.Linear,
	Enum.EasingDirection.Out),
	{Transparency = 1})
local Blur = tweenService:Create(BlurEffect ,TweenInfo.new(2, 
	Enum.EasingStyle.Linear,
	Enum.EasingDirection.Out),
	{Size = 20})
local UnBlur = tweenService:Create(BlurEffect ,TweenInfo.new(1, 
	Enum.EasingStyle.Linear,
	Enum.EasingDirection.Out),
	{Size = 0})
local isShopOpen = false
local isStyleOpen = false

if SettingsEnabled == false then
	script.Parent.ShopButton.Visible = false
end
if CreditsEnabled == false then
	script.Parent.StyleButton.Visible = false
else
	if script.Parent:WaitForChild("StyleFrame"):WaitForChild("Frame"):FindFirstChild("TextLabel") then
		if script.Parent:WaitForChild("StyleFrame"):WaitForChild("Frame"):WaitForChild("TextLabel").Text == "Scripter -" then
			script.Parent.StyleFrame.Frame.TextLabel.Text = "Scripter - "..Player.Name
		end
	end
end
script.Parent:WaitForChild("GameMusic").Playing = true

script.Parent.ShopButton.MouseButton1Click:Connect(function()
	if Process == true then return end
	Process = true
	if not isShopOpen then
		script.Parent.ShopFrame:TweenPosition(UDim2.new(0.25, 0,0.1, 0), "Out", "Quad", 1)
		script.Parent.PlayButton:TweenPosition(UDim2.new(-0.3, 0,0.3, 0), "Out", "Quad", 0.5)
		script.Parent.ShopButton:TweenPosition(UDim2.new(-0.3, 0,0.5, 0), "Out", "Quad", 0.5)
		script.Parent.StyleButton:TweenPosition(UDim2.new(-0.3, 0,0.7, 0), "Out", "Quad", 0.5)
		script.Parent.TitleLabel:TweenPosition(UDim2.new(-0.6, 0, -0.058, 0), "Out", "Quad", 0.5)
		Blur:Play()
		isShopOpen = true
	else
		script.Parent.ShopFrame:TweenPosition(UDim2.new(0.25, 0,-0.9, 0), "Out", "Quad", 1)
		script.Parent.PlayButton:TweenPosition(UDim2.new(0.005, 0,0.3, 0), "Out", "Quad", 0.5)
		script.Parent.ShopButton:TweenPosition(UDim2.new(0.005, 0,0.5, 0), "Out", "Quad", 0.5)
		script.Parent.StyleButton:TweenPosition(UDim2.new(0.005, 0,0.7, 0), "Out", "Quad", 0.5)
		script.Parent.TitleLabel:TweenPosition(UDim2.new(-0.033, 0, -0.058, 0), "Out", "Quad", 0.5)
		UnBlur:Play()
		isShopOpen = false
	end
	wait(1)
	Process = false
end)

script.Parent.StyleButton.MouseButton1Click:Connect(function()
	if Process == true then return end
	Process = true
	if not isStyleOpen then
		script.Parent.StyleFrame:TweenPosition(UDim2.new(0.25, 0,0.1, 0), "Out", "Quad", 1)
		script.Parent.PlayButton:TweenPosition(UDim2.new(-0.3, 0,0.3, 0), "Out", "Quad", 0.5)
		script.Parent.ShopButton:TweenPosition(UDim2.new(-0.3, 0,0.5, 0), "Out", "Quad", 0.5)
		script.Parent.StyleButton:TweenPosition(UDim2.new(-0.3, 0,0.7, 0), "Out", "Quad", 0.5)
		script.Parent.TitleLabel:TweenPosition(UDim2.new(-0.6, 0, -0.058, 0), "Out", "Quad", 0.5)
		Blur:Play()
		isStyleOpen = true
	else
		script.Parent.StyleFrame:TweenPosition(UDim2.new(0.25, 0,-0.9, 0), "Out", "Quad", 1)
		script.Parent.PlayButton:TweenPosition(UDim2.new(0.005, 0,0.3, 0), "Out", "Quad", 0.5)
		script.Parent.ShopButton:TweenPosition(UDim2.new(0.005, 0,0.5, 0), "Out", "Quad", 0.5)
		script.Parent.StyleButton:TweenPosition(UDim2.new(0.005, 0,0.7, 0), "Out", "Quad", 0.5)
		script.Parent.TitleLabel:TweenPosition(UDim2.new(-0.033, 0, -0.058, 0), "Out", "Quad", 0.5)
		UnBlur:Play()
		isStyleOpen = false
	end
	wait(1)
	Process = false
end)

script.Parent.StyleFrame.ExitButton.MouseButton1Click:Connect(function()
	if Process == true then return end
	Process = true
	script.Parent.StyleFrame:TweenPosition(UDim2.new(0.25, 0,-0.9, 0), "Out", "Quad", 1)
	script.Parent.PlayButton:TweenPosition(UDim2.new(0.005, 0,0.3, 0), "Out", "Quad", 0.5)
	script.Parent.ShopButton:TweenPosition(UDim2.new(0.005, 0,0.5, 0), "Out", "Quad", 0.5)
	script.Parent.StyleButton:TweenPosition(UDim2.new(0.005, 0,0.7, 0), "Out", "Quad", 0.5)
	script.Parent.TitleLabel:TweenPosition(UDim2.new(-0.033, 0, -0.058, 0), "Out", "Quad", 0.5)
	UnBlur:Play()
	isStyleOpen = false
	wait(1)
	Process = false
end)

script.Parent.ShopFrame.ExitButton.MouseButton1Click:Connect(function()
	if Process == true then return end
	Process = true
	script.Parent.ShopFrame:TweenPosition(UDim2.new(0.25, 0,-0.9, 0), "Out", "Quad", 1)
	script.Parent.PlayButton:TweenPosition(UDim2.new(0.005, 0,0.3, 0), "Out", "Quad", 0.5)
	script.Parent.ShopButton:TweenPosition(UDim2.new(0.005, 0,0.5, 0), "Out", "Quad", 0.5)
	script.Parent.StyleButton:TweenPosition(UDim2.new(0.005, 0,0.7, 0), "Out", "Quad", 0.5)
	script.Parent.TitleLabel:TweenPosition(UDim2.new(-0.033, 0, -0.058, 0), "Out", "Quad", 0.5)
	UnBlur:Play()
	isShopOpen = false
	wait(1)
	Process = false
end)

if script.Parent.ShopFrame.Frame:FindFirstChild("Shadows") then
	script.Parent.ShopFrame.Frame.Shadows.MouseButton1Click:Connect(function()
		if script.Parent.ShopFrame.Frame.Shadows.Text == "X" then
			script.Parent.ShopFrame.Frame.Shadows.Text = ""
			game.Lighting.GlobalShadows = false
		else
			script.Parent.ShopFrame.Frame.Shadows.Text = "X"
			game.Lighting.GlobalShadows = true
		end
	end)
end
if script.Parent.ShopFrame.Frame:FindFirstChild("Time") then
	script.Parent.ShopFrame.Frame.Time.MouseButton1Click:Connect(function()
		if script.Parent.ShopFrame.Frame.Time.Text == "DAY" then
			script.Parent.ShopFrame.Frame.Time.Text = "NIGHT"
			game.Lighting.ClockTime = NightClockTime
		else
			script.Parent.ShopFrame.Frame.Time.Text = "DAY"
			game.Lighting.ClockTime = DayClockTime
		end
	end)
end
if script.Parent.ShopFrame.Frame:FindFirstChild("Music") then
	script.Parent.ShopFrame.Frame.Music.MouseButton1Click:Connect(function()
		if script.Parent.ShopFrame.Frame.Music.Text == "X" then
			script.Parent.ShopFrame.Frame.Music.Text = ""
			script.Parent.GameMusic.Playing = false
		else
			script.Parent.ShopFrame.Frame.Music.Text = "X"
			script.Parent.GameMusic.Playing = true
		end
	end)
end
script.Parent.PlayButton.MouseButton1Click:Connect(function()
	if Process == true then return end
	Process = true
	Black:Play()
	wait(3)
	Camera.CameraType = Enum.CameraType.Custom
	script.Parent.PlayButton.Visible = false
	script.Parent.ShopButton.Visible = false
	script.Parent.StyleButton.Visible = false
	script.Parent.TitleLabel.Visible = false
	UnBlack:Play()
end)

Player.CharacterAdded:Connect(function()
	script.Parent.PlayButton.Visible = true
	script.Parent.ShopButton.Visible = true
	script.Parent.StyleButton.Visible = true
	script.Parent.TitleLabel.Visible = true

	Camera.CameraType = Enum.CameraType.Scriptable
	Camera.CFrame = MenuCam.CFrame

	-- Reset the script to re-connect button events
	script.Disabled = true
	script.Disabled = false
end) 