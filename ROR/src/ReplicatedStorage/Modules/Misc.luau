local CS = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local SOURCE_LOCALE = "en"
local translator = nil


local Misc = {}

-- Optional: set these to your stun animation asset ids, e.g. "rbxassetid://1234567890"
-- If left empty string, the system will fall back to searching ReplicatedStorage.
Misc.STUN_ANIM_1_ID = "rbxassetid://119910082450638"
Misc.STUN_ANIM_2_ID = "rbxassetid://107646559028078"

Misc.StrongKnockback = function(target, strength1, strength2, duration, Origin)
	local EffectVelocity = Instance.new("BodyVelocity", target)
	EffectVelocity.MaxForce = Vector3.new(1.2, 2.5, 1.2) * 1000000;
	EffectVelocity.Velocity = Vector3.new(1.2, 2.5, 1.2) * Origin.CFrame.LookVector * math.random(strength1, strength2)

	game.Debris:AddItem(EffectVelocity, duration)
end

Misc.TweenNumber = function(TextInstance, NumberVal, Duration, DesiredValue, BeforeText, AfterText)
	local part = NumberVal

	local tweenInfo = TweenInfo.new(
		1,
		Enum.EasingStyle.Linear, 
		Enum.EasingDirection.Out, 
		1, 
		false, 
		0 
	)

	local tween = game.TweenService:Create(part, tweenInfo, {Value = DesiredValue})

	tween:Play()

	part.Changed:Connect(function(val)
		if not BeforeText and not AfterText then
			TextInstance.Text = tonumber(math.round(val))
		elseif BeforeText and not AfterText then
			TextInstance.Text = BeforeText..tonumber(math.round(val))
		elseif not BeforeText and AfterText then
			TextInstance.Text = tonumber(math.round(val))..AfterText
		elseif BeforeText and AfterText then
			TextInstance.Text = BeforeText..tonumber(math.round(val))..AfterText
		end
	end)
end

Misc.InsertDisabled = function(Target, Duration, OverrideStartID, OverrideLoopID)
	local disabled = Instance.new("BoolValue")
	disabled.Name = "Disabled"

	local hum = Target:FindFirstChildOfClass("Humanoid")
	local counter = Target:FindFirstChild("DisabledCounter")
	if not counter then
		counter = Instance.new("IntValue")
		counter.Name = "DisabledCounter"
		counter.Value = 0
		counter.Parent = Target
	end

	-- Increment stun counter
	counter.Value += 1

	-- Animation logic removed as requested (stun hit animation logic removed)

	-- On first stun, freeze movement and store previous values
	if hum and counter.Value == 1 then
		-- Add stun tag and attribute
		if not CS:HasTag(Target, "Stunned") then
			CS:AddTag(Target, "Stunned")
		end

		local plr = Players:GetPlayerFromCharacter(Target)
		if plr then
			plr:SetAttribute("Stunned", true)
		end

		if hum:GetAttribute("PrevWalkSpeed") == nil then
			hum:SetAttribute("PrevWalkSpeed", hum.WalkSpeed)
		end
		if hum:GetAttribute("PrevJumpPower") == nil then
			hum:SetAttribute("PrevJumpPower", hum.JumpPower)
		end
		if hum:GetAttribute("PrevJumpHeight") == nil then
			hum:SetAttribute("PrevJumpHeight", hum.JumpHeight)
		end

		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.JumpHeight = 0

		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		end)

		hum:SetAttribute("PrevAutoRotate", hum.AutoRotate)
		hum.AutoRotate = false

		-- Lightweight enforcement loop
		task.spawn(function()
			while counter.Parent and counter.Value > 0 and hum and hum.Parent do
				hum:Move(Vector3.zero)
				hum.Jump = false
				hum.WalkSpeed = 0
				hum.JumpPower = 0
				hum.JumpHeight = 0
				RunService.Heartbeat:Wait()
			end
		end)
	end

	disabled.Parent = Target

	-- Manual timed cleanup so we can properly decrement counter and restore values
	task.delay(Duration, function()
		if disabled and disabled.Parent then
			disabled:Destroy()
		end
		if counter and counter.Parent then
			counter.Value = math.max(0, counter.Value - 1)
			if counter.Value == 0 then
				if hum and hum.Parent then
					-- Remove stun tag and attribute
					if CS:HasTag(Target, "Stunned") then
						CS:RemoveTag(Target, "Stunned")
					end

					local plr = Players:GetPlayerFromCharacter(Target)
					if plr then
						plr:SetAttribute("Stunned", false)
					end

					local prevWs = hum:GetAttribute("PrevWalkSpeed")
					local prevJp = hum:GetAttribute("PrevJumpPower")
					local prevJh = hum:GetAttribute("PrevJumpHeight")

					if typeof(prevWs) == "number" then hum.WalkSpeed = prevWs end
					if typeof(prevJp) == "number" then hum.JumpPower = prevJp end
					if typeof(prevJh) == "number" then hum.JumpHeight = prevJh end

					hum:SetAttribute("PrevWalkSpeed", nil)
					hum:SetAttribute("PrevJumpPower", nil)
					hum:SetAttribute("PrevJumpHeight", nil)

					-- Re-enable Jumping state when stun fully ends
					pcall(function()
						hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
					end)

					-- Stop stun animation if playing
					local ss = Target:FindFirstChild("StunState")
					if ss then
						local holder = ss:FindFirstChild("Track")
						if holder and holder.Value then
							pcall(function() holder.Value:Stop(0.1) end)
						end
						ss:Destroy()
					end

					-- Restore AutoRotate
					local prevAr = hum:GetAttribute("PrevAutoRotate")
					if typeof(prevAr) == "boolean" then
						hum.AutoRotate = prevAr
					else
						hum.AutoRotate = true
					end
					hum:SetAttribute("PrevAutoRotate", nil)
				end
			end
		end
	end)
end

Misc.UpKnockback = function(target, strength1, strength2, duration, Origin)
	local EffectVelocity = Instance.new("BodyVelocity", target)
	EffectVelocity.MaxForce = Vector3.new(1, 1, 1) * 1000000;
	EffectVelocity.Velocity = Vector3.new(1, 1, 1) * Origin.CFrame.LookVector * math.random(strength1, strength2)

	game.Debris:AddItem(EffectVelocity, duration)
end

Misc.Ragdoll = function(Target, Duration, OverrideStartID, OverrideLoopID)

	local ragVal = Instance.new("BoolValue")
	ragVal.Name = "Ragdoll"

	Misc.InsertDisabled(Target, Duration, OverrideStartID, OverrideLoopID)

	ragVal.Parent = Target

	if not CS:HasTag(Target, "Ragdoll") then
		CS:AddTag(Target, "Ragdoll")
	end

	game.Debris:AddItem(ragVal, Duration)

	task.delay(Duration, function()
		if CS:HasTag(Target, "Ragdoll") then
			CS:RemoveTag(Target, "Ragdoll")
		end
	end)
end




return Misc
