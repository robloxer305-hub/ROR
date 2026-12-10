-- SERVER SCRIPT (place this in ServerScriptService)
-- Requirements in ReplicatedStorage:
--   1) RemoteEvent named "GangShoutEvent"
--   2) Model named "ShoutModel" (with its PrimaryPart set)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local SERVER_GANG_ID = 34532997          -- This server script's gang ID
local SPEED_BOOST    = 24
local BOOST_DURATION = 5                -- seconds
local COOLDOWN       = 5               -- seconds
local MODEL_NAME     = "BlackDragonShout"      -- Your model’s name in ReplicatedStorage
local EVENT_NAME     = "BlackDragonShoutEvent"

local GroupConfig = require(ReplicatedStorage:WaitForChild("Nil"))

local GangShoutsFolder = ReplicatedStorage:FindFirstChild("GangShouts")
if not GangShoutsFolder then
	warn("[ServerScript] Cannot find GangShouts folder in ReplicatedStorage")
	return
end

-- Determine player's primary group by configured priority
local function getPrimaryGroupId(plr)
	for _, id in ipairs(GroupConfig.Priority or {}) do
		if plr:IsInGroup(id) then
			return id
		end
	end
	return nil
end

local GangShoutEvent = GangShoutsFolder:FindFirstChild(EVENT_NAME)
local ShoutTemplate  = GangShoutsFolder:FindFirstChild(MODEL_NAME)

if not GangShoutEvent then
	warn("[ServerScript] Cannot find GangShoutEvent in GangShouts folder")
	return
end

if not ShoutTemplate or not ShoutTemplate:IsA("Model") or not ShoutTemplate.PrimaryPart then
	warn("[ServerScript] ShoutModel missing or has no PrimaryPart set!")
	return
end

local playerCooldowns = {}

-- Attach a cloned, unanchored, non-collidable model to the player's head, offset to the left
local function createGangShoutModel(character)
	local head = character:FindFirstChild("Head")
	if not head then
		warn("[ServerScript] No Head found on character")
		return
	end

	-- Remove any existing shout model
	local existing = head:FindFirstChild(MODEL_NAME)
	if existing then
		existing:Destroy()
	end

	-- Clone and parent under the head
	local shoutModel = ShoutTemplate:Clone()
	shoutModel.Name   = MODEL_NAME
	shoutModel.Parent = head

	-- Ensure none of its parts are anchored or collidable
	for _, part in ipairs(shoutModel:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored    = false
			part.CanCollide  = false    -- <— turn off collisions!
		end
	end

	-- Compute offsets:
	local halfX   = head.Size.X / 2
	local offsetX = - (halfX - 3.5)   -- 2 studs to the left of head surface
	local offsetY = 1.5               -- center vertically
	local offsetZ = 0               -- directly to the left

	-- Position the model’s PrimaryPart relative to the head
	shoutModel:SetPrimaryPartCFrame(
		head.CFrame * CFrame.new(offsetX, offsetY, offsetZ)
	)

	-- Animate scale pop-in
	for _, part in ipairs(shoutModel:GetDescendants()) do
		if part:IsA("BasePart") then
			local originalSize = part.Size
			part.Size = Vector3.new(0.1, 0.1, 0.1)
			local tween = TweenService:Create(part, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = originalSize
			})
			tween:Play()
		end
	end

	-- Weld the model to the head
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = shoutModel.PrimaryPart
	weld.Parent = shoutModel.PrimaryPart
end

-- Remove the shout model from the character's head with a shrink animation
local function removeGangShoutModel(character)
	if not character then return end
	local head = character:FindFirstChild("Head")
	if head then
		local mdl = head:FindFirstChild(MODEL_NAME)
		if mdl then
			for _, part in ipairs(mdl:GetDescendants()) do
				if part:IsA("BasePart") then
					local tween = TweenService:Create(part, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
						Size = Vector3.new(0.1, 0.1, 0.1)
					})
					tween:Play()
				end
			end
			task.delay(0.35, function()
				mdl:Destroy()
			end)
		end
	end
end

-- Handle the remote event
GangShoutEvent.OnServerEvent:Connect(function(player)
	-- Only allow if the activator's primary group matches this server's gang
	local activatorPrimary = getPrimaryGroupId(player)
	if activatorPrimary ~= SERVER_GANG_ID then
		return
	end

	local now      = tick()
	local lastTime = playerCooldowns[player.UserId] or 0

	-- Cooldown check
	if now - lastTime < COOLDOWN then
		return
	end
	playerCooldowns[player.UserId] = now

	-- Apply effect to all players whose primary group matches this gang
	for _, other in ipairs(Players:GetPlayers()) do
		local otherPrimary = getPrimaryGroupId(other)
		if otherPrimary == SERVER_GANG_ID and other.Character then
			local hum = other.Character:FindFirstChild("Humanoid")
			if hum then
				local oldSpeed = hum.WalkSpeed
				hum.WalkSpeed = SPEED_BOOST
				-- Mark player as under Gang Shout effects for damage bonus
				other:SetAttribute("GangShoutActive", true)

				createGangShoutModel(other.Character)

				-- Revert after BOOST_DURATION
				task.delay(BOOST_DURATION, function()
					if hum and hum.Parent then	
						hum.WalkSpeed = oldSpeed
					end
					removeGangShoutModel(other.Character)
					-- Clear damage bonus flag
					if other then
						other:SetAttribute("GangShoutActive", false)
					end
				end)
			end
		end
	end
end)
