-- AdminHandler (ServerScript)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local event = ReplicatedStorage:FindFirstChild("AdminCommandEvent") or Instance.new("RemoteEvent")
event.Name = "AdminCommandEvent"
event.Parent = ReplicatedStorage
local systemMsgEvent = ReplicatedStorage:FindFirstChild("AdminSystemMessageEvent") or Instance.new("RemoteEvent")
systemMsgEvent.Name = "AdminSystemMessageEvent"
systemMsgEvent.Parent = ReplicatedStorage
local broadcastEvent = ReplicatedStorage:FindFirstChild("AdminBroadcastEvent") or Instance.new("RemoteEvent")
broadcastEvent.Name = "AdminBroadcastEvent"
broadcastEvent.Parent = ReplicatedStorage
local statusFn = ReplicatedStorage:FindFirstChild("AdminStatusQuery") or Instance.new("RemoteFunction")
statusFn.Name = "AdminStatusQuery"
statusFn.Parent = ReplicatedStorage
local autocompleteFn = ReplicatedStorage:FindFirstChild("AdminAutocomplete") or Instance.new("RemoteFunction")
autocompleteFn.Name = "AdminAutocomplete"
autocompleteFn.Parent = ReplicatedStorage
local argHelpFn = ReplicatedStorage:FindFirstChild("AdminArgHelp") or Instance.new("RemoteFunction")
argHelpFn.Name = "AdminArgHelp"
argHelpFn.Parent = ReplicatedStorage

local ServerScriptService = game:GetService("ServerScriptService")
local Admins do
	local ok, mod = pcall(function()
		return script.Parent:FindFirstChild("AdminsModule")
	end)
	if ok and mod then
		Admins = require(mod)
	else
		Admins = require(ServerScriptService:WaitForChild("AdminsModule"))
	end
end
local Framework = require(script.Parent:WaitForChild("CommandFramework"))
local Logger = require(script.Parent:WaitForChild("AdminCommandLogger"))
do
	local ok, err = pcall(function()
		require(script.Parent:WaitForChild("CommandDefs"))
	end)
	if not ok then
		warn("Failed to load CommandDefs:", err)
	end
end

local function parse(text)
	local split = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(split, word)
	end
	return split
end

-- respond to client admin status queries
statusFn.OnServerInvoke = function(player)
	return Admins.IsAdmin(player.UserId) == true
end

-- autocomplete endpoint
autocompleteFn.OnServerInvoke = function(player, raw)
	if not Admins.IsAdmin(player.UserId) then return {} end
	local text = tostring(raw or "")
	if string.sub(text, 1, 1) == "/" then text = string.sub(text, 2) end
	local tokens = {}
	for w in string.gmatch(text, "%S+") do table.insert(tokens, w) end
	local first = string.lower(tokens[1] or "")
	-- If no tokens or we're still on the first token (and not an exact command name), return command name suggestions by prefix
	if #tokens == 0 or (tokens[1] and Framework._commands and not (Framework._commands[first] or Framework._commands[Framework._aliases[first] or ""])) then
		local items = Framework.listCommands(player)
		local out = {}
		-- primary names
		for _, it in ipairs(items) do
			local nm = string.lower(it.name)
			if first == "" or string.find(nm, first, 1, true) == 1 then
				table.insert(out, { kind = "command", value = it.name, hint = it.description })
			end
		end
		-- aliases
		for alias, primary in pairs(Framework._aliases or {}) do
			local def = Framework._commands and Framework._commands[primary]
			if def and (first == "" or string.find(alias, first, 1, true) == 1) then
				-- ensure player has permission to see this alias
				local fakeList = { { name = primary, description = def.description or "" } }
				for _, it in ipairs(fakeList) do
					if first == "" or string.find(alias, first, 1, true) == 1 then
						table.insert(out, { kind = "command", value = alias, hint = it.description })
					end
				end
			end
		end
		return out
	end
	-- Otherwise, delegate to framework for argument suggestions
	local ok, result = pcall(function()
		return Framework.suggest(player, text)
	end)
	if ok and type(result) == "table" then return result else return {} end
end

-- argument help endpoint: returns current command and active argument metadata
argHelpFn.OnServerInvoke = function(player, raw)
	if not Admins.IsAdmin(player.UserId) then return nil end
	local text = tostring(raw or "")
	if string.sub(text, 1, 1) == "/" then text = string.sub(text, 2) end
	local tokens = {}
	for word in string.gmatch(text, "%S+") do table.insert(tokens, word) end
	local cmdName = tokens[1] and string.lower(tokens[1]) or nil
	if not cmdName or cmdName == "" then return nil end
	local def = Framework._commands and Framework._commands[cmdName]
	if not def then return nil end
	local argIndex = math.max(0, #tokens - 1) + 1
	local schema = def.args or {}
	if argIndex > #schema then
		local payload = { command = cmdName, argIndex = argIndex, arg = nil, args = schema }
		if cmdName == "announce" then
			payload.format = "announce message #textcolor #textfont"
			payload.hint = "Optional: add #ColorName|#RRGGBB and #FontName at the end"
			payload.example = "announce Hello world #Red #Gotham"
		end
		return payload
	end
	local argDef = schema[argIndex]
	local payload = { command = cmdName, argIndex = argIndex, arg = argDef, args = schema }
	if cmdName == "announce" then
		payload.format = "announce message #textcolor #textfont"
		payload.hint = "Message supports trailing #Color and #Font tags"
		payload.example = "announce Your text here #FF0000 #Michroma"
	end
	return payload
end

-- simple rate limiter per player
local lastWindow = {}
local WINDOW_SECONDS = 1
local MAX_PER_WINDOW = 3

local function allowed(player)
	local now = os.clock()
	local rec = lastWindow[player] or {t = now, c = 0}
	if now - rec.t > WINDOW_SECONDS then
		rec.t = now
		rec.c = 0
	end
	rec.c += 1
	lastWindow[player] = rec
	return rec.c <= MAX_PER_WINDOW
end

event.OnServerEvent:Connect(function(player, rawText)
	if not Admins.IsAdmin(player.UserId) then
		return
	end

	if typeof(rawText) ~= "string" then return end
	rawText = string.sub(rawText, 1, 200)
	if string.match(rawText, "^%s*$") then return end

	if not allowed(player) then
		systemMsgEvent:FireClient(player, "Slow down: you're sending commands too quickly.")
		return
	end

	-- allow leading slash like "/kick user"
	if string.sub(rawText, 1, 1) == "/" then
		rawText = string.sub(rawText, 2)
	end
	local args = parse(rawText)
	local cmdToken = args[1]
	if not cmdToken then
		systemMsgEvent:FireClient(player, "No command provided.")
		return
	end

	local ok, err = Framework.execute(player, rawText)
	-- Log to Discord webhook (configure WEBHOOK_URL in AdminCommandLogger.lua)
	pcall(function()
		Logger.Log(player, rawText, ok, err)
	end)
	if not ok then
		if err then systemMsgEvent:FireClient(player, tostring(err)) end
	end
end)
