
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CS = game:GetService("CollectionService")


local Remotes = RS.Remotes
local Modules = RS.Modules

local Hitboxes = RS.Hitboxes
-- local Sounds = RS.Sounds


local zonePlus = require(Modules.Zone)
local Misc = require(Modules.Misc)


local attackRemote = script.Parent:WaitForChild("Attack")
local Replicate = Remotes.Replicate

-- VARIABLES --
local AbilityDebounce = false
local Equipped = script.Parent:WaitForChild("Equipped")
local M2ImmunityTag = "M2Immunity"
local AirImmunityTag = "AirDown"

local NextAbilityByPlayer = {}


local function onAttack(Player, Action)

	local Character = Player.Character
	local Humanoid = Character.Humanoid

	local HRP = Character.HumanoidRootPart

	-- Pre-fetch status flags used across all action branches
	local Disabled = Character:FindFirstChild("Disabled")
	local abilityBusy = Character:GetAttribute("AbilityBusy") == true

	local isBlocking = Player:WaitForChild("isBlocking")
	local b2 = Player.Character:WaitForChild("BlockTime")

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
	local AbilitySettings = {
		Damage = 10,
		Stun = 0,
		Cooldown = 8,
		Anim = "JawBreaker",
		CamShakeMagnitude = 4,
		CamShakeRange = 120,
	}

	-- Single ability executor
	local function doAbility(settings, nextTable)
		if time() < (nextTable[Player] or 0) then return end
		if AbilityDebounce or isBlocking.Value or Disabled or abilityBusy then return end
		-- Check if player is stunned
		if CS:HasTag(Character, "Stunned") or Player:GetAttribute("Stunned") == true then return end
		AbilityDebounce = true
		nextTable[Player] = time() + settings.Cooldown
		Character:SetAttribute("AbilityBusy", true)
		if not Humanoid:FindFirstChild("Animator") then
			local anim = Instance.new("Animator", Humanoid)
			anim.Name = "Animator"
		end
		local abilityAnim = Humanoid.Animator:LoadAnimation(script.Parent.Animations[settings.Anim])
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
			local function hasImmunityStringValue(model)
				local v = model and model:FindFirstChild("Immunity")
				return (v ~= nil and v:IsA("StringValue"))
			end
			local hitboxZone = zonePlus.new(hitboxTemp)
			hitboxZone:setAccuracy("Precise")
			for _, part in pairs(hitboxZone:getParts()) do
				if part.Parent ~= Character then
					if part.Parent:FindFirstChild("Humanoid") and not localHit[part.Parent] then
						local attackerDisabledNow = Character:FindFirstChild("Disabled")
						if not hasImmunityStringValue(part.Parent) and not part.Parent:FindFirstChild("Immune") and (not attackerDisabledNow or allowAttackWhileBusy) and not Character:FindFirstChild("Immune") and not part.Parent:FindFirstChild("Ragdoll") and not CS:HasTag(part.Parent, M2ImmunityTag) and not CS:HasTag(part.Parent, AirImmunityTag) then
							if canHeavyHit then
								canHeavyHit = false
								CS:AddTag(part.Parent, M2ImmunityTag)
								localHit[part.Parent] = true
								local isTargetPlayer = Players:FindFirstChild(part.Parent.Name)
								local targetBlocking = isTargetPlayer and isTargetPlayer.isBlocking or part.Parent.isBlocking
								if not CS:HasTag(part.Parent, "Perfect Block") then
									local facing = HRP.CFrame.lookVector:Dot(part.Parent.HumanoidRootPart.CFrame.lookVector)
									if targetBlocking.Value and facing <= -0.5 then
										local blockBar = part.Parent:FindFirstChild("BlockBar")
										Replicate:FireAllClients("Combat", "HitFX", part.Parent.HumanoidRootPart, "Block Hit")
										if blockBar then
											blockBar.Value -= (settings.Damage * 1.2)
										end
										coroutine.wrap(function()
											local BV2 = Instance.new("BodyVelocity")
											BV2.MaxForce, BV2.Velocity = Vector3.new(5e4, 5e2, 5e4), Vector3.new(0,0,0)
											BV2.Parent = part.Parent.HumanoidRootPart
											game.Debris:AddItem(BV2, 0.16)
										end)()
									else
										local eHum = part.Parent.Humanoid
										hitOccurred = true
										eHum:TakeDamage(settings.Damage)
										Replicate:FireAllClients("Combat", "HitFX", part.Parent.HumanoidRootPart, "Basic Hit")
										Replicate:FireClient(Player, "CamShake", HRP.Position, settings.CamShakeMagnitude, settings.CamShakeRange)
										coroutine.wrap(function()
											local BV3 = Instance.new("BodyVelocity")
											BV3.MaxForce, BV3.Velocity = Vector3.new(5e4, 5e2, 5e4), Character.HumanoidRootPart.CFrame.lookVector * 40
											BV3.Parent = eHum.Parent.HumanoidRootPart
											game.Debris:AddItem(BV3, 0.15)
										end)()
										Misc.Ragdoll(part.Parent, settings.Stun + 0.5)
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

		local sfx = RS.Sounds.Swing:Clone()
		sfx.Parent = Character
		sfx.PlaybackSpeed = 0.85
		sfx:Play()
		game.Debris:AddItem(sfx,3)
		abilityAnim:Play(0.05, 0.8, 0.9)
		abilityAnim:GetMarkerReachedSignal("Hit"):Connect(function()
			createAbilityHitbox()
		end)
		abilityAnim:GetMarkerReachedSignal("End"):Connect(function()
			AbilityDebounce = false
			Character:SetAttribute("AbilityBusy", false)
		end)
		-- safety in case End marker doesn't fire
		local fallbackDelay = (abilityAnim.Length > 0 and (abilityAnim.Length + 0.2) or 2)
		task.delay(fallbackDelay, function()
			AbilityDebounce = false
			Character:SetAttribute("AbilityBusy", false)
		end)
	end

	if Action == "Ability" and Humanoid.Health > 0 and not Disabled then
		doAbility(AbilitySettings, NextAbilityByPlayer)
	elseif Action == "Equip" and Humanoid.Health > 0 then
		Equipped.Value = true
	elseif Action == "Unequip" then
		Equipped.Value = false
	elseif Action == "Block" and Humanoid.Health > 0 then
		if not Disabled and Equipped.Value == true then
			b2.Value = true
			isBlocking.Value = true
		end
	elseif Action == "Unblock" then
		isBlocking.Value = false
		b2.Value = false
	end

end

attackRemote.OnServerEvent:Connect(onAttack)
