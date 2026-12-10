local remote = game.ReplicatedStorage.Remotes.BuyBike
local popupRemote = game.ReplicatedStorage.Remotes.ShowPopup
local toolsFolder = game.ReplicatedStorage.Tools

local PRICE = 5000
local TOOL_NAME = "Bike"

remote.OnServerEvent:Connect(function(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then return end

	local yen = leaderstats:FindFirstChild("Yen")
	if not yen then return end

	-- Already owns tool
	if player.Backpack:FindFirstChild(TOOL_NAME)
		or (player.Character and player.Character:FindFirstChild(TOOL_NAME)) then
		return
	end

	-- Not enough Yen
	if yen.Value < PRICE then
		popupRemote:FireClient(player, "Not Enough Yen!")
		return
	end

	-- Deduct Yen
	yen.Value -= PRICE

	-- Give Tool
	local tool = toolsFolder:FindFirstChild(TOOL_NAME)
	if tool then
		tool:Clone().Parent = player.Backpack
	end
end)
