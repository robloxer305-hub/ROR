local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local Contracts = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Contracts"))

local MATCH_PLACE_ID = Contracts.MatchPlaceId

local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = ReplicatedStorage
end

local queueRemote = remotesFolder:FindFirstChild(Contracts.Remotes.Lobby.QueueRequest)
if not queueRemote then
	queueRemote = Instance.new("RemoteEvent")
	queueRemote.Name = Contracts.Remotes.Lobby.QueueRequest
	queueRemote.Parent = remotesFolder
end

local matchFoundRemote = remotesFolder:FindFirstChild(Contracts.Remotes.Lobby.MatchFound)
if not matchFoundRemote then
	matchFoundRemote = Instance.new("RemoteEvent")
	matchFoundRemote.Name = Contracts.Remotes.Lobby.MatchFound
	matchFoundRemote.Parent = remotesFolder
end

-- FIX (new): Added a "match cancelled" remote so clients can be notified
-- when a teleport fails after they already received matchFoundRemote.
local matchCancelledRemote = remotesFolder:FindFirstChild(Contracts.Remotes.Lobby.MatchCancelled)
if not matchCancelledRemote then
	matchCancelledRemote = Instance.new("RemoteEvent")
	matchCancelledRemote.Name = Contracts.Remotes.Lobby.MatchCancelled
	matchCancelledRemote.Parent = remotesFolder
end

local activeMatchesFolder = ReplicatedStorage:FindFirstChild("ActiveMatches")
if not activeMatchesFolder then
	activeMatchesFolder = Instance.new("Folder")
	activeMatchesFolder.Name = "ActiveMatches"
	activeMatchesFolder.Parent = ReplicatedStorage
end

local queueDefinitions = {
	["1v1"] = { totalPlayers = 2, ranked = false },
	["2v2"] = { totalPlayers = 4, ranked = false },
	["3v3"] = { totalPlayers = 6, ranked = false },
	["4v4"] = { totalPlayers = 8, ranked = false },
	["5v5"] = { totalPlayers = 10, ranked = false },
	["Ranked 1v1"] = { totalPlayers = 2, ranked = true },
}

local queueAliases = {
	["ranked1v1"] = "Ranked 1v1",
	["Ranked1v1"] = "Ranked 1v1",
}

local queues = {}
local playerQueueLookup = {}
-- FIX (new): Guards against re-entrant processQueue calls on the same queue.
-- Without this, a rapid sequence of enqueuePlayer calls (e.g. 3 players joining
-- almost simultaneously) can cause processQueue to run while a previous
-- invocation is mid-extraction, leading to the same player being picked up
-- twice or a 3rd player being pulled into a 2-player match slot.
local processingQueues = {}
-- FIX (existing → improved): Use os.time()-based seed so match IDs don't
-- repeat across server restarts. A counter alone resets to 1 every restart,
-- causing duplicate IDs like Match_1v1_1 if external systems log match data.
local matchCounter = os.time()

local function normalizeQueueName(queueName)
	-- FIX (medium): Fall back to `normalized` (lowercased, no spaces) instead
	-- of the original `queueName`. Previously a client sending "1V1" or " 1v1 "
	-- would get an "unknown queue" error because the un-normalized string was
	-- returned and then compared against lowercase definition keys like "1v1".
	local normalized = string.lower((tostring(queueName or "")):gsub("%s+", ""))
	return queueAliases[normalized] or normalized
end

local function getQueue(queueName)
	queues[queueName] = queues[queueName] or { players = {}, index = {} }
	return queues[queueName]
end

local function removeFromArray(queue, player)
	local index = queue.index[player]
	if not index then
		return false
	end

	table.remove(queue.players, index)
	queue.index[player] = nil

	for i = index, #queue.players do
		queue.index[queue.players[i]] = i
	end

	return true
end

local function clearPlayerQueueState(player)
	local currentQueue = playerQueueLookup[player]
	if not currentQueue then
		return
	end

	local queue = queues[currentQueue]
	if queue then
		removeFromArray(queue, player)
	end

	playerQueueLookup[player] = nil
	player:SetAttribute("LobbyQueue", nil)
	player:SetAttribute("LobbyQueueStartedAt", nil)
end

local function setPlayerInQueue(player, queueName)
	playerQueueLookup[player] = queueName
	player:SetAttribute("LobbyQueue", queueName)
	player:SetAttribute("LobbyQueueStartedAt", os.clock())
end

local function rollbackMatch(matchFolder, playersInMatch, queueName)
	-- FIX (critical): Re-enqueue players on rollback instead of leaving them
	-- in limbo. Previously rollbackMatch only cleared InMatch attributes and
	-- destroyed the folder. Players had no queue position and no match, with
	-- no way back in unless the client manually fired another queue request.
	matchFolder:Destroy()
	for _, player in ipairs(playersInMatch) do
		player:SetAttribute("InMatch", nil)
		player:SetAttribute("MatchId", nil)
		player:SetAttribute("MatchQueue", nil)
		player:SetAttribute("MatchTeam", nil)

		-- FIX (medium): Fire the cancel remote so clients can dismiss their
		-- "match found" UI. Without this the client is stuck on a countdown
		-- screen after the teleport silently fails server-side.
		matchCancelledRemote:FireClient(player)

		-- Only re-enqueue players who are still in the server
		if player:IsDescendantOf(Players) then
			local queue = getQueue(queueName)
			if not queue.index[player] then
				table.insert(queue.players, player)
				queue.index[player] = #queue.players
				setPlayerInQueue(player, queueName)
				print(("Lobby rollback: re-enqueued %s into %s"):format(player.Name, queueName))
			end
		end
	end
end

local function createMatch(queueName, playersInMatch)
	-- FIX (3-player bug): Hard-cap the incoming player list to exactly
	-- totalPlayers. processQueue is the primary guard, but rapid/concurrent
	-- enqueuePlayer calls could slip an extra player past the while-loop check
	-- before the queue index is fully rebuilt. Capping here is the final
	-- safety net so a 1v1 match can never launch with 3 players.
	local definition = queueDefinitions[queueName]
	if definition and #playersInMatch > definition.totalPlayers then
		warn(("createMatch: received %d players for %s (expected %d) — trimming"):format(
			#playersInMatch, queueName, definition.totalPlayers))
		-- Surplus players go back into the queue before we proceed
		for i = definition.totalPlayers + 1, #playersInMatch do
			local surplus = playersInMatch[i]
			playersInMatch[i] = nil
			local queue = getQueue(queueName)
			if not queue.index[surplus] then
				table.insert(queue.players, surplus)
				queue.index[surplus] = #queue.players
				setPlayerInQueue(surplus, queueName)
			end
		end
	end

	matchCounter = matchCounter + 1
	local matchId = ("Match_%s_%d"):format(queueName:gsub("%s+", ""), matchCounter)
	local teamSize = math.max(1, math.floor(#playersInMatch / 2))

	local teleportData = {
		MatchId = matchId,
		QueueName = queueName,
		Teams = {}
	}

	local matchFolder = Instance.new("Folder")
	matchFolder.Name = matchId
	matchFolder:SetAttribute("QueueName", queueName)
	matchFolder:SetAttribute("CreatedAt", os.time())
	matchFolder.Parent = activeMatchesFolder

	local playersFolder = Instance.new("Folder")
	playersFolder.Name = "Players"
	playersFolder.Parent = matchFolder

	local team1Folder = Instance.new("Folder")
	team1Folder.Name = "Team1"
	team1Folder.Parent = matchFolder

	local team2Folder = Instance.new("Folder")
	team2Folder.Name = "Team2"
	team2Folder.Parent = matchFolder

	local assignedCount = 0

	for _, player in ipairs(playersInMatch) do
		local entry = Instance.new("ObjectValue")
		entry.Name = player.Name
		entry.Value = player
		entry.Parent = playersFolder

		assignedCount += 1
		local teamFolder = (assignedCount <= teamSize) and team1Folder or team2Folder

		local teamEntry = Instance.new("ObjectValue")
		teamEntry.Name = player.Name
		teamEntry.Value = player
		teamEntry.Parent = teamFolder

		playerQueueLookup[player] = nil
		player:SetAttribute("LobbyQueue", nil)
		player:SetAttribute("LobbyQueueStartedAt", nil)
		player:SetAttribute("InMatch", true)
		player:SetAttribute("MatchId", matchId)
		player:SetAttribute("MatchQueue", queueName)
		player:SetAttribute("MatchTeam", teamFolder.Name)

		teleportData.Teams[teamFolder.Name] = teleportData.Teams[teamFolder.Name] or {}
		table.insert(teleportData.Teams[teamFolder.Name], player.UserId)
	end

	print(("Match created %s for %s. Teleporting to %d..."):format(matchId, queueName, MATCH_PLACE_ID))

	-- FIX (medium): Move FireClient to AFTER we know the teleport will attempt,
	-- and pair it with a cancel event on failure, so clients aren't left on a
	-- phantom "match found" screen when the teleport errors out.
	-- (Fired just before TeleportToPrivateServer below)

	task.spawn(function()
		local RankModule = nil
		local rmSuccess, rmResult = pcall(function()
			return require(game.ReplicatedStorage:FindFirstChild("RankModule", true))
		end)
		if rmSuccess and rmResult and rmResult.ReleaseProfile then
			RankModule = rmResult
			for _, player in ipairs(playersInMatch) do
				-- FIX (low): Wrap per-player ReleaseProfile in pcall so one
				-- bad profile doesn't abort the loop and leave others locked.
				local ok, err = pcall(function()
					RankModule.ReleaseProfile(player)
				end)
				if not ok then
					warn(("LobbyServer: ReleaseProfile failed for %s: %s"):format(player.Name, tostring(err)))
				end
			end
			task.wait(0.5)
		end

		local reserveSuccess, reservedCodeOrErr = pcall(function()
			return TeleportService:ReserverServerAsync(MATCH_PLACE_ID)
		end)
		
		if not reserveSuccess then
			warn(("LobbyServer: ReserveServer failed for %s: %s — rolling back"):format(
				matchId, tostring(reservedCodeOrErr)))
			rollbackMatch(matchFolder, playersInMatch, queueName)
			return
		end

		-- FIX (critical): Filter out players who disconnected between extraction
		-- and teleport. PlayerRemoving fires but does nothing useful by this
		-- point (playerQueueLookup is already nil). Passing a disconnected
		-- Player instance to TeleportToPrivateServer causes errors or a broken
		-- match session for the remaining players.
		local activePlayers = {}
		for _, player in ipairs(playersInMatch) do
			if player:IsDescendantOf(Players) then
				table.insert(activePlayers, player)
			else
				warn(("LobbyServer: %s disconnected before teleport for %s"):format(
					player.Name, matchId))
			end
		end

		if #activePlayers < (definition and definition.totalPlayers or #playersInMatch) then
			warn(("LobbyServer: not enough active players for %s (%d/%d) — rolling back"):format(
				matchId, #activePlayers, definition and definition.totalPlayers or #playersInMatch))
			rollbackMatch(matchFolder, activePlayers, queueName)
			-- Clean up disconnected players' match attributes
			for _, player in ipairs(playersInMatch) do
				if not player:IsDescendantOf(Players) then
					-- Player is gone; nothing to clean up on their end
				end
			end
			return
		end

		-- Only now tell clients a match was found (they are confirmed active)
		for _, player in ipairs(activePlayers) do
			local teamName = player:GetAttribute("MatchTeam")
			matchFoundRemote:FireClient(player, matchId, queueName, teamName)
		end

		local teleportSuccess, teleportErr = pcall(function()
			TeleportService:TeleportToPrivateServer(
				MATCH_PLACE_ID, reservedCodeOrErr, activePlayers, "", teleportData)
		end)

		if not teleportSuccess then
			warn(("LobbyServer: TeleportToPrivateServer failed for %s: %s — rolling back"):format(
				matchId, tostring(teleportErr)))
			rollbackMatch(matchFolder, activePlayers, queueName)
		end
	end)

	return matchFolder
end

local function processQueue(queueName)
	local definition = queueDefinitions[queueName]
	if not definition then
		return
	end

	-- FIX (3-player bug): Guard against re-entrant calls on the same queue.
	-- If processQueue is already running for this queueName (e.g. player 2
	-- and player 3 both trigger it in rapid succession via OnServerEvent),
	-- the second call returns immediately. The first call's while-loop will
	-- pick up any newly added players on its next iteration.
	if processingQueues[queueName] then
		return
	end
	processingQueues[queueName] = true

	local queue = getQueue(queueName)
	while #queue.players >= definition.totalPlayers do
		local matchPlayers = {}
		for _ = 1, definition.totalPlayers do
			local player = table.remove(queue.players, 1)
			if player then
				queue.index[player] = nil
				playerQueueLookup[player] = nil
				player:SetAttribute("LobbyQueue", nil)
				player:SetAttribute("LobbyQueueStartedAt", nil)
				table.insert(matchPlayers, player)
			end
		end

		for i, player in ipairs(queue.players) do
			queue.index[player] = i
		end

		if #matchPlayers == definition.totalPlayers then
			createMatch(queueName, matchPlayers)
		else
			warn(("processQueue: incomplete match for %s (%d/%d), re-queuing"):format(
				queueName, #matchPlayers, definition.totalPlayers))
			for _, player in ipairs(matchPlayers) do
				table.insert(queue.players, player)
				queue.index[player] = #queue.players
				setPlayerInQueue(player, queueName)
			end
			break
		end
	end

	processingQueues[queueName] = nil
end

local function enqueuePlayer(player, queueName)
	queueName = normalizeQueueName(queueName)
	local definition = queueDefinitions[queueName]
	if not definition then
		warn(("Lobby queue rejected from %s: unknown queue %s"):format(player.Name, tostring(queueName)))
		return
	end

	if playerQueueLookup[player] == queueName then
		player:SetAttribute("LobbyQueueStartedAt", os.clock())
		return
	end

	clearPlayerQueueState(player)

	local queue = getQueue(queueName)
	if queue.index[player] then
		return
	end

	table.insert(queue.players, player)
	queue.index[player] = #queue.players
	setPlayerInQueue(player, queueName)
	print(("Lobby queue: %s joined %s"):format(player.Name, queueName))

	processQueue(queueName)
end

queueRemote.OnServerEvent:Connect(function(player, queueName)
	if typeof(queueName) ~= "string" then
		return
	end

	if string.lower(queueName) == "cancel" then
		clearPlayerQueueState(player)
		print(("Lobby queue: %s cancelled their queue"):format(player.Name))
		return
	end

	enqueuePlayer(player, queueName)
end)

Players.PlayerRemoving:Connect(function(player)
	clearPlayerQueueState(player)
	player:SetAttribute("InMatch", nil)
	player:SetAttribute("MatchId", nil)
	player:SetAttribute("MatchQueue", nil)
	player:SetAttribute("MatchTeam", nil)
end)