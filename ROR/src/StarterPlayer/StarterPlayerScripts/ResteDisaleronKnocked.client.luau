local StarterGui = game:GetService("StarterGui")
local Players = game:GetService("Players")

local player = Players.LocalPlayer

local function setResetEnabled(enabled)
	task.spawn(function()
		local retries = 0
		while retries < 10 do
			local success, err = pcall(function()
				StarterGui:SetCore("ResetButtonCallback", enabled)
			end)
			if success then break end
			retries += 1
			task.wait(0.5)
		end
	end)
end

local function onAttributeChanged(character)
	local isKnocked = character:GetAttribute("Knocked")
	-- If isKnocked is present and true, disable reset (enabled = false). 
	-- Otherwise enable it (enabled = true).
	if isKnocked then
		setResetEnabled(false)
	else
		setResetEnabled(true)
	end
end

local function onCharacterAdded(character)
	-- Listen for changes to the 'Knocked' attribute
	character:GetAttributeChangedSignal("Knocked"):Connect(function()
		onAttributeChanged(character)
	end)

	-- Initial check for this character
	onAttributeChanged(character)
end

if player.Character then
	onCharacterAdded(player.Character)
end

player.CharacterAdded:Connect(onCharacterAdded)
