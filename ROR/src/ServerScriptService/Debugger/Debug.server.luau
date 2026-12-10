local Players = game:GetService("Players")
local CS = game:GetService("CollectionService")

local COMMAND = "!stun"
local MAX_DURATION = 3000

local function parseDuration(s)
	local n = tonumber(s)
	if not n then return nil end
	n = math.clamp(n, 0.1, MAX_DURATION)
	return n
end

local function findPlayerByNamePrefix(name)
	if not name or name == "" then return nil end
	name = name:lower()
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name:lower():sub(1, #name) == name then
			return p
		end
	end
	return nil
end

local function applyStun(character, duration)
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end

	local stunId = (character:GetAttribute("_TestStunId") or 0) + 1
	character:SetAttribute("_TestStunId", stunId)

	CS:AddTag(character, "Stunned")

	local disabled = character:FindFirstChild("Disabled")
	if not disabled then
		disabled = Instance.new("BoolValue")
		disabled.Name = "Disabled"
		disabled.Value = true
		disabled.Parent = character
	else
		disabled.Value = true
	end

	task.delay(duration, function()
		if not character or character.Parent == nil then return end
		if character:GetAttribute("_TestStunId") ~= stunId then return end

		CS:RemoveTag(character, "Stunned")
		local d = character:FindFirstChild("Disabled")
		if d then
			d:Destroy()
		end
	end)
end

local function onChatted(player, message)
	if typeof(message) ~= "string" then return end
	if message:sub(1, #COMMAND):lower() ~= COMMAND then return end

	local parts = {}
	for w in message:gmatch("%S+") do
		table.insert(parts, w)
	end

	-- Usage:
	-- !stun me 3
	-- !stun PlayerName 5
	local targetArg = parts[2]
	local durationArg = parts[3]
	local duration = parseDuration(durationArg) or 2

	local targetPlayer
	if not targetArg or targetArg:lower() == "me" then
		targetPlayer = player
	else
		targetPlayer = findPlayerByNamePrefix(targetArg)
	end

	if not targetPlayer then return end
	local character = targetPlayer.Character
	if not character then return end

	applyStun(character, duration)
end

Players.PlayerAdded:Connect(function(player)
	player.Chatted:Connect(function(message)
		onChatted(player, message)
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	player.Chatted:Connect(function(message)
		onChatted(player, message)
	end)
end
