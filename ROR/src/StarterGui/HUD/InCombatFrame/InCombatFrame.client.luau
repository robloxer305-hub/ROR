local Players = game:GetService("Players")
local player = Players.LocalPlayer
local CombatUI = script.Parent

local function hookCharacter(character)
	CombatUI.Visible = character:GetAttribute("InCombat") == true

	character:GetAttributeChangedSignal("InCombat"):Connect(function()
		CombatUI.Visible = character:GetAttribute("InCombat") == true
	end)
end

if player.Character then
	hookCharacter(player.Character)
end

player.CharacterAdded:Connect(hookCharacter)
