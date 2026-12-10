local DashModule = {}

local Debris = game:GetService("Debris")
local Replicated = game:GetService("ReplicatedStorage")
local CharacterState = require(Replicated:WaitForChild("Shared"):WaitForChild("CharacterState"))

local function findDescendant(root: Instance?, path: {string})
	local current = root
	for _, name in ipairs(path) do
		if not current then
			return nil
		end
		current = current:FindFirstChild(name)
	end
	return current
end

local function getChildrenSafe(inst: Instance?)
	if inst and inst:IsA("Instance") then
		return inst:GetChildren()
	end
	return {}
end

local function pickRandomChild(folder: Instance?)
	local children = getChildrenSafe(folder)
	if #children == 0 then
		return nil
	end
	return children[math.random(1, #children)]
end


local Anims = Replicated:FindFirstChild("Anims")
local FrontAnims = getChildrenSafe(findDescendant(Anims, {"Movement", "Dashes", "Fronts"}))
local BackAnims = getChildrenSafe(findDescendant(Anims, {"Movement", "Dashes", "Backs"}))

local velocities = setmetatable({}, {__mode = "k"})

game:GetService("Players").PlayerRemoving:Connect(function(player)
	local character = player.Character
	if character then
		local velocity = velocities[character]
		if velocity then
			velocity:Destroy()
			velocities[character] = nil
		end
	end
end)

function DashModule.CanDash(character)
	return CharacterState.canDash(character)
end

local function VisualCD(player, output)
	local playerGui = player:FindFirstChild("PlayerGui")
	if not playerGui then
		return
	end

	local mainUI = playerGui:FindFirstChild("HUD")
	if not mainUI then
		return
	end

	local CooldownList = mainUI:FindFirstChild("Cooldowns")
	if not CooldownList then
		return
	end

	local Time = output["Time"]

	local cooldownFrame = Replicated:FindFirstChild("CooldownFrame")
	if not cooldownFrame then
		return
	end

	local frame = cooldownFrame:Clone()
	frame.Parent = CooldownList
	frame.TextName.Text = output["Name"]

	frame.Time.Text = Time

	task.spawn(function()
		repeat task.wait(1) frame.Time.Text = tostring(tonumber(frame.Time.Text) - 1) until tonumber(frame.Time.Text) <= 0
		frame:Destroy()
	end)
end

function DashModule.DashVelocity(character, Velocity, MaxForce, Power, Time, Direction, Update)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end

	if not DashModule.CanDash(character) then return end


	if velocities[character] then
		velocities[character]:Destroy()
	end

	local currentDashing = 0

	if character:GetAttribute('Dashing') then
		currentDashing = character:GetAttribute('Dashing')
	end

	character:SetAttribute('Dashing', currentDashing + 1)

	local direction = humanoid.MoveDirection
	if typeof(Direction) == "Vector3" and Direction.Magnitude > 0 then
		direction = Direction.Unit
	elseif direction.Magnitude == 0 then
		direction = root.CFrame.LookVector
	end

	local soundsFolder = findDescendant(Replicated, {"Sounds", "Dashes"})
	local chosenSound = pickRandomChild(soundsFolder)
	if chosenSound and chosenSound:IsA("Sound") then
		local sound = chosenSound:Clone()
		sound.Parent = root
		sound:Play()
		Debris:AddItem(sound, 3)
	end

	local dashVelocity = Instance.new('BodyVelocity');
	dashVelocity.Parent		= root;
	dashVelocity.MaxForce 	= typeof(MaxForce) == "Vector3" and MaxForce or Vector3.new(40000, 0, 40000);
	dashVelocity.P			= typeof(Velocity) == "number" and Velocity or 40000;
	dashVelocity.Velocity	= direction * Power

	velocities[character] = dashVelocity

	local dustTemplate = findDescendant(Replicated, {"Effects", "SmokeM1", "Dust"})
	if dustTemplate then
		local Dust = dustTemplate:Clone()
		Dust.Parent = root

		task.delay(Time, function()
			local smoke = Dust:FindFirstChild("Smoke")
			if smoke and smoke:IsA("ParticleEmitter") then
				smoke.Enabled = false
			end
			task.wait(1)
			Dust:Destroy()
		end)
	end


	local start_time = tick()
	local end_time = tick() + Time

	task.delay(Time - 0.5, function()
		if character:GetAttribute('Dashing') > 0 then
			character:SetAttribute('Dashing', character:GetAttribute('Dashing') - 1)
		end
	end)

	while tick() <= end_time and dashVelocity do
		local _stun = character:GetAttribute('Stun') or 0
		if _stun > 0 then 
			dashVelocity:Destroy()
			if character:GetAttribute('Dashing') > 0 then
				character:SetAttribute('Dashing', character:GetAttribute('Dashing') - 1)
			end
			break end
		local percentage =- ((tick() - start_time)/(end_time - start_time) - 1)
		if Update then
			if humanoid.MoveDirection.Magnitude == 0 then
				dashVelocity.Velocity = root.CFrame.LookVector * (percentage*Power)
			else
				dashVelocity.Velocity = humanoid.MoveDirection * (percentage*Power)
			end
		else
			dashVelocity.Velocity = direction * (percentage*Power)
		end
		task.wait()
	end


	if dashVelocity then
		dashVelocity:Destroy()
	end

end

function DashModule.DashDirection(character, direction)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then return end

	if not DashModule.CanDash(character) then return end

	local maxForce = Vector3.new(50000, 0, 50000)
	local power = 90

	local camera = workspace.CurrentCamera
	local rightVector = camera and camera.CFrame.RightVector or root.CFrame.RightVector
	local lookVector = camera and camera.CFrame.LookVector or root.CFrame.LookVector

	if direction then
		if (humanoid.MoveDirection:Dot(rightVector) > 0.75) then
			local rightAnim = findDescendant(Anims, {"Movement", "Dashes", "Right"})
			if rightAnim and rightAnim:IsA("Animation") then
				local Anim = humanoid:LoadAnimation(rightAnim)
				Anim.Priority = Enum.AnimationPriority.Action4
				Anim:Play()
			end
			DashModule.DashVelocity(character, root, maxForce, power + 10, 0.5, nil, true)
		elseif (humanoid.MoveDirection:Dot(-rightVector) > 0.75) then
			local leftAnim = findDescendant(Anims, {"Movement", "Dashes", "Left"})
			if leftAnim and leftAnim:IsA("Animation") then
				local Anim = humanoid:LoadAnimation(leftAnim)
				Anim.Priority = Enum.AnimationPriority.Action4
				Anim:Play()
			end
			DashModule.DashVelocity(character, root, maxForce, power + 10, 0.5, nil, true)
		elseif (humanoid.MoveDirection:Dot(-lookVector) > 0.75) then
			local animation = BackAnims[math.random(1, math.max(#BackAnims, 1))]
			if animation and animation:IsA("Animation") then
				local Anim = humanoid:LoadAnimation(animation)
				Anim.Priority = Enum.AnimationPriority.Action4
				Anim:Play()
			end
			task.delay(0.5, function()
				DashModule.DashVelocity(character, root, maxForce, power - 30, 0.5)
			end)
			DashModule.DashVelocity(character, root, maxForce, power - 30, 0.5)
		elseif (humanoid.MoveDirection:Dot(lookVector) > 0.75) then
			local animation = FrontAnims[math.random(1, math.max(#FrontAnims, 1))]
			if animation and animation:IsA("Animation") then
				local Anim: AnimationTrack = humanoid:LoadAnimation(animation)
				Anim.Priority = Enum.AnimationPriority.Action4
				Anim:Play()
			end
			DashModule.DashVelocity(character, root, maxForce, power, 0.5)
		else
			local animation = FrontAnims[math.random(1, math.max(#FrontAnims, 1))]
			if animation and animation:IsA("Animation") then
				local Anim: AnimationTrack = humanoid:LoadAnimation(animation)
				Anim.Priority = Enum.AnimationPriority.Action4
				Anim:Play()
			end
			DashModule.DashVelocity(character, root, maxForce, power, 0.5)
		end
	else
		local animation = FrontAnims[math.random(1, math.max(#FrontAnims, 1))]
		if animation and animation:IsA("Animation") then
			local Anim: AnimationTrack = humanoid:LoadAnimation(animation)
			Anim.Priority = Enum.AnimationPriority.Action4
			Anim:Play()
		end
		DashModule.DashVelocity(character, root, maxForce, power, 0.5)
	end

end

return DashModule
