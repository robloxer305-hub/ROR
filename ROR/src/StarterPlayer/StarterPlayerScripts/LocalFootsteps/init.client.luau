-- Modified: Plays only the "Footsteps" sound and ensures no "Air" sound logic remains.
local sounds = game:GetService('SoundService')
local runtime = game:GetService('RunService')

local footstepFolder = script:WaitForChild('FootstepSounds')
footstepFolder.Parent = sounds

local footstepSound = footstepFolder:WaitForChild('Footsteps')
local plr = game.Players.LocalPlayer

footstepSound.Looped = true

local currentHumanoid = nil
local walking = false
local runningConn = nil
local descendantConn = nil

local function disconnect(conn)
	if conn then
		conn:Disconnect()
	end
end

local function muteDefaultFootsteps(character)
	for _, inst in ipairs(character:GetDescendants()) do
		if inst:IsA("Sound") and inst.Name == "Running" then
			inst.Volume = 0
			inst.Playing = false
		end
	end
end

local function bindCharacter(character)
	disconnect(runningConn)
	disconnect(descendantConn)

	walking = false
	currentHumanoid = character:WaitForChild("Humanoid")

	muteDefaultFootsteps(character)
	descendantConn = character.DescendantAdded:Connect(function(inst)
		if inst:IsA("Sound") and inst.Name == "Running" then
			inst.Volume = 0
			inst.Playing = false
		end
	end)

	runningConn = currentHumanoid.Running:Connect(function(speed)
		walking = speed > 0.5
	end)
end

if plr.Character then
	bindCharacter(plr.Character)
end
plr.CharacterAdded:Connect(bindCharacter)

runtime.Heartbeat:Connect(function()
	local hum = currentHumanoid
	if not hum or hum.Parent == nil then
		footstepSound.Playing = false
		return
	end

	-- Play sound ONLY when walking AND on the ground
	-- This prevents any "Air" sound from playing while jumping or falling
	if walking and hum.FloorMaterial ~= Enum.Material.Air then
		footstepSound.PlaybackSpeed = hum.WalkSpeed / 12
		footstepSound.Playing = true
	else
		footstepSound.Playing = false
	end
end)