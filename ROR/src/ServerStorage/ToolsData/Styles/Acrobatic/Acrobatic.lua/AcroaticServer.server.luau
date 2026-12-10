local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CS = game:GetService("CollectionService")
local CombatState = require(RS:WaitForChild("Shared"):WaitForChild("CombatState"))

local Remotes = RS.Remotes
local Modules = RS.Modules

local Hitboxes = RS.Hitboxes
local Sounds = RS.Sounds

local zonePlus = require(Modules.Zone)
local Misc = require(Modules.Misc)

local attackRemote = script.Parent:WaitForChild("Attack")
local Replicate = Remotes.Replicate

-- VARIABLES --
local M1Debounce = {}
local M2Debounce = {}
local Equipped = script.Parent:WaitForChild("Equipped")
local Air = {}
local Combo = {}
local doingCombo = {}
local NextM2ByPlayer = {}

local LastAttackTimeByCharacter = {}
local LastHitTimeByCharacter = {}
local InCombatTimers = {}

local hit = {}
local canHit = {}
local currHitbox = {}
local M1ImmunityTag = "Immunity"
local M2ImmunityTag = "M2Immunity"
local AirImmunityTag = "AirDown"
local AbilityImmunityTag = "AbilityImmunity"

local NextAbilityRByPlayer = {}
local NextAbilityGByPlayer = {}

-- Animation Cache System
local TrackCache = {}
setmetatable(TrackCache, {__mode = "k"})

local function getTrack(animator, animInstance)
	if not animator or not animInstance then return nil end
	if not TrackCache[animator] then
		TrackCache[animator] = {}
	end

	local tracks = TrackCache[animator]
	if not tracks[animInstance] then
		local track = animator:LoadAnimation(animInstance)
		track.Priority = Enum.AnimationPriority.Action
		tracks[animInstance] = track
	end
	return tracks[animInstance]
end

-- Helper: recognize PerfectDodge state for both Players and NPCs
-- Accepted forms on the target model:
-- 1) A child Instance named "PerfectDodge"
-- 2) An attribute PerfectDodge == true
-- 3) A CollectionService tag "PerfectDodge"
local isPerfectDodging = CombatState.isPerfectDodging

local function playSwingSound(character, index, playbackSpeed)
	local soundName = "Swing" .. tostring(index or "")
	local soundTemplate = RS.Sounds:FindFirstChild(soundName) or RS.Sounds:FindFirstChild("Swing")
	if soundTemplate then
		local sfx = soundTemplate:Clone()
		sfx.Parent = character
		if playbackSpeed then
			sfx.PlaybackSpeed = playbackSpeed
		end
		sfx:Play()
		game.Debris:AddItem(sfx, 3)
		return sfx
	end
end

-- InCombat System: Marks a character as in combat and removes the tag after 30 seconds of not being hit
local function markInCombat(targetChar)
	if not targetChar or targetChar.Parent == nil then return end

	-- Set InCombat attribute
	targetChar:SetAttribute("InCombat", true)

	-- Update last hit time
	LastHitTimeByCharacter[targetChar] = time()

	-- Cancel existing timer if any
	if InCombatTimers[targetChar] then
		task.cancel(InCombatTimers[targetChar])
		InCombatTimers[targetChar] = nil
	end

	-- Start new 30-second timer
	InCombatTimers[targetChar] = task.delay(30, function()
		-- Double-check that character still exists and wasn't removed
		if targetChar and targetChar.Parent then
			targetChar:SetAttribute("InCombat", false)
			print("[InCombat] Timer expired, removing InCombat from " .. targetChar.Name)
			-- Clean up tracking tables
			LastHitTimeByCharacter[targetChar] = nil
			InCombatTimers[targetChar] = nil
		else
			print("[InCombat] Character removed, cleaning up timer for " .. (targetChar.Name or "unknown"))
			-- Character was removed, ensure cleanup in tracking tables
			LastHitTimeByCharacter[targetChar] = nil
			InCombatTimers[targetChar] = nil
		end
	end)
	print("[InCombat] Marked " .. targetChar.Name .. " as in combat, timer started")
end

local function onAttack(attacker, Action, isHoldingSpace)

	local attackerIsPlayer = typeof(attacker) == "Instance" and attacker:IsA("Player")
	local Character = attackerIsPlayer and attacker.Character or attacker
	if not Character then return end
	local Humanoid = Character:FindFirstChildOfClass("Humanoid")
	if not Humanoid then return end

	local HRP = Character:FindFirstChild("HumanoidRootPart")
	if not HRP then return end
	local equippedOk = (Equipped.Value == true) or (not attackerIsPlayer)

	-- Initialize character state if nil
	if M1Debounce[Character] == nil then M1Debounce[Character] = false end
	if M2Debounce[Character] == nil then M2Debounce[Character] = false end
	if Air[Character] == nil then Air[Character] = false end
	if Combo[Character] == nil then Combo[Character] = 1 end
	if doingCombo[Character] == nil then doingCombo[Character] = 0 end
	if canHit[Character] == nil then canHit[Character] = true end
	if hit[Character] == nil then hit[Character] = {} end

	-- Pre-fetch status flags used across all action branches
	local Disabled = Character:FindFirstChild("Disabled")
	local abilityBusy = Character:GetAttribute("AbilityBusy") == true

	-- Ensure blocking values exist (server authoritative)
	local isBlocking = attackerIsPlayer and attacker:FindFirstChild("isBlocking") or Character:FindFirstChild("isBlocking")
	if not isBlocking then
		isBlocking = Instance.new("BoolValue")
		isBlocking.Name = "isBlocking"
		isBlocking.Value = false
		isBlocking.Parent = attackerIsPlayer and attacker or Character
	end
	local b2 = attackerIsPlayer and attacker.Character:FindFirstChild("BlockTime") or Character:FindFirstChild("BlockTime")
	if not b2 then
		b2 = Instance.new("BoolValue")
		b2.Name = "BlockTime"
		b2.Value = false
		b2.Parent = attackerIsPlayer and attacker.Character or Character
	end

	local M1Damage = 2
	local M2Damage = 6 
	local M1StunDuration = 1
	local M2StunDuration = 1

	local function applyBlockBreak(targetChar, duration)
		if not targetChar or targetChar.Parent == nil then return end
		local d = duration or 1
		local targetPlayer = Players:FindFirstChild(targetChar.Name)
		local targetBlocking = targetPlayer and targetPlayer:FindFirstChild("isBlocking") or targetChar:FindFirstChild("isBlocking")
		if targetBlocking and targetBlocking:IsA("BoolValue") then
			targetBlocking.Value = false
		end
		local bt = targetChar:FindFirstChild("BlockTime")
		if bt and bt:IsA("BoolValue") then
			bt.Value = false
		end
		local blockBar = targetChar:FindFirstChild("BlockBar")
		if blockBar and blockBar:IsA("ValueBase") then
			blockBar.Value = 0
		end
		Misc.InsertDisabled(targetChar, d)
	end

	local awakenBonus = 0
	if attackerIsPlayer and attacker:GetAttribute("AwakeningActive") then
		awakenBonus = 1
	end
	local gangBonus = 0
	if attackerIsPlayer and attacker:GetAttribute("GangShoutActive") then
		gangBonus = 1
	end
	M1Damage = M1Damage + awakenBonus + gangBonus
	M2Damage = M2Damage + awakenBonus + gangBonus

	-- M2 cooldown (seconds)
	local M2Cooldown = 5
	local ClashWindow = 0.18
	local ClashStun = 0.55
	local ClashKnockback = 28

	local function markAttackWindow(model)
		if not model then return end
		LastAttackTimeByCharacter[model] = time()
	end

	local function isInAttackWindow(model)
		local t0 = LastAttackTimeByCharacter[model]
		if not t0 then return false end
		return (time() - t0) <= ClashWindow
	end

	local function doClash(attackerChar, targetChar)
		if not attackerChar or not targetChar then return end
		local aHRP = attackerChar:FindFirstChild("HumanoidRootPart")
		local tHRP = targetChar:FindFirstChild("HumanoidRootPart")
		if not aHRP or not tHRP then return end

		Misc.InsertDisabled(attackerChar, ClashStun)
		Misc.InsertDisabled(targetChar, ClashStun)
		Replicate:FireAllClients("Combat", "HitFX", aHRP, "Block Hit")
		Replicate:FireAllClients("Combat", "HitFX", tHRP, "Block Hit")
		Replicate:FireAllClients("CamShake", tHRP.Position, 5, 110)

		local dir = (aHRP.Position - tHRP.Position)
		if dir.Magnitude < 0.001 then
			dir = aHRP.CFrame.lookVector
		end
		dir = dir.Unit

		coroutine.wrap(function()
			local BV1 = Instance.new("BodyVelocity")
			BV1.MaxForce, BV1.Velocity = Vector3.new(5e4, 5e2, 5e4), dir * ClashKnockback
			BV1.Parent = aHRP
			game.Debris:AddItem(BV1, 0.12)
			local BV2 = Instance.new("BodyVelocity")
			BV2.MaxForce, BV2.Velocity = Vector3.new(5e4, 5e2, 5e4), (-dir) * ClashKnockback
			BV2.Parent = tHRP
			game.Debris:AddItem(BV2, 0.12)
		end)()
	end

	-- Ground impact VFX helper
	local function triggerGroundImpact(model, magnitude, range)
		if not model or not model:FindFirstChild("HumanoidRootPart") then return end
		local origin = model.HumanoidRootPart.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Blacklist
		params.FilterDescendantsInstances = {Character, model, workspace:FindFirstChild("Debris"), workspace:FindFirstChild("DebrisFolder")}
		local ray = workspace:Raycast(origin, Vector3.new(0, -100, 0), params)
		local impactPos = ray and ray.Position or origin
		Replicate:FireAllClients("Combat", "AirDown", impactPos, model)
		Replicate:FireAllClients("CamShake", impactPos, magnitude or 8, range or 100)
	end

	-- Ability settings (tweak as desired)
	local AbilityRSettings = {
		Damage = 8,
		Stun = 0.5,
		Cooldown = 8,
		Anim = "AbilityR",
		CamShakeMagnitude = 4,
		CamShakeRange = 120,
	}
	local AbilityGSettings = {
		Damage = 12,
		Stun = 0.5,
		Cooldown = 12,
		Anim = "AbilityG",
		CamShakeMagnitude = 5,
		CamShakeRange = 140,
	}

	-- Shared executor for parameterized abilities (R/G)
	local function doAbility(settings, nextTable)
		if time() < (nextTable[attacker] or 0) then return end
		local isKnocked = Character:GetAttribute("Knocked") == true
		if M2Debounce[Character] or isBlocking.Value or (Disabled and not isKnocked) or abilityBusy then return end
		markAttackWindow(Character)
		M2Debounce[Character] = true
		Character:SetAttribute("IsAttacking", true)
		nextTable[attacker] = time() + settings.Cooldown
		-- Mark character as busy to block M1/M2 during ability execution
		Character:SetAttribute("AbilityBusy", true)
		CS:AddTag(Character, AbilityImmunityTag)
		if not Humanoid:FindFirstChild("Animator") then
			local anim = Instance.new("Animator", Humanoid)
			anim.Name = "Animator"
		end
		local abilityAnim = getTrack(Humanoid.Animator, script.Parent.Animations[settings.Anim])
		local hitOccurred = false

		local function createAbilityHitbox()
			local localHit = {}
			local canHeavyHit = true
			coroutine.wrap(function()
				local BV = Instance.new("BodyVelocity")
				BV.MaxForce, BV.Velocity = Vector3.new(5e4, 5e2, 5e4), Vector3.new(0,0,0)
				BV.Parent = HRP
				game.Debris:AddItem(BV, 0.2)
			end)()
			local allowAttackWhileBusy = Character:GetAttribute("AbilityBusy") == true
			local hitboxTemp = Hitboxes.Combat.M1:Clone()
			hitboxTemp.CFrame = HRP.CFrame
			hitboxTemp.Parent = HRP
			local weld = Instance.new("Weld")
			weld.Part0 = HRP
			weld.Part1 = hitboxTemp
			weld.C1 = require(hitboxTemp.weldCF)
			weld.Parent = hitboxTemp
			local hitboxZone = zonePlus.new(hitboxTemp)
			hitboxZone:setAccuracy("Precise")
			for _, part in pairs(hitboxZone:getParts()) do
				if part.Parent ~= Character then
					if part.Parent:FindFirstChild("Humanoid") and not localHit[part.Parent] then
						if isInAttackWindow(part.Parent) then
							doClash(Character, part.Parent)
							break
						end
						-- Check if target is dodging (PerfectDodge) - successful dodge!
						if isPerfectDodging(part.Parent) then
							-- Track successful dodge
							local successfulDodges = part.Parent:GetAttribute("SuccessfulDodges") or 0
							successfulDodges = successfulDodges + 1
							part.Parent:SetAttribute("SuccessfulDodges", successfulDodges)
							part.Parent:SetAttribute("LastDodgeAttacker", Character.Name) -- Track who attacked

							-- If 2 successful dodges, stun the attacker
							if successfulDodges >= 2 then
								part.Parent:SetAttribute("SuccessfulDodges", 0) -- Reset counter
								local attackerModel = workspace:FindFirstChild(part.Parent:GetAttribute("LastDodgeAttacker"))
								if attackerModel and attackerModel:FindFirstChild("Humanoid") then
									Misc.InsertDisabled(attackerModel, 2) -- Stun for 2 seconds
									Replicate:FireAllClients("Combat", "HitFX", attackerModel:FindFirstChild("HumanoidRootPart"), "Basic Hit")
								end
							end
							-- Skip damage, target successfully dodged
							break
						end

						local attackerDisabledNow = Character:FindFirstChild("Disabled")
						if not part.Parent:FindFirstChild("Immune") and not (part.Parent:FindFirstChild("Immunity") and part.Parent.Immunity:IsA("StringValue")) and (not attackerDisabledNow or allowAttackWhileBusy) and not Character:FindFirstChild("Immune") and not part.Parent:FindFirstChild("Ragdoll") and not CS:HasTag(part.Parent, M2ImmunityTag) and not CS:HasTag(part.Parent, AirImmunityTag) and not CS:HasTag(part.Parent, AbilityImmunityTag) and not CS:HasTag(part.Parent, "KnockedImmunity") then
							if canHeavyHit then
								canHeavyHit = false
								CS:AddTag(part.Parent, M2ImmunityTag)
								localHit[part.Parent] = true
								local isTargetPlayer = Players:FindFirstChild(part.Parent.Name)
								local targetBlocking = isTargetPlayer and isTargetPlayer:FindFirstChild("isBlocking") or part.Parent:FindFirstChild("isBlocking")
								local targetBlockingValue = (targetBlocking and targetBlocking:IsA("BoolValue")) and targetBlocking.Value or false
								if not CS:HasTag(part.Parent, "Perfect Block") then
									local facing = HRP.CFrame.lookVector:Dot(part.Parent.HumanoidRootPart.CFrame.lookVector)
									if targetBlockingValue and facing <= -0.5 then
										applyBlockBreak(part.Parent, 1)
										Replicate:FireAllClients("Combat", "HitFX", part.Parent.HumanoidRootPart, "Block Hit")
										coroutine.wrap(function()
											local BV2 = Instance.new("BodyVelocity")
											BV2.MaxForce, BV2.Velocity = Vector3.new(5e4, 5e2, 5e4), Vector3.new(0,0,0)
											BV2.Parent = part.Parent.HumanoidRootPart
											game.Debris:AddItem(BV2, 0.16)
										end)()
									else
										local eHum = part.Parent.Humanoid
										hitOccurred = true
										local abilityDamage = (settings.Damage or 0) + (awakenBonus or 0) + (gangBonus or 0)
										eHum:TakeDamage(abilityDamage)
										-- Mark target as in combat
										markInCombat(part.Parent)
										print("[TEST] ", attacker.Name, "dealt", abilityDamage, settings.Anim .. " damage to", part.Parent.Name, "(AwakenBonus=", awakenBonus, ")")
										Replicate:FireAllClients("Combat", "HitFX", part.Parent.HumanoidRootPart, "Basic Hit", 5)
										if attackerIsPlayer then
											Replicate:FireClient(attacker, "CamShake", HRP.Position, settings.CamShakeMagnitude, settings.CamShakeRange)
										end
										coroutine.wrap(function()
											local BV3 = Instance.new("BodyVelocity")
											BV3.MaxForce, BV3.Velocity = Vector3.new(5e4, 5e2, 5e4), Character.HumanoidRootPart.CFrame.lookVector * 40
											BV3.Parent = eHum.Parent.HumanoidRootPart
											game.Debris:AddItem(BV3, 0.15)
										end)()
										-- ONLY apply ragdoll if target is NOT already knocked
										if not part.Parent:GetAttribute("Knocked") then
											Misc.Ragdoll(part.Parent, settings.Stun + 0.5)
										end
										-- Trigger ground impact on knockback
										do
											local mag, range = 10, 140
											if settings.Anim == "AbilityG" then
												mag, range = 12, 160
											end
											triggerGroundImpact(eHum.Parent, mag, range)
										end
									end
									task.delay(0.25, function()
										canHeavyHit = true
										CS:RemoveTag(part.Parent, M2ImmunityTag)
									end)
								end
							end
						end
					end
				end
			end
			game.Debris:AddItem(hitboxTemp, .3)
		end

		playSwingSound(Character, 5, 0.85)
		abilityAnim:Play(0.05, 0.8, 0.9)
		abilityAnim:GetMarkerReachedSignal("Hit"):Connect(function()
			-- First resolve hits, then if AbilityG whiffs, spawn debris at player's feet
			createAbilityHitbox()
			if settings.Anim == "AbilityG" and not hitOccurred then
				triggerGroundImpact(Character, 12, 160)
			end
		end)
		abilityAnim:GetMarkerReachedSignal("End"):Connect(function()
			M2Debounce[Character] = false
			Character:SetAttribute("AbilityBusy", false)
			Character:SetAttribute("IsAttacking", false)
			if CS:HasTag(Character, AbilityImmunityTag) then
				CS:RemoveTag(Character, AbilityImmunityTag)
			end
		end)
		-- safety in case End marker doesn't fire
		local fallbackDelay = (abilityAnim.Length > 0 and (abilityAnim.Length + 0.2) or 2)
		task.delay(fallbackDelay, function()
			M2Debounce[Character] = false
			Character:SetAttribute("AbilityBusy", false)
			Character:SetAttribute("IsAttacking", false)
			if CS:HasTag(Character, AbilityImmunityTag) then
				CS:RemoveTag(Character, AbilityImmunityTag)
			end
		end)
	end

	if Action == "AbilityR" and Humanoid.Health > 0 and equippedOk then
		doAbility(AbilityRSettings, NextAbilityRByPlayer)
	elseif Action == "AbilityG" and Humanoid.Health > 0 and equippedOk then
		doAbility(AbilityGSettings, NextAbilityGByPlayer)
	elseif Action == "Attack" and Humanoid.Health > 0 and equippedOk then
		local isKnocked = Character:GetAttribute("Knocked") == true
		if not M1Debounce[Character] and not isBlocking.Value and (not Disabled or isKnocked) and not abilityBusy then
			markAttackWindow(Character)
			M1Debounce[Character] = true
			Character:SetAttribute("IsAttacking", true)
			Character:SetAttribute("M1Attacking", true)
			if not Humanoid:FindFirstChild("Animator") then
				local anim = Instance.new("Animator",Humanoid)
				anim.Name = "Animator"
			end
			local Animations = {
				[1] = getTrack(Humanoid.Animator, script.Parent.Animations.Punch1),
				[2] = getTrack(Humanoid.Animator, script.Parent.Animations.Punch2),
				[3] = getTrack(Humanoid.Animator, script.Parent.Animations.Punch3),
				[4] = getTrack(Humanoid.Animator, script.Parent.Animations.Punch4),
				[5] = getTrack(Humanoid.Animator, script.Parent.Animations.Punch5),
			}

			local function createHitbox()
				local foundHumanoid = false
				coroutine.wrap(function()
					local Direction = 0
					local Length = 0.15
					local DashSpeed = 0

					local BV = Instance.new("BodyVelocity")
					BV.MaxForce, BV.Velocity = Vector3.new(5e4, 5e2, 5e4), HRP.CFrame.lookVector * 5
					BV.Parent = HRP
					game.Debris:AddItem(BV, Length)
				end)()

				local hitboxTemp = Hitboxes.Combat.M1:Clone()
				hitboxTemp.CFrame = HRP.CFrame
				hitboxTemp.Parent = HRP

				local weld = Instance.new("Weld")
				weld.Part0 = HRP
				weld.Part1 = hitboxTemp
				weld.C1 = require(hitboxTemp.weldCF)
				weld.Parent = hitboxTemp

				local hitboxZone = zonePlus.new(hitboxTemp)
				hitboxZone:setAccuracy("Precise")

				for i, v in pairs(hitboxZone:getParts()) do
					if v.Parent ~= Character then
						if v.Parent:FindFirstChild("Humanoid") and not hit[Character][v.Parent.Name] then
							foundHumanoid = true
							if isInAttackWindow(v.Parent) then
								doClash(Character, v.Parent)
								break
							end
							-- Check if target is dodging (PerfectDodge) - successful dodge!
							if isPerfectDodging(v.Parent) then
								-- Track successful dodge
								local successfulDodges = v.Parent:GetAttribute("SuccessfulDodges") or 0
								successfulDodges = successfulDodges + 1
								v.Parent:SetAttribute("SuccessfulDodges", successfulDodges)
								v.Parent:SetAttribute("LastDodgeAttacker", Character.Name) -- Track who attacked

								-- If 2 successful dodges, stun the attacker
								if successfulDodges >= 2 then
									v.Parent:SetAttribute("SuccessfulDodges", 0) -- Reset counter
									local attackerModel = workspace:FindFirstChild(v.Parent:GetAttribute("LastDodgeAttacker"))
									if attackerModel and attackerModel:FindFirstChild("Humanoid") then
										Misc.InsertDisabled(attackerModel, 2) -- Stun for 2 seconds
										Replicate:FireAllClients("Combat", "HitFX", attackerModel:FindFirstChild("HumanoidRootPart"), "Basic Hit")
									end
								end
								-- Skip damage, target successfully dodged
								break
							end

							if not v.Parent:FindFirstChild("Immune") and not (v.Parent:FindFirstChild("Immunity") and v.Parent.Immunity:IsA("StringValue")) and not Character:FindFirstChild("Disabled") and not Character:FindFirstChild("Immune") and not v.Parent:FindFirstChild("Ragdoll") and not CS:HasTag(v.Parent, M1ImmunityTag) and not CS:HasTag(v.Parent, AirImmunityTag) and not CS:HasTag(v.Parent, AbilityImmunityTag) and not CS:HasTag(v.Parent, "KnockedImmunity") then
								if canHit[Character] then
									canHit[Character] = false
									CS:AddTag(v.Parent, M1ImmunityTag)
									table.insert(hit[Character], v.Parent.Name)
									local isPlayer = Players:FindFirstChild(v.Parent.Name)
									local isBlocking
									spawn(function()
										if v.Parent:FindFirstChild("IsAttacking") then 
											v.Parent.IsAttacking.Value = true
											wait(1)
											v.Parent.IsAttacking.Value = false
										end

									end)

									if isPlayer then
										isBlocking = isPlayer:FindFirstChild("isBlocking")
									else
										isBlocking = v.Parent:FindFirstChild("isBlocking")
										local targetVal = v.Parent:FindFirstChild("Target")
										if targetVal and targetVal:IsA("ObjectValue") then
											targetVal.Value = attackerIsPlayer and attacker.Character or Character
										elseif targetVal and targetVal:IsA("StringValue") then
											targetVal.Value = attacker.Name
										end
										local idleVal = v.Parent:FindFirstChild("Idle")
										if idleVal and idleVal:IsA("BoolValue") then
											idleVal.Value = false
										end
									end
									local isBlockingValue = (isBlocking and isBlocking:IsA("BoolValue")) and isBlocking.Value or false

									if not CS:HasTag(v.Parent, "Perfect Block") then
										if isBlockingValue and HRP.CFrame.lookVector:Dot(v.Parent.HumanoidRootPart.CFrame.lookVector) < 0.7 then
											if doingCombo[Character] == 5 then
												applyBlockBreak(v.Parent, 1)
												Replicate:FireAllClients("Combat", "HitFX", v.Parent.HumanoidRootPart, "Block Hit")
											else
												local blockBar = v.Parent:FindFirstChild("BlockBar")
												if blockBar then
													Replicate:FireAllClients("Combat", "HitFX", v.Parent.HumanoidRootPart, "Block Hit")
													blockBar.Value -= M1Damage

													coroutine.wrap(function()
														local BV = Instance.new("BodyVelocity")
														BV.MaxForce, BV.Velocity = Vector3.new(5e4, 5e2, 5e4), Vector3.new(0,0,0)
														BV.Parent = v.Parent.HumanoidRootPart
														game.Debris:AddItem(BV, 0.16)
													end)()
												end
											end

										else

											local eHum = v.Parent.Humanoid

											eHum:TakeDamage(M1Damage)
											-- Mark target as in combat
											markInCombat(v.Parent)
											print("[TEST] ", attacker.Name, "dealt", M1Damage, "M1 damage to", v.Parent.Name, "(AwakenBonus=", awakenBonus, ")")

											Replicate:FireAllClients("Combat", "HitFX", v.Parent.HumanoidRootPart, "Basic Hit", doingCombo[Character])
											if attackerIsPlayer then
												Replicate:FireClient(attacker, "CamShake", HRP.Position, 3, 100)
											end

											if isPlayer then
												Replicate:FireClient(isPlayer, "CamShake", v.Parent.HumanoidRootPart.Position, 3, 100)
											else
												local killers = v.Parent:FindFirstChild("Killers")
												if killers then
													local pVal = killers:FindFirstChild(attacker.Name)
													if pVal then
														pVal.Value += M1Damage
													else
														pVal = Instance.new("NumberValue")
														pVal.Name =  attacker.Name
														pVal.Value = M1Damage
														pVal.Parent = killers
													end
												else
													killers = Instance.new("Folder")
													killers.Name = "Killers"
													killers.Parent = v.Parent

													local pVal = Instance.new("NumberValue")
													pVal.Name =  attacker.Name
													pVal.Value = M1Damage
													pVal.Parent = killers
												end
											end

											local reactionAnimObj = nil
											local hr1 = script.Parent.Animations:FindFirstChild("HitReaction1")
											local hr2 = script.Parent.Animations:FindFirstChild("HitReaction2")
											if hr1 and (doingCombo[Character] == 1 or doingCombo[Character] == 3 or doingCombo[Character] == 5) then
												reactionAnimObj = hr1
											elseif hr2 and (doingCombo[Character] == 2 or doingCombo[Character] == 4) then
												reactionAnimObj = hr2
											end

											if reactionAnimObj then
												local targetAnimator = eHum:FindFirstChildOfClass("Animator")
												if not targetAnimator then
													targetAnimator = Instance.new("Animator", eHum)
												end
												local track = getTrack(targetAnimator, reactionAnimObj)
												if track then
													track:Play(0.1, 1, 1)
												end
											end

											if doingCombo[Character] < 4 then
												coroutine.wrap(function()
													local BV = Instance.new("BodyVelocity")
													BV.MaxForce, BV.Velocity = Vector3.new(5e4, 5e2, 5e4), Vector3.new(0,0,0)
													BV.Parent = eHum.Parent.HumanoidRootPart
													game.Debris:AddItem(BV, 0.1)
												end)()

												Misc.InsertDisabled(v.Parent, M1StunDuration)

											elseif doingCombo[Character] == 4 then
												coroutine.wrap(function()
													local BV = Instance.new("BodyVelocity")
													BV.MaxForce, BV.Velocity = Vector3.new(5e4, 5e2, 5e4), Character.HumanoidRootPart.CFrame.lookVector * 10
													BV.Parent = eHum.Parent.HumanoidRootPart
													game.Debris:AddItem(BV, 0.1)
												end)()

												Misc.InsertDisabled(v.Parent, M1StunDuration)
											elseif doingCombo[Character] == 5 then
												-- ONLY apply ragdoll if target is NOT already knocked
												if not v.Parent:GetAttribute("Knocked") then
													Misc.Ragdoll(v.Parent, M1StunDuration + 0.5)
												end
												coroutine.wrap(function()
													local BV = Instance.new("BodyVelocity")
													BV.MaxForce, BV.Velocity = Vector3.new(5e4, 5e2, 5e4), Character.HumanoidRootPart.CFrame.lookVector * 40
													BV.Parent = eHum.Parent.HumanoidRootPart
													game.Debris:AddItem(BV, 0.15)
												end)()

												CS:AddTag(v.Parent, AirImmunityTag)
												triggerGroundImpact(v.Parent)

												task.delay(2.3, function()
													CS:RemoveTag(v.Parent, AirImmunityTag)
												end)
											end
										end
									else

									end

									task.delay(0.2, function()
										canHit[Character] = true
										CS:RemoveTag(v.Parent, M1ImmunityTag)
									end)
								end

							end
						end
					end
				end
				game.Debris:AddItem(hitboxTemp, .3)

				return foundHumanoid
			end
			if Combo[Character] == 1 then
				Combo[Character] = 2
				doingCombo[Character] = 1
				local currentTrack = Animations[doingCombo[Character]]
				local swingFoundTarget = false
				currentTrack:Play(.05, 0.8, 1.4)

				playSwingSound(Character, 1)
				currentTrack:GetMarkerReachedSignal("Hit"):Connect(function()
					hit[Character] = {}
					if createHitbox() then
						swingFoundTarget = true
					end
				end)

				currentTrack:GetMarkerReachedSignal("DBReset"):Connect(function()
					M1Debounce[Character] = false
					Character:SetAttribute("IsAttacking", false)
					Character:SetAttribute("M1Attacking", false)
				end)


				task.delay(1.5, function()
					if Combo[Character] == 2 then
						Combo[Character] = 1
						doingCombo[Character] = 0
					end
				end)
			elseif Combo[Character] == 2 then
				Combo[Character] = 3
				playSwingSound(Character, 2)
				doingCombo[Character] = 2
				local currentTrack = Animations[doingCombo[Character]]
				local swingFoundTarget = false
				currentTrack:Play(.05, 0.8, 1.4)

				currentTrack:GetMarkerReachedSignal("Hit"):Connect(function()
					hit[Character] = {}
					if createHitbox() then
						swingFoundTarget = true
					end
				end)

				currentTrack:GetMarkerReachedSignal("DBReset"):Connect(function()
					M1Debounce[Character] = false
					Character:SetAttribute("IsAttacking", false)
					Character:SetAttribute("M1Attacking", false)
				end)


				task.delay(1.5, function()
					if Combo[Character] == 3 then
						Combo[Character] = 1
						doingCombo[Character] = 0
					end
				end)
			elseif Combo[Character] == 3 then
				playSwingSound(Character, 3)
				Combo[Character] = 4
				doingCombo[Character] = 3
				local currentTrack = Animations[doingCombo[Character]]
				local swingFoundTarget = false
				currentTrack:Play(.05, 0.8, 1.4)

				currentTrack:GetMarkerReachedSignal("Hit"):Connect(function()
					hit[Character] = {}
					if createHitbox() then
						swingFoundTarget = true
					end
				end)

				currentTrack:GetMarkerReachedSignal("DBReset"):Connect(function()
					M1Debounce[Character] = false
					Character:SetAttribute("IsAttacking", false)
					Character:SetAttribute("M1Attacking", false)
				end)


				task.delay(1.5, function()
					if Combo[Character] == 4 then
						Combo[Character] = 1
						doingCombo[Character] = 0
					end
				end)
			elseif Combo[Character] == 4 then
				Combo[Character] = 5
				doingCombo[Character] = 4
				playSwingSound(Character, 4)
				if not isHoldingSpace then
					local currentTrack = Animations[doingCombo[Character]]
					local swingFoundTarget = false
					currentTrack:Play(.05, 0.8, 1.4)

					currentTrack:GetMarkerReachedSignal("Hit"):Connect(function()
						hit[Character] = {}
						if createHitbox() then
							swingFoundTarget = true
						end
					end)

					currentTrack:GetMarkerReachedSignal("DBReset"):Connect(function()
						M1Debounce[Character] = false
						Character:SetAttribute("IsAttacking", false)
					end)
				else
					local currentTrack = Animations[doingCombo[Character]]
					local swingFoundTarget = false
					currentTrack:Play(.05, 0.8, 1)

					currentTrack:GetMarkerReachedSignal("Hit"):Connect(function()
						hit[Character] = {}
						if createHitbox() then
							swingFoundTarget = true
						end
					end)

					currentTrack:GetMarkerReachedSignal("DBReset"):Connect(function()
						task.delay(0.25, function()
							M1Debounce[Character] = false
							Character:SetAttribute("IsAttacking", false)
						end)
					end)
				end


				task.delay(1.5, function()
					if Combo[Character] == 5 then
						Combo[Character] = 1
						doingCombo[Character] = 0
					end
				end)
			elseif Combo[Character] == 5 then
				Combo[Character] = 1
				doingCombo[Character] = 5
				playSwingSound(Character, 5)
				if not Air[Character] then
					Animations[doingCombo[Character]]:Play(.05, 0.8, 1.4)

					Animations[doingCombo[Character]]:GetMarkerReachedSignal("Hit"):Connect(function()
						hit[Character] = {}
						createHitbox()

					end)

					Animations[doingCombo[Character]]:GetMarkerReachedSignal("End"):Connect(function()
						task.delay(1.5, function()
							Combo[Character] = 1
							doingCombo[Character] = 0
							M1Debounce[Character] = false
							Character:SetAttribute("IsAttacking", false)
							Character:SetAttribute("M1Attacking", false)
						end)
					end)


				else

					Animations[doingCombo[Character]]:Play(.05, 0.8, 1.4)

					Animations[doingCombo[Character]]:GetMarkerReachedSignal("Hit"):Connect(function()
						hit[Character] = {}
						createHitbox()

					end)

					Animations[doingCombo[Character]]:GetMarkerReachedSignal("End"):Connect(function()
						task.delay(1.5, function()
							Combo[Character] = 1
							doingCombo[Character] = 0
							M1Debounce[Character] = false
							Character:SetAttribute("IsAttacking", false)
							Character:SetAttribute("M1Attacking", false)
						end)
					end)


				end
			end
		end

	elseif Action == "M2" and Humanoid.Health > 0 and equippedOk then
		-- FIX: use per-character debounce and cooldown
		local isKnocked = Character:GetAttribute("Knocked") == true
		if not M2Debounce[Character] and not isBlocking.Value and (not Disabled or isKnocked) and not abilityBusy then
			if time() < (NextM2ByPlayer[attacker] or 0) then return end
			markAttackWindow(Character)
			M2Debounce[Character] = true
			Character:SetAttribute("IsAttacking", true)
			NextM2ByPlayer[attacker] = time() + M2Cooldown
			if not Humanoid:FindFirstChild("Animator") then
				local anim = Instance.new("Animator",Humanoid)
				anim.Name = "Animator"
			end
			-- Use provided heavy animation asset
			local HeavyAnimation = Humanoid.Animator:LoadAnimation(script.Parent.Animations["M2"])

			local function createM2Hitbox()
				local localHit = {}
				local canHeavyHit = true
				coroutine.wrap(function()
					local Direction = 0
					local Length = 0.2
					local DashSpeed = 0
					local BV = Instance.new("BodyVelocity")
					BV.MaxForce, BV.Velocity = Vector3.new(5e4, 5e2, 5e4), Vector3.new(0,0,0)
					BV.Parent = HRP
					game.Debris:AddItem(BV, Length)
				end)()
				local hitboxTemp = Hitboxes.Combat.M1:Clone()
				hitboxTemp.CFrame = HRP.CFrame
				hitboxTemp.Parent = HRP
				local weld = Instance.new("Weld")
				weld.Part0 = HRP
				weld.Part1 = hitboxTemp
				weld.C1 = require(hitboxTemp.weldCF)
				weld.Parent = hitboxTemp
				local hitboxZone = zonePlus.new(hitboxTemp)
				hitboxZone:setAccuracy("Precise")
				for _, part in pairs(hitboxZone:getParts()) do
					if part.Parent ~= Character then
						if part.Parent:FindFirstChild("Humanoid") and not localHit[part.Parent] then
							if isInAttackWindow(part.Parent) then
								doClash(Character, part.Parent)
								break
							end
							-- Check if target is dodging (PerfectDodge) - successful dodge!
							if isPerfectDodging(part.Parent) then
								-- Track successful dodge
								local successfulDodges = part.Parent:GetAttribute("SuccessfulDodges") or 0
								successfulDodges = successfulDodges + 1
								part.Parent:SetAttribute("SuccessfulDodges", successfulDodges)
								part.Parent:SetAttribute("LastDodgeAttacker", Character.Name) -- Track who attacked

								-- If 2 successful dodges, stun the attacker
								if successfulDodges >= 2 then
									part.Parent:SetAttribute("SuccessfulDodges", 0) -- Reset counter
									local attackerModel = workspace:FindFirstChild(part.Parent:GetAttribute("LastDodgeAttacker"))
									if attackerModel and attackerModel:FindFirstChild("Humanoid") then
										Misc.InsertDisabled(attackerModel, 2) -- Stun for 2 seconds
										Replicate:FireAllClients("Combat", "HitFX", attackerModel:FindFirstChild("HumanoidRootPart"), "Basic Hit")
									end
								end
								-- Skip damage, target successfully dodged
								break
							end

							if not part.Parent:FindFirstChild("Immune") and not (part.Parent:FindFirstChild("Immunity") and part.Parent.Immunity:IsA("StringValue")) and not Character:FindFirstChild("Disabled") and not Character:FindFirstChild("Immune") and not part.Parent:FindFirstChild("Ragdoll") and not CS:HasTag(part.Parent, M2ImmunityTag) and not CS:HasTag(part.Parent, AirImmunityTag) and not CS:HasTag(part.Parent, "KnockedImmunity") then
								if canHeavyHit then
									canHeavyHit = false
									CS:AddTag(part.Parent, M2ImmunityTag)
									localHit[part.Parent] = true
									local isPlayer = Players:FindFirstChild(part.Parent.Name)
									local targetBlocking = isPlayer and isPlayer:FindFirstChild("isBlocking") or part.Parent:FindFirstChild("isBlocking")
									local targetBlockingValue = (targetBlocking and targetBlocking:IsA("BoolValue")) and targetBlocking.Value or false
									if not CS:HasTag(part.Parent, "Perfect Block") then
										-- stricter facing requirement for blocking heavy attacks
										local facing = HRP.CFrame.lookVector:Dot(part.Parent.HumanoidRootPart.CFrame.lookVector)
										if targetBlockingValue and facing <= -0.5 then
											applyBlockBreak(part.Parent, 1)
											Replicate:FireAllClients("Combat", "HitFX", part.Parent.HumanoidRootPart, "Block Hit")
											coroutine.wrap(function()
												local BV2 = Instance.new("BodyVelocity")
												BV2.MaxForce, BV2.Velocity = Vector3.new(5e4, 5e2, 5e4), Vector3.new(0,0,0)
												BV2.Parent = part.Parent.HumanoidRootPart
												game.Debris:AddItem(BV2, 0.16)
											end)()
										else
											local eHum = part.Parent.Humanoid
											eHum:TakeDamage(M2Damage)
											-- Mark target as in combat
											markInCombat(part.Parent)
											print("[TEST] ", attacker.Name, "dealt", M2Damage, "M2 damage to", part.Parent.Name, "(AwakenBonus=", awakenBonus, ")")
											Replicate:FireAllClients("Combat", "HitFX", part.Parent.HumanoidRootPart, "Basic Hit", 5)
											if attackerIsPlayer then
												Replicate:FireClient(attacker, "CamShake", HRP.Position, 4, 120)
											end
											coroutine.wrap(function()
												local BV3 = Instance.new("BodyVelocity")
												BV3.MaxForce, BV3.Velocity = Vector3.new(5e4, 5e2, 5e4), Character.HumanoidRootPart.CFrame.lookVector * 40
												BV3.Parent = eHum.Parent.HumanoidRootPart
												game.Debris:AddItem(BV3, 0.15)
											end)()
											-- ONLY apply ragdoll if target is NOT already knocked
											if not part.Parent:GetAttribute("Knocked") then
												Misc.Ragdoll(part.Parent, M1StunDuration + 0.5)
											end
											triggerGroundImpact(eHum.Parent)
										end
										task.delay(0.25, function()
											canHeavyHit = true
											CS:RemoveTag(part.Parent, M2ImmunityTag)
										end)
									end
								end
							end
						end
					end
				end
				game.Debris:AddItem(hitboxTemp, .3)
			end
			playSwingSound(Character, 5, 0.9)
			HeavyAnimation:Play(0.05, 0.8, 0.9)
			HeavyAnimation:GetMarkerReachedSignal("Hit"):Connect(function()
				createM2Hitbox()
			end)
			HeavyAnimation:GetMarkerReachedSignal("End"):Connect(function()
				M2Debounce[Character] = false
				Character:SetAttribute("IsAttacking", false)
			end)
			-- Safety reset in case End marker doesn't fire
			task.delay((HeavyAnimation.Length > 0 and HeavyAnimation.Length + 0.2) or 1.6, function()
				M2Debounce[Character] = false
				Character:SetAttribute("IsAttacking", false)
			end)

		end

	elseif Action == "Equip" and Humanoid.Health > 0 then
		Equipped.Value = true
	elseif Action == "Unequip" then
		Equipped.Value = false

		-- Server-side Block handling (authoritative)
	elseif Action == "Block" and Humanoid.Health > 0 and equippedOk then
		local isKnocked = Character:GetAttribute("Knocked") == true
		if (Disabled and not isKnocked) or abilityBusy or (Character:FindFirstChild("Ragdoll") and not isKnocked) then return end
		b2.Value = true
		isBlocking.Value = true
		Replicate:FireAllClients("Combat", "HitFX", HRP, "Block Start")

	elseif Action == "Unblock" then
		isBlocking.Value = false
		b2.Value = false
		Replicate:FireAllClients("Combat", "HitFX", HRP, "Block End")
	end

end

attackRemote.OnServerEvent:Connect(onAttack)

do
	local npcCmd = script.Parent:FindFirstChild("NPCCommand")
	if not npcCmd then
		npcCmd = Instance.new("BindableEvent")
		npcCmd.Name = "NPCCommand"
		npcCmd.Parent = script.Parent
	end
	npcCmd.Event:Connect(function(npcModel, action, holdingSpace)
		onAttack(npcModel, action, holdingSpace)
	end)
end

-- Monitor character removal from workspace
local function onCharacterRemoving(character)
	-- Clean up InCombat attributes and timers when character is removed
	character:SetAttribute("InCombat", false)
	-- Cancel any active InCombat timer for this character
	if InCombatTimers[character] then
		task.cancel(InCombatTimers[character])
		InCombatTimers[character] = nil
	end
	-- Remove from tracking table
	LastHitTimeByCharacter[character] = nil
	print("[InCombat] Character " .. (character.Name or "unknown") .. " removed, cleaned up InCombat timer")
end

-- Connect to all current characters
for _, player in pairs(Players:GetPlayers()) do
	if player.Character then
		-- Clear any previous tracking for this character if it exists
		LastHitTimeByCharacter[player.Character] = nil
		if InCombatTimers[player.Character] then
			task.cancel(InCombatTimers[player.Character])
			InCombatTimers[player.Character] = nil
		end
		-- Set InCombat to false to ensure clean state
		player.Character:SetAttribute("InCombat", false)
		player.Character.AncestryChanged:Connect(function(child, parent)
			if not child.Parent then
				onCharacterRemoving(child)
			end
		end)
	end

	player.CharacterAdded:Connect(function(character)
		-- When character respawns, make sure it doesn't have InCombat attribute
		character:SetAttribute("InCombat", false)
		-- Clear any previous tracking for this character if it exists
		LastHitTimeByCharacter[character] = nil
		if InCombatTimers[character] then
			task.cancel(InCombatTimers[character])
			InCombatTimers[character] = nil
		end
		-- Connect to new character's AncestryChanged
		character.AncestryChanged:Connect(function(child, parent)
			if not child.Parent then
				onCharacterRemoving(child)
			end
		end)
	end)
end

-- Connect to new players joining
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		-- When character spawns, make sure it doesn't have InCombat attribute
		character:SetAttribute("InCombat", false)
		-- Clear any previous tracking for this character if it exists
		LastHitTimeByCharacter[character] = nil
		if InCombatTimers[character] then
			task.cancel(InCombatTimers[character])
			InCombatTimers[character] = nil
		end
		-- Connect to character's AncestryChanged
		character.AncestryChanged:Connect(function(child, parent)
			if not child.Parent then
				onCharacterRemoving(child)
			end
		end)
	end)

	-- Check if player already has a character
	if player.Character then
		player.Character:SetAttribute("InCombat", false)
		-- Clear any previous tracking for this character if it exists
		LastHitTimeByCharacter[player.Character] = nil
		if InCombatTimers[player.Character] then
			task.cancel(InCombatTimers[player.Character])
			InCombatTimers[player.Character] = nil
		end
		player.Character.AncestryChanged:Connect(function(child, parent)
			if not child.Parent then
				onCharacterRemoving(child)
			end
		end)
	end
end)