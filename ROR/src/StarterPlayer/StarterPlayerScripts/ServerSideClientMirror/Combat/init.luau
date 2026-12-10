-- SERVICES --
local RS = game:GetService("ReplicatedStorage")
local TS = game:GetService("TweenService")

-- FOLDERS --
local Modules = RS.Modules
local CS = game:GetService("CollectionService")
-- MODULES --
local rocksModule = require(Modules.RocksModule)
local debrisModule = require(Modules.Debris)

-- FUNCTIONS --
local function RoundNumber(num)
	return(math.floor(num+0.5))
end
local AirImmunityTag = "AirDown"
local Misc = require(Modules.Misc)
return function(Action, Variable2, Variable3, Variable4)
	if Action == "AirDown" then
		local TargetPosition = Variable2
		local Character = Variable3
		rocksModule.Ground(TargetPosition, 10, Vector3.new(2, 2, 2), {workspace.Debris, Character}, 5, false, 2.5)
		rocksModule.BlockExplosion(CFrame.new(TargetPosition) * CFrame.new(0, 1, 0), 0.3, 0.7, 1, 1, false)
		--debrisModule.sphereExp(TargetPosition, 10, 20, Color3.fromRGB(255, 255, 255))

		local sfx = script.Sounds.Slam:Clone()
		sfx.Parent = Character.HumanoidRootPart
		sfx:Play()
		game.Debris:AddItem(sfx, 1)


	elseif Action == "HitFX" then
		local Target = Variable2
		local Type = Variable3
		local punchIndex = Variable4

		if Target ~= nil then

			if Type == "Basic Hit" then
				local hitFX = script.FX["Basic Hit"].Attachment:Clone()
				hitFX.Parent = Target

				local soundName = "HitX"
				if punchIndex and script.Sounds:FindFirstChild("Hit" .. tostring(punchIndex)) then
					soundName = "Hit" .. tostring(punchIndex)
				end

				local sfx = script.Sounds[soundName]:Clone()
				sfx.Parent = hitFX
				sfx:Play()
				game.Debris:AddItem(sfx,3)
				for i, v in pairs(hitFX:GetChildren()) do
					if v:IsA("ParticleEmitter") then
						v:Emit(v:GetAttribute("EmitCount"))
					elseif v:IsA("PointLight") then
						v.Brightness = 0
						v.Range = 0
						TS:Create(v, TweenInfo.new(0.1), {Brightness = 1, Range = 10}):Play()
						task.delay(0.15, function()
							TS:Create(v, TweenInfo.new(0.1), {Brightness = 0, Range = 0}):Play()
						end)
					end
				end

				game.Debris:AddItem(hitFX, 2)


			elseif Type == "Block Break" then
				-- Create a temporary part in front of the HRP
				local offsetPart = Instance.new("Part")
				offsetPart.Size = Vector3.new(1, 1, 1)
				offsetPart.Transparency = 1
				offsetPart.CanCollide = false
				offsetPart.Anchored = true
				-- Position it in front of the HRP (along the Z-axis/lookVector)
				offsetPart.CFrame = Target.CFrame * CFrame.new(0, 0, -2)
				offsetPart.Parent = workspace.Debris or workspace

				local fx = script.FX["Block Break"].Attachment:Clone()
				fx.Parent = offsetPart

				local sfx = script.Sounds.BlockBreak:Clone()
				sfx.Parent = fx
				sfx:Play()

				local hum = Target.Parent:FindFirstChild("Humanoid")


				local TweenService = game:GetService("TweenService")


				for i, v in pairs(fx:GetChildren()) do
					if v:IsA("ParticleEmitter") then
						v:Emit(v:GetAttribute("EmitCount"))
					elseif v:IsA("PointLight") then
						v.Brightness = 0
						v.Range = 0
						TS:Create(v, TweenInfo.new(0.1), {Brightness = 1, Range = 10}):Play()
						task.delay(0.15, function()
							TS:Create(v, TweenInfo.new(0.1), {Brightness = 0, Range = 0}):Play()
						end)
					end
				end

				-- Clean up the offset part after the effect is done
				game.Debris:AddItem(offsetPart, 2)



			elseif Type == "Block Hit" then
				-- Create a temporary part in front of the HRP
				local offsetPart = Instance.new("Part")
				offsetPart.Size = Vector3.new(1, 1, 1)
				offsetPart.Transparency = 1
				offsetPart.CanCollide = false
				offsetPart.Anchored = true
				-- Position it in front of the HRP (along the Z-axis/lookVector)
				offsetPart.CFrame = Target.CFrame * CFrame.new(0, 0, -2)
				offsetPart.Parent = workspace.Debris or workspace

				local fx = script.FX["Block Hit"].Attachment:Clone()
				fx.Parent = offsetPart

				local sfx = script.Sounds.BlockHit:Clone()
				sfx.Parent = fx
				sfx:Play()


				local TweenService = game:GetService("TweenService")



				for i, v in pairs(fx:GetChildren()) do
					if v:IsA("ParticleEmitter") then
						v:Emit(v:GetAttribute("EmitCount"))
					elseif v:IsA("PointLight") then
						v.Brightness = 0
						v.Range = 0
						TS:Create(v, TweenInfo.new(0.1), {Brightness = 1, Range = 10}):Play()
						task.delay(0.15, function()
							TS:Create(v, TweenInfo.new(0.1), {Brightness = 0, Range = 0}):Play()
						end)
					end
				end

				-- Clean up the offset part after the effect is done
				game.Debris:AddItem(offsetPart, 2)
			end
		end

	end
end