local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")

local Stunmodule = require(script.Parent:WaitForChild("Stunmodule"))

local NPCFighter = {}

local DEFAULTS = {
	AggroRange = 60,
	LoseInterestRange = 100,
	AttackRange = 6.5,
	AttackCooldown = 1.2,
	AttackDamage = 3,
	AttackStun = 0.8,
	RepathInterval = 0.8,
	FacingDot = 0.2, -- how aligned NPC must be when attacking
	WalkSpeed = 14,
}

local function getRoot(model)
	return model and model:FindFirstChild("HumanoidRootPart")
end

local function getHum(model)
	return model and model:FindFirstChildOfClass("Humanoid")
end

local function distance(a, b)
	return (a - b).Magnitude
end

local function nearestPlayer(character, maxRange)
	local root = getRoot(character)
	if not root then return end
	local best, bestDist
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hum = getHum(char)
		local r = getRoot(char)
		if char and hum and hum.Health > 0 and r then
			local d = distance(root.Position, r.Position)
			if d <= maxRange and (not best or d < bestDist) then
				best, bestDist = char, d
			end
		end
	end
	return best, bestDist
end

local function computePath(startPos, endPos)
	local path = PathfindingService:CreatePath({
		AgentCanJump = true,
		AgentHeight = 6,
		AgentRadius = 3,
	})
	path:ComputeAsync(startPos, endPos)
	return path
end

local function followPath(hum, path)
	if path.Status ~= Enum.PathStatus.Success then return end
	for _, waypoint in ipairs(path:GetWaypoints()) do
		if hum.Health <= 0 then return end
		hum:MoveTo(waypoint.Position)
		hum.MoveToFinished:Wait(2)
	end
end

local function tryAttack(npc, target, cfg, state)
	local npcHum = getHum(npc)
	local npcRoot = getRoot(npc)
	local tHum = getHum(target)
	local tRoot = getRoot(target)
	if not (npcHum and npcRoot and tHum and tRoot) then return end
	if tHum.Health <= 0 or npcHum.Health <= 0 then return end
	if time() < (state.nextAttack or 0) then return end

	local d = distance(npcRoot.Position, tRoot.Position)
	if d > cfg.AttackRange then return end

	local facing = npcRoot.CFrame.LookVector:Dot((tRoot.Position - npcRoot.Position).Unit)
	if facing < cfg.FacingDot then
		-- rotate slightly towards target
		npcRoot.CFrame = CFrame.new(npcRoot.Position, tRoot.Position)
		return
	end

	-- play swing anim if present
	local anim = npc:FindFirstChild("M1Animation")
	local animator = npcHum:FindFirstChildOfClass("Animator") or Instance.new("Animator", npcHum)
	if anim and anim:IsA("Animation") then
		local track = animator:LoadAnimation(anim)
		track:Play(0.05, 0.9, 1.1)
	end

	-- apply damage and stun
	tHum:TakeDamage(cfg.AttackDamage)
	Stunmodule.Stun(target, cfg.AttackStun)

	state.nextAttack = time() + cfg.AttackCooldown
end

function NPCFighter.Start(npcModel, options)
	assert(typeof(npcModel) == "Instance" and npcModel:IsA("Model"), "NPCFighter.Start expects a Model")
	local hum = getHum(npcModel)
	local root = getRoot(npcModel)
	assert(hum and root, "NPC model must have Humanoid and HumanoidRootPart")

	local cfg = table.clone(DEFAULTS)
	for k, v in pairs(options or {}) do cfg[k] = v end
	hum.WalkSpeed = cfg.WalkSpeed

	-- ensure required values for compatibility with your combat system
	pcall(function()
		if not npcModel:FindFirstChild("isBlocking") then
			local b = Instance.new("BoolValue")
			b.Name = "isBlocking"
			b.Value = false
			b.Parent = npcModel
		end
		if not npcModel:FindFirstChild("Idle") then
			local iv = Instance.new("BoolValue")
			iv.Name = "Idle"
			iv.Value = false
			iv.Parent = npcModel
		end
		if not npcModel:FindFirstChild("Target") then
			local tv = Instance.new("StringValue")
			tv.Name = "Target"
			tv.Value = ""
			tv.Parent = npcModel
		end
	end)

	local state = {
		currentTarget = nil,
		nextRepath = 0,
		nextAttack = 0,
	}

	-- main behavior loop
	spawn(function()
		while npcModel.Parent and hum.Health > 0 do
			local tgt = state.currentTarget
			-- find or validate target
			if not tgt or not tgt.Parent or not getHum(tgt) or getHum(tgt).Health <= 0 then
				local found, dist = nearestPlayer(npcModel, cfg.AggroRange)
				state.currentTarget = found
				if found then
					npcModel.Target.Value = found.Name
				else
					npcModel.Target.Value = ""
				end
				RunService.Heartbeat:Wait()
				continue
			end

			-- lose interest if too far
			local npcRoot = getRoot(npcModel)
			local tRoot = getRoot(tgt)
			if not (npcRoot and tRoot) then RunService.Heartbeat:Wait(); continue end
			if distance(npcRoot.Position, tRoot.Position) > cfg.LoseInterestRange then
				state.currentTarget = nil
				npcModel.Target.Value = ""
				RunService.Heartbeat:Wait()
				continue
			end

			-- path toward target occasionally
			if time() >= state.nextRepath then
				local path = computePath(npcRoot.Position, tRoot.Position)
				followPath(hum, path)
				state.nextRepath = time() + cfg.RepathInterval
			end

			-- opportunistic attack if in range
			pcall(tryAttack, npcModel, tgt, cfg, state)

			RunService.Heartbeat:Wait()
		end
	end)

	return npcModel
end

return NPCFighter
