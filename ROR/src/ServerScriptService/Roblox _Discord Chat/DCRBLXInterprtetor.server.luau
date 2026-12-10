-- Roblox Server Script
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- RemoteEvent to display messages in Roblox
local ChatRemote = ReplicatedStorage:FindFirstChild("ChatRemote") or Instance.new("RemoteEvent")
ChatRemote.Name = "ChatRemote"
ChatRemote.Parent = ReplicatedStorage

-- Your middleman server URL
local SERVER_URL = "https://discord.com/api/webhooks/1441830544668102726/s2QDNfqcYrMsW3ANw09e0RxJDppxz_H9xTb_EF0Ff4AxynArLxKKqGsggfvFRv-iFkvq" -- Discord webhook URL
local AUTH_TOKEN = "" -- Not used for Discord webhooks
local IS_DISCORD_WEBHOOK = string.find(string.lower(SERVER_URL), "discord.com/api/webhooks") ~= nil

-- Send Roblox chat to Discord
Players.PlayerAdded:Connect(function(player)
	player.Chatted:Connect(function(msg)
		-- Filter message per Roblox policy before sending off-platform
		local okFiltered, filtered = pcall(function()
			local result = TextService:FilterStringAsync(msg, player.UserId, Enum.TextFilterContext.PublicChat)
			return result:GetNonChatStringForBroadcastAsync()
		end)

		if not okFiltered then
			warn("Chat filter failed: " .. tostring(filtered))
			return
		end

		-- Optionally cap length
		if #filtered > 500 then
			filtered = string.sub(filtered, 1, 500)
		end

		local request
		if IS_DISCORD_WEBHOOK then
			-- Discord webhook expects { content, username, embeds? }
			local payload = {
				content = string.format("[%s]: %s", player.Name, filtered),
				username = player.Name,
			}
			request = {
				Url = SERVER_URL,
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = HttpService:JSONEncode(payload),
			}
		else
			local payload = {
				player = player.Name,
				userId = player.UserId,
				message = filtered,
			}
			local json = HttpService:JSONEncode(payload)
			request = {
				Url = SERVER_URL .. "/fromRoblox",
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = json,
			}
			if AUTH_TOKEN ~= "" then
				request.Headers["Authorization"] = "Bearer " .. AUTH_TOKEN
			end
		end

		local okReq, res = pcall(function()
			return HttpService:RequestAsync(request)
		end)

		if not okReq then
			warn("HTTP request failed: " .. tostring(res))
			return
		end

		if not res.Success then
			warn(string.format("HTTP %d %s: %s", res.StatusCode or -1, res.StatusMessage or "", tostring(res.Body)))
		end
	end)
end)

-- Function to receive Discord messages (via your server)
local function receiveDiscordMessage(playerName, message)
	-- Fire to all players
	ChatRemote:FireAllClients(playerName, message)
end

-- Poll Discord->Roblox queue only when using a middleman server
if not IS_DISCORD_WEBHOOK then
	task.spawn(function()
		while true do
			task.wait(2)
			local req = {
				Url = SERVER_URL .. "/toRoblox",
				Method = "GET",
				Headers = {},
			}
			if AUTH_TOKEN ~= "" then
				req.Headers["Authorization"] = "Bearer " .. AUTH_TOKEN
			end

			local ok, res = pcall(function()
				return HttpService:RequestAsync(req)
			end)

			if ok and res.Success then
				-- Expecting JSON array of { playerName: string, message: string }
				local okDecode, data = pcall(function()
					return HttpService:JSONDecode(res.Body)
				end)
				if okDecode and typeof(data) == "table" then
					for _, item in ipairs(data) do
						local pName = item.playerName or item.player or "Discord"
						local msg = item.message
						if type(msg) == "string" and msg ~= "" then
							receiveDiscordMessage(pName, msg)
						end
					end
				end
			elseif ok then
				warn(string.format("Poll failed HTTP %d %s", res.StatusCode or -1, res.StatusMessage or ""))
			else
				warn("Poll request error: " .. tostring(res))
			end
		end
	end)
end
