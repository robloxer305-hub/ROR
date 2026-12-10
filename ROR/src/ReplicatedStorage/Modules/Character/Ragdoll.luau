-- Ragdoll.lua (Fixed)
-- Fixes applied:
--   1. self.Sockets, self.Motors, self.LimitsEnabled reset at top of Build
--      to prevent stale state across multiple Build/Destroy cycles.
--   2. Destroy guarded with self.Char and self.Char.Parent check to avoid
--      crashes on character removal mid-ragdoll.
--   3. SetRandomParts now applies AssemblyAngularVelocity instead of
--      directly setting Orientation, preventing physics jitter/launches.
--   4. SetNetwork uses GetDescendants instead of GetChildren so nested
--      parts (accessories, tools) are included in ownership transfer.
--   5. BallSocketConstraint parented to Motor.Part1 (the child part)
--      instead of Motor.Parent, which is wrong for accessory joints.
--   6. Typo "Attackment" corrected to "Attachment" throughout.
--   7. Unused loop variable "i" replaced with "_" throughout.
--   8. GetUp guarded so it doesn't error when Char is gone.

local module = {}
module.__index = module

local function isValidMotor(motor)
	return motor and motor:IsA("Motor6D") and motor.Part0 and motor.Part1
end

function module.CreateRag(Character)
	local V1 = {
		Char       = Character,
		Sockets    = {},
		Motors     = {},
		LimitsEnabled = false,
	}
	return setmetatable(V1, module)
end

function module:BuildAttachmentAtMotor(Motor: Motor6D)
	if not isValidMotor(Motor) then
		return nil, nil
	end

	local Attachment1 = Instance.new("Attachment")
	Attachment1.Parent = Motor.Part0
	Attachment1.CFrame = Motor.C0

	local Attachment2 = Instance.new("Attachment")
	Attachment2.Parent = Motor.Part1
	Attachment2.CFrame = Motor.C1

	table.insert(self.Sockets, Attachment1)
	table.insert(self.Sockets, Attachment2)
	return Attachment1, Attachment2
end

function module:SetPhysics()
	if self.Char and self.Char:FindFirstChildOfClass("Humanoid") then
		self.Char:FindFirstChildOfClass("Humanoid"):ChangeState(Enum.HumanoidStateType.Physics)
	end
end

function module:BuildBallSocketAtWeld(Motor, Att1, Att2)
	if not isValidMotor(Motor) then return end
	if not (Att1 and Att2) then return end

	local BallSocket: BallSocketConstraint = Instance.new("BallSocketConstraint")

	if Motor.Enabled then
		table.insert(self.Motors, Motor)
	end
	Motor.Enabled = false

	BallSocket.Attachment0  = Att1
	BallSocket.Attachment1  = Att2
	-- FIX: Parent to Part1 (the child bone) rather than Motor.Parent.
	-- Motor.Parent is wrong for accessory joints where the motor lives
	-- inside the accessory Handle rather than the character skeleton.
	BallSocket.Parent       = Motor.Part1
	BallSocket.LimitsEnabled = self.LimitsEnabled

	table.insert(self.Sockets, BallSocket)
end

-- FIX: Use GetDescendants so nested parts (accessories, held tools) are
-- included in the network ownership transfer.
function module:SetNetwork(plr)
	if not (self.Char and self.Char.Parent) then return end
	for _, v in pairs(self.Char:GetDescendants()) do
		if v:IsA("BasePart") then
			pcall(function()
				v:SetNetworkOwner(plr or nil)
			end)
		end
	end
end

-- FIX: Apply random angular velocity instead of directly writing Orientation.
-- Writing Orientation on live physics parts causes violent position correction
-- jitter. Angular velocity lets the simulation handle the tumble naturally.
function module:SetRandomParts()
	if not (self.Char and self.Char.Parent) then return end
	for _, v in pairs(self.Char:GetDescendants()) do
		if v:IsA("BasePart") and not v.Anchored then
			v.AssemblyAngularVelocity = Vector3.new(
				math.random(-25, 25),
				math.random(-25, 25),
				math.random(-25, 25)
			)
		end
	end
end

-- FIX: Guard against Char being gone before changing humanoid state.
function module:GetUp()
	if self.Char and self.Char.Parent then
		local hum = self.Char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end

function module:Build()
	if not (self.Char and self.Char.Parent) then return end

	-- FIX: Reset state tables and flag at the start of every Build so that
	-- repeated Build → Destroy → Build cycles don't accumulate stale entries.
	self.Sockets      = {}
	self.Motors       = {}
	self.LimitsEnabled = false

	local function processMotor(v)
		if v:IsA("Motor6D") then
			local Attachment1, Attachment2 = self:BuildAttachmentAtMotor(v)
			if Attachment1 and Attachment2 then
				self:BuildBallSocketAtWeld(v, Attachment1, Attachment2)
			end
		end
	end

	if self.Char:FindFirstChild("UpperTorso") then
		-- R15 / Rthro character
		self.LimitsEnabled = true
		for _, v in pairs(self.Char:GetDescendants()) do
			processMotor(v)
		end
	else
		-- R6 character
		local torso = self.Char:FindFirstChild("Torso")
			or self.Char:WaitForChild("Torso", 2)
		if not torso then return end

		for _, v in pairs(torso:GetChildren()) do
			processMotor(v)
		end

		local hrp = self.Char:FindFirstChild("HumanoidRootPart")
			or self.Char:WaitForChild("HumanoidRootPart", 2)
		if hrp then
			local Hip = hrp:FindFirstChild("Root Hip") or hrp:FindFirstChild("RootJoint")
			if isValidMotor(Hip) then
				local Attachment1, Attachment2 = self:BuildAttachmentAtMotor(Hip)
				if Attachment1 and Attachment2 then
					self:BuildBallSocketAtWeld(Hip, Attachment1, Attachment2)
				end
			end
		end
	end

	self:SetNetwork(nil)
	self:SetPhysics()

	if not self.LimitsEnabled then
		self:SetRandomParts()
	end
end

function module:Destroy()
	-- FIX: Guard the entire cleanup against the character already being gone
	-- (e.g. reset while ragdolled). Without this, self.Char.Name errors.
	if not self.Char then return end

	for _, v in pairs(self.Motors) do
		if v and v.Parent then
			v.Enabled = true
		end
	end

	for _, v in pairs(self.Sockets) do
		if v and v.Parent then
			v:Destroy()
		end
	end

	-- Clear tables so a subsequent Build starts clean.
	self.Sockets      = {}
	self.Motors       = {}
	self.LimitsEnabled = false

	if self.Char.Parent then
		local plr = game.Players:FindFirstChild(self.Char.Name)
		self:SetNetwork(plr)
		self:GetUp()
	end
end

return module