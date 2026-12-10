-- ServerScriptService/AbilityBusyDebug.server.lua

local Players = game:GetService("Players")

local function setBusy(character, value)
	if not character then return end
	character:SetAttribute("AbilityBusy", value == true)
end

local function handlePlayer(player)
	player.Chatted:Connect(function(msg)
		msg = string.lower(msg or "")
		local character = player.Character

		if msg == "!busy on" then
			setBusy(character, true)

		elseif msg == "!busy off" then
			setBusy(character, false)

		else
			local seconds = string.match(msg, "^!busy%s+(%d+)$")
			seconds = tonumber(seconds)
			if seconds then
				setBusy(character, true)
				task.delay(seconds, function()
					-- only clear if player/character still exists
					if player.Parent and player.Character then
						setBusy(player.Character, false)
					end
				end)
			end
		end
	end)
end

Players.PlayerAdded:Connect(handlePlayer)
for _, p in ipairs(Players:GetPlayers()) do
	handlePlayer(p)
end