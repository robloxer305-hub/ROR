local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local CaseSpinController = {}

local WEIGHTED_STYLES = table.freeze({
	{ Name = "Combat", Rarity = "Common", Weight = 100 },
	{ Name = "Karate", Rarity = "Rare", Weight = 60 },
	{ Name = "Acrobatic", Rarity = "Legendary", Weight = 30 },
	{ Name = "KungFu", Rarity = "Mythical", Weight = 15 },
})

local RARITY_COLORS = table.freeze({
	Common = Color3.fromRGB(85, 85, 127),
	Rare = Color3.fromRGB(85, 255, 255),
	Legendary = Color3.fromRGB(170, 0, 255),
	Mythical = Color3.fromRGB(255, 0, 0),
})

local function getWeightedItem()
	local total = 0
	for _, entry in ipairs(WEIGHTED_STYLES) do
		total += entry.Weight
	end

	local roll = math.random(total)
	for _, entry in ipairs(WEIGHTED_STYLES) do
		if roll <= entry.Weight then
			return entry
		end
		roll -= entry.Weight
	end

	return WEIGHTED_STYLES[1]
end

function CaseSpinController.bind(sourceScript: LuaSourceContainer)
	local player = Players.LocalPlayer
	local ui = sourceScript.Parent
	local rollButton = ui:FindFirstChild("Roll")
	if not rollButton or not rollButton:IsA("TextButton") then
		return function() end
	end

	local caseRemotes = ReplicatedStorage:WaitForChild("CaseRemotes")
	local buyCase = caseRemotes:WaitForChild("BuyCase")
	local getItem = caseRemotes:WaitForChild("GetItem")
	local cooldown = 1
	local debouncing = false

	local connection = rollButton.MouseButton1Click:Connect(function()
		local leaderstats = player:FindFirstChild("leaderstats")
		local spins = leaderstats and leaderstats:FindFirstChild("Spins")
		if not spins or not spins:IsA("IntValue") or spins.Value < 1 then
			rollButton.Text = "Not Enough ReSpins!"
			task.delay(1, function()
				rollButton.Text = "Spin"
			end)
			return
		end

		if debouncing then
			return
		end

		debouncing = true
		buyCase:FireServer(player)

		local unbox = ui:FindFirstChild("UnboxFrame")
		local nameLabel = unbox and unbox:FindFirstChild("ItemName")
		local rarityLabel = unbox and unbox:FindFirstChild("Rarity")
		if rarityLabel then
			rarityLabel.TextColor3 = Color3.new(1, 1, 1)
		end
		if nameLabel then
			nameLabel.Text = "None"
		end

		for _ = 1, 35 do
			local item = getWeightedItem()
			if nameLabel then
				nameLabel.Text = item.Name
			end
			if rarityLabel then
				rarityLabel.Text = item.Rarity
				rarityLabel.TextColor3 = RARITY_COLORS[item.Rarity]
			end
			task.wait(0.025)
		end

		local item = getWeightedItem()
		if nameLabel then
			nameLabel.Text = item.Name
		end
		if rarityLabel then
			rarityLabel.Text = item.Rarity
			rarityLabel.TextColor3 = RARITY_COLORS[item.Rarity]
		end

		getItem:FireServer(item.Name, item.Rarity)
		task.wait(cooldown)
		debouncing = false
	end)

	return function()
		connection:Disconnect()
	end
end

return table.freeze(CaseSpinController)
