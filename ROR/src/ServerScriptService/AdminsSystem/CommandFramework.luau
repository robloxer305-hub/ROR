-- CommandFramework
-- Self-contained minimal framework for registering commands,
-- parsing input, permission checks, and autocomplete.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Framework = {}
Framework._commands = {}
Framework._aliases = {}

-- Ranks and permission mapping
local Admins = require(script.Parent:WaitForChild("AdminsModule"))
local rankOrder = {
	Owner = 3,
	Admin = 2,
	Mod = 1,
}

local function getRankLevel(userId)
	local rank = Admins.GetRank(userId)
	return rankOrder[rank] or 0
end

local function hasPermission(userId, required)
	if required == nil then return true end
	local req = rankOrder[required] or math.huge
	return getRankLevel(userId) >= req
end

-- Tokenize (supports quoted strings "like this")
local function tokenize(text)
	local tokens = {}
	local i, len = 1, #text
	while i <= len do
		-- skip whitespace
		while i <= len and string.find(string.sub(text, i, i), "%s") do
			i = i + 1
		end
		if i > len then break end
		local ch = string.sub(text, i, i)
		if ch == '"' then
			-- quoted token
			i = i + 1
			local start = i
			while i <= len and string.sub(text, i, i) ~= '"' do
				i = i + 1
			end
			table.insert(tokens, string.sub(text, start, i - 1))
			if i <= len and string.sub(text, i, i) == '"' then i = i + 1 end
		else
			-- unquoted token
			local start = i
			while i <= len and not string.find(string.sub(text, i, i), "%s") do
				i = i + 1
			end
			table.insert(tokens, string.sub(text, start, i - 1))
		end
	end
	return tokens
end

-- Types and autocomplete providers
local Types = {}

Types.string = {
	coerce = function(value) return value end,
	suggest = function(part)
		return {}
	end,
}

Types.number = {
	coerce = function(value)
		local n = tonumber(value)
		if n == nil then return nil, "Expected number" end
		return n
	end,
	suggest = function(part)
		return {}
	end,
}

Types.message = {
	coerce = function(value)
		return value
	end,
	suggest = function(part)
		return {}
	end,
	greedy = true,
}

Types.player = {
	coerce = function(inputText)
		if typeof(inputText) == "Instance" and inputText:IsA("Player") then
			return inputText
		end
		local txt = tostring(inputText or "")
		if txt == "" then return nil, "Expected player name" end
		if string.lower(txt) == "all" then
			return "__ALL__"
		end
		local nameLower = string.lower(txt)
		-- exact (case-insensitive)
		for _, plr in ipairs(Players:GetPlayers()) do
			if string.lower(plr.Name) == nameLower then
				return plr
			end
		end
		-- prefix matches
		local matches = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if string.sub(string.lower(plr.Name), 1, #nameLower) == nameLower then
				table.insert(matches, plr)
			end
		end
		if #matches == 1 then
			return matches[1]
		elseif #matches > 1 then
			return nil, "Ambiguous player. Type more letters."
		else
			return nil, "Player not found"
		end
	end,
	suggest = function(part)
		local q = string.lower(tostring(part or ''))
		local out = {}
		-- include 'all' option
		if q == '' or string.find('all', q, 1, true) == 1 then
			table.insert(out, 'all')
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if q == '' or string.find(string.lower(plr.Name), q, 1, true) then
				table.insert(out, plr.Name)
			end
		end
		return out
	end,
}

-- Register a command
-- def = {
--   name = "kick",
--   description = "...",
--   permission = "Admin" | "Owner" | nil,
--   args = {
--     { name = "player", type = "player" },
--     { name = "reason", type = "message", optional = true },
--   },
--   run = function(ctx, args) end
-- }
function Framework.register(def)
	assert(def and def.name and def.run, "Invalid command def")
	local primary = string.lower(def.name)
	Framework._commands[primary] = def
	if type(def.aliases) == "table" then
		for _, a in ipairs(def.aliases) do
			local al = string.lower(tostring(a))
			if al ~= "" and al ~= primary then
				Framework._aliases[al] = primary
			end
		end
	end
end

-- Get list of commands (names and descriptions)
function Framework.listCommands(player)
	local result = {}
	for name, def in pairs(Framework._commands) do
		if hasPermission(player.UserId, def.permission) then
			table.insert(result, { name = name, description = def.description or "" })
		end
	end
	table.sort(result, function(a,b) return a.name < b.name end)
	return result
end

-- Suggest based on partial text
function Framework.suggest(player, raw)
	local rawText = raw or ""
	local text = rawText
	if string.sub(text, 1, 1) == "/" then text = string.sub(text, 2) end
	local endsWithSpace = string.match(rawText, "%s$") ~= nil
	local tokens = tokenize(text)
	local first = tokens[1] or ""
	if #tokens == 0 or text == "" then
		-- suggest commands
		local out = {}
		for _, item in ipairs(Framework.listCommands(player)) do
			table.insert(out, { kind = "command", value = item.name, hint = item.description })
		end
		return out
	end
	-- find command
	local cmdName = string.lower(first)
	local cmdDef = Framework._commands[cmdName] or Framework._commands[Framework._aliases[cmdName] or ""]
	if not cmdDef then
		-- Try unique prefix resolution if user typed a trailing space
		local matches = {}
		-- primary commands
		for _, item in ipairs(Framework.listCommands(player)) do
			if string.find(string.lower(item.name), cmdName, 1, true) == 1 then
				table.insert(matches, { name = item.name, description = item.description })
			end
		end
		-- aliases: include alias keys too
		for alias, primary in pairs(Framework._aliases) do
			local def = Framework._commands[primary]
			if def and hasPermission(player.UserId, def.permission) then
				if string.find(alias, cmdName, 1, true) == 1 then
					table.insert(matches, { name = alias, description = def.description or "" })
				end
			end
		end
		if endsWithSpace and #matches == 1 then
			-- treat as if the user selected this command and started args
			cmdName = Framework._aliases[matches[1].name] or matches[1].name
			cmdDef = Framework._commands[cmdName]
			tokens = { cmdName }
		else
			local out = {}
			for _, item in ipairs(matches) do
				table.insert(out, { kind = "command", value = item.name, hint = item.description })
			end
			return out
		end
	end
	-- If the user has typed only the command (primary or alias) without a space, remain in command suggestion mode
	if #tokens == 1 and not endsWithSpace then
		local matches = {}
		for _, item in ipairs(Framework.listCommands(player)) do
			if string.find(string.lower(item.name), cmdName, 1, true) == 1 then
				table.insert(matches, { name = item.name, description = item.description })
			end
		end
		for alias, primary in pairs(Framework._aliases) do
			local def = Framework._commands[primary]
			if def and hasPermission(player.UserId, def.permission) then
				if string.find(alias, cmdName, 1, true) == 1 then
					table.insert(matches, { name = alias, description = def.description or "" })
				end
			end
		end
		local out = {}
		for _, item in ipairs(matches) do
			table.insert(out, { kind = "command", value = item.name, hint = item.description })
		end
		return out
	end
	if not hasPermission(player.UserId, cmdDef.permission) then
		return {}
	end
	-- Resolve to primary command name for any special-case logic
	local primaryName = Framework._aliases[cmdName] or cmdName
	-- figure out which argument index
	local base = math.max(1, #tokens - 1) -- token[1] is command
	local argIndex = endsWithSpace and (base + 1) or base
	local schema = cmdDef.args or {}
	if argIndex > #schema then
		return {}
	end
	local argDef = schema[argIndex]
	if not argDef then return {} end
	local part = (endsWithSpace and "") or (tokens[#tokens] or "")

	-- Special autocomplete for RewardStyle: list tools in ReplicatedStorage.Styles
	if string.lower(primaryName) == "rewardstyle" and (argDef.type == "string") and (string.lower(argDef.name or "") == "style") then
		local q = string.lower(part or "")
		local out = {}
		local stylesFolder = ReplicatedStorage:FindFirstChild("Styles")
		if stylesFolder then
			for _, child in ipairs(stylesFolder:GetChildren()) do
				if child:IsA("Tool") then
					local nameLower = string.lower(child.Name)
					if q == "" or string.find(nameLower, q, 1, true) ~= nil then
						table.insert(out, { kind = "arg", value = child.Name, hint = "style" })
					end
				end
			end
		end
		return out
	end

	-- Special autocomplete for announce message trailing '#token': colors and fonts
	if string.lower(primaryName) == "announce" and (argDef.type == "message") and string.sub(part,1,1) == "#" then
		local frag = string.sub(part,2)
		local q = string.lower(frag)
		local out = {}
		-- color names
		local colors = {"Red","Green","Blue","Yellow","Cyan","Magenta","White","Black","Orange","Purple"}
		for _, name in ipairs(colors) do
			if q == "" or string.find(string.lower(name), q, 1, true) == 1 then
				table.insert(out, { kind = "arg", value = "#" .. name, hint = "color" })
			end
		end
		-- font names from Enum.Font
		local ok, items = pcall(function() return Enum.Font:GetEnumItems() end)
		if ok and type(items) == "table" then
			for _, item in ipairs(items) do
				local fname = item.Name
				if q == "" or string.find(string.lower(fname), q, 1, true) == 1 then
					table.insert(out, { kind = "arg", value = "#" .. fname, hint = "font" })
				end
			end
		end
		return out
	end

	local argType = argDef.type or "string"
	local typeDef = Types[argType] or Types.string
	local suggestions = typeDef.suggest(part)
	-- If completing RewardStyle's first player argument, hide 'all' to avoid mass-give mistakes
	if string.lower(primaryName) == "rewardstyle" and argType == "player" and argIndex == 1 then
		local filtered = {}
		for _, s in ipairs(suggestions) do
			if string.lower(tostring(s)) ~= "all" then
				table.insert(filtered, s)
			end
		end
		suggestions = filtered
	end
	local out = {}
	for _, s in ipairs(suggestions) do
		local hint = (argType == "player") and "player" or (argDef.name)
		table.insert(out, { kind = "arg", value = s, hint = hint })
	end
	return out
end

-- Execute a raw command string
function Framework.execute(player, raw)
	if not Admins.IsAdmin(player.UserId) then return false, "Not authorized" end
	local text = raw or ""
	if string.sub(text, 1, 1) == "/" then text = string.sub(text, 2) end
	local tokens = tokenize(text)
	local cmdName = tokens[1] and string.lower(tokens[1]) or nil
	if not cmdName or cmdName == "" then return false, "No command" end
	local primary = Framework._aliases[cmdName] or cmdName
	local def = Framework._commands[primary]
	if not def then return false, "Unknown command: " .. tostring(cmdName) end
	if not hasPermission(player.UserId, def.permission) then return false, "Insufficient permissions" end

	local schema = def.args or {}
	local args = {}
	local i = 1
	local tIndex = 2
	while i <= #schema do
		local a = schema[i]
		local val
		if a and Types[a.type] and Types[a.type].greedy then
			-- consume the rest
			local rest = {}
			for j = tIndex, #tokens do table.insert(rest, tokens[j]) end
			val = table.concat(rest, " ")
			if a.type ~= "message" then
				local coerced, err = Types[a.type].coerce(val)
				if not coerced then return false, err end
				val = coerced
			end
			args[#args+1] = val
			break
		else
			local tok = tokens[tIndex]
			if not tok then
				if a.optional then break else return false, (a.name .. " is required") end
			end
			if Types[a.type] then
				local coerced, err = Types[a.type].coerce(tok)
				if not coerced then return false, err end
				val = coerced
			else
				val = tok
			end
			args[#args+1] = val
			i = i + 1
			tIndex = tIndex + 1
		end
	end

	local ok, err = pcall(function()
		def.run({ player = player }, args)
	end)
	if not ok then return false, tostring(err) end
	return true
end

return Framework
