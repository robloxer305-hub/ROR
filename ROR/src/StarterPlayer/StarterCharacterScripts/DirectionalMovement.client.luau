local RunService = game:GetService('RunService')
local Camera = workspace.CurrentCamera

local Player = game.Players.LocalPlayer
local Character = nil
local Humanoid = nil
local HumanoidRootPart = nil
local Torso = nil

local RootJoint = nil
local Neck = nil
local RightHip = nil
local LeftHip = nil

-- Original C0 Reference

local RootJointOriginalC0 = nil
local NeckOriginalC0 = nil
local RightHipOriginalC0 = nil
local LeftHipOriginalC0 = nil

--Customizable Settings

local MaxRollDeg = 22 -- left/right lean amount (degrees)
local MaxPitchForwardDeg = 18 -- forward lean (degrees)
local MaxPitchBackDeg = 20 -- backward lean (degrees)
local NeckCompensation = 0.75 -- how much the neck counters the torso lean (0-1)
local Deadzone = 0.05 -- ignore tiny inputs to avoid jitter
local LerpSpeed = 12 -- smoothing speed (per second)

--Main Code

local MaxRoll = math.rad(MaxRollDeg)
local MaxPitchForward = math.rad(MaxPitchForwardDeg)
local MaxPitchBack = math.rad(MaxPitchBackDeg)

local function Calculate( dt, HumanoidRootPart, Humanoid, Torso )
	if not (RootJoint and Neck and RightHip and LeftHip) then
		return
	end

	-- Use camera-relative input so it works in shift-lock too
	local worldMove = Humanoid.MoveDirection
	local cam = workspace.CurrentCamera or Camera or workspace.CurrentCamera

	local basisCF = cam and cam.CFrame or HumanoidRootPart.CFrame
	local DirectionOfMovement = basisCF:VectorToObjectSpace(worldMove)
	local mvMag = math.clamp(worldMove.Magnitude, 0, 1)
	local dirX = math.clamp(DirectionOfMovement.X, -1, 1)
	local dirZ = math.clamp(DirectionOfMovement.Z, -1, 1)

	-- Deadzone to prevent jitter when nearly idle
	if mvMag < Deadzone then
		dirX, dirZ = 0, 0
		mvMag = 0
	end

	-- Compute roll (lean left/right) and pitch (lean forward/back)
	-- Intensity curve gives smoother start (quadratic ease)
	local intensity = mvMag * mvMag
	local roll = -dirX * MaxRoll * intensity
	local forwardFactor = math.clamp(-dirZ, 0, 1)
	local backFactor = math.clamp(dirZ, 0, 1)
	local pitch = ((forwardFactor * MaxPitchForward) - (backFactor * MaxPitchBack)) * intensity

	local RightHipResult = RightHipOriginalC0
	local LeftHipResult = LeftHipOriginalC0
	local RootJointResult = RootJointOriginalC0 * CFrame.Angles( pitch, 0, roll )
	local NeckResult = NeckOriginalC0 * CFrame.Angles( -pitch * NeckCompensation, 0, -roll * NeckCompensation )

	-- Smooth step based on time; higher LerpSpeed = snappier
	local LerpTime = 1 - math.exp(-LerpSpeed * dt)

	RightHip.C0 = RightHip.C0:Lerp(RightHipResult, LerpTime)
	LeftHip.C0 = LeftHip.C0:Lerp(LeftHipResult, LerpTime)
	RootJoint.C0 = RootJoint.C0:Lerp(RootJointResult, LerpTime)
	Neck.C0 = Neck.C0:Lerp(NeckResult, LerpTime)

end

local function Bind(char)
	Character = char
	if not Character then return end

	Humanoid = Character:FindFirstChildOfClass('Humanoid') or Character:WaitForChild('Humanoid')
	if Humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		HumanoidRootPart = nil
		Torso = nil
		RootJoint = nil
		Neck = nil
		RightHip = nil
		LeftHip = nil
		RootJointOriginalC0 = nil
		NeckOriginalC0 = nil
		RightHipOriginalC0 = nil
		LeftHipOriginalC0 = nil
		return
	end

	HumanoidRootPart = Character:WaitForChild('HumanoidRootPart')
	Torso = Character:WaitForChild('Torso')

	RootJoint = HumanoidRootPart:FindFirstChild('RootJoint')
	Neck = Torso:FindFirstChild('Neck')
	RightHip = Torso:FindFirstChild('Right Hip')
	LeftHip = Torso:FindFirstChild('Left Hip')
	if not (RootJoint and Neck and RightHip and LeftHip) then
		HumanoidRootPart = nil
		Torso = nil
		RootJoint = nil
		Neck = nil
		RightHip = nil
		LeftHip = nil
		RootJointOriginalC0 = nil
		NeckOriginalC0 = nil
		RightHipOriginalC0 = nil
		LeftHipOriginalC0 = nil
		return
	end

	RootJointOriginalC0 = RootJoint.C0
	NeckOriginalC0 = Neck.C0
	RightHipOriginalC0 = RightHip.C0
	LeftHipOriginalC0 = LeftHip.C0
end

if Player.Character then
	Bind(Player.Character)
end

Player.CharacterAdded:Connect(function(char)
	Bind(char)
end)

RunService.RenderStepped:Connect(function(dt)
	if HumanoidRootPart and Humanoid and Torso and RootJointOriginalC0 and NeckOriginalC0 and RightHipOriginalC0 and LeftHipOriginalC0 then
		Calculate(dt, HumanoidRootPart, Humanoid, Torso)
	end
end)