-- Server Script
-- Place this inside the NPC model
-- NPC must have a Humanoid and Animator

local npc = script.Parent
local humanoid = npc:WaitForChild("Humanoid")

-- Ensure Animator exists
local animator = humanoid:FindFirstChildOfClass("Animator")
if not animator then
	animator = Instance.new("Animator")
	animator.Parent = humanoid
end

-- Create and load idle animation
local idleAnim = Instance.new("Animation")
idleAnim.AnimationId = "rbxassetid://110832778035923"

local idleTrack = animator:LoadAnimation(idleAnim)
idleTrack.Priority = Enum.AnimationPriority.Idle
idleTrack.Looped = true

-- Play idle animation
idleTrack:Play()
