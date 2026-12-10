-- AdminCommandLogger
-- Sends admin command usage to a Discord webhook.
-- Configure WEBHOOK_URL below.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Logger = {}
Logger.__index = Logger

-- TODO: Set your Discord webhook URL here
local WEBHOOK_URL = "https://discord.com/api/webhooks/1441825367752183920/m3D7w1MihOHzJciN575DP6VEP_L7_2hHX1uOM2-rjSkbXsIIVmasxSeSIoUVq6TDWzc9"

-- Simple in-memory queue to avoid blocking AdminServerHandler
local queue = {}
local flushing = false
local MAX_BATCH = 5
local RETRY_DELAY = 2

local function enqueue(payload)
	table.insert(queue, payload)
	if not flushing then
		flushing = true
		task.spawn(function()
			while #queue > 0 do
				local batch = {}
				for i = 1, math.min(MAX_BATCH, #queue) do
					table.insert(batch, table.remove(queue, 1))
				end
				local ok, err = pcall(function()
					local content = {
						username = "Admin Commands Log",
						embeds = batch,
					}
					HttpService:PostAsync(WEBHOOK_URL, HttpService:JSONEncode(content), Enum.HttpContentType.ApplicationJson)
				end)
				if not ok then
					-- retry once after a short delay
					task.wait(RETRY_DELAY)
					pcall(function()
						local content = { username = "Admin Commands Log", embeds = batch }
						HttpService:PostAsync(WEBHOOK_URL, HttpService:JSONEncode(content), Enum.HttpContentType.ApplicationJson)
					end)
				end
				task.wait(0.25)
			end
			flushing = false
		end)
	end
end

local function truncate(str, max)
	str = tostring(str or "")
	if #str <= max then return str end
	return string.sub(str, 1, max - 3) .. "..."
end

-- Public API: Logger.Log(player, rawText, ok, err)
function Logger.Log(player, rawText, ok, err)
	if WEBHOOK_URL == nil or WEBHOOK_URL == "" then
		return -- not configured
	end
	local userId = (player and player.UserId) or 0
	local name = (player and player.Name) or "?"
	local success = ok == true

	local description = string.format("`%s` (%d) used: `%s`\nResult: **%s**%s",
		name,
		userId,
		truncate(rawText or "", 1800),
		success and "OK" or "ERROR",
		(not success and ("\n```" .. truncate(tostring(err), 500) .. "```")) or ""
	)

	local color = success and 3066993 or 15158332 -- green/red
	local embed = {
		title = "Admin Command",
		description = description,
		color = color,
		timestamp = DateTime.now():ToIsoDate(),
		fields = {
			{ name = "PlaceId", value = tostring(game.PlaceId), inline = true },
			{ name = "JobId", value = truncate(game.JobId, 100), inline = true },
		}
	}

	enqueue(embed)
end

return Logger
