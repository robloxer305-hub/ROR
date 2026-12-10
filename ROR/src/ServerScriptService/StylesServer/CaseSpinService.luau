local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CaseSpinService = {}

local buyCooldowns = setmetatable({}, {__mode = "k"})

local function getIntValue(player: Player, name: string): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local value = leaderstats and leaderstats:FindFirstChild(name)
	return value and value:IsA("IntValue") and value or nil
end

function CaseSpinService.bind()
	local caseRemotes = ReplicatedStorage:FindFirstChild("CaseRemotes")
	if not caseRemotes then
		caseRemotes = Instance.new("Folder")
		caseRemotes.Name = "CaseRemotes"
		caseRemotes.Parent = ReplicatedStorage
	end

	local buyCase = caseRemotes:FindFirstChild("BuyCase")
	if not buyCase or not buyCase:IsA("RemoteEvent") then
		if buyCase then
			buyCase:Destroy()
		end
		buyCase = Instance.new("RemoteEvent")
		buyCase.Name = "BuyCase"
		buyCase.Parent = caseRemotes
	end

	local buyLuckyCase = caseRemotes:FindFirstChild("BuyLuckyCase")
	if not buyLuckyCase or not buyLuckyCase:IsA("RemoteEvent") then
		if buyLuckyCase then
			buyLuckyCase:Destroy()
		end
		buyLuckyCase = Instance.new("RemoteEvent")
		buyLuckyCase.Name = "BuyLuckyCase"
		buyLuckyCase.Parent = caseRemotes
	end

	local buyConnection = buyCase.OnServerEvent:Connect(function(player: Player)
		if buyCooldowns[player] then
			return
		end

		local spins = getIntValue(player, "Spins")
		if not spins or spins.Value <= 0 then
			return
		end

		buyCooldowns[player] = true
		spins.Value -= 1
		task.delay(0.05, function()
			buyCooldowns[player] = nil
		end)
	end)

	local luckyConnection = buyLuckyCase.OnServerEvent:Connect(function(player: Player)
		if buyCooldowns[player] then
			return
		end

		local luckySpins = getIntValue(player, "LuckySpins")
		if not luckySpins or luckySpins.Value <= 0 then
			return
		end

		buyCooldowns[player] = true
		luckySpins.Value -= 1
		task.delay(0.05, function()
			buyCooldowns[player] = nil
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		buyCooldowns[player] = nil
	end)

	return function()
		buyConnection:Disconnect()
		luckyConnection:Disconnect()
	end
end

return table.freeze(CaseSpinService)
