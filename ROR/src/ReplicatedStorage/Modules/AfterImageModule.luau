--// AfterimageModule.lua
--// Reusable afterimage module
--// Fix: Uses Stepped event to override Humanoid collision forcing

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Afterimage = {}

--// DEFAULT SETTINGS
Afterimage.DefaultS = {
	Duration = 0.8,         -- fade time
	SpawnInterval = 0.1,    -- trail spacing <-- Check this line specifically
	MoveThreshold = 0.1,    -- minimum movement to spawn
	Transparency = 0.3,     -- starting transparency
	Color = nil,            -- (Optional) Force a specific Color3
	Material = nil,         -- (Optional) Force a specific Material
	EasingStyle = Enum.EasingStyle.Quad,
	EasingDirection = Enum.EasingDirection.Out
}
--// Allowed parts/classes to visually clone
Afterimage.AllowedClones = {
	-- Body Parts (R6/R15)
	Head = true,
	Torso = true,
	["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true,
	LeftUpperArm = true, LeftLowerArm = true, RightUpperArm = true, RightLowerArm = true,
	LeftUpperLeg = true, LeftLowerLeg = true, RightUpperLeg = true, RightLowerLeg = true,

	-- Clothing instances by ClassName handling is below

	-- Accessories (by ClassName)
}

--// Internal: create one afterimage clone
local function createAfterimage(character, settings)
	if not character or not character.Parent then return end

	-- 1. Setup Clone
	character.Archivable = true
	local clone = character:Clone()

	-- 2. Initial Setup
	clone:PivotTo(character:GetPivot())
	clone.Parent = workspace

	-- 2.5 Filter so we only keep allowed visual parts:
	--   - Body parts listed in AllowedClones
	--   - Clothing (Shirt, Pants, ShirtGraphic/TShirt)
	--   - Accessories and their handles/descendants
	-- We still keep HumanoidRootPart, Humanoid, joints, etc. for structure,
	-- but they are made invisible later so only the requested parts are seen.
	local function isAllowedVisual(obj)
		-- Never keep hitbox objects, even if they sit under HRP/body parts
		if obj:IsA("BasePart") or obj:IsA("Folder") then
			local nameLower = string.lower(obj.Name)
			if nameLower:find("hitbox") or nameLower:find("hitboxes") then
				return false
			end
		end

		-- Always keep anything under an allowed body/accessory part so meshes,
		-- decals, attachments etc. for Head/arms/legs are preserved.
		local anc = obj.Parent
		while anc do
			if anc:IsA("Accessory") then return true end
			if anc:IsA("BasePart") then
				if anc.Name == "HumanoidRootPart" or Afterimage.AllowedClones[anc.Name] then
					return true
				end
			end
			anc = anc.Parent
		end

		if obj:IsA("Accessory") then
			return true
		end
		if obj:IsA("BasePart") then
			-- Allow HRP for rig integrity, but it will be invisible
			if obj.Name == "HumanoidRootPart" then
				return true
			end
			if Afterimage.AllowedClones[obj.Name] then
				return true
			end
			-- Allow BaseParts that belong to an Accessory (e.g., Handles)
			local anc = obj.Parent
			while anc do
				if anc:IsA("Accessory") then return true end
				anc = anc.Parent
			end
			return false
		end

		-- Clothing by class
		if obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") then
			return true
		end

		-- Non-visual or rig-structural stuff we allow:
		if obj:IsA("Humanoid") or obj:IsA("Animator") or obj:IsA("Motor6D") or obj:IsA("Weld") then
			return true
		end

		-- Everything else is removed (including Tools, hitboxes, scripts, etc.)
		return false
	end

	for _, obj in ipairs(clone:GetDescendants()) do
		if not isAllowedVisual(obj) then
			obj:Destroy()
		end
	end

	-- 3. Humanoid Lobotomy (Disable all logic)
	local hum = clone:FindFirstChildWhichIsA("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.PlatformStand = true -- Important: Stops physics interactions

		-- Disable states
		hum:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.Running, false)

		-- Destroy Animator to stop animations
		local animator = hum:FindFirstChild("Animator")
		if animator then animator:Destroy() end
	end

	-- 4. Gather Parts for Visuals & Physics Enforcement
	local allParts = {}

	for _, obj in ipairs(clone:GetDescendants()) do
		if obj:IsA("BasePart") then
			table.insert(allParts, obj) -- Add to list for the loop below

			-- Setup Physics Properties
			obj.Anchored = true
			obj.CanCollide = false
			obj.CanTouch = false
			obj.CanQuery = false
			obj.CastShadow = false

			-- Visuals
			if obj.Name == "HumanoidRootPart" then
				obj.Transparency = 1
				-- MODIFICATION: Set M1/M2 parts to full transparency (1)
			elseif obj.Name == "M1" or obj.Name == "M2" then
				obj.Transparency = 1
				-----------------------------------------------------
			else
				obj.Transparency = settings.Transparency
				if settings.Color then obj.Color = settings.Color end
				if settings.Material then obj.Material = settings.Material end

				TweenService:Create(
					obj,
					TweenInfo.new(settings.Duration, settings.EasingStyle, settings.EasingDirection),
					{ Transparency = 1 }
				):Play()
			end

		elseif obj:IsA("Decal") or obj:IsA("Texture") then
			obj.Transparency = settings.Transparency
			TweenService:Create(
				obj,
				TweenInfo.new(settings.Duration, settings.EasingStyle, settings.EasingDirection),
				{ Transparency = 1 }
			):Play()
		end
	end

	-- 5. CRITICAL FIX: Continuous Collision Override
	-- We connect to Stepped to force CanCollide = false every single frame.
	-- This overrides the Humanoid trying to set it back to true.
	local connection
	connection = RunService.Stepped:Connect(function()
		for _, part in ipairs(allParts) do
			if part then
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
			end
		end
	end)

	-- 6. Cleanup
	task.delay(settings.Duration, function()
		if connection then connection:Disconnect() end -- Stop the loop
		if clone then clone:Destroy() end
	end)
end

--// Start continuous afterimages
function Afterimage:Start(character, customSettings)
	if not character then return end

	local settings = table.clone(self.DefaultS)
	if customSettings then
		for k, v in pairs(customSettings) do
			settings[k] = v
		end
	end

	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	if not rootPart then return end

	local lastPosition = rootPart.Position
	local running = true

	task.spawn(function()
		while running and character and character.Parent do
			task.wait(settings.SpawnInterval)

			if not rootPart or not rootPart.Parent then break end

			local currentPosition = rootPart.Position
			if (currentPosition - lastPosition).Magnitude >= settings.MoveThreshold then
				createAfterimage(character, settings)
			end
			lastPosition = currentPosition
		end
	end)

	return function()
		running = false
	end
end

--// Spawn a single afterimage manually
function Afterimage:SpawnOnce(character, customSettings)
	local settings = table.clone(self.DefaultS)
	if customSettings then
		for k, v in pairs(customSettings) do
			settings[k] = v
		end
	end

	createAfterimage(character, settings)
end

return Afterimage