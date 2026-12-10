-- ServerScriptService/Overhead.server.lua
-- Unified overhead system with animated health bar:
--   • If the player is in a custom in-game gang  → shows gang name + rank  (gang color / rank text color)
--   • If the player is only in a Roblox group    → shows group name + role (group color)
--   • Otherwise                                  → hides the overhead entirely
-- Replaces both GroupOverhead.server.lua and Overhead.server.lua.

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage     = game:GetService("ServerStorage")
local GroupService      = game:GetService("GroupService")
local TweenService      = game:GetService("TweenService")

-- ── GangService ───────────────────────────────────────────────────────────────
local moduleFolder = ServerStorage:WaitForChild("ModuleScripts", 10)
if not moduleFolder then
	error("[Overhead] Missing folder: ServerStorage/ModuleScripts. Please create it and add GangService.")
end
local gangModule = moduleFolder:WaitForChild("GangService", 10)
if not gangModule then
	error("[Overhead] Missing ModuleScript: ServerStorage/ModuleScripts/GangService.")
end
local GangService = require(gangModule)

-- ── Roblox Group Config ───────────────────────────────────────────────────────
-- Priority is top-to-bottom: first match wins.
local GroupConfig = {
	{ Id = 34457631, Color = Color3.new(1,          1,          1)        }, -- White
	{ Id = 34532977, Color = Color3.new(1,          0,          0)        }, -- Red
	{ Id = 34533001, Color = Color3.new(0,          1,          0)        }, -- Green
	{ Id = 34516675, Color = Color3.new(1,          1,          0)        }, -- Yellow
	{ Id = 34532987, Color = Color3.new(0.666667,   0,          1)        }, -- Purple
	{ Id = 34532997, Color = Color3.new(0,          0,          0)        }, -- Black
	{ Id = 34532992, Color = Color3.new(0.333333,   0.333333,   0.498039) }, -- Gray
	{ Id = 34516651, Color = Color3.new(0.647059,   0.647059,   0.647059) }, -- Light Gray
	{ Id = 34532981, Color = Color3.new(0,          0.807843,   0.807843) }, -- Teal
}

local GroupNameCache    = {} -- { [groupId] = "Group Name" }
local HealthConnections = {} -- { [char]    = RBXScriptConnection }

-- ── Helpers ───────────────────────────────────────────────────────────────────

-- Returns the first Roblox group the player belongs to (from GroupConfig), or nil.
local function getBestGroupForPlayer(player)
	for _, cfg in ipairs(GroupConfig) do
		if player:IsInGroup(cfg.Id) then
			if not GroupNameCache[cfg.Id] then
				local ok, info = pcall(function()
					return GroupService:GetGroupInfoAsync(cfg.Id)
				end)
				GroupNameCache[cfg.Id] = (ok and info and info.Name)
					and info.Name
					or ("Group %d"):format(cfg.Id)
			end
			return {
				name  = GroupNameCache[cfg.Id],
				role  = player:GetRoleInGroup(cfg.Id),
				color = cfg.Color,
			}
		end
	end
	return nil
end

-- Hides the default Roblox nameplate so it does not clash with our custom GUI.
local function hideNameplate(char)
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end

-- ── Health Bar ────────────────────────────────────────────────────────────────

local HEALTH_TWEEN = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function updateHealthBar(char, gui)
	local humanoid   = char:FindFirstChildOfClass("Humanoid")
	local healthBack = gui:FindFirstChild("HealthBack")
	local healthFill = healthBack and healthBack:FindFirstChild("HealthFill")
	local healthText = healthBack and healthBack:FindFirstChild("HealthText")

	if not (humanoid and healthFill and healthText) then return end

	local percent = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
	local current = math.floor(humanoid.Health)
	local max     = math.floor(humanoid.MaxHealth)

	-- Text: "100 / 100"
	healthText.Text = string.format("%d / %d", current, max)

	-- Color: Green (0.33 HSV hue) → Yellow → Red (0 HSV hue)
	local healthColor = Color3.fromHSV(percent * 0.33, 0.9, 0.9)

	-- Tween fill width + color simultaneously
	TweenService:Create(healthFill, HEALTH_TWEEN, {
		Size             = UDim2.new(percent, 0, 1, 0),
		BackgroundColor3 = healthColor,
	}):Play()
end

-- ── BillboardGui management ───────────────────────────────────────────────────
local GUI_NAME = "PlayerOverhead"

-- Ensures the BillboardGui exists on the head and applies the provided data.
--   middleText  → group / gang name
--   bottomText  → role / rank name
--   labelColor  → color for the middle label
--   rankColor   → color for the bottom label (defaults to white)
local function ensureOverhead(char, middleText, bottomText, labelColor, rankColor)
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end

	hideNameplate(char)

	local gui = head:FindFirstChild(GUI_NAME)
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name        = GUI_NAME
		gui.Size        = UDim2.new(6, 0, 1.75, 0)
		gui.StudsOffset = Vector3.new(0, 2.75, 0)
		gui.AlwaysOnTop = true
		gui.Parent      = head

		-- ── Top row: player username ──────────────────────────────────────────
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name                   = "NameLabel"
		nameLabel.BackgroundTransparency = 1
		nameLabel.Size                   = UDim2.new(1, 0, 0.25,  0)
		nameLabel.Position               = UDim2.new(0, 0, -0.05, 0)
		nameLabel.Font                   = Enum.Font.GothamBold
		nameLabel.TextScaled             = true
		nameLabel.TextColor3             = Color3.new(1, 1, 1)
		nameLabel.TextStrokeTransparency = 0.5
		nameLabel.Text                   = char.Name
		nameLabel.Parent                 = gui

		-- ── Middle row: group / gang name ─────────────────────────────────────
		local middleLabel = Instance.new("TextLabel")
		middleLabel.Name                   = "GroupNameLabel"
		middleLabel.BackgroundTransparency = 1
		middleLabel.Size                   = UDim2.new(1, 0, 0.20, 0)
		middleLabel.Position               = UDim2.new(0, 0, 0.22, 0)
		middleLabel.TextTransparency       = 0.1
		middleLabel.Font                   = Enum.Font.SciFi
		middleLabel.TextScaled             = true
		middleLabel.TextStrokeTransparency = 0.5
		middleLabel.Parent                 = gui

		-- ── Bottom row: role / rank ───────────────────────────────────────────
		local rankLabel = Instance.new("TextLabel")
		rankLabel.Name                   = "RankLabel"
		rankLabel.BackgroundTransparency = 1
		rankLabel.Size                   = UDim2.new(1, 0, 0.20, 0)
		rankLabel.Position               = UDim2.new(0, 0, 0.45, 0)
		rankLabel.TextTransparency       = 0.1
		rankLabel.Font                   = Enum.Font.SciFi
		rankLabel.TextScaled             = true
		rankLabel.TextStrokeTransparency = 0.5
		rankLabel.Parent                 = gui

		-- ── Health bar background ─────────────────────────────────────────────
		local healthBack = Instance.new("Frame")
		healthBack.Name                   = "HealthBack"
		healthBack.BackgroundColor3       = Color3.fromRGB(20, 20, 20)
		healthBack.BackgroundTransparency = 0.3
		healthBack.Size                   = UDim2.new(0.65, 0, 0.12, 0)
		healthBack.AnchorPoint            = Vector2.new(0.5, 0)
		healthBack.Position               = UDim2.new(0.5, 0, 0.75, 0)
		healthBack.Parent                 = gui

		local uiCornerBack = Instance.new("UICorner")
		uiCornerBack.CornerRadius = UDim.new(0, 4)
		uiCornerBack.Parent = healthBack

		local uiStroke = Instance.new("UIStroke")
		uiStroke.Color           = Color3.fromRGB(0, 0, 0)
		uiStroke.Thickness       = 1.5
		uiStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		uiStroke.Parent          = healthBack

		-- ── Health fill ───────────────────────────────────────────────────────
		local healthFill = Instance.new("Frame")
		healthFill.Name             = "HealthFill"
		healthFill.BackgroundColor3 = Color3.fromRGB(85, 255, 127)
		healthFill.BorderSizePixel  = 0
		healthFill.Size             = UDim2.new(1, 0, 1, 0)
		healthFill.ZIndex           = 2
		healthFill.Parent           = healthBack

		local uiCornerFill = Instance.new("UICorner")
		uiCornerFill.CornerRadius = UDim.new(0, 4)
		uiCornerFill.Parent = healthFill

		-- Gradient gives a cylindrical / 3-D look
		local uiGradient = Instance.new("UIGradient")
		uiGradient.Rotation = 90
		uiGradient.Color    = ColorSequence.new{
			ColorSequenceKeypoint.new(0, Color3.new(1,   1,   1)),   -- lighter top
			ColorSequenceKeypoint.new(1, Color3.new(0.7, 0.7, 0.7)), -- darker bottom
		}
		uiGradient.Parent = healthFill

		-- ── Health text ("100 / 100") ─────────────────────────────────────────
		local healthText = Instance.new("TextLabel")
		healthText.Name                   = "HealthText"
		healthText.BackgroundTransparency = 1
		healthText.Size                   = UDim2.new(1, 0, 0.9, 0)
		healthText.Position               = UDim2.new(0, 0, 0.05, 0)
		healthText.ZIndex                 = 3
		healthText.Font                   = Enum.Font.GothamBlack
		healthText.TextScaled             = true
		healthText.TextColor3             = Color3.new(1, 1, 1)
		healthText.TextStrokeTransparency = 0.5
		healthText.Text                   = "..."
		healthText.Parent                 = healthBack
	end

	-- Apply label values
	local nameLabel   = gui:FindFirstChild("NameLabel")
	local middleLabel = gui:FindFirstChild("GroupNameLabel")
	local rankLabel   = gui:FindFirstChild("RankLabel")

	if nameLabel   then nameLabel.Text        = char.Name                      end
	if middleLabel then
		middleLabel.Text       = middleText or ""
		middleLabel.TextColor3 = labelColor or Color3.new(1, 1, 1)
	end
	if rankLabel   then
		rankLabel.Text       = bottomText or ""
		rankLabel.TextColor3 = rankColor  or Color3.new(1, 1, 1)
	end

	-- Wire health bar (only once per character; always re-sync the value)
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		updateHealthBar(char, gui)
		if not HealthConnections[char] then
			HealthConnections[char] = humanoid.HealthChanged:Connect(function()
				updateHealthBar(char, gui)
			end)
		end
	end
end

local function removeOverhead(char)
	if not char then return end

	-- Disconnect health listener before destroying GUI
	if HealthConnections[char] then
		HealthConnections[char]:Disconnect()
		HealthConnections[char] = nil
	end

	local head = char:FindFirstChild("Head")
	if not head then return end
	local gui = head:FindFirstChild(GUI_NAME)
	if gui then gui:Destroy() end
end

-- ── Core refresh logic ────────────────────────────────────────────────────────

local function refreshPlayer(player)
	-- 1. Load / refresh the player's gang state from DataStore.
	GangService.LoadPlayerState(player.UserId)

	-- 2. Retry up to 10 times (100 ms each) waiting for gang data to arrive.
	local gangInfo
	for _ = 1, 10 do
		gangInfo = GangService.GetPlayerGang(player.UserId)
		if gangInfo then break end
		task.wait(0.1)
	end

	local char = player.Character
	if not char then return end

	-- ── Priority 1: custom in-game gang ──────────────────────────────────────
	if gangInfo and gangInfo.gangId then
		local gang = GangService.GetGang(gangInfo.gangId)
		if gang then
			local rank = gang.ranks[gangInfo.rankId]
			ensureOverhead(
				char,
				gang.name,
				rank and rank.name or gangInfo.rankId,
				gang.color,
				gang.rankTextColor
			)
			return
		end
	end

	-- ── Priority 2: Roblox group membership ──────────────────────────────────
	local groupInfo = getBestGroupForPlayer(player)
	if groupInfo then
		ensureOverhead(char, groupInfo.name, groupInfo.role, groupInfo.color, Color3.new(1, 1, 1))
		return
	end

	-- ── Priority 3: no affiliation → hide overhead ────────────────────────────
	removeOverhead(char)
end

-- ── Player lifecycle ──────────────────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		task.wait() -- brief yield so the character tree is fully populated
		refreshPlayer(player)

		-- Clean up health connection when the character leaves the workspace
		char.AncestryChanged:Connect(function(_, parent)
			if not parent and HealthConnections[char] then
				HealthConnections[char]:Disconnect()
				HealthConnections[char] = nil
			end
		end)
	end)
end)

-- Ensure we do not leak connections when a player leaves
Players.PlayerRemoving:Connect(function(player)
	local char = player.Character
	if char and HealthConnections[char] then
		HealthConnections[char]:Disconnect()
		HealthConnections[char] = nil
	end
end)

-- ── Polling loop (covers mid-session gang/group changes) ──────────────────────
-- 2-second interval: fast enough to catch gang updates, light enough for group checks.
task.spawn(function()
	while true do
		task.wait(2)
		for _, player in ipairs(Players:GetPlayers()) do
			task.defer(refreshPlayer, player)
		end
	end
end)

-- ── Remote event hook (future-proofing for client-driven state changes) ───────
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local GangStateChangedRE = Remotes:WaitForChild("GangStateChanged")
-- Overhead is kept current by the polling loop above.
-- Uncomment the line below for instant reaction to gang state changes:
-- GangStateChangedRE.OnServerEvent:Connect(function(player) refreshPlayer(player) end)