local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local matchGui = playerGui:WaitForChild("Match")
local queueRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LobbyQueueRequest")

local refs = {
	casualButton = nil,
	rankedButton = nil,
	casualFrame = nil,
	rankedFrame = nil,
	queueTimeFrame = nil,
	queueTimeLabel = nil,
	buttons = {},
	bound = {},
}

local queueStartClock = nil
local queueWatcherToken = 0
local queueActive = false
local currentQueueName = nil

local function findDescendant(root, names)
	for _, name in ipairs(names) do
		local found = root:FindFirstChild(name, true)
		if found then
			return found
		end
	end

	return nil
end

local function normalize(value)
	return string.lower((tostring(value or "")):gsub("%s+", ""))
end

local function findButton(root, names, textMatches)
	local found = findDescendant(root, names)
	if found and found:IsA("GuiButton") then
		return found
	end

	local wanted = {}
	for _, value in ipairs(textMatches or {}) do
		wanted[normalize(value)] = true
	end

	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:IsA("GuiButton") then
			local nameMatch = wanted[normalize(descendant.Name)]
			local textMatch = wanted[normalize(descendant.Text)]
			if nameMatch or textMatch then
				return descendant
			end
		end
	end

	return nil
end

local function connectOnce(key, button, callback)
	if refs.bound[key] or not button or not button:IsA("GuiButton") then
		return
	end

	refs.bound[key] = true
	button.Activated:Connect(callback)
end

local function formatTime(seconds)
	return string.format("%d:%02d", math.floor(seconds / 60), math.floor(seconds % 60))
end

local function setQueueVisible(visible)
	if refs.queueTimeFrame then
		refs.queueTimeFrame.Visible = visible
	end
	if visible and refs.queueTimeLabel then
		refs.queueTimeLabel.Text = "0:00"
	end
end

local function refreshQueueTime()
	if refs.queueTimeLabel and queueStartClock then
		refs.queueTimeLabel.Text = formatTime(os.clock() - queueStartClock)
	end
end

local function startQueueTimer()
	if not refs.queueTimeFrame or not refs.queueTimeLabel then
		return
	end

	if queueActive then
		return
	end

	queueActive = true

	queueWatcherToken = queueWatcherToken + 1
	local token = queueWatcherToken
	queueStartClock = os.clock()
	setQueueVisible(true)
	refreshQueueTime()

	task.spawn(function()
		while token == queueWatcherToken and player:GetAttribute("LobbyQueue") do
			task.wait(1)
			if token ~= queueWatcherToken or not player:GetAttribute("LobbyQueue") then
				break
			end
			refreshQueueTime()
		end
	end)
end

local function stopQueueTimer()
	if not queueActive then
		return
	end

	queueActive = false
	queueWatcherToken = queueWatcherToken + 1
	queueStartClock = nil
	setQueueVisible(false)
end

local function syncQueueState()
	local queueName = player:GetAttribute("LobbyQueue")

	if not queueName then
		currentQueueName = nil
		stopQueueTimer()
		return
	end

	if queueName ~= currentQueueName then
		currentQueueName = queueName
		stopQueueTimer()
		startQueueTimer()
		return
	end

	startQueueTimer()
end

local function showOnly(frameToShow)
	if refs.casualFrame then
		refs.casualFrame.Visible = frameToShow == refs.casualFrame
	end
	if refs.rankedFrame then
		refs.rankedFrame.Visible = frameToShow == refs.rankedFrame
	end
end

local function queueMatch(queueType)
	queueRemote:FireServer(queueType)
end

local function bindUi()
	refs.casualButton = refs.casualButton or findDescendant(matchGui, { "CasualButton", "Casual" })
	refs.rankedButton = refs.rankedButton or findDescendant(matchGui, { "RankedButton", "Ranked" })
	refs.casualFrame = refs.casualFrame or findDescendant(matchGui, { "CasualFrame" })
	refs.rankedFrame = refs.rankedFrame or findDescendant(matchGui, { "RankedFrame" })
	refs.queueTimeFrame = refs.queueTimeFrame or findDescendant(matchGui, { "QueueTime" })
	if refs.queueTimeFrame then
		if not refs.queueTimeLabel then
			refs.queueTimeLabel = findDescendant(refs.queueTimeFrame, { "TimeLabel", "TextLabel" })
		end

		if not refs.cancelButton then
			refs.cancelButton = findDescendant(refs.queueTimeFrame, { "CancelButton", "Cancel" })
			if refs.cancelButton then
				connectOnce("cancelButton", refs.cancelButton, function()
					queueMatch("Cancel")
				end)
			end
		end
	end

	if refs.casualButton then
		connectOnce("casualButton", refs.casualButton, function()
			showOnly(refs.casualFrame)
		end)
	end

	if refs.rankedButton then
		connectOnce("rankedButton", refs.rankedButton, function()
			showOnly(refs.rankedFrame)
		end)
	end

	if refs.casualFrame then
		for queueType, buttonNames in pairs({
			["1v1"] = { "1v1Button", "1v1" },
			["2v2"] = { "2v2Button", "2v2" },
			["3v3"] = { "3v3Button", "3v3" },
			["4v4"] = { "4v4Button", "4v4" },
			["5v5"] = { "5v5Button", "5v5" },
			}) do
			refs.buttons[queueType] = refs.buttons[queueType] or findButton(refs.casualFrame, buttonNames, { queueType })
			if refs.buttons[queueType] then
				connectOnce(queueType, refs.buttons[queueType], function()
					queueMatch(queueType)
				end)
			end
		end
	end

	if refs.rankedFrame then
		refs.buttons["Ranked 1v1"] = refs.buttons["Ranked 1v1"] or findButton(matchGui, { "Ranked1v1Button", "Ranked1v1", "Ranked 1v1" }, { "Ranked 1v1", "Ranked1v1" }) or findButton(refs.rankedFrame, { "Ranked1v1Button", "Ranked1v1", "1v1Button", "1v1" }, { "Ranked 1v1", "Ranked1v1" })
		if refs.buttons["Ranked 1v1"] then
			connectOnce("Ranked 1v1", refs.buttons["Ranked 1v1"], function()
				queueMatch("Ranked 1v1")
			end)
		end
	end

	syncQueueState()
end

bindUi()

if refs.casualFrame then
	refs.casualFrame.Visible = false
end

if refs.rankedFrame then
	refs.rankedFrame.Visible = false
end

if refs.queueTimeFrame then
	refs.queueTimeFrame.Visible = false
end

matchGui.DescendantAdded:Connect(function()
	bindUi()
end)

player:GetAttributeChangedSignal("LobbyQueue"):Connect(function()
	syncQueueState()
end)

syncQueueState()
