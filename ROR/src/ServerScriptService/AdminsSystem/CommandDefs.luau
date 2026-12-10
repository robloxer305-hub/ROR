-- CommandDefs
-- Registers concrete commands into the CommandFramework

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Framework = require(script.Parent:WaitForChild("CommandFramework"))
local Admins = require(script.Parent:WaitForChild("AdminsModule"))

local systemMsgEvent = ReplicatedStorage:FindFirstChild("AdminSystemMessageEvent") or Instance.new("RemoteEvent")
systemMsgEvent.Name = "AdminSystemMessageEvent"
systemMsgEvent.Parent = ReplicatedStorage

local broadcastEvent = ReplicatedStorage:FindFirstChild("AdminBroadcastEvent") or Instance.new("RemoteEvent")
broadcastEvent.Name = "AdminBroadcastEvent"
broadcastEvent.Parent = ReplicatedStorage

local function msg(player, text)
	if systemMsgEvent then
		systemMsgEvent:FireClient(player, text)
	end
end

-- kick command
-- Kill: set target Humanoid health to 0
Framework.register({
	name = "kill",
	description = "Kill a player (Health = 0)",
	permission = "Mod",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		local function doKill(plr)
			local char = plr and plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then hum.Health = 0 end
		end
		if target == "__ALL__" then
			local n = 0
			for _, p in ipairs(Players:GetPlayers()) do doKill(p); n += 1 end
			msg(ctx.player, "Killed all players (" .. tostring(n) .. ")")
		else
			doKill(target)
			msg(ctx.player, "Killed " .. target.Name)
		end
	end,
})

-- RewardSpins: add to leaderstats.Spins
Framework.register({
	name = "RewardSpins",
	description = "Add spins to a player's leaderstats",
	permission = "Owner",
	aliases = {"rspins"},
	args = {
		{ name = "player", type = "player" },
		{ name = "amount", type = "number" },
	},
	run = function(ctx, args)
		local target = args[1]
		local amount = math.floor(tonumber(args[2] or 0))
		if amount == 0 then msg(ctx.player, "Usage: RewardSpins <player|all> <amount>"); return end
		local function addSpins(plr)
			local ls = plr:FindFirstChild("leaderstats")
			if not ls then ls = Instance.new("Folder"); ls.Name = "leaderstats"; ls.Parent = plr end
			local v = ls:FindFirstChild("Spins")
			if not v then v = Instance.new("IntValue"); v.Name = "Spins"; v.Value = 0; v.Parent = ls end
			v.Value = math.max(0, v.Value + amount)
		end
		if target == "__ALL__" then
			local c = 0
			for _, p in ipairs(Players:GetPlayers()) do addSpins(p); c += 1 end
			msg(ctx.player, "Gave +" .. tostring(amount) .. " Spins to all players (" .. tostring(c) .. ")")
		else
			addSpins(target)
			msg(ctx.player, "Gave +" .. tostring(amount) .. " Spins to " .. target.Name)
		end
	end,
})

-- RewardLuckySpins: add to leaderstats.LuckySpins
Framework.register({
	name = "RewardLuckySpins",
	description = "Add lucky spins to a player's leaderstats",
	permission = "Owner",
	aliases = {"rlspins", "rlucky"},
	args = {
		{ name = "player", type = "player" },
		{ name = "amount", type = "number" },
	},
	run = function(ctx, args)
		local target = args[1]
		local amount = math.floor(tonumber(args[2] or 0))
		if amount == 0 then msg(ctx.player, "Usage: RewardLuckySpins <player|all> <amount>"); return end
		local function addLSpins(plr)
			local ls = plr:FindFirstChild("leaderstats")
			if not ls then ls = Instance.new("Folder"); ls.Name = "leaderstats"; ls.Parent = plr end
			local v = ls:FindFirstChild("LuckySpins")
			if not v then v = Instance.new("IntValue"); v.Name = "LuckySpins"; v.Value = 0; v.Parent = ls end
			v.Value = math.max(0, v.Value + amount)
		end
		if target == "__ALL__" then
			local c = 0
			for _, p in ipairs(Players:GetPlayers()) do addLSpins(p); c += 1 end
			msg(ctx.player, "Gave +" .. tostring(amount) .. " LuckySpins to all players (" .. tostring(c) .. ")")
		else
			addLSpins(target)
			msg(ctx.player, "Gave +" .. tostring(amount) .. " LuckySpins to " .. target.Name)
		end
	end,
})

-- MaxHealth: set Humanoid MaxHealth (and Health) for target
Framework.register({
	name = "MaxHealth",
	description = "Set a player's Humanoid MaxHealth (and heal to full)",
	permission = "Mod",
	aliases = {"setmaxhp", "sethpmax"},
	args = {
		{ name = "player", type = "player" },
		{ name = "amount", type = "number" },
	},
	run = function(ctx, args)
		local target = args[1]
		local amount = tonumber(args[2])
		if not amount or amount <= 0 then msg(ctx.player, "Usage: MaxHealth <player|all> <amount>"); return end
		local function setMax(plr)
			local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.MaxHealth = amount; hum.Health = amount end
		end
		if target == "__ALL__" then
			local c = 0
			for _, p in ipairs(Players:GetPlayers()) do setMax(p); c += 1 end
			msg(ctx.player, "Set MaxHealth=" .. tostring(amount) .. " for all players (" .. tostring(c) .. ")")
		else
			setMax(target)
			msg(ctx.player, "Set MaxHealth=" .. tostring(amount) .. " for " .. target.Name)
		end
	end,
})

-- Heal: set Health to MaxHealth for target
Framework.register({
	name = "Heal",
	description = "Heal player to full health",
	permission = "Mod",
	aliases = {"healhp"},
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		local function heal(plr)
			local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.Health = hum.MaxHealth end
		end
		if target == "__ALL__" then
			local c = 0
			for _, p in ipairs(Players:GetPlayers()) do heal(p); c += 1 end
			msg(ctx.player, "Healed all players (" .. tostring(c) .. ")")
		else
			heal(target)
			msg(ctx.player, "Healed " .. target.Name)
		end
	end,
})

Framework.register({
	name = "kick",
	description = "Kick a player",
	permission = "Owner",
	args = {
		{ name = "player", type = "player" },
		{ name = "reason", type = "message", optional = true },
	},
	run = function(ctx, args)
		local plr = args[1]
		local reason = args[2]
		if plr and plr.Kick then
			plr:Kick(reason or "Kicked by admin.")
			msg(ctx.player, "Kicked " .. plr.Name)
		else
			msg(ctx.player, "Failed to kick: invalid player")
		end
	end,
})

-- tp command
Framework.register({
	name = "tp",
	description = "Teleport to a player (or move all players to you if target is 'all')",
	permission = "Mod",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		local me = ctx.player
		local pChar = me.Character
		if not pChar then msg(me, "Teleport failed. Your character isn't loaded."); return end
		local pHRP = pChar:FindFirstChild("HumanoidRootPart")
		if not pHRP then msg(me, "Teleport failed. Your HRP not found."); return end
		if target == "__ALL__" then
			local moved = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= me then
					local tChar = plr.Character
					local tHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")
					if tHRP then
						tChar:PivotTo(pHRP.CFrame)
						moved += 1
					end
				end
			end
			msg(me, "Teleported all players to you (" .. tostring(moved) .. ")")
			return
		end
		local tChar = target and target.Character
		local tHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")
		if target and tHRP then
			pChar:PivotTo(tHRP.CFrame)
			msg(me, "Teleported to " .. target.Name)
		else
			msg(me, "Teleport failed. Ensure both players are loaded.")
		end
	end,
	description = "Teleport to a player (or move all players to you if target is 'all')",
	permission = "Mod",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		local me = ctx.player
		local pChar = me.Character
		if not pChar then msg(me, "Teleport failed. Your character isn't loaded."); return end
		local pHRP = pChar:FindFirstChild("HumanoidRootPart")
		if not pHRP then msg(me, "Teleport failed. Your HRP not found."); return end
		if target == "__ALL__" then
			local moved = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= me then
					local tChar = plr.Character
					local tHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")
					if tHRP then
						tChar:PivotTo(pHRP.CFrame)
						moved += 1
					end
				end
			end
			msg(me, "Teleported all players to you (" .. tostring(moved) .. ")")
			return
		end
		local tChar = target and target.Character
		local tHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")
		if target and tHRP then
			pChar:PivotTo(tHRP.CFrame)
			msg(me, "Teleported to " .. target.Name)
		else
			msg(me, "Teleport failed. Ensure both players are loaded.")
		end
	end,
})

-- RewardStyleSlot: grant next locked style slot (2..4) to a player
Framework.register({
	name = "RewardStyleSlot",
	description = "Grant the next locked style slot to a player",
	permission = "Owner",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		if not target then
			msg(ctx.player, "Usage: RewardStyleSlot <player>")
			return
		end
		if target == "__ALL__" then
			msg(ctx.player, "RewardStyleSlot does not support 'all'. Select a single player.")
			return
		end
		local bf = ServerStorage:FindFirstChild("AdminGrantNextSlot")
		if not bf or not bf:IsA("BindableFunction") then
			msg(ctx.player, "RewardStyleSlot service not available")
			return
		end
		local ok, granted = pcall(function()
			return bf:Invoke(target)
		end)
		if not ok then
			msg(ctx.player, "Failed to grant style slot: " .. tostring(granted))
			return
		end
		granted = tonumber(granted) or 0
		if granted > 0 then
			msg(ctx.player, "Granted style slot " .. tostring(granted) .. " to " .. target.Name)
		else
			msg(ctx.player, target.Name .. " already owns all style slots")
		end
	end,
})

-- announce command
Framework.register({
	name = "announce",
	description = "Broadcast a message to all players",
	permission = "Mod",
	args = {
		{ name = "message", type = "message" },
	},
	run = function(ctx, args)
		local text = args[1]
		if not text or text == "" then
			msg(ctx.player, "Usage: /announce <message>")
			return
		end
		-- Parse optional leading tags: [color=#RRGGBB|name] [font=FontName]
		local color3
		local fontName
		local consumed = true
		while consumed do
			consumed = false
			local c = string.match(text, "^%s*%[color%s*=%s*([^%]]+)%]%s*(.*)$")
			if c then
				local rest = string.match(text, "^%s*%[color%s*=%s*[^%]]+%]%s*(.*)$") or ""
				local v = string.lower((string.match(text, "^%s*%[color%s*=%s*([^%]]+)%]") or ""))
				local map = {
					red = Color3.fromRGB(255,0,0),
					green = Color3.fromRGB(0,255,0),
					blue = Color3.fromRGB(0,0,255),
					yellow = Color3.fromRGB(255,255,0),
					cyan = Color3.fromRGB(0,255,255),
					magenta = Color3.fromRGB(255,0,255),
					white = Color3.fromRGB(255,255,255),
					black = Color3.fromRGB(0,0,0),
					orange = Color3.fromRGB(255,165,0),
					purple = Color3.fromRGB(128,0,128),
				}
				if string.sub(v,1,1) == "#" then
					local hex = string.sub(v,2)
					if #hex == 6 then
						local r = tonumber(string.sub(hex,1,2),16)
						local g = tonumber(string.sub(hex,3,4),16)
						local b = tonumber(string.sub(hex,5,6),16)
						if r and g and b then color3 = Color3.fromRGB(r,g,b) end
					end
				elseif map[v] then
					color3 = map[v]
				end
				text = rest
				consumed = true
			end
			local f = string.match(text, "^%s*%[font%s*=%s*([^%]]+)%]%s*(.*)$")
			if f then
				fontName = string.match(text, "^%s*%[font%s*=%s*([^%]]+)%]")
				text = string.match(text, "^%s*%[font%s*=%s*[^%]]+%]%s*(.*)$") or text
				consumed = true
			end
		end

		-- Also support trailing hashtag tokens: ... #Red #Michroma or #FF0000 #Gotham
		-- We process from the end; first hashtag matching a color or hex sets color, the other sets font
		do
			local words = {}
			for w in string.gmatch(text, "%S+") do table.insert(words, w) end
			local map = {
				red = Color3.fromRGB(255,0,0),
				green = Color3.fromRGB(0,255,0),
				blue = Color3.fromRGB(0,0,255),
				yellow = Color3.fromRGB(255,255,0),
				cyan = Color3.fromRGB(0,255,255),
				magenta = Color3.fromRGB(255,0,255),
				white = Color3.fromRGB(255,255,255),
				black = Color3.fromRGB(0,0,0),
				orange = Color3.fromRGB(255,165,0),
				purple = Color3.fromRGB(128,0,128),
			}
			local i = #words
			local consumedCount = 0
			while i >= 1 do
				local token = words[i]
				if string.sub(token,1,1) == "#" then
					local raw = string.sub(token,2)
					local lower = string.lower(raw)
					if not color3 then
						if #raw == 6 and raw:match("^[%da-fA-F]+$") then
							local r = tonumber(string.sub(raw,1,2),16)
							local g = tonumber(string.sub(raw,3,4),16)
							local b = tonumber(string.sub(raw,5,6),16)
							if r and g and b then color3 = Color3.fromRGB(r,g,b) consumedCount += 1 words[i] = nil end
						elseif map[lower] then
							color3 = map[lower]
							consumedCount += 1
							words[i] = nil
						else
							-- not a color; treat as font if font missing
							if not fontName and raw ~= "" then
								fontName = raw
								consumedCount += 1
								words[i] = nil
							else
								break
							end
						end
					else
						-- color already set; consider this one a font if not set
						if not fontName and raw ~= "" then
							fontName = raw
							consumedCount += 1
							words[i] = nil
						else
							break
						end
					end
					i -= 1
				else
					break
				end
			end
			if consumedCount > 0 then
				local remain = {}
				for _, w in ipairs(words) do if w ~= nil then table.insert(remain, w) end end
				text = table.concat(remain, " ")
			end
		end
		broadcastEvent:FireAllClients({ type = "announce", from = ctx.player.Name, text = text, color = color3, font = fontName })
	end,
})

-- bring command (teleport target to you)
Framework.register({
	name = "bring",
	description = "Teleport the target player to you (or bring everyone if target is 'all')",
	permission = "Mod",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		local me = ctx.player
		local pChar = me.Character
		local pHRP = pChar and pChar:FindFirstChild("HumanoidRootPart")
		if not pHRP then msg(me, "Bring failed. Your HRP not found."); return end
		if target == "__ALL__" then
			local brought = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= me then
					local tChar = plr.Character
					if tChar then
						tChar:PivotTo(pHRP.CFrame)
						brought += 1
					end
				end
			end
			msg(me, "Brought all players (" .. tostring(brought) .. ")")
			return
		end
		local tChar = target and target.Character
		if target and tChar then
			tChar:PivotTo(pHRP.CFrame)
			msg(me, "Brought " .. target.Name)
		else
			msg(me, "Bring failed. Ensure both players are loaded.")
		end
	end,
})

-- RewardYen: add Yen to player's leaderstats
Framework.register({
	name = "RewardYen",
	description = "Add Yen to a player's leaderstats",
	permission = "Owner",
	aliases = {"ryen"},
	args = {
		{ name = "player", type = "player" },
		{ name = "amount", type = "number" },
	},
	run = function(ctx, args)
		local target = args[1]
		local amount = tonumber(args[2]) or 0
		if not target or amount == 0 then
			msg(ctx.player, "Usage: RewardYen <player> <amount>")
			return
		end
		local function grant(plr)
			local ls = plr:FindFirstChild("leaderstats")
			if not ls then
				ls = Instance.new("Folder")
				ls.Name = "leaderstats"
				ls.Parent = plr
			end
			local yen = ls:FindFirstChild("Yen")
			if not yen then
				yen = Instance.new("IntValue")
				yen.Name = "Yen"
				yen.Value = 0
				yen.Parent = ls
			end
			yen.Value = math.max(0, yen.Value + math.floor(amount))
		end
		if target == "__ALL__" then
			local count = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				grant(plr)
				count += 1
			end
			msg(ctx.player, "Rewarded Yen to all players: +" .. tostring(math.floor(amount)) .. " (" .. tostring(count) .. ")")
		else
			grant(target)
			msg(ctx.player, "Rewarded Yen to " .. target.Name .. ": +" .. tostring(math.floor(amount)))
		end
	end,
})

-- RewardExp: add Exp to player's leaderstats
Framework.register({
	name = "RewardExp",
	description = "Add Exp to a player's leaderstats",
	permission = "Owner",
	aliases = {"rexp"},
	args = {
		{ name = "player", type = "player" },
		{ name = "amount", type = "number" },
	},
	run = function(ctx, args)
		local target = args[1]
		local amount = tonumber(args[2]) or 0
		if not target or amount == 0 then
			msg(ctx.player, "Usage: RewardExp <player> <amount>")
			return
		end
		local function grant(plr)
			local ls = plr:FindFirstChild("leaderstats")
			if not ls then
				ls = Instance.new("Folder")
				ls.Name = "leaderstats"
				ls.Parent = plr
			end
			local exp = ls:FindFirstChild("Exp")
			if not exp then
				exp = Instance.new("IntValue")
				exp.Name = "Exp"
				exp.Value = 0
				exp.Parent = ls
			end
			exp.Value = math.max(0, exp.Value + math.floor(amount))
		end
		if target == "__ALL__" then
			local count = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				grant(plr)
				count += 1
			end
			msg(ctx.player, "Rewarded Exp to all players: +" .. tostring(math.floor(amount)) .. " (" .. tostring(count) .. ")")
		else
			grant(target)
			msg(ctx.player, "Rewarded Exp to " .. target.Name .. ": +" .. tostring(math.floor(amount)))
		end
	end,
})

-- RewardStyle: give a Tool from ReplicatedStorage.Styles to the player
Framework.register({
	name = "RewardStyle",
	description = "Give a style/tool to a player from ReplicatedStorage.Styles",
	permission = "Owner",
	aliases = {"rstyle"},
	args = {
		{ name = "player", type = "player" },
		{ name = "style", type = "message" },
	},
	run = function(ctx, args)
		local target = args[1]
		local styleName = tostring(args[2] or "")
		if not target or styleName == "" then
			msg(ctx.player, "Usage: RewardStyle <player> <ToolName>")
			return
		end
		local repo = ReplicatedStorage:FindFirstChild("Styles")
		if not repo then
			msg(ctx.player, "Styles folder not found in ReplicatedStorage")
			return
		end
		local function resolveTool()
			local t = repo:FindFirstChild(styleName)
			if not t then
				local needle = string.lower(styleName)
				for _, child in ipairs(repo:GetChildren()) do
					if string.find(string.lower(child.Name), needle, 1, true) == 1 then
						t = child
						break
					end
				end
			end
			return t
		end
		local tool = resolveTool()
		if not tool or not tool:IsA("Tool") then
			msg(ctx.player, "Style '" .. styleName .. "' not found or is not a Tool")
			return
		end
		-- build a set of all style tool names to allow replacement/no-dupe behavior
		local styleNames = {}
		for _, child in ipairs(repo:GetChildren()) do
			if child:IsA("Tool") then
				styleNames[child.Name] = true
			end
		end
		local function detectCurrentStyle(plr)
			-- find any existing style in Backpack or Character and return its name (first match)
			local backpack = plr:FindFirstChildOfClass("Backpack") or plr:WaitForChild("Backpack")
			for _, t in ipairs(backpack:GetChildren()) do
				if t:IsA("Tool") and styleNames[t.Name] then
					return t.Name
				end
			end
			local char = plr.Character
			if char then
				for _, t in ipairs(char:GetChildren()) do
					if t:IsA("Tool") and styleNames[t.Name] then
						return t.Name
					end
				end
			end
			return nil
		end
		local function purgeExistingStyles(plr)
			-- remove existing style tools from Backpack and Character
			local backpack = plr:FindFirstChildOfClass("Backpack") or plr:WaitForChild("Backpack")
			for _, t in ipairs(backpack:GetChildren()) do
				if t:IsA("Tool") and styleNames[t.Name] then
					t:Destroy()
				end
			end
			local char = plr.Character
			if char then
				for _, t in ipairs(char:GetChildren()) do
					if t:IsA("Tool") and styleNames[t.Name] then
						t:Destroy()
					end
				end
			end
			return backpack
		end
		local function give(plr)
			-- remember previous style, then replace
			local prev = detectCurrentStyle(plr)
			local backpack = purgeExistingStyles(plr)
			local clone = tool:Clone()
			clone.Parent = backpack
			-- set attributes for restore
			if prev and prev ~= "" then
				pcall(function()
					plr:SetAttribute("PrevStyle", prev)
				end)
			end
			pcall(function()
				plr:SetAttribute("CurrentStyle", tool.Name)
			end)
		end
		if target == "__ALL__" then
			local count = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				give(plr)
				count += 1
			end
			msg(ctx.player, "Gave style '" .. tool.Name .. "' to all players (" .. tostring(count) .. ")")
		else
			give(target)
			msg(ctx.player, "Gave style '" .. tool.Name .. "' to " .. target.Name)
		end
	end,
})

-- RestoreStyle: swap player back to their previous style stored in attributes
Framework.register({
	name = "RestoreStyle",
	description = "Restore a player's previous style (undo RewardStyle)",
	permission = "Mod",
	aliases = {"restyle"},
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		if not target then
			msg(ctx.player, "Usage: RestoreStyle <player>")
			return
		end
		if target == "__ALL__" then
			msg(ctx.player, "RestoreStyle does not support 'all'. Select a single player.")
			return
		end
		local prev = target:GetAttribute("PrevStyle")
		local cur = target:GetAttribute("CurrentStyle")
		if not prev or prev == "" then
			msg(ctx.player, "No previous style recorded for " .. target.Name)
			return
		end
		local repo = ReplicatedStorage:FindFirstChild("Styles")
		if not repo then
			msg(ctx.player, "Styles folder not found in ReplicatedStorage")
			return
		end
		local tool = repo:FindFirstChild(prev)
		if not tool or not tool:IsA("Tool") then
			msg(ctx.player, "Previous style '" .. tostring(prev) .. "' not found")
			return
		end
		-- Build style set for purge
		local styleNames = {}
		for _, child in ipairs(repo:GetChildren()) do
			if child:IsA("Tool") then styleNames[child.Name] = true end
		end
		-- Purge current styles
		local backpack = target:FindFirstChildOfClass("Backpack") or target:WaitForChild("Backpack")
		for _, t in ipairs(backpack:GetChildren()) do
			if t:IsA("Tool") and styleNames[t.Name] then t:Destroy() end
		end
		local char = target.Character
		if char then
			for _, t in ipairs(char:GetChildren()) do
				if t:IsA("Tool") and styleNames[t.Name] then t:Destroy() end
			end
		end
		-- Give previous tool
		local clone = tool:Clone()
		clone.Parent = backpack
		-- Swap attributes: prev becomes current, current becomes prev
		pcall(function()
			target:SetAttribute("PrevStyle", cur or "")
			target:SetAttribute("CurrentStyle", tool.Name)
		end)
		msg(ctx.player, "Restored previous style '" .. tool.Name .. "' for " .. target.Name)
	end,
})

-- DebugSlotGrants: show server view of slot ownership/grants for a player
Framework.register({
	name = "DebugSlotGrants",
	description = "Inspect server slot ownership/grants for a player",
	permission = "Mod",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		if not target or target == "__ALL__" then
			msg(ctx.player, "Usage: DebugSlotGrants <player>")
			return
		end
		local bf = ServerStorage:FindFirstChild("AdminDebugSlotState")
		if not bf or not bf:IsA("BindableFunction") then
			msg(ctx.player, "Debug service not available")
			return
		end
		local ok, state = pcall(function()
			return bf:Invoke(target)
		end)
		if not ok or type(state) ~= "table" then
			msg(ctx.player, "Debug failed: " .. tostring(state))
			return
		end
		local function fmt(tbl)
			if typeof(tbl) ~= "table" then return tostring(tbl) end
			local parts = {}
			for k,v in pairs(tbl) do table.insert(parts, tostring(k).."="..tostring(v)) end
			return "{"..table.concat(parts, ", ").."}"
		end
		msg(ctx.player, "merged=" .. fmt(state.merged))
		msg(ctx.player, "grantedCache=" .. fmt(state.grantedCache))
		msg(ctx.player, "ownershipCache=" .. fmt(state.ownershipCache))
		msg(ctx.player, "attrs=" .. fmt(state.attrs))
		msg(ctx.player, "activeSlot=" .. tostring(state.activeSlot))
	end,
})

-- Knock: knock a player using RefrenceGripnKnockSys (_G.AllLoadedCharacters)
Framework.register({
	name = "Knock",
	description = "Knock a player (uses Grip/Knock system)",
	permission = "Mod",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		local function doKnock(plr)
			if not plr then return false end
			local map = _G and _G.AllLoadedCharacters
			local data = map and plr.Character and map[plr.Character]
			if data and type(data.SetKnocked) == "function" then
				data:SetKnocked()
				return true
			end
			return false
		end
		if target == "__ALL__" then
			local n = 0
			for _, p in ipairs(Players:GetPlayers()) do
				if doKnock(p) then n += 1 end
			end
			msg(ctx.player, "Knocked all players using Grip/Knock system (" .. tostring(n) .. ")")
		else
			local ok = doKnock(target)
			if ok then
				msg(ctx.player, "Knocked " .. target.Name)
			else
				msg(ctx.player, "Failed to knock (module data not ready for " .. target.Name .. ")")
			end
		end
	end,
})

-- UnKnock: restore a player from knocked state using RefrenceGripnKnockSys
Framework.register({
	name = "UnKnock",
	description = "Un-knock a player (restore from knocked state)",
	permission = "Mod",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		local function doUnKnock(plr)
			if not plr then return false end
			local map = _G and _G.AllLoadedCharacters
			local data = map and plr.Character and map[plr.Character]
			if data and type(data.UnKnock) == "function" then
				data:UnKnock()
				return true
			end
			return false
		end
		if target == "__ALL__" then
			local n = 0
			for _, p in ipairs(Players:GetPlayers()) do
				if doUnKnock(p) then n += 1 end
			end
			msg(ctx.player, "UnKnocked all players (" .. tostring(n) .. ")")
		else
			local ok = doUnKnock(target)
			if ok then
				msg(ctx.player, "UnKnocked " .. target.Name)
			else
				msg(ctx.player, "Failed to unknock (module data not ready for " .. target.Name .. ")")
			end
		end
	end,
})

-- Ensure a session-scoped BanList container exists
local BanListFolder = ServerStorage:FindFirstChild("AdminBanList")
if not BanListFolder or not BanListFolder:IsA("Folder") then
	if BanListFolder and not BanListFolder:IsA("Folder") then BanListFolder:Destroy() end
	BanListFolder = Instance.new("Folder")
	BanListFolder.Name = "AdminBanList"
	BanListFolder.Parent = ServerStorage
end

local function isBannedUserId(userId)
	return BanListFolder:FindFirstChild(tostring(userId)) ~= nil
end

local function addBan(userId)
	local key = tostring(userId)
	if not BanListFolder:FindFirstChild(key) then
		local v = Instance.new("StringValue")
		v.Name = key
		v.Value = key
		v.Parent = BanListFolder
	end
end

local function removeBan(userId)
	local inst = BanListFolder:FindFirstChild(tostring(userId))
	if inst then inst:Destroy() end
end

-- ban: add to session ban list and kick immediately
Framework.register({
	name = "ban",
	description = "Ban a player for this server session and kick them",
	permission = "Owner",
	args = {
		{ name = "player", type = "player" },
		{ name = "reason", type = "message", optional = true },
	},
	run = function(ctx, args)
		local target = args[1]
		local reason = args[2] or "Banned by admin."
		local function doBan(plr)
			if not plr then return end
			addBan(plr.UserId)
			if plr.Kick then pcall(function() plr:Kick(reason) end) end
		end
		if target == "__ALL__" then
			for _, p in ipairs(Players:GetPlayers()) do doBan(p) end
			msg(ctx.player, "Banned all players in this session")
		else
			doBan(target)
			msg(ctx.player, "Banned " .. target.Name .. " (session)")
		end
	end,
})

-- unban: remove from session ban list
Framework.register({
	name = "unban",
	description = "Unban a player for this server session",
	permission = "Owner",
	args = {
		{ name = "player", type = "player" },
	},
	run = function(ctx, args)
		local target = args[1]
		local function doUnban(plr)
			if not plr then return end
			removeBan(plr.UserId)
		end
		if target == "__ALL__" then
			for _, p in ipairs(Players:GetPlayers()) do doUnban(p) end
			msg(ctx.player, "Unbanned all players in this session")
		else
			doUnban(target)
			msg(ctx.player, "Unbanned " .. target.Name .. " (session)")
		end
	end,
})

-- damage: reduce Humanoid health by amount
Framework.register({
	name = "damage",
	description = "Damage a player's Humanoid by amount",
	permission = "Mod",
	args = {
		{ name = "player", type = "player" },
		{ name = "amount", type = "number" },
	},
	run = function(ctx, args)
		local target = args[1]
		local amount = tonumber(args[2]) or 0
		if amount <= 0 then msg(ctx.player, "Usage: damage <player|all> <amount>") return end
		local function doDamage(plr)
			local hum = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = math.max(0, hum.Health - amount)
			end
		end
		if target == "__ALL__" then
			local n = 0
			for _, p in ipairs(Players:GetPlayers()) do doDamage(p); n += 1 end
			msg(ctx.player, "Damaged all players by " .. tostring(amount) .. " (" .. tostring(n) .. ")")
		else
			doDamage(target)
			msg(ctx.player, "Damaged " .. target.Name .. " by " .. tostring(amount))
		end
	end,
})

return true
