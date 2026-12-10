-- ServerScriptService/GangController.server.lua
-- Wires RemoteEvents/Functions to GangService with validation + basic rate limits.
-- Uses ProfileService exclusively for invite-code persistence (no DataStoreService).
--
-- Bug fixes vs original:
--   [1] `g` was referenced but never declared in GetMyGangSummaryRF handler.
--   [2] gangId was captured AFTER DisbandGang() — too late; now captured before.
--   [3] Redundant GangService.LeaveGang() in KickMemberRF removed; KickMember handles removal.
--   [4] InvitePromptRE re-looked up via FindFirstChild inside InviteByUsernameRF; now uses module-level ref.
--   [5] Raw user-supplied code strings used as store keys without sanitisation in JoinByCodeRF; now sanitised.
--   [6] RateLimitState (LastCall) was never cleaned up on PlayerRemoving — memory leak fixed.

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local Players             = game:GetService("Players")
local ServerStorage       = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Contracts = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Contracts"))

-- ── Dependencies ──────────────────────────────────────────────────────────────

local moduleFolder = ServerStorage:WaitForChild("ModuleScripts", 10)
if not moduleFolder then
	error("[Gang] Missing folder: ServerStorage/ModuleScripts")
end

local gangModule = moduleFolder:WaitForChild("GangService", 10)
if not gangModule then
	error("[Gang] Missing ModuleScript: ServerStorage/ModuleScripts/GangService")
end
local GangService = require(gangModule)

local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

math.randomseed(os.time())

-- ── ProfileService stores ─────────────────────────────────────────────────────
-- LeaderCodeStore  : one profile per leader (userId); stores that gang's invite code.
-- CodeIndexStore   : one profile per code (the code itself is the key suffix);
--                    stores the gangId so non-leaders can join without knowing the leader.

local LeaderCodeStore = ProfileService.GetProfileStore("GangLeaderCode_v2", {
	inviteCode = nil, -- string | nil
	gangId     = nil, -- number | nil
})

local CodeIndexStore = ProfileService.GetProfileStore("GangCodeIndex_v2", {
	gangId = nil, -- number | nil
})

-- Profiles held open while a leader is in this server session.
local LeaderProfiles = {} -- [userId] = Profile

-- ── In-memory maps (primary runtime lookup) ───────────────────────────────────
local InviteCodes      = {} -- [code]   = { gangId = number, creator = userId }
local InviteCodesByGang = {} -- [gangId] = code (string)

-- ── Remotes ───────────────────────────────────────────────────────────────────

local Remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
Remotes.Name   = "Remotes"
Remotes.Parent = ReplicatedStorage

local function makeRF(name)
	local existing = Remotes:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local rf = Instance.new("RemoteFunction")
	rf.Name   = name
	rf.Parent = Remotes
	return rf
end

local function makeRE(name)
	local existing = Remotes:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local re = Instance.new("RemoteEvent")
	re.Name   = name
	re.Parent = Remotes
	return re
end

local GangRemotes = Contracts.Remotes.Gang

local CreateGangRF         = makeRF(GangRemotes.CreateGang)
local RespondInviteRF      = makeRF(GangRemotes.RespondInvite)
local LeaveGangRF          = makeRF(GangRemotes.LeaveGang)
local DisbandGangRF        = makeRF(GangRemotes.DisbandGang)
local SetRankRF            = makeRF(GangRemotes.SetRank)
local KickMemberRF         = makeRF(GangRemotes.KickMember)
local CreateRankRF         = makeRF(GangRemotes.CreateRank)
local DeleteRankRF         = makeRF(GangRemotes.DeleteRank)
local UpdateConfigRF       = makeRF(GangRemotes.UpdateConfig)
local InviteByUsernameRF   = makeRF(GangRemotes.InviteByUsername)
local GenerateInviteCodeRF = makeRF(GangRemotes.GenerateInviteCode)
local JoinByCodeRF         = makeRF(GangRemotes.JoinByCode)
local GetPlayerGangStateRF = makeRF(GangRemotes.GetPlayerGangState)
local GetMyGangSummaryRF   = makeRF(GangRemotes.GetMyGangSummary)
local GetMyGangMembersRF   = makeRF(GangRemotes.GetMyGangMembers)
local GetMyGangRanksRF     = makeRF(GangRemotes.GetMyGangRanks)
local UpdateRankRF         = makeRF(GangRemotes.UpdateRank)
local SetRankByUsernameRF  = makeRF(GangRemotes.SetRankByUsername)
local KickByUsernameRF     = makeRF(GangRemotes.KickByUsername)

local InvitePlayerRE     = makeRE(GangRemotes.InvitePlayer)
local InvitePromptRE     = makeRE(GangRemotes.InvitePrompt)
local GangStateChangedRE = makeRE(GangRemotes.GangStateChanged)

-- ── Rate limiter ──────────────────────────────────────────────────────────────

local RateLimitState = {} -- [userId] = { t = clock, n = count }
local WINDOW, MAX_CALLS = 5, 8

local function rateLimited(userId)
	local now = os.clock()
	local st  = RateLimitState[userId]
	if not st or (now - st.t) > WINDOW then
		RateLimitState[userId] = { t = now, n = 1 }
		return false
	end
	st.n = st.n + 1
	return st.n > MAX_CALLS
end

-- ── Code generation ───────────────────────────────────────────────────────────

local CODE_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local CODE_LEN   = 8

local function generateCode()
	local t = table.create(CODE_LEN)
	for i = 1, CODE_LEN do
		local idx = math.random(1, #CODE_CHARS)
		t[i] = string.sub(CODE_CHARS, idx, idx)
	end
	return table.concat(t)
end

--- Try up to 10 times to generate a code not already in the in-memory map.
local function generateUniqueCode()
	for _ = 1, 10 do
		local code = generateCode()
		if not InviteCodes[code] then
			return code
		end
	end
	return nil
end

--- Strip whitespace and uppercase; return nil if result isn't exactly CODE_LEN alphanumeric chars.
local function sanitiseCode(raw)
	if type(raw) ~= "string" then return nil end
	local clean = string.upper(string.gsub(raw, "%s+", ""))
	if #clean ~= CODE_LEN or string.find(clean, "[^%w]") then
		return nil
	end
	return clean
end

-- ── ProfileService helpers ────────────────────────────────────────────────────

--- Restore a code from a just-loaded leader profile into the in-memory maps.
local function restoreCodeFromProfile(profile, userId)
	local code   = profile.Data.inviteCode
	local gangId = profile.Data.gangId
	if type(code) == "string" and code ~= "" and type(gangId) == "number" then
		InviteCodes[code]         = InviteCodes[code]         or { gangId = gangId, creator = userId }
		InviteCodesByGang[gangId] = InviteCodesByGang[gangId] or code
	end
end

--- Return the cached leader profile, or load it now and cache it.
--- This is the long-lived profile for online players.
local function getOrLoadLeaderProfile(userId)
	if LeaderProfiles[userId] then
		return LeaderProfiles[userId]
	end
	local profile = LeaderCodeStore:LoadProfileAsync("leader_" .. tostring(userId), "ForceLoad")
	if not profile then
		warn("[Gang][PS] getOrLoadLeaderProfile: failed to load profile for userId " .. tostring(userId))
		return nil
	end
	profile:AddUserId(userId)
	profile:Reconcile()
	LeaderProfiles[userId] = profile
	restoreCodeFromProfile(profile, userId)
	return profile
end

--- Persist an invite code to the leader's profile and the code reverse-index.
--- The reverse-index write is done asynchronously so callers are not blocked.
local function saveInviteCode(ownerId, gangId, code)
	if type(code) ~= "string" or code == "" then
		warn("[Gang][PS] saveInviteCode: invalid code type – " .. type(code))
		return false
	end

	-- Write leader profile (use cached if available, otherwise load temporarily)
	local profile = getOrLoadLeaderProfile(ownerId)
	if profile and profile:IsActive() then
		profile.Data.inviteCode = code
		profile.Data.gangId     = gangId
	else
		warn("[Gang][PS] saveInviteCode: could not open leader profile for " .. tostring(ownerId))
	end

	-- Write reverse-index asynchronously
	task.spawn(function()
		local ok, err = pcall(function()
			local ci = CodeIndexStore:LoadProfileAsync("c_" .. code, "ForceLoad")
			if ci then
				ci:Reconcile()
				ci.Data.gangId = gangId
				ci:Release()
			end
		end)
		if not ok then
			warn("[Gang][PS] saveInviteCode: code-index write failed – " .. tostring(err))
		end
	end)

	return true
end

--- Load the invite code stored in the leader's profile.
--- Returns: code (string|nil), gangId (number|nil), errored (bool)
local function loadInviteCodeForLeader(ownerId)
	-- Fast path: use already-open profile
	local profile = LeaderProfiles[ownerId]
	if profile and profile:IsActive() then
		local code   = profile.Data.inviteCode
		local gangId = profile.Data.gangId
		local valid  = type(code) == "string" and code ~= ""
		return valid and code or nil, gangId, false
	end

	-- Slow path: temporary load
	local code, gangId, errored = nil, nil, false
	local ok, err = pcall(function()
		local p = LeaderCodeStore:LoadProfileAsync("leader_" .. tostring(ownerId), "ForceLoad")
		if p then
			p:Reconcile()
			code   = p.Data.inviteCode
			gangId = p.Data.gangId
			p:Release()
		else
			errored = true
		end
	end)
	if not ok then
		warn("[Gang][PS] loadInviteCodeForLeader error – " .. tostring(err))
		errored = true
	end
	local valid = type(code) == "string" and code ~= ""
	return valid and code or nil, gangId, errored
end

--- Look up a gangId by invite code.
--- Checks in-memory first, then the persisted reverse-index.
local function lookupGangIdByCode(code)
	local info = InviteCodes[code]
	if info then return info.gangId end

	local gangId
	local ok, err = pcall(function()
		local ci = CodeIndexStore:LoadProfileAsync("c_" .. code, "ForceLoad")
		if ci then
			ci:Reconcile()
			gangId = ci.Data.gangId
			ci:Release()
		end
	end)
	if not ok then
		warn("[Gang][PS] lookupGangIdByCode error – " .. tostring(err))
	end
	return gangId
end

--- Clear a gang's invite code from ProfileService (leader profile + reverse-index).
local function removeInviteCode(ownerId, code)
	-- Clear leader profile
	local profile = LeaderProfiles[ownerId]
	if profile and profile:IsActive() then
		profile.Data.inviteCode = nil
		profile.Data.gangId     = nil
	end

	-- Clear reverse-index asynchronously
	if type(code) == "string" and code ~= "" then
		task.spawn(function()
			pcall(function()
				local ci = CodeIndexStore:LoadProfileAsync("c_" .. code, "ForceLoad")
				if ci then
					ci:Reconcile()
					ci.Data.gangId = nil
					ci:Release()
				end
			end)
		end)
	end
end

-- ── Broadcast helpers ─────────────────────────────────────────────────────────

local function broadcastGang(gangId)
	local summary = GangService.GetGangSummary(gangId)
	GangStateChangedRE:FireAllClients({ type = "GangSummary", data = summary })
end

local function broadcastPlayerGang(userId)
	local pi      = GangService.GetPlayerGang(userId)
	local hasGang = pi ~= nil and pi.gangId ~= nil
	GangStateChangedRE:FireAllClients({
		type    = "PlayerGang",
		userId  = userId,
		hasGang = hasGang,
		gangId  = hasGang and pi.gangId or nil,
		data    = pi,
	})
end

-- ── Username-to-userId resolution (shared by SetRankByUsername / KickByUsername) ──

local function resolveUserId(callerPlayer, username)
	-- Trim whitespace
	username = string.match(username, "^%s*(.-)%s*$")

	-- Numeric input → treat directly as userId
	local numeric = tonumber(username)
	if numeric then return numeric end

	-- In-session match (Name or DisplayName, case-insensitive)
	local lower = string.lower(username)
	for _, plr in ipairs(Players:GetPlayers()) do
		if string.lower(plr.Name) == lower or string.lower(plr.DisplayName or "") == lower then
			return plr.UserId
		end
	end

	-- Roblox username lookup
	local userId
	local ok = pcall(function()
		userId = Players:GetUserIdFromNameAsync(username)
	end)
	if ok and userId then return userId end

	-- Scan gang members by fetching names from the user-id API
	local pi = GangService.GetPlayerGang(callerPlayer.UserId)
	if pi and pi.gangId then
		local g = GangService.GetGang(pi.gangId)
		if g and g.members then
			for uid in pairs(g.members) do
				local gotName
				pcall(function()
					gotName = Players:GetNameFromUserIdAsync(uid)
				end)
				if gotName and string.lower(gotName) == lower then
					return uid
				end
			end
		end
	end

	return nil
end

-- ── Player lifecycle ──────────────────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player)
	GangService.LoadPlayerState(player.UserId)

	-- Load leader profile in background; restores stored invite code to memory.
	task.spawn(function()
		local ok, err = pcall(getOrLoadLeaderProfile, player.UserId)
		if not ok then
			warn("[Gang][PS] PlayerAdded: profile load error for " .. player.Name .. " – " .. tostring(err))
		end
	end)

	broadcastPlayerGang(player.UserId)
end)

Players.PlayerRemoving:Connect(function(player)
	-- Release ProfileService session (saves data automatically)
	local profile = LeaderProfiles[player.UserId]
	if profile then
		profile:Release()
		LeaderProfiles[player.UserId] = nil
	end

	-- Bug fix [6]: clean up rate-limit state to prevent memory leak
	RateLimitState[player.UserId] = nil
end)

-- ── Handlers ──────────────────────────────────────────────────────────────────

CreateGangRF.OnServerInvoke = function(player, gangName, color3)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	local ok, result = GangService.CreateGang(player, gangName, color3)
	if ok then
		local gid  = result
		local code = generateUniqueCode()
		if code then
			InviteCodes[code]      = { gangId = gid, creator = player.UserId }
			InviteCodesByGang[gid] = code
			pcall(saveInviteCode, player.UserId, gid, code)
			-- Inform GangService of the code if it supports it
			pcall(function()
				if type(GangService.UpdateConfig) == "function" then
					GangService.UpdateConfig(player.UserId, { inviteCode = code })
				elseif type(GangService.SetGangConfig) == "function" then
					GangService.SetGangConfig(player.UserId, gid, { inviteCode = code })
				end
			end)
		end
		broadcastGang(gid)
		broadcastPlayerGang(player.UserId)
	end
	return ok, result
end

InvitePlayerRE.OnServerEvent:Connect(function(player, targetUserId)
	if rateLimited(player.UserId) then return end
	if typeof(targetUserId) ~= "number" then return end

	local targetPlayer = Players:GetPlayerByUserId(targetUserId)
	if not targetPlayer then return end

	local ok, res = GangService.InvitePlayer(player.UserId, targetUserId)
	if ok then
		broadcastGang(res)
		local gangName, gangColor
		pcall(function()
			local pi = GangService.GetPlayerGang(player.UserId)
			if pi and pi.gangId then
				local g = GangService.GetGang(pi.gangId)
				if g then
					gangName  = g.name
					gangColor = g.color
				end
			end
		end)
		InvitePromptRE:FireClient(targetPlayer, {
			fromUserId = player.UserId,
			fromName   = player.Name,
			gangName   = gangName,
			gangColor  = gangColor,
			expiresIn  = 15,
		})
	end
end)

RespondInviteRF.OnServerInvoke = function(player, accept)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	local ok, res = GangService.RespondInvite(player.UserId, accept == true)
	if ok then
		if typeof(res) == "number" then
			broadcastGang(res)
		end
		broadcastPlayerGang(player.UserId)
	end
	return ok, res
end

LeaveGangRF.OnServerInvoke = function(player)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	local ok, msg = GangService.LeaveGang(player.UserId)
	if ok then
		broadcastPlayerGang(player.UserId)
	end
	return ok, msg
end

DisbandGangRF.OnServerInvoke = function(player)
	if rateLimited(player.UserId) then return false, "Rate limited" end

	-- Bug fix [2]: capture gang info BEFORE disbanding — it will be gone afterwards.
	local pi           = GangService.GetPlayerGang(player.UserId)
	local gid          = pi and pi.gangId
	local existingCode = gid and InviteCodesByGang[gid]
	local ownerId      = player.UserId
	if gid then
		local g = GangService.GetGang(gid)
		if g then
			ownerId = g.ownerUserId or g.owner or g.leaderUserId or player.UserId
		end
	end

	local ok, msg = GangService.DisbandGang(player.UserId)
	if ok then
		GangStateChangedRE:FireAllClients({ type = "DisbandAll" })
		broadcastPlayerGang(player.UserId)

		-- Clean up in-memory and persisted invite codes
		if gid then
			if existingCode then
				InviteCodes[existingCode] = nil
			end
			InviteCodesByGang[gid] = nil
			pcall(removeInviteCode, ownerId, existingCode)
		end
	end
	return ok, msg
end

SetRankRF.OnServerInvoke = function(player, targetUserId, rankId)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(targetUserId) ~= "number" or typeof(rankId) ~= "string" then return false, "Bad args" end
	local ok, msg = GangService.SetRank(player.UserId, targetUserId, rankId)
	if ok then
		local pi = GangService.GetPlayerGang(player.UserId)
		if pi then broadcastGang(pi.gangId) end
		broadcastPlayerGang(targetUserId)
	end
	return ok, msg
end

KickMemberRF.OnServerInvoke = function(player, targetUserId)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(targetUserId) ~= "number" then return false, "Bad args" end
	local ok, msg = GangService.KickMember(player.UserId, targetUserId)
	if ok then
		-- Bug fix [3]: GangService.KickMember() is responsible for removal.
		-- Calling LeaveGang() afterwards was redundant and could cause errors.
		local pi = GangService.GetPlayerGang(player.UserId)
		if pi then broadcastGang(pi.gangId) end
		broadcastPlayerGang(targetUserId)
	end
	return ok, msg
end

CreateRankRF.OnServerInvoke = function(player, rankId, displayName, perms)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(rankId) ~= "string" then return false, "Bad args" end
	if perms ~= nil and typeof(perms) ~= "table" then return false, "Bad perms" end
	local ok, msg = GangService.CreateRank(player.UserId, rankId, displayName, perms or {})
	if ok then
		local pi = GangService.GetPlayerGang(player.UserId)
		if pi then broadcastGang(pi.gangId) end
	end
	return ok, msg
end

DeleteRankRF.OnServerInvoke = function(player, rankId)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(rankId) ~= "string" then return false, "Bad args" end
	local ok, msg = GangService.DeleteRank(player.UserId, rankId)
	if ok then
		local pi = GangService.GetPlayerGang(player.UserId)
		if pi then broadcastGang(pi.gangId) end
	end
	return ok, msg
end

UpdateConfigRF.OnServerInvoke = function(player, newConfig)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(newConfig) ~= "table" then return false, "Bad args" end
	local ok, msg = GangService.UpdateConfig(player.UserId, newConfig)
	if ok then
		local pi = GangService.GetPlayerGang(player.UserId)
		if pi then broadcastGang(pi.gangId) end
		broadcastPlayerGang(player.UserId)
	end
	return ok, msg
end

UpdateRankRF.OnServerInvoke = function(player, rankId, newName, newPerms)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(rankId) ~= "string" then return false, "Bad args" end
	if newPerms ~= nil and typeof(newPerms) ~= "table" then return false, "Bad perms" end
	local ok, msg = GangService.UpdateRank(player.UserId, rankId, newName, newPerms)
	if ok then
		local pi = GangService.GetPlayerGang(player.UserId)
		if pi then broadcastGang(pi.gangId) end
	end
	return ok, msg
end

GetPlayerGangStateRF.OnServerInvoke = function(player)
	local pi = GangService.GetPlayerGang(player.UserId)
	if not pi then
		pi = GangService.LoadPlayerState(player.UserId)
	end
	local hasGang = pi ~= nil and pi.gangId ~= nil
	return { hasGang = hasGang, gangId = hasGang and pi.gangId or nil, data = pi }
end

GetMyGangSummaryRF.OnServerInvoke = function(player)
	if rateLimited(player.UserId) then return false, "Rate limited" end

	local pi = GangService.GetPlayerGang(player.UserId)
	if not pi or not pi.gangId then return false, "Not in a gang" end

	local summary = GangService.GetGangSummary(pi.gangId)
	if not summary then return false, "Gang not found" end

	-- Bug fix [1]: `g` was referenced but never declared in the original.
	local g = GangService.GetGang(pi.gangId)
	local ownerId = g and (g.ownerUserId or g.owner or g.leaderUserId)

	-- Resolve invite code via layered lookups (cheapest first)
	local foundCode

	-- 1. GangService summary/config data
	if type(summary.inviteCode) == "string" and summary.inviteCode ~= "" then
		foundCode = summary.inviteCode
	elseif summary.config and type(summary.config.inviteCode) == "string" and summary.config.inviteCode ~= "" then
		foundCode = summary.config.inviteCode
	end

	-- 2. In-memory cache
	if not foundCode then
		foundCode = InviteCodesByGang[pi.gangId]
	end

	-- 3. ProfileService (leader's persisted profile)
	local psErrored = false
	if not foundCode and ownerId then
		local stored, _, errored = loadInviteCodeForLeader(ownerId)
		psErrored = errored
		if type(stored) == "string" and stored ~= "" then
			foundCode = stored
			InviteCodes[stored]          = { gangId = pi.gangId, creator = ownerId }
			InviteCodesByGang[pi.gangId] = stored
		end
	end

	-- 4. Auto-generate (skipped if ProfileService errored, to avoid overwriting a code we couldn't read)
	if not foundCode and not psErrored then
		local code = generateUniqueCode()
		if code then
			foundCode                    = code
			InviteCodes[code]            = { gangId = pi.gangId, creator = ownerId or player.UserId }
			InviteCodesByGang[pi.gangId] = code
			pcall(saveInviteCode, ownerId or player.UserId, pi.gangId, code)
			pcall(function()
				if type(GangService.UpdateConfig) == "function" then
					GangService.UpdateConfig(ownerId or player.UserId, { inviteCode = code })
				elseif type(GangService.SetGangConfig) == "function" then
					GangService.SetGangConfig(ownerId or player.UserId, pi.gangId, { inviteCode = code })
				end
			end)
		end
	end

	if type(foundCode) == "string" and foundCode ~= "" then
		summary.inviteCode = foundCode
	else
		warn("[Gang][Summary] Could not resolve invite code for gangId " .. tostring(pi.gangId))
	end

	return true, summary
end

GetMyGangMembersRF.OnServerInvoke = function(player)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	local pi = GangService.GetPlayerGang(player.UserId)
	if not pi or not pi.gangId then return false, "Not in a gang" end
	local g = GangService.GetGang(pi.gangId)
	if not g then return false, "Gang not found" end

	local members = {}
	for uid, info in pairs(g.members) do
		local uname
		pcall(function()
			uname = Players:GetNameFromUserIdAsync(uid)
		end)
		table.insert(members, {
			userId   = uid,
			username = uname or tostring(uid),
			rankId   = info.rankId,
		})
	end
	table.sort(members, function(a, b)
		return string.lower(a.username) < string.lower(b.username)
	end)
	return true, members
end

GetMyGangRanksRF.OnServerInvoke = function(player)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	local pi = GangService.GetPlayerGang(player.UserId)
	if not pi or not pi.gangId then return false, "Not in a gang" end
	local g = GangService.GetGang(pi.gangId)
	if not g then return false, "Gang not found" end

	local ranks = {}
	for rid, rdef in pairs(g.ranks) do
		table.insert(ranks, { id = rid, name = rdef.name or rid, perms = rdef.perms or {} })
	end
	table.sort(ranks, function(a, b)
		return string.lower(a.name) < string.lower(b.name)
	end)
	return true, ranks
end

GenerateInviteCodeRF.OnServerInvoke = function(player)
	if rateLimited(player.UserId) then return false, "Rate limited" end

	local pi = GangService.GetPlayerGang(player.UserId)
	if not pi or not pi.gangId then return false, "Not in a gang" end
	local g = GangService.GetGang(pi.gangId)
	if not g then return false, "Gang not found" end

	local ownerId = g.ownerUserId or g.owner or g.leaderUserId
	if ownerId and ownerId ~= player.UserId then
		return false, "Only the leader may generate codes"
	end

	-- Return the existing code if one is already active (single persistent code per gang)
	local existing = InviteCodesByGang[pi.gangId]
	if not existing and ownerId then
		local stored = loadInviteCodeForLeader(ownerId)
		if type(stored) == "string" and stored ~= "" then
			existing                     = stored
			InviteCodes[stored]          = { gangId = pi.gangId, creator = ownerId }
			InviteCodesByGang[pi.gangId] = stored
		end
	end
	if existing then
		return true, existing
	end

	-- Generate a fresh unique code
	local code = generateUniqueCode()
	if not code then return false, "Could not generate unique code" end

	InviteCodes[code]            = { gangId = pi.gangId, creator = player.UserId }
	InviteCodesByGang[pi.gangId] = code
	pcall(saveInviteCode, ownerId or player.UserId, pi.gangId, code)
	pcall(function()
		if type(GangService.UpdateConfig) == "function" then
			GangService.UpdateConfig(ownerId or player.UserId, { inviteCode = code })
		elseif type(GangService.SetGangConfig) == "function" then
			GangService.SetGangConfig(ownerId or player.UserId, pi.gangId, { inviteCode = code })
		end
	end)

	return true, code
end

JoinByCodeRF.OnServerInvoke = function(player, rawCode)
	if rateLimited(player.UserId) then return false, "Rate limited" end

	-- Bug fix [5]: sanitise the raw user input before using it as a store key.
	local code = sanitiseCode(rawCode)
	if not code then return false, "Invalid code format" end

	-- Resolve gangId (memory → ProfileService reverse-index)
	local gangId = lookupGangIdByCode(code)
	if not gangId then return false, "Invalid or expired code" end

	local g = GangService.GetGang(gangId)
	if not g then return false, "Gang not found" end

	-- Warm the in-memory maps if this came from the persisted index
	if not InviteCodes[code] then
		InviteCodes[code]       = { gangId = gangId, creator = nil }
		InviteCodesByGang[gangId] = code
	end

	-- Primary path: invite via owner then auto-accept
	local ownerId = g.ownerUserId or g.owner or g.leaderUserId
	if ownerId then
		local okInvite, resInvite = pcall(GangService.InvitePlayer, ownerId, player.UserId)
		if okInvite and resInvite then
			local okResp, resResp = pcall(GangService.RespondInvite, player.UserId, true)
			if okResp and resResp then
				broadcastGang(gangId)
				broadcastPlayerGang(player.UserId)
				return true, gangId
			end
		end
	end

	-- Fallback: try direct-add APIs that some GangService implementations expose
	for _, fname in ipairs({ "AddMemberToGang", "AddPlayerToGang", "AddMember", "ForceAddMember", "AddPlayer" }) do
		local fn = GangService[fname]
		if type(fn) == "function" then
			local ok2, res2 = pcall(fn, player.UserId, gangId)
			if ok2 and res2 then
				broadcastGang(gangId)
				broadcastPlayerGang(player.UserId)
				return true, gangId
			end
		end
	end

	return false, "Unable to join gang"
end

InviteByUsernameRF.OnServerInvoke = function(player, username)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(username) ~= "string" then return false, "Bad args" end

	local lower = string.lower(string.match(username, "^%s*(.-)%s*$"))
	local targetPlayer
	for _, plr in ipairs(Players:GetPlayers()) do
		if string.lower(plr.Name) == lower then
			targetPlayer = plr
			break
		end
	end
	if not targetPlayer then return false, "Player is not in this server" end

	local ok, res = GangService.InvitePlayer(player.UserId, targetPlayer.UserId)
	if ok then
		broadcastGang(res)
		local gangName, gangColor
		pcall(function()
			local pi = GangService.GetPlayerGang(player.UserId)
			if pi and pi.gangId then
				local g = GangService.GetGang(pi.gangId)
				if g then
					gangName  = g.name
					gangColor = g.color
				end
			end
		end)
		-- Bug fix [4]: use the module-level InvitePromptRE reference, not FindFirstChild.
		InvitePromptRE:FireClient(targetPlayer, {
			fromUserId = player.UserId,
			fromName   = player.Name,
			gangName   = gangName,
			gangColor  = gangColor,
			expiresIn  = 15,
		})
	end
	return ok, res
end

SetRankByUsernameRF.OnServerInvoke = function(player, username, rankId)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(username) ~= "string" or typeof(rankId) ~= "string" then return false, "Bad args" end

	local userId = resolveUserId(player, username)
	if not userId then return false, "User not found" end

	local ok, msg = GangService.SetRank(player.UserId, userId, rankId)
	if ok then
		local pi = GangService.GetPlayerGang(player.UserId)
		if pi then broadcastGang(pi.gangId) end
		broadcastPlayerGang(userId)
	end
	return ok, msg
end

KickByUsernameRF.OnServerInvoke = function(player, username)
	if rateLimited(player.UserId) then return false, "Rate limited" end
	if typeof(username) ~= "string" then return false, "Bad args" end

	local userId = resolveUserId(player, username)
	if not userId then return false, "User not found" end

	local ok, msg = GangService.KickMember(player.UserId, userId)
	if ok then
		local pi = GangService.GetPlayerGang(player.UserId)
		if pi then broadcastGang(pi.gangId) end
		broadcastPlayerGang(userId)
	end
	return ok, msg
end