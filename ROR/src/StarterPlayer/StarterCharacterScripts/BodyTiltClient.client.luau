local plr = game.Players.LocalPlayer
local char = plr.Character or plr.CharacterAdded:Wait()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RuntimeScheduler = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RuntimeScheduler")
)

local root = char:WaitForChild("HumanoidRootPart")
local torso = char:FindFirstChild("Torso")
if not torso then
	return
end

local Joint = root:FindFirstChild("RootJoint")
if not Joint then
	return
end
local LeftLegJoint = Joint.Part1:WaitForChild("Left Hip")
local RightLegJoint = Joint.Part1:WaitForChild("Right Hip")
local OriginalPos = Joint.C0
local OriginalLeftlLegPos = LeftLegJoint.C0
local OriginalRightLegPos = RightLegJoint.C0

local DevideAngle = 10
local DevideAngle2 = 10
local TiltSpeed = .3

local dir, vel
local angle = 0
local angle2 = 0

RuntimeScheduler.every(1 / 30, function()
	vel = root.AssemblyLinearVelocity * Vector3.new(1,0,1)


	if vel.Magnitude > 1 then
		dir = vel.Unit
		angle = root.CFrame.RightVector:Dot(dir) / DevideAngle
		angle2 = root.CFrame.LookVector:Dot(dir) / DevideAngle2
	else
		angle = 0
		angle2 = 0
	end

	Joint.C0 = Joint.C0:Lerp(OriginalPos * CFrame.Angles(angle2, -angle, 0),TiltSpeed)   
	LeftLegJoint.C0 = LeftLegJoint.C0:Lerp(OriginalLeftlLegPos * CFrame.Angles(angle,0,-angle2),TiltSpeed)
	RightLegJoint.C0 = RightLegJoint.C0:Lerp(OriginalRightLegPos * CFrame.Angles(-angle,0,angle2),TiltSpeed)
	return true
end)