--// Gang Chat Tag Script (Client-Side)

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local TextChatService = game:GetService("TextChatService")

--// Group Configuration
local GroupConfig = {
	{ Id = 34457631, Name = "Guest", Color = Color3.new(1, 1, 1) },
	{ Id = 34532977, Name = "Tenjiku", Color = Color3.new(1, 0, 0) },
	{ Id = 34533001, Name = "Vallhalla", Color = Color3.new(0, 1, 0) },
	{ Id = 34516675, Name = "Toman", Color = Color3.new(1, 1, 0) },
	{ Id = 34532987, Name = "Rokuhara", Color = Color3.new(0.666667, 0, 1) },
	{ Id = 34532997, Name = "Black Dragons", Color = Color3.new(0, 0, 0) },
	{ Id = 34532992, Name = "Mobius", Color = Color3.new(0.333333, 0.333333, 0.498039) },
	{ Id = 34516651, Name = "Kanto", Color = Color3.new(0.647059, 0.647059, 0.647059) },
	{ Id = 34532981, Name = "Brahman", Color = Color3.new(0, 0.807843, 0.807843) },
}

--// Function to get a player's tag
local function getGroupTag(player)
	for _, group in ipairs(GroupConfig) do
		if player:IsInGroup(group.Id) then
			return "[" .. group.Name .. "]", group.Color
		end
	end
	return nil, nil
end

--// Customizes chat message appearance
TextChatService.OnIncomingMessage = function(message)
	local props = Instance.new("TextChatMessageProperties")

	if message.TextSource then
		local player = Players:GetPlayerByUserId(message.TextSource.UserId)
		if player then
			local tagName, tagColor = getGroupTag(player)
			if tagName then
				local colorHex = "#" .. string.format("%02X%02X%02X",
					math.floor(tagColor.R * 255),
					math.floor(tagColor.G * 255),
					math.floor(tagColor.B * 255)
				)
				props.PrefixText = string.format("<font color='%s'>%s</font> %s", colorHex, tagName, player.DisplayName)
			else
				props.PrefixText = player.DisplayName
			end
		end
	end

	return props
end
