-- Reign Of Revengers shared runtime contracts.
-- Keep these names stable. Existing scripts and live Studio remotes depend on them.

local Contracts = {}

Contracts.Remotes = table.freeze({
	Folder = "Remotes",

	Gang = table.freeze({
		CreateGang = "CreateGang",
		RespondInvite = "RespondInvite",
		LeaveGang = "LeaveGang",
		DisbandGang = "DisbandGang",
		SetRank = "SetRank",
		KickMember = "KickMember",
		CreateRank = "CreateRank",
		DeleteRank = "DeleteRank",
		UpdateConfig = "UpdateGangConfig",
		InviteByUsername = "InviteByUsername",
		GenerateInviteCode = "GenerateInviteCode",
		JoinByCode = "JoinByCode",
		GetPlayerGangState = "GetPlayerGangState",
		GetMyGangSummary = "GetMyGangSummary",
		GetMyGangMembers = "GetMyGangMembers",
		GetMyGangRanks = "GetMyGangRanks",
		UpdateRank = "UpdateRank",
		SetRankByUsername = "SetRankByUsername",
		KickByUsername = "KickByUsername",
		InvitePlayer = "InvitePlayer",
		InvitePrompt = "InvitePrompt",
		GangStateChanged = "GangStateChanged",
	}),

	Lobby = table.freeze({
		QueueRequest = "LobbyQueueRequest",
		MatchFound = "LobbyMatchFound",
		MatchCancelled = "LobbyMatchCancelled",
	}),

	Admin = table.freeze({
		Command = "AdminCommandEvent",
		SystemMessage = "AdminSystemMessageEvent",
		Broadcast = "AdminBroadcastEvent",
		StatusQuery = "AdminStatusQuery",
		Autocomplete = "AdminAutocomplete",
		ArgHelp = "AdminArgHelp",
	}),

	Styles = table.freeze({
		CaseRemotes = "CaseRemotes",
		BuyCase = "BuyCase",
		BuyLuckyCase = "BuyLuckyCase",
		GetSlots = "GetSlotsRF",
		SaveSlot = "SaveSlotRF",
		GetSlotOwnership = "GetSlotOwnershipRF",
		RequestUnlockSlot = "RequestUnlockSlotRF",
		GetActiveSlot = "GetActiveSlotRF",
		SetActiveSlot = "SetActiveSlotRF",
		SlotOwnershipUpdated = "SlotOwnershipUpdated",
		GetItem = "GetItem",
	}),

	Settings = table.freeze({
		ToggleAutoRun = "ToggleAutoRun",
		SetPlayerSetting = "SetPlayerSetting",
	}),

	Codes = table.freeze({
		RemoteEvent = "RemoteEvent",
		TrialTimer = "TrialTimerRE",
	}),

	Chat = table.freeze({
		Remote = "ChatRemote",
	}),

	Delivery = table.freeze({
		Remote = "DeliveryRemote",
	}),
})

Contracts.Attributes = table.freeze({
	LobbyQueue = "LobbyQueue",
	LobbyQueueStartedAt = "LobbyQueueStartedAt",
	InMatch = "InMatch",
	MatchId = "MatchId",
	MatchQueue = "MatchQueue",
	MatchTeam = "MatchTeam",
	Stunned = "Stunned",
	IsBlocking = "isBlocking",
	IsAttacking = "IsAttacking",
	BlockTime = "BlockTime",
})

Contracts.Tags = table.freeze({
	Stunned = "Stunned",
	PerfectDodge = "PerfectDodge",
	AbilityImmunity = "AbilityImmunity",
	M1Immunity = "M1Immunity",
	M2Immunity = "M2Immunity",
	AirImmunity = "AirImmunity",
	WindShake = "WindShake",
	OnFire = "OnFire",
})

Contracts.ProfileStores = table.freeze({
	Data = "Data",
	GangLeaderCodeV2 = "GangLeaderCode_v2",
	GangCodeIndexV2 = "GangCodeIndex_v2",
})

Contracts.MatchPlaceId = 117291156773999

function Contracts.getRemote(remoteFolder: Folder, name: string): Instance?
	if not remoteFolder then
		return nil
	end

	return remoteFolder:FindFirstChild(name)
end

return table.freeze(Contracts)
