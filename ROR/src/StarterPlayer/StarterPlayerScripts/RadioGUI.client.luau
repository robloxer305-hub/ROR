--[[
THIS IS THE LOCALSCRIPT FOR THE RADIO. PUT THIS IN STARTERPLAYERSCRIPTS OTHERWISE IT WILL NOT WORK.
]]


local repl = game:GetService("ReplicatedStorage")
local Remote = repl:WaitForChild("radi0")
local songgui


local Player = game:GetService("Players").LocalPlayer

function chooseSong()
	if Player.PlayerGui:FindFirstChild("ChooseSongGui") then return end
	
	if Player.PlayerGui:FindFirstChild("quitgui") then
		local quitgui = Player.PlayerGui.quitgui
		quitgui:Destroy()
	end
	
	local trackid = 0
	local sg = Instance.new("ScreenGui")
	sg.Name = "ChooseSongGui"

	local frame = Instance.new("Frame")
	frame.Style = "RobloxRound"
	frame.Size = UDim2.new(0.4, 0, 0, 250)
	frame.AnchorPoint = Vector2.new(0.5,0)
	frame.Position = UDim2.new(0.5, 0, 0.001, 0)
	frame.Parent = sg
	frame.Draggable = true
	
	local sizecon = Instance.new("UISizeConstraint")
	sizecon.MinSize = Vector2.new(350,0)
	sizecon.MaxSize = Vector2.new(550, "inf")
	sizecon.Parent = frame

	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 0
	scroll.Size = UDim2.new(0.92, 0, 0.725, 0)
	scroll.Position = UDim2.new(0.04, 0, 0.05, 0)
	scroll.Parent = frame

	local radio = workspace:WaitForChild("Radio")
	local tracks = radio:WaitForChild("tracks")
	local p = 0
	local trbut

	for _, v in ipairs(tracks:GetChildren()) do
		trbut = Instance.new("TextButton")
		trbut.Name = v.SoundId
		trbut.Style = "RobloxRoundDropdownButton"
		trbut.TextXAlignment = 0
		trbut.Font = "SourceSans"
		trbut.Size = UDim2.new(0.94, 0, 0, 28)
		trbut.TextWrapped = true
		trbut.TextSize = 22
		trbut.Parent = scroll	
		trbut.Position = UDim2.new(0, 0, 0, p)
		trbut.Text = v.Name
		p = p + 24
	end

	scroll.CanvasSize = UDim2.new(0.8, 0, 0, p + 4)

	local hibut = trbut
	local trid = 0

	for _, trbut in ipairs(scroll:GetChildren()) do
		trbut.MouseButton1Click:connect(function()
			hibut.Style = "RobloxRoundDropdownButton"
			trbut.Style = "RobloxRoundDefaultButton"
			trid = trbut.Name
			hibut = trbut
		end)
	end
	
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.TextStrokeTransparency = 0
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Size = UDim2.new(1, 0, 0, 35)
	text.Position = UDim2.new(0, 0, 0.05, 0)
	text.Font = "SourceSans"
	text.TextSize = 22
	text.Text = "Insert roblox music ID:" -- CHANGE YOUR MESSAGE HERE
	text.Visible = false
	text.Parent = frame

	local input = Instance.new("TextBox")
	input.BackgroundColor3 = Color3.new(1, 1, 1)
	input.BackgroundTransparency = 0
	input.BorderColor3 = Color3.new(1, 1, 1)
	input.TextColor3 = Color3.new(0, 0, 0)
	input.TextStrokeTransparency = 1
	input.Size = UDim2.new(0.85, 0, 0, 28)
	input.Position = UDim2.new(0.075, 0, 0.325, 0)
	input.Font = "SourceSans"
	input.TextSize = 24
	input.Text = "142376088" -- CHANGE YOUR DEFAULT SOUNDID HERE - THE STOCK SOUND IS A MUSIC CALLED "IT'S RAINING TACOS"
	input.Visible = false
	input.Parent = frame

	--local soundID = input.Text
		
	
	local button = Instance.new("TextButton")
	button.Style = "RobloxButton"
	button.Size = UDim2.new(0.35, 0, 0, 35)
	button.Position = UDim2.new(0.1, 0, 0.820, 0)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextStrokeTransparency = 0
	button.Text = "Play"
	button.Font = "SourceSans"
	button.TextSize = 22
	button.Parent = frame
	button.MouseButton1Click:connect(function()
		if input.Visible == true then
			Remote:FireServer("PlaySong", tostring("rbxassetid://"..input.Text))
		else 
			Remote:FireServer("PlaySong", tostring(trid))
		end
		sg:Destroy()
	end)
	
	local button2 = Instance.new("TextButton")
	button2.Style = "RobloxButton"
	button2.Size = UDim2.new(0.35, 0, 0, 35)
	button2.Position = UDim2.new(0.55, 0, 0.820, 0)
	button2.TextColor3 = Color3.new(1, 1, 1)
	button2.TextStrokeTransparency = 0
	button2.Text = "Cancel"
	button2.Font = "SourceSans"
	button2.TextSize = 22
	button2.Parent = frame
	button2.MouseButton1Click:connect(function()
		sg:Destroy()
	end)
	--end)
	
	local tab1 = Instance.new("TextButton")
	tab1.Style = "RobloxButton"
	tab1.Size = UDim2.new(0.44, 0, 0, 35)
	tab1.Position = UDim2.new(0.04, 0, 0, -35)
	tab1.Transparency = 0
	tab1.TextColor3 = Color3.new(1, 1, 1)
	tab1.TextStrokeTransparency = 0
	tab1.Text = "Presets"
	tab1.Font = "SourceSans"
	tab1.TextSize = 22
	tab1.Parent = frame
	
	local tab2 = Instance.new("TextButton")
	tab2.Style = "RobloxButton"
	tab2.Size = UDim2.new(0.44, 0, 0, 35)
	tab2.Position = UDim2.new(0.52, 0, 0, -35)
	tab2.Transparency = 0.5
	tab2.TextColor3 = Color3.new(1, 1, 1)
	tab2.TextStrokeTransparency = 0
	tab2.Text = "ID"
	tab2.Font = "SourceSans"
	tab2.TextSize = 22
	tab2.Parent = frame
	
	tab1.MouseButton1Click:connect(function()
		if input.Visible == true then
			text.Visible = false
			input.Visible = false
			scroll.Visible = true
			tab1.Transparency = 0
			tab2.Transparency = 0.5
			frame.Size = UDim2.new(0.4, 0, 0, 250)
			button.Position = UDim2.new(0.1, 0, 0.820, 0)
			button2.Position = UDim2.new(0.55, 0, 0.820, 0)
		end
	end)
	
	tab2.MouseButton1Click:connect(function()
		if input.Visible == false then
			text.Visible = true
			input.Visible = true
			scroll.Visible = false
			tab1.Transparency = 0.5
			tab2.Transparency = 0
			frame.Size = UDim2.new(0.4, 0, 0, 140)
			button.Position = UDim2.new(0.1, 0, 0.68, 0)
			button2.Position = UDim2.new(0.55, 0, 0.68, 0)
		end
	end)

	sg.Parent = Player.PlayerGui

	songgui = sg
end

function taken()
	if Player.PlayerGui:FindFirstChild("ChooseSongGui") then
		Player.PlayerGui.ChooseSongGui:Destroy()
	end
	if not Player.PlayerGui:FindFirstChild("takengui") then
		local sg = Instance.new("ScreenGui")
		sg.Name = "takengui"
		
		local frame = Instance.new("Frame")
		frame.Style = "RobloxRound"
		frame.Size = UDim2.new(0.4, 0, 0, 120)
		frame.AnchorPoint = Vector2.new(0.5,0)
		frame.Position = UDim2.new(0.5, 0, 0.15, 0)
		frame.Parent = sg
		frame.Draggable = true
		
		local sizecon = Instance.new("UISizeConstraint")
		sizecon.MinSize = Vector2.new(350,0)
		sizecon.MaxSize = Vector2.new(500, "inf")
		sizecon.Parent = frame

		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.TextStrokeTransparency = 0
		text.TextColor3 = Color3.new(1, 1, 1)
		text.Size = UDim2.new(1, 0, 0, 35)
		text.Position = UDim2.new(0, 0, 0.15, 0)
		text.Font = "SourceSans"
		text.TextSize = 22
		text.Text = "The DJ booth is currently occupied." -- CHANGE YOUR MESSAGE HERE
		text.Parent = frame

		local button = Instance.new("TextButton")
		button.Style = "RobloxButton"
		button.Size = UDim2.new(0.34, 0, 0, 35)
		button.Position = UDim2.new(0.33, 0, 0.6, 0)
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextStrokeTransparency = 0
		button.Text = "Exit"
		button.Font = "SourceSans"
		button.TextSize = 22
		button.Parent = frame
		button.MouseButton1Click:connect(function()
			sg:Destroy()
		end)

		sg.Parent = Player.PlayerGui
	end
end

function notaken()
	if Player.PlayerGui:FindFirstChild("takengui") then
		Player.PlayerGui.takengui:Destroy()
	end
end

function enddj()
	if Player.PlayerGui:FindFirstChild("ChooseSongGui") then
		Player.PlayerGui.ChooseSongGui:Destroy()
	end
	if Player.PlayerGui:FindFirstChild("quitgui") then
		Player.PlayerGui.quitgui:Destroy()
	end 
end

function quitdj()
	if Player.PlayerGui:FindFirstChild("ChooseSongGui") then
		Player.PlayerGui.ChooseSongGui:Destroy()
	end
	if not Player.PlayerGui:FindFirstChild("quitgui") then
		local sg = Instance.new("ScreenGui")
		sg.Name = "quitgui"
		
		local frame = Instance.new("Frame")
		frame.Style = "RobloxRound"
		frame.Size = UDim2.new(0.4, 0, 0, 120)
		frame.AnchorPoint = Vector2.new(0.5,0)
		frame.Position = UDim2.new(0.5, 0, 0.15, 0)
		frame.Parent = sg
		frame.Draggable = true
		
		local sizecon = Instance.new("UISizeConstraint")
		sizecon.MinSize = Vector2.new(350,0)
		sizecon.MaxSize = Vector2.new(500, "inf")
		sizecon.Parent = frame

		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.TextStrokeTransparency = 0
		text.TextColor3 = Color3.new(1, 1, 1)
		text.Size = UDim2.new(1, 0, 0, 35)
		text.Position = UDim2.new(0, 0, 0.15, 0)
		text.Font = "SourceSans"
		text.TextSize = 22
		text.Text = "Do you want to stop being the DJ?" -- CHANGE YOUR MESSAGE HERE
		text.Parent = frame

		local button = Instance.new("TextButton")
		button.Style = "RobloxButton"
		button.Size = UDim2.new(0.27, 0, 0, 35)
		button.Position = UDim2.new(0.18, 0, 0.6, 0)
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextStrokeTransparency = 0
		button.Text = "Yes"
		button.Font = "SourceSans"
		button.TextSize = 22
		button.Parent = frame
		button.MouseButton1Click:connect(function()
			Remote:FireServer("ResetDJ")
			sg:Destroy()
		end)

		local button2 = Instance.new("TextButton")
		button2.Style = "RobloxButton"
		button2.Size = UDim2.new(0.27, 0, 0, 35)
		button2.Position = UDim2.new(0.55, 0, 0.6, 0)
		button2.TextColor3 = Color3.new(1, 1, 1)
		button2.TextStrokeTransparency = 0
		button2.Text = "No"
		button2.Font = "SourceSans"
		button2.TextSize = 22
		button2.Parent = frame
		button2.MouseButton1Click:connect(function()
			sg:Destroy()
		end)

		sg.Parent = Player.PlayerGui
	end
end

function onRemote(func, ...)

	if func == "ChooseSong" then
		chooseSong()
	end
	if func == "Taken" then
		taken()
	end
	if func == "NoTaken" then
		notaken()
	end
	if func == "EndDJ" then
		enddj()
	end
	if func == "QuitDJ" then
		quitdj()
	end
end

--connect

Remote.OnClientEvent:connect(onRemote)