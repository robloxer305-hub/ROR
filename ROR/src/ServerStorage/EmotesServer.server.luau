local dss = game:GetService("DataStoreService")
local ds = dss:GetDataStore("EmotesDS")


local repl = game.ReplicatedStorage:WaitForChild("EmotesReplicatedStorage")
local re = repl:WaitForChild("RE")
local allEmotes = repl:WaitForChild("Emotes")


--Saving data
function save(plr)

	local ownedEmotes = plr.Emotes:GetChildren()
	local emoteNames = {}

	for i, emote in pairs(ownedEmotes) do
		table.insert(emoteNames, emote.Name)
	end

	ds:SetAsync(plr.UserId, emoteNames)
end

game.Players.PlayerRemoving:Connect(save)

game:BindToClose(function()

	for i, plr in pairs(game.Players:GetPlayers()) do
		save(plr)
	end
end)


--Loading data
game.Players.PlayerAdded:Connect(function(plr)

	local emotesF = Instance.new("Folder")
	emotesF.Name = "Emotes"
	emotesF.Parent = plr

	-- Load saved emotes. Support old format {cash, emoteNames} and new format {emoteNames}
	local data = ds:GetAsync(plr.UserId)
	local emoteList = {}
	if typeof(data) == "table" then
		if typeof(data[1]) == "number" and typeof(data[2]) == "table" then
			emoteList = data[2]
		else
			emoteList = data
		end
	end

	for i, emote in pairs(emoteList) do

		if allEmotes:FindFirstChild(emote) then
			allEmotes[emote]:Clone().Parent = emotesF
		end
	end
end)


--Handling purchases
re.OnServerEvent:Connect(function(plr, emoteN)

	if emoteN and allEmotes:FindFirstChild(emoteN) then

		local pEmotes = plr.Emotes

		if not pEmotes:FindFirstChild(emoteN) then
			allEmotes[emoteN]:Clone().Parent = pEmotes
		end
	end
end)