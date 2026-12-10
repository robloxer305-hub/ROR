local tool = script.Parent
local bikeFolder = game.ReplicatedStorage:WaitForChild("Bike")
local bikeModel = bikeFolder:WaitForChild("Bike")

local Players = game:GetService("Players")

local spawnedBikes = {}
local cooldown = {}
local cooldownTime = 5 -- seconds

local function getPrimary(model)
	if model.PrimaryPart then return model.PrimaryPart end
	local seat = model:FindFirstChildOfClass("Seat") or model:FindFirstChildOfClass("VehicleSeat")
	if seat then
		model.PrimaryPart = seat
		return seat
	end
	local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Main")
	if root and root:IsA("BasePart") then
		model.PrimaryPart = root
		return root
	end
	for _, inst in ipairs(model:GetDescendants()) do
		if inst:IsA("BasePart") then
			model.PrimaryPart = inst
			return inst
		end
	end
	return nil
end

local function computeSpawnCFrame(hrp)
	local ahead = hrp.CFrame * CFrame.new(0, 0, -10)
	local origin = ahead.Position + Vector3.new(0, 10, 0)
	local direction = Vector3.new(0, -50, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {hrp.Parent}
	local result = workspace:Raycast(origin, direction, params)
	if result then
		local hitPos = result.Position + Vector3.new(0, 1.0, 0)
		local lookAt = (hrp.CFrame * CFrame.new(0,0,-1)).Position
		local cf = CFrame.new(hitPos, Vector3.new(lookAt.X, hitPos.Y, lookAt.Z))
		return cf
	else
		return CFrame.new(ahead.Position)
	end
end

tool.Activated:Connect(function()
	local player = tool.Parent and game.Players:GetPlayerFromCharacter(tool.Parent)
	if not player then return end

	-- cooldown check
	local uid = player.UserId
	local now = os.clock()
	if cooldown[uid] and (now - cooldown[uid]) < cooldownTime then
		return -- still on cooldown
	end
	cooldown[uid] = now

	local character = player.Character
	if not character then return end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- remove previous bike
	local prev = spawnedBikes[uid]
	if prev and prev.Parent then
		prev:Destroy()
	end

	-- spawn new bike
	local newBike = bikeModel:Clone()
	local primary = getPrimary(newBike)
	if not primary then return end
	newBike.Parent = workspace
	local placeCF = computeSpawnCFrame(hrp)
	newBike:PivotTo(placeCF)

	spawnedBikes[uid] = newBike
end)

-- cleanup on player removal
Players.PlayerRemoving:Connect(function(player)
	local uid = player.UserId
	local bike = spawnedBikes[uid]
	if bike and bike.Parent then
		bike:Destroy()
	end
	spawnedBikes[uid] = nil
	cooldown[uid] = nil
end)
