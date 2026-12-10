-- ServerStorage/ModuleScripts/GangService.lua
-- Enhanced: In-memory + DataStore persistence and rank/member management APIs.
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local DataStoreService = game:GetService("DataStoreService")
local GangService = {}
GangService.__index = GangService
local CREATION_COST = 5000
local NAME_MIN, NAME_MAX = 3, 20
-- Memory state
local Gangs = {}            -- [gangId] = { id, name, color, rankTextColor, createdAt, ownerUserId, ranks = { [rankId]={name, perms} }, members = { [userId]={rankId, joinedAt} } }
local NameIndex = {}        -- [normalizedName] = gangId
local PlayerIndex = {}      -- [userId] = { gangId, rankId }
local NextGangId = 1
-- DataStores
local GangStore = DataStoreService:GetDataStore("Gangs_v1")
local NameIndexStore = DataStoreService:GetDataStore("GangNameIndex_v1")
local PlayerIndexStore = DataStoreService:GetDataStore("PlayerGangIndex_v1")
-- Default ranks and permissions
local DefaultRanks = {
	Leader  = { name = "Leader",  perms = { invite=true, kick=true, promote=true, demote=true, editRanks=true, editConfig=true, disband=true } },
	Admin   = { name = "Admin",   perms = { invite=true, kick=true, promote=true, demote=true, editRanks=true, editConfig=true } },
	Member  = { name = "Member",  perms = { invite=false, kick=false, promote=false, demote=false, editRanks=false, editConfig=false } },
	Recruit = { name = "Recruit", perms = { invite=false, kick=false, promote=false, demote=false, editRanks=false, editConfig=false } },
}
local function normalizeName(name)
	return string.lower((name or ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$",""))
end
-- Allowed permission keys for ranks
local AllowedPerms = {
	invite = true,
	kick = true,
	promote = true,
	demote = true,
	editRanks = true,
	editConfig = true,
	disband = true,
}
local function sanitizePerms(perms)
	local out = {}
	for k, _ in pairs(AllowedPerms) do
		local v = perms and perms[k]
		out[k] = (v == true)
	end
	return out
end
local function isValidName(name)
	if typeof(name) ~= "string" then return false, "Invalid name" end
	if #name < NAME_MIN or #name > NAME_MAX then
		return false, ("Name must be %d-%d chars"):format(NAME_MIN, NAME_MAX)
	end
	if not name:match("^[%w ]+$") then
		return false, "Only letters, numbers, spaces"
	end
	return true
end
local function getLeaderstatsYen(p)
	local ls = p:FindFirstChild("leaderstats")
	if not ls then return nil end
	local function pickValue(inst)
		if inst and inst:IsA("ValueBase") and typeof(inst.Value) == "number" then
			return inst
		end
		return nil
	end
	return pickValue(ls:FindFirstChild("Yen")) or pickValue(ls:FindFirstChild("Cash"))
end
-- Public API
-- Persistence helpers
local function dsRetry(fn)
	local tries = 0
	while true do
		tries += 1
		local ok, res = pcall(fn)
		if ok then return true, res end
		if tries >= 3 then return false, res end
		task.wait(0.5 * tries)
	end
end
-- Serialization helpers (DataStore-safe)
local function serializeColor(color)
	if not color then return {r=1, g=1, b=1} end
	if typeof(color) == "table" then return color end -- Already serialized
	return {r=color.r, g=color.g, b=color.b}
end
local function deserializeColor(t)
	if not t then return Color3.new(1,1,1) end
	if typeof(t) == "Color3" then return t end
	return Color3.new(t.r or 1, t.g or 1, t.b or 1)
end
local function serializeGangTable(g)
	local out = {
		id = g.id,
		name = g.name,
		color = serializeColor(g.color),
		rankTextColor = serializeColor(g.rankTextColor),
		createdAt = g.createdAt,
		ownerUserId = g.ownerUserId,
		emblemId = g.emblemId,
		ranks = {},
		members = {},
	}
	-- ranks (string keys -> tables of primitives)
	for rid, r in pairs(g.ranks or {}) do
		out.ranks[rid] = { name = r.name, perms = r.perms or {} }
	end
	-- members (number keys -> string keys)
	for uid, info in pairs(g.members or {}) do
		out.members[tostring(uid)] = { rankId = info.rankId, joinedAt = info.joinedAt }
	end
	return out
end
local function deserializeGangTable(t)
	if not t then return nil end
	local g = {
		id = t.id,
		name = t.name,
		color = deserializeColor(t.color),
		rankTextColor = deserializeColor(t.rankTextColor),
		createdAt = t.createdAt,
		ownerUserId = t.ownerUserId,
		emblemId = t.emblemId,
		ranks = {},
		members = {},
	}
	for rid, r in pairs(t.ranks or {}) do
		g.ranks[rid] = { name = r.name, perms = r.perms or {} }
	end
	for uidStr, info in pairs(t.members or {}) do
		local uid = tonumber(uidStr)
		if uid then
			g.members[uid] = { rankId = info.rankId, joinedAt = info.joinedAt }
		end
	end
	return g
end
local function saveGang(g)
	if not g then return end
	local payload = serializeGangTable(g)
	dsRetry(function()
		return GangStore:SetAsync("Gang_" .. g.id, payload)
	end)
end
local function deleteGang(gangId)
	dsRetry(function()
		return GangStore:RemoveAsync("Gang_" .. gangId)
	end)
end
local function savePlayerIndex(userId)
	local pi = PlayerIndex[userId]
	dsRetry(function()
		if pi == nil then
			return PlayerIndexStore:RemoveAsync("PlayerGang_" .. userId)
		else
			return PlayerIndexStore:SetAsync("PlayerGang_" .. userId, pi)
		end
	end)
end
local function reserveName(normName, gangId)
	NameIndex[normName] = gangId
	dsRetry(function()
		return NameIndexStore:SetAsync("GangName_" .. normName, gangId)
	end)
end
local function releaseName(normName)
	NameIndex[normName] = nil
	dsRetry(function()
		return NameIndexStore:RemoveAsync("GangName_" .. normName)
	end)
end
local function loadGangFromStore(gangId)
	local ok, g = dsRetry(function()
		return GangStore:GetAsync("Gang_" .. gangId)
	end)
	if ok and g then
		local obj = deserializeGangTable(g)
		Gangs[gangId] = obj
		-- keep NextGangId ahead
		if gangId >= NextGangId then NextGangId = gangId + 1 end
		return obj
	end
	return nil
end
local function loadNameIndex(normName)
	local ok, gid = dsRetry(function()
		return NameIndexStore:GetAsync("GangName_" .. normName)
	end)
	if ok then
		NameIndex[normName] = gid
		return gid
	end
	return nil
end
local function loadPlayerIndex(userId)
	local ok, pi = dsRetry(function()
		return PlayerIndexStore:GetAsync("PlayerGang_" .. userId)
	end)
	if ok then
		PlayerIndex[userId] = pi
		return pi
	end
	return nil
end
function GangService.GetPlayerGang(userId)
	return PlayerIndex[userId]
end
function GangService.GetGang(gangId)
	return Gangs[gangId]
end
function GangService.GetGangSummary(gangId)
	local g = Gangs[gangId]
	if not g then return nil end
	local memberCount = 0
	for _ in pairs(g.members) do memberCount += 1 end
	return { id=g.id, name=g.name, color=g.color, ownerUserId=g.ownerUserId, memberCount=memberCount }
end
function GangService.HasPerm(userId, gangId, perm)
	local pi = PlayerIndex[userId]
	if not pi or pi.gangId ~= gangId then return false end
	local g = Gangs[gangId]
	if not g then return false end
	local rank = g.ranks[pi.rankId]
	if not rank then return false end
	return rank.perms[perm] == true
end
function GangService.CreateGang(player, rawName, color3)
	local userId = player.UserId
	local pi = PlayerIndex[userId]
	if pi and pi.gangId then
		-- If gang reference is stale, try to load; if still missing, clear it
		if not Gangs[pi.gangId] then
			local loaded = loadGangFromStore(pi.gangId)
			if not loaded then
				PlayerIndex[userId] = nil
				savePlayerIndex(userId)
			end
		end
		if PlayerIndex[userId] and PlayerIndex[userId].gangId then
			return false, "Already in a gang"
		end
	end
	local okName, msg = isValidName(rawName)
	if not okName then return false, msg end
	-- Text filter (simple try/catch)
	local success, _ = pcall(function()
		return TextService:FilterStringAsync(rawName, userId)
	end)
	if not success then
		-- ignore filter failures in this basic pass
	end
	local norm = normalizeName(rawName)
	if NameIndex[norm] == nil then
		-- check DS index in case of cold start
		loadNameIndex(norm)
	end
	if NameIndex[norm] then
		return false, "Name already taken"
	end
	local yenVal = getLeaderstatsYen(player)
	if not yenVal or yenVal.Value < CREATION_COST then
		return false, ("Requires %d Yen to create"):format(CREATION_COST)
	end
	-- Deduct
	yenVal.Value -= CREATION_COST
	-- Create gang
	local gangId = NextGangId
	NextGangId += 1
	local ranks = {
		Leader  = DefaultRanks.Leader,
		Admin   = DefaultRanks.Admin,
		Member  = DefaultRanks.Member,
		Recruit = DefaultRanks.Recruit,
	}
	local g = {
		id = gangId,
		name = rawName,
		color = color3 or Color3.fromRGB(255,255,255),
		rankTextColor = Color3.fromRGB(255, 255, 255), -- Default white text color
		createdAt = os.time(),
		ownerUserId = userId,
		ranks = ranks,
		members = {},
	}
	Gangs[gangId] = g
	reserveName(norm, gangId)
	-- Add creator as Leader
	g.members[userId] = { rankId = "Leader", joinedAt = os.time() }
	PlayerIndex[userId] = { gangId = gangId, rankId = "Leader" }
	savePlayerIndex(userId)
	-- persist gang
	saveGang(g)
	return true, gangId
end
function GangService.LeaveGang(userId)
	local pi = PlayerIndex[userId]
	if not pi then return false, "Not in a gang" end
	local g = Gangs[pi.gangId]
	if not g then
		PlayerIndex[userId] = nil
		savePlayerIndex(userId)
		return true
	end
	if g.ownerUserId == userId then
		return false, "Leader must disband instead"
	end
	g.members[userId] = nil
	PlayerIndex[userId] = nil
	saveGang(g)
	savePlayerIndex(userId)
	return true
end
function GangService.DisbandGang(userId)
	local pi = PlayerIndex[userId]
	if not pi then return false, "Not in a gang" end
	local g = Gangs[pi.gangId]
	if not g then
		PlayerIndex[userId] = nil
		savePlayerIndex(userId)
		return true
	end
	if g.ownerUserId ~= userId then
		return false, "Only owner can disband"
	end
	-- Remove all members
	for uid in pairs(g.members) do
		if PlayerIndex[uid] then
			PlayerIndex[uid] = nil
			savePlayerIndex(uid)
		end
	end
	-- Name index cleanup
	releaseName(normalizeName(g.name))
	Gangs[g.id] = nil
	deleteGang(g.id)
	return true
end
-- Simple invite cache: invites[targetUserId] = { fromUserId=..., gangId=..., expiresAt=... }
local Invites = {}
function GangService.InvitePlayer(fromUserId, targetUserId)
	local pi = PlayerIndex[fromUserId]
	if not pi then return false, "You are not in a gang" end
	if not GangService.HasPerm(fromUserId, pi.gangId, "invite") and fromUserId ~= (Gangs[pi.gangId] and Gangs[pi.gangId].ownerUserId) then
		return false, "No permission to invite"
	end
	if PlayerIndex[targetUserId] then
		return false, "Player already in a gang"
	end
	Invites[targetUserId] = { fromUserId = fromUserId, gangId = pi.gangId, expiresAt = os.time() + 120 }
	return true, pi.gangId
end
function GangService.RespondInvite(targetUserId, accept)
	local inv = Invites[targetUserId]
	if not inv or os.time() > inv.expiresAt then
		Invites[targetUserId] = nil
		return false, "No active invite"
	end
	if not accept then
		Invites[targetUserId] = nil
		return true, "Declined"
	end
	if PlayerIndex[targetUserId] then
		Invites[targetUserId] = nil
		return false, "You joined another gang"
	end
	local g = Gangs[inv.gangId]
	if not g then
		Invites[targetUserId] = nil
		return false, "Gang no longer exists"
	end 
	g.members[targetUserId] = { rankId = "Recruit", joinedAt = os.time() }
	PlayerIndex[targetUserId] = { gangId = g.id, rankId = "Recruit" }
	saveGang(g)
	savePlayerIndex(targetUserId)
	Invites[targetUserId] = nil
	return true, g.id
end
-- Load player state from DataStore (on join)
function GangService.LoadPlayerState(userId)
	local pi = PlayerIndex[userId]
	if not pi then
		pi = loadPlayerIndex(userId)
	end
	if pi and pi.gangId then
		if not Gangs[pi.gangId] then
			local loaded = loadGangFromStore(pi.gangId)
			if not loaded then
				-- Stale reference: clear and persist removal
				PlayerIndex[userId] = nil
				savePlayerIndex(userId)
				pi = nil
			end
		end
	end
	return PlayerIndex[userId]
end
-- Member management
function GangService.SetRank(actorUserId, targetUserId, rankId)
	local api = PlayerIndex[actorUserId]
	if not api then return false, "You are not in a gang" end
	if actorUserId == targetUserId then return false, "Cannot set your own rank" end
	local g = Gangs[api.gangId]
	if not g then return false, "Gang not found" end
	if targetUserId == g.ownerUserId then return false, "Cannot change Leader rank" end
	if not GangService.HasPerm(actorUserId, g.id, "promote") then return false, "No permission" end
	if not g.members[targetUserId] then return false, "Target not in your gang" end
	if not g.ranks[rankId] then return false, "Rank does not exist" end
	g.members[targetUserId].rankId = rankId
	if PlayerIndex[targetUserId] then
		PlayerIndex[targetUserId].rankId = rankId
		savePlayerIndex(targetUserId)
	end
	saveGang(g)
	return true
end
function GangService.KickMember(actorUserId, targetUserId)
	local api = PlayerIndex[actorUserId]
	if not api then return false, "You are not in a gang" end
	if actorUserId == targetUserId then return false, "Cannot kick yourself" end
	local g = Gangs[api.gangId]
	if not g then return false, "Gang not found" end
	if not GangService.HasPerm(actorUserId, g.id, "kick") then return false, "No permission" end
	if targetUserId == g.ownerUserId then return false, "Cannot kick the Leader" end
	if not g.members[targetUserId] then return false, "Target not in your gang" end
	g.members[targetUserId] = nil
	if PlayerIndex[targetUserId] and PlayerIndex[targetUserId].gangId == g.id then
		PlayerIndex[targetUserId] = nil
		savePlayerIndex(targetUserId)
	end
	saveGang(g)
	return true
end
-- Rank management
function GangService.CreateRank(actorUserId, rankId, displayName, perms)
	local api = PlayerIndex[actorUserId]
	if not api then return false, "You are not in a gang" end
	local g = Gangs[api.gangId]
	if not g then return false, "Gang not found" end
	if not GangService.HasPerm(actorUserId, g.id, "editRanks") then return false, "No permission" end
	if typeof(rankId) ~= "string" or #rankId < 2 or #rankId > 24 then
		return false, "Invalid rankId length"
	end
	if not string.match(rankId, "^[%w_]+$") then
		return false, "rankId must be alphanumeric/_"
	end
	local reserved = { Leader=true, Owner=true, Member=true }
	if reserved[rankId] then
		return false, "Cannot create reserved rank"
	end
	if g.ranks[rankId] then return false, "Rank already exists" end
	local cleanPerms = sanitizePerms(perms or {})
	g.ranks[rankId] = { name = (displayName and displayName ~= "" and displayName) or rankId, perms = cleanPerms }
	saveGang(g)
	return true
end
function GangService.DeleteRank(actorUserId, rankId)
	local api = PlayerIndex[actorUserId]
	if not api then return false, "You are not in a gang" end
	local g = Gangs[api.gangId]
	if not g then return false, "Gang not found" end
	if not GangService.HasPerm(actorUserId, g.id, "editRanks") then return false, "No permission" end
	if not g.ranks[rankId] then return false, "Rank not found" end
	if rankId == "Leader" or rankId == "Owner" then return false, "Cannot delete Leader" end
	-- Reassign members with this rank to Member
	for uid, info in pairs(g.members) do
		if info.rankId == rankId then
			info.rankId = "Member"
			if PlayerIndex[uid] then
				PlayerIndex[uid].rankId = "Member"
				savePlayerIndex(uid)
			end
		end
	end
	g.ranks[rankId] = nil
	saveGang(g)
	return true
end
function GangService.UpdateRank(actorUserId, rankId, newDisplayName, newPerms)
	local api = PlayerIndex[actorUserId]
	if not api then return false, "You are not in a gang" end
	local g = Gangs[api.gangId]
	if not g then return false, "Gang not found" end
	if not GangService.HasPerm(actorUserId, g.id, "editRanks") then return false, "No permission" end
	if typeof(rankId) ~= "string" then return false, "Bad args" end
	local r = g.ranks[rankId]
	if not r then return false, "Rank not found" end
	if rankId == "Leader" or rankId == "Owner" then
		-- Keep strict: name/perms fixed for top role.
		return false, "Cannot edit Leader"
	end
	-- Update name (optional)
	if newDisplayName ~= nil then
		if typeof(newDisplayName) ~= "string" then return false, "Bad name" end
		if #newDisplayName > 0 then
			r.name = newDisplayName
		else
			r.name = rankId
		end
	end
	-- Update perms (optional)
	if newPerms ~= nil then
		if typeof(newPerms) ~= "table" then return false, "Bad perms" end
		r.perms = sanitizePerms(newPerms)
	end
	saveGang(g)
	return true
end
function GangService.UpdateConfig(actorUserId, newConfig)
	if typeof(newConfig) ~= "table" then return false, "Bad args" end
	local api = PlayerIndex[actorUserId]
	if not api or not api.gangId then return false, "Not in a gang" end
	local g = Gangs[api.gangId]
	if not g then return false, "Gang not found" end
	-- Permission: owner or editConfig
	if actorUserId ~= g.ownerUserId and not GangService.HasPerm(actorUserId, g.id, "editConfig") then
		return false, "No permission"
	end
	local changed = false
	-- Name change
	if newConfig.name ~= nil then
		local name = tostring(newConfig.name)
		local okName, msg = isValidName(name)
		if not okName then return false, msg end
		local norm = normalizeName(name)
		local currentNorm = normalizeName(g.name)
		if norm ~= currentNorm then
			if NameIndex[norm] == nil then
				loadNameIndex(norm)
			end
			if NameIndex[norm] and NameIndex[norm] ~= g.id then
				return false, "Name already taken"
			end
			-- swap reservation
			releaseName(currentNorm)
			reserveName(norm, g.id)
			g.name = name
			changed = true
		end
	end
	-- Color change
	if newConfig.color ~= nil then
		local c = newConfig.color
		if typeof(c) == "Color3" then
			g.color = c
			changed = true
		elseif typeof(c) == "table" then
			local r, gg, b = tonumber(c.r), tonumber(c.g), tonumber(c.b)
			if r and gg and b then
				g.color = Color3.new(math.clamp(r,0,1), math.clamp(gg,0,1), math.clamp(b,0,1))
				changed = true
			end
		end
	end
	-- Rank text color change
	if newConfig.rankTextColor ~= nil then
		local c = newConfig.rankTextColor
		if typeof(c) == "Color3" then
			g.rankTextColor = c
			changed = true
		elseif typeof(c) == "table" then
			local r, gg, b = tonumber(c.r), tonumber(c.g), tonumber(c.b)
			if r and gg and b then
				g.rankTextColor = Color3.new(math.clamp(r,0,1), math.clamp(gg,0,1), math.clamp(b,0,1))
				changed = true
			end
		end
	end
	if newConfig.emblemId ~= nil then
		g.emblemId = tonumber(newConfig.emblemId)
		changed = true
	end
	if changed then
		saveGang(g)
	end
	return true
end
return GangService