
--[[
THIS IS THE MAIN SCRIPT FOR THE RADIO. 

Unless if you're know what you're doing, DO NOT EDIT anything here!
Thanks for using this model!

]]


-- CORE LOCATIONS

local Panel = script.Parent
local Speaker = script.Parent:WaitForChild("Speaker")
local repl = game:GetService("ReplicatedStorage")
local Remote = Instance.new("RemoteEvent")
Remote.Name = "radi0"
Remote.Parent = repl
local Sound = Speaker:WaitForChild("Sound")
local EQ = Sound:WaitForChild("EqualizerSoundEffect")
local screen = script.Parent.Screens.ID.OSD.String
local Buttons = script.Parent.Buttons
local Screens = script.Parent.Screens
local Variables = script.Parent.Variables
local base = script.Parent.Shell.base
local basepos = base.Position

-- CORE BUTTONS

local play = Buttons.Core.PlayButton.Trigger
local pause = Buttons.Core.PauseButton.Trigger
local stop = Buttons.Core.StopButton.Trigger

-- EQUALIZER BUTTONS

local PitchUp = Buttons.EQ.Pitch.Up.Trigger
local PitchDown = Buttons.EQ.Pitch.Down.Trigger
local VolumeUp = Buttons.EQ.Volume.Up.Trigger
local VolumeDown = Buttons.EQ.Volume.Down.Trigger
local BassUp = Buttons.EQ.Bass.Up.Trigger
local BassDown = Buttons.EQ.Bass.Down.Trigger
local TrebleUp = Buttons.EQ.Treble.Up.Trigger
local TrebleDown = Buttons.EQ.Treble.Down.Trigger

-- EQUALIZER SCREENS

local pitchOSD = script.Parent.Screens.Pitch.OSD.Value
local volumeOSD = script.Parent.Screens.Volume.OSD.Value
local bassOSD = script.Parent.Screens.Bass.OSD.Value
local trebleOSD = script.Parent.Screens.Treble.OSD.Value

local ar1 = script.Parent.Screens.Artist1
local ar2 = script.Parent.Screens.Artist2
local ar1scr1 = ar1.screen.OSD.String1
local ar1scr2 = ar1.screen.OSD.String2
local ar2scr1 = ar2.screen.OSD.String1
local ar2scr2 = ar2.screen.OSD.String2


-- VARIABLES

local volVisual = Variables.VolumeOSD
local bassValue = Variables.Bass
local trebleValue = Variables.Treble
local pitchValue = Variables.Pitch

local dj = script.Parent.Parent.DJ
local djocc = false

local loading = false
local stopload = false
local count
local plrs = game:GetService("Players")

-- SCRIPTS & FUNCTIONS


function onUnequip()
	Sound:Stop()
	screen.Text = "Ready"
end

function playSong(id)
	if loading == true then
		stopload = true
		repeat wait(0.1) until loading == false
	end
	
	id = id or ""
	Sound.SoundId = id
	
	if Sound.IsLoaded == false then
		screen.Text = "Loading..."
		loading = true
		count = 0
		repeat
			wait(0.1) 
			count = count + 0.1
		until Sound.IsLoaded == true or stopload == true or count >= 5
		stopload = false
		loading = false
	end
	
	local SoundId = Sound.SoundId:match("%d+")
	if Sound.TimeLength > 0 then
		local Asset = game:GetService("MarketplaceService"):GetProductInfo(SoundId)
		Sound:Play()
		screen.Text = ("Now Playing: "..Asset.Name)
	else
		screen.Text = "Ready"
	end
end


function onRemote(player, func, ...)
	if player.Name == dj.Value then
		if func == "PlaySong" then
			playSong(...)
		end
		if func == "ResetDJ" then
			dj.Value = ""
			ar1scr1.Text = ""
			ar2scr1.Text = ""
			ar1scr2.Text = ""
			ar2scr2.Text = ""
			for _,v in pairs(plrs:GetPlayers()) do
				Remote:FireClient(v,"NoTaken")
			end
		end
	end
end


function checkdj (player)
	local plrname = player.Name
	local Players = game:GetService("Players")
	djocc = false
	if dj.Value == "" then
		dj.Value = plrname
		ar1scr1.Text = "Now Playing:"
		ar2scr1.Text = "Now Playing:"
		ar1scr2.Text = "DJ "..player.displayName
		ar2scr2.Text = "DJ "..player.displayName
	end
	if dj.Value ~= plrname then
		for _, v in pairs(plrs:GetPlayers()) do
			if v.Name == dj.Value then
				local vpos = v.Character.HumanoidRootPart.Position
				local distancedjbase = (vpos - basepos).Magnitude
				if distancedjbase <= 25 then
					djocc = true
				else
					Remote:FireClient(v,"EndDJ")
				end
			end
		end
		if djocc == false then
			dj.Value = plrname
			ar1scr2.Text = "DJ "..player.displayName
			ar2scr2.Text = "DJ "..player.displayName	
		end
	end
	if djocc == false then
		Remote:FireClient(player,"NoTaken")
	end
end

--play.ClickDetector.MouseClick:Connect(onRemote)
Remote.OnServerEvent:Connect(onRemote)
play.ClickDetector.MouseClick:Connect(function(player,func)
		checkdj(player)
		if djocc == false then
			if not player.PlayerGui:FindFirstChild("ChooseSongGui") and screen.Text ~= "Paused" then
				Remote:FireClient(player,"ChooseSong")
			end
			
			if screen.Text == "Paused" then
				local SoundId = Sound.SoundId:match("%d+")
				local Asset = game:GetService("MarketplaceService"):GetProductInfo(SoundId)
				screen.Text = ("Now Playing: "..Asset.Name)
				Sound.Playing = true
			end
		else
			Remote:FireClient(player,"Taken")
		end
		
	end)
stop.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		onUnequip()
	else 
		Remote:FireClient(player,"Taken")
	end
end)

pause.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if screen.Text ~= "Ready" and Sound.IsLoaded == true then
			Sound.Playing = false
			screen.Text = "Paused"
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

PitchUp.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if pitchValue.Value < 200 then
			pitchValue.Value = pitchValue.Value + 10
			Sound.PlaybackSpeed = Sound.PlaybackSpeed + 0.1
			pitchOSD.Text = pitchValue.Value
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

PitchDown.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if pitchValue.Value > 0 then
			pitchValue.Value = pitchValue.Value - 10
			Sound.PlaybackSpeed = Sound.PlaybackSpeed - 0.1
			pitchOSD.Text = pitchValue.Value
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

VolumeUp.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if volVisual.Value < 99 then
			volVisual.Value = volVisual.Value + 10
			Sound.Volume = Sound.Volume + 0.05
			Sound.RollOffMaxDistance = Sound.RollOffMaxDistance + 100
			volumeOSD.Text = volVisual.Value
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

VolumeDown.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if volVisual.Value > 1 then
			volVisual.Value = volVisual.Value - 10
			Sound.Volume = Sound.Volume - 0.05
			Sound.RollOffMaxDistance = Sound.RollOffMaxDistance - 100
			volumeOSD.Text = volVisual.Value
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

BassUp.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if bassValue.Value < 10 then
			bassValue.Value = bassValue.Value + 1
			EQ.LowGain = EQ.LowGain + 1
			bassOSD.Text = bassValue.Value
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

BassDown.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if bassValue.Value > 0 then
			bassValue.Value = bassValue.Value - 1
			EQ.LowGain = EQ.LowGain - 1
			bassOSD.Text = bassValue.Value
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

TrebleUp.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if trebleValue.Value < 10 then
			trebleValue.Value = trebleValue.Value + 1
			EQ.HighGain = EQ.HighGain + 1
			trebleOSD.Text = trebleValue.Value
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

TrebleDown.ClickDetector.MouseClick:Connect(function(player, func)
	checkdj(player)
	if djocc == false then
		if trebleValue.Value > 0 then
			trebleValue.Value = trebleValue.Value - 1
			EQ.HighGain = EQ.HighGain - 1
			trebleOSD.Text = trebleValue.Value
		end
	else 
		Remote:FireClient(player,"Taken")
	end
end)

script.Parent.DJBut.ClickDetector.MouseClick:Connect(function(player)
	checkdj(player)
	if djocc == false then	
		Remote:FireClient(player,"QuitDJ")
	else
		Remote:FireClient(player,"Taken")
	end
end)