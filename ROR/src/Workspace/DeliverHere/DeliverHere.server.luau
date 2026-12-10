local toolName = "Package"
local EXP_AMOUNT = 500

local LevelSystem = require(game.ServerScriptService:WaitForChild("LevelSystem"))
local showPopupEvent = game.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShowPopup")

local function onPartTouched(part)
	local player = game.Players:GetPlayerFromCharacter(part.Parent)
	if not player then return end

	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	local tool = player.Backpack:FindFirstChild(toolName) or player.Character:FindFirstChild(toolName)
	if not tool then return end

	humanoid:UnequipTools()

	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		warn("[Package] Missing leaderstats for", player.Name)
		return
	end

	local Yen = leaderstats:FindFirstChild("Yen")
	if not Yen then
		warn("[Package] Missing Cash value for", player.Name)
		return
	end

	Yen.Value += 250
	LevelSystem.AddExp(player, EXP_AMOUNT)

	-- Fire popup messages
	-- inside your Package touched handling, after cash and exp changes
	local msgs = {
		{ text = "+250 Yen", color = Color3.fromRGB(0, 170, 0) },
		{ text = "+500 EXP", color = Color3.fromRGB(0, 0, 255) },
	}

	local positions = {
		UDim2.new(0.5, 0, 0.2, -10), -- Yen (slightly above center)
		UDim2.new(0.5, 0, 0.2, 15),  -- EXP (a bit below Yen)
	}

	showPopupEvent:FireClient(player, msgs, 2.8, nil, positions)



	tool:Destroy()
end

script.Parent.Touched:Connect(onPartTouched)
