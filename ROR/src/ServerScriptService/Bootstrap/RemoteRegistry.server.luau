-- Central compatibility registry for existing remote names.
-- Feature scripts may continue using their legacy paths while this registry
-- guarantees deterministic creation and one owner for remote types.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Contracts"))

local function ensureFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	if existing then
		existing:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function ensureRemote(parent: Instance, name: string, className: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	if existing then
		existing:Destroy()
	end

	local remote = Instance.new(className)
	remote.Name = name
	remote.Parent = parent
	return remote
end

local remotes = ensureFolder(ReplicatedStorage, Contracts.Remotes.Folder)

for _, name in pairs(Contracts.Remotes.Gang) do
	local className = "RemoteEvent"
	if name ~= Contracts.Remotes.Gang.InvitePlayer
		and name ~= Contracts.Remotes.Gang.InvitePrompt
		and name ~= Contracts.Remotes.Gang.GangStateChanged
	then
		className = "RemoteFunction"
	end
	ensureRemote(remotes, name, className)
end

for _, name in pairs(Contracts.Remotes.Lobby) do
	ensureRemote(remotes, name, "RemoteEvent")
end

for _, name in pairs(Contracts.Remotes.Admin) do
	local className = "RemoteEvent"
	if name == Contracts.Remotes.Admin.StatusQuery
		or name == Contracts.Remotes.Admin.Autocomplete
		or name == Contracts.Remotes.Admin.ArgHelp
	then
		className = "RemoteFunction"
	end
	ensureRemote(ReplicatedStorage, name, className)
end

ensureRemote(ReplicatedStorage, Contracts.Remotes.Settings.ToggleAutoRun, "RemoteEvent")
ensureRemote(ReplicatedStorage, Contracts.Remotes.Settings.SetPlayerSetting, "RemoteEvent")
ensureRemote(ReplicatedStorage, Contracts.Remotes.Chat.Remote, "RemoteEvent")
ensureRemote(remotes, Contracts.Remotes.Delivery.Remote, "RemoteEvent")

local caseRemotes = ensureFolder(ReplicatedStorage, Contracts.Remotes.Styles.CaseRemotes)

ensureRemote(caseRemotes, Contracts.Remotes.Styles.BuyCase, "RemoteEvent")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.BuyLuckyCase, "RemoteEvent")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.GetSlots, "RemoteFunction")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.SaveSlot, "RemoteFunction")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.GetSlotOwnership, "RemoteFunction")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.RequestUnlockSlot, "RemoteFunction")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.GetActiveSlot, "RemoteFunction")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.SetActiveSlot, "RemoteFunction")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.SlotOwnershipUpdated, "RemoteEvent")
ensureRemote(caseRemotes, Contracts.Remotes.Styles.GetItem, "RemoteEvent")

local codes = ReplicatedStorage:FindFirstChild("CodesReplicatedStorage")
if codes and codes:IsA("Folder") then
	ensureRemote(codes, Contracts.Remotes.Codes.RemoteEvent, "RemoteEvent")
	ensureRemote(codes, Contracts.Remotes.Codes.TrialTimer, "RemoteEvent")
end
