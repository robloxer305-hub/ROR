-- CharacterModule.lua

local CharacterModule = {}
CharacterModule.__index = CharacterModule

local AllLoadedCharacters = {}
local RunService = game:GetService("RunService")
local CS = game:GetService("CollectionService")

local RagdollModule   = require(script:WaitForChild("Ragdoll"))
local SettingsModule  = require(script.Parent.Settings)
local Settings        = SettingsModule.CharacterSettings

local CarryEvent = game.ReplicatedStorage.Remotes.Carry
local GripEvent  = game.ReplicatedStorage.Remotes.Grip

function CharacterModule:ResetCharacterPhysics()
	for _, part in ipairs(self.Character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored               = false
			part.CanCollide             = true
			part.Massless               = false
			part:SetNetworkOwnershipAuto(true)
		end
	end
end

function CharacterModule.Create(Character)
	local self = setmetatable({}, CharacterModule)

	self.Character     = Character
	self.Player        = game.Players:GetPlayerFromCharacter(Character)
	self.Humanoid      = Character:WaitForChild("Humanoid")
	self.HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")

	self.DefaultWalkSpeed = self.Humanoid.WalkSpeed
	self.DefaultJumpPower = self.Humanoid.JumpPower

	self.MyRagdoll    = RagdollModule.CreateRag(Character)
	self.Knocked      = false
	self.KnockedAt    = 0
	self.LastHealth   = self.Humanoid.Health
	self.ForceDeath   = false

	self.GettingGripped  = false
	self.GettingCarried  = false
	self.Gripping        = false
	self.Carrying        = false
	self.CarryWelds      = {}
	self.CarryCooldown   = false
	self.CarryTarget     = nil

	self:Load()
	self:SetCharacterParent()
	return self
end

function CharacterModule:SetKnocked()
	if self.Knocked then return end -- Prevent double knocking

	self.Knocked   = true
	self.Character:SetAttribute("Knocked", true)
	CS:AddTag(self.Character, "KnockedImmunity")
	self.KnockedAt = tick()
	self.MyRagdoll:Build()

	self.Humanoid.WalkSpeed     = 0
	self.Humanoid.JumpPower     = 0
	self.Humanoid.PlatformStand = true
	self.Humanoid:UnequipTools()
end

function CharacterModule:UnKnock()
	self.Knocked = false
	self.Character:SetAttribute("Knocked", nil)
	CS:RemoveTag(self.Character, "KnockedImmunity")
	self.MyRagdoll:Destroy()
	self:ResetCharacterPhysics()

	self.Humanoid.WalkSpeed     = self.DefaultWalkSpeed
	self.Humanoid.JumpPower     = self.DefaultJumpPower
	self.Humanoid.PlatformStand = false
end

function CharacterModule:AddToCharacterTable()
	AllLoadedCharacters[self.Character] = self
end

function CharacterModule:SetCharacterParent()
	local maxWait = 10
	local elapsed = 0
	while self.Character.Parent ~= workspace.Characters and elapsed < maxWait do
		task.wait(0.1)
		elapsed = elapsed + 0.1
	end
	if workspace:FindFirstChild("Characters") then
		self.Character.Parent = workspace.Characters
	end
end

function CharacterModule:Load()
	local maxWait = 10
	local elapsed = 0
	while not self.Character:IsDescendantOf(workspace) and elapsed < maxWait do
		task.wait(0.1)
		elapsed = elapsed + 0.1
	end

	self.Humanoid:GetPropertyChangedSignal("Health"):Connect(function()
		if not self.Knocked and self.Carrying and self.Humanoid.Health < self.LastHealth then
			self:InitCarrying()
		end

		if self.Knocked and not self.ForceDeath then
			if self.Humanoid.Health < self.LastHealth then
				if self.Humanoid.Health <= 0 then return end 
				self.Humanoid.Health = self.LastHealth
			elseif self.Humanoid.Health >= Settings.UnKnockAt then
				-- NOTE: If your game has auto-health-regen, this line might
				-- be waking players up automatically.
				self:UnKnock()
			end
			self.LastHealth = self.Humanoid.Health
			return
		end

		if not self.Knocked and self.Humanoid.Health <= Settings.KnockAt and self.Humanoid.Health > 0 then
			self:SetKnocked()
		end

		self.LastHealth = self.Humanoid.Health
	end)

	self.Humanoid.Died:Connect(function()
		AllLoadedCharacters[self.Character] = nil
		self:UnKnock()
	end)

	local gripAnimObj = Instance.new("Animation")
	gripAnimObj.AnimationId = SettingsModule.GripSelfAnim
	self.MyGripAnim = self.Humanoid:LoadAnimation(gripAnimObj)
	self.ThereGripAnim = nil

	self:AddToCharacterTable()

	self.MyGripAnim.Ended:Connect(function()
		if self.LastGrippedPerson then
			local targetData = AllLoadedCharacters[self.LastGrippedPerson]
			if targetData then
				targetData.ForceDeath = true
			end

			local humanoid = self.LastGrippedPerson:FindFirstChild("Humanoid")
			if humanoid then
				if targetData and targetData.MyRagdoll then
					targetData.MyRagdoll:Destroy()
				end

				humanoid.PlatformStand = false
				for _, v in pairs(self.LastGrippedPerson:GetDescendants()) do
					if v:IsA("BasePart") then
						v.Anchored = false
						v.CanCollide = true
						v:SetNetworkOwnershipAuto(true)
					end
				end

				task.wait(0.1)
				humanoid:TakeDamage(9999)

				if humanoid.Health <= 0 then
					local player = self.Player
					if player and player:FindFirstChild("leaderstats")
						and player.leaderstats:FindFirstChild("Grips") then
						player.leaderstats.Grips.Value += 1
					end
				end
			end
		end
	end)
end

function CharacterModule:FindNearestDowned()
	local nearest, mag = nil, Settings.MaxPickUpRange
	for v, data in pairs(AllLoadedCharacters) do
		if v ~= self.Character
			and data.Knocked
			and not data.GettingCarried
			and not data.GettingGripped
			and v:FindFirstChild("HumanoidRootPart") then
			local dist = (self.HumanoidRootPart.Position - v.HumanoidRootPart.Position).Magnitude
			if dist < mag then
				mag, nearest = dist, v
			end
		end
	end
	return nearest
end

function CharacterModule:AddCarryCooldown()
	self.CarryCooldown = true
	task.delay(Settings.CarryCooldown, function()
		self.CarryCooldown = false
	end)
end

function CharacterModule:CheckClimbNetworkOwner(target)
	local player = self.Player or game.Players:GetPlayerFromCharacter(self.Character)
	if not player then return end

	for _, part in ipairs(self.Character:GetChildren()) do
		if part:IsA("BasePart") then
			pcall(function()
				part:SetNetworkOwner(player)
				part:SetNetworkOwnershipAuto(false)
			end)
		end
	end

	local person = target or self.CarryTarget
	if person then
		for _, part in ipairs(person:GetChildren()) do
			if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
				pcall(function()
					part:SetNetworkOwner(player)
					part:SetNetworkOwnershipAuto(false)
					part.CanCollide = false
					part.Massless = true
				end)
			end
		end
	end
end

function CharacterModule:CarryAnim(play)
	if play and self.CarryTarget and self.CarryTarget:FindFirstChild("Humanoid") then
		-- Clean up old animation
		if self.CarryAnim then
			pcall(function()
				self.CarryAnim:Stop()
				self.CarryAnim:Destroy()
			end)
			self.CarryAnim = nil
		end

		local animObj = Instance.new("Animation")
		animObj.AnimationId = SettingsModule.CarryAnim
		self.CarryAnim = self.CarryTarget.Humanoid:LoadAnimation(animObj)
		self.CarryAnim:Play()
	end
end

function CharacterModule:InitGrip()
	if self.CarryCooldown or self.Knocked then return end

	if self.Gripping then
		self.MyGripAnim:Stop()
		self.LastGrippedPerson = nil
		self.Gripping = false
	else
		local target = self:FindNearestDowned()
		if not target then return end

		local targetData = AllLoadedCharacters[target]
		if not targetData then return end

		if targetData.MyRagdoll then
			targetData.MyRagdoll:Destroy()
		end
		targetData.GettingGripped = true

		local animObj = Instance.new("Animation")
		animObj.AnimationId = SettingsModule.GripTargetAnim
		self.ThereGripAnim = target.Humanoid:LoadAnimation(animObj)

		self.Gripping = true
		self.MyGripAnim:Play()
		self.ThereGripAnim:Play()

		self.Humanoid.AutoRotate = false
		local selfRoot = self.Character:FindFirstChild("HumanoidRootPart")
		local targetRoot = target:FindFirstChild("HumanoidRootPart")

		if selfRoot then
			selfRoot.Anchored = true
		end

		self.LastGrippedPerson = target
		target.Humanoid.AutoRotate = false

		if targetRoot and selfRoot then
			targetRoot.CFrame = selfRoot.CFrame
			targetRoot.Anchored = true
		end

		repeat task.wait() until not self.MyGripAnim.IsPlaying

		if AllLoadedCharacters[target] and targetData then
			targetData.GettingGripped  = false
			targetData.GettingCarried  = false
			self.Gripping              = false
		end

		if self.ThereGripAnim then
			self.ThereGripAnim:Stop()
			self.ThereGripAnim:Destroy()
			self.ThereGripAnim = nil
		end

		local targetRoot = target:FindFirstChild("HumanoidRootPart")
		local selfRoot = self.Character:FindFirstChild("HumanoidRootPart")
		if targetRoot then targetRoot.Anchored = false end
		if selfRoot then selfRoot.Anchored = false end
		self.Humanoid.AutoRotate = true

		if targetData and targetData.Knocked and targetData.MyRagdoll then
			targetData.MyRagdoll:Build()
		end

		self:AddCarryCooldown()
	end
end

function CharacterModule:InitCarrying()
	if self.CarryCooldown or self.Knocked or self.Gripping then return end

	if self.Carrying then
		-- Dropping the player
		for _, w in ipairs(self.CarryWelds) do w:Destroy() end
		self.CarryWelds = {}
		self.Carrying   = false
		self.CarryAnim  = nil

		local data = AllLoadedCharacters[self.CarryTarget]
		if data then
			if data.Knocked then
				if data.MyRagdoll then
					data.MyRagdoll:Build()
				end
				data.GettingCarried = false
				-- FIX: Ensure they stay down if they are still knocked
				data.Humanoid.PlatformStand = true
			else
				data.Humanoid.PlatformStand = false
			end

			data:ResetCharacterPhysics()
		end

		if self.CarryTarget and self.CarryTarget:FindFirstChild("Humanoid") then
			for _, anim in ipairs(self.CarryTarget.Humanoid:GetPlayingAnimationTracks()) do
				pcall(function() anim:Stop() end)
			end
		end

		if self.CarryAnim then
			self.CarryAnim:Stop()
			self.CarryAnim:Destroy()
			self.CarryAnim = nil
		end

		self:AddCarryCooldown()
	else
		-- Picking up the player
		local nearest = self:FindNearestDowned()
		if not nearest then return end

		nearest.HumanoidRootPart.CFrame = self.HumanoidRootPart.CFrame
		self.Carrying = true

		local weld = Instance.new("WeldConstraint")
		weld.Part0  = self.HumanoidRootPart
		weld.Part1  = nearest.HumanoidRootPart
		weld.Parent = self.Character
		table.insert(self.CarryWelds, weld)
		self.CarryTarget = nearest

		local data = AllLoadedCharacters[nearest]
		if data then
			if data.MyRagdoll then
				data.MyRagdoll:Destroy()
			end
			data.GettingCarried = true
		end

		self:CheckClimbNetworkOwner()
		self:CarryAnim(true)
		self:AddCarryCooldown()
	end
end

-- Updated Heartbeat to STRICTLY enforce state
RunService.Heartbeat:Connect(function()
	for _, data in pairs(AllLoadedCharacters) do
		if data.GettingGripped or data.GettingCarried then
			data.KnockedAt = tick()
		end

		-- [FIX] Continuous Enforcement of Knocked State
		-- This prevents other scripts from setting WalkSpeed back to 16
		if data.Knocked then
			-- Ensure they can't move
			if data.Humanoid.WalkSpeed ~= 0 then data.Humanoid.WalkSpeed = 0 end
			if data.Humanoid.JumpPower ~= 0 then data.Humanoid.JumpPower = 0 end

			-- Keep them on the ground (PlatformStand) unless being carried/gripped handling
			-- Note: Ragdolls usually handle PlatformStand, but we enforce it here as a fallback
			if not data.GettingCarried and not data.GettingGripped then
				if not data.Humanoid.PlatformStand then
					data.Humanoid.PlatformStand = true
				end
			end
		end

		if not data.Character:IsDescendantOf(workspace) and data.Carrying then
			data:InitCarrying()
		end

		if data.Carrying then
			data:CheckClimbNetworkOwner()
			-- Ensure carried person is in platform stand
			if data.CarryTarget and data.CarryTarget:FindFirstChild("Humanoid") then
				data.CarryTarget.Humanoid.PlatformStand = true
			end
		end
	end
end)

CarryEvent.OnServerEvent:Connect(function(player)
	local data = AllLoadedCharacters[player.Character]
	if data then
		data:InitCarrying()
	end
end)

GripEvent.OnServerEvent:Connect(function(player)
	local data = AllLoadedCharacters[player.Character]
	if data then
		data:InitGrip()
	end
end)

_G.AllLoadedCharacters = AllLoadedCharacters
return CharacterModule