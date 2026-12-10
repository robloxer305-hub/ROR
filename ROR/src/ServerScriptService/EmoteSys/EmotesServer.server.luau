local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local repl = game.ReplicatedStorage:WaitForChild("EmotesReplicatedStorage")
local re = repl:WaitForChild("RE")
local allEmotes = repl:WaitForChild("Emotes")

-- --- PROFILE SERVICE SETUP ---

local ServerScriptService = game:GetService("ServerScriptService")
local ProfileServiceResolver = require(
	ServerScriptService:WaitForChild("Bootstrap"):WaitForChild("ProfileServiceResolver")
)
local ProfileService = ProfileServiceResolver.requireModule()

local ProfileStore = ProfileService.GetProfileStore(
	"EmotesProfile", 
	{
		Emotes = {} 
	}
)

local profiles = {}

local function syncFolderToProfile(plr)
	local profile = profiles[plr.UserId]
	if not profile then return end

	local pEmotes = plr:FindFirstChild("Emotes")
	if not pEmotes then return end

	local currentNames = {}
	for _, child in ipairs(pEmotes:GetChildren()) do
		table.insert(currentNames, child.Name)
	end

	-- Dedup
	local hash = {}
	local clean = {}
	for _, v in ipairs(currentNames) do
		if not hash[v] then
			hash[v] = true
			table.insert(clean, v)
		end
	end

	profile.Data.Emotes = clean
end

local function onPlayerAdded(plr)
	local profile = ProfileStore:LoadProfileAsync("User_" .. plr.UserId)
	if profile ~= nil then
		profile:AddUserId(plr.UserId)
		profile:Reconcile()

		profile:ListenToRelease(function()
			profiles[plr.UserId] = nil
			if plr:IsDescendantOf(Players) then
				plr:Kick("Profile released")
			end
		end)

		if plr:IsDescendantOf(Players) then
			profiles[plr.UserId] = profile

			local emotesF = Instance.new("Folder")
			emotesF.Name = "Emotes"
			emotesF.Parent = plr

			-- Load saved emotes
			if profile.Data.Emotes then
				for _, emoteName in ipairs(profile.Data.Emotes) do
					if allEmotes:FindFirstChild(emoteName) then
						if not emotesF:FindFirstChild(emoteName) then -- Prevent dupes on load
							allEmotes[emoteName]:Clone().Parent = emotesF
						end
					end
				end
			end

			-- Listen for new emotes (e.g. from admins or other scripts)
			emotesF.ChildAdded:Connect(function()
				syncFolderToProfile(plr)
			end)
			emotesF.ChildRemoved:Connect(function()
				syncFolderToProfile(plr)
			end)
		else
			profile:Release()
		end
	else
		plr:Kick("Data load failed")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end

Players.PlayerRemoving:Connect(function(plr)
	local profile = profiles[plr.UserId]
	if profile then
		-- Final sync before release
		syncFolderToProfile(plr)
		profile:Release()
	end
	profiles[plr.UserId] = nil
end)


--Handling purchases
re.OnServerEvent:Connect(function(plr, emoteN)

	if typeof(emoteN) ~= "string" then
		return
	end

	local emote = allEmotes:FindFirstChild(emoteN)
	if not emote then
		return
	end

	local pEmotes = plr:FindFirstChild("Emotes")
	if not pEmotes then
		return
	end

	if pEmotes:FindFirstChild(emoteN) then
		return
	end

	local priceValue = emote:FindFirstChild("PRICE")
	local price = (priceValue and priceValue:IsA("ValueBase")) and priceValue.Value or nil
	if typeof(price) ~= "number" then
		return
	end

	local leaderstats = plr:FindFirstChild("leaderstats")
	local yen = leaderstats and leaderstats:FindFirstChild("Yen")
	if not yen or not yen:IsA("ValueBase") then
		return
	end

	if yen.Value < price then
		return
	end

	yen.Value -= price
	emote:Clone().Parent = pEmotes
	-- ChildAdded listener will catch this and update Profile
end)