-- VisualOptimizer.lua
-- Place in ReplicatedFirst
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

------------------------------------------------------
-- BALANCED SETTINGS
------------------------------------------------------
local CONFIG = {
	KEEP_TEXTURES = true,      -- Keeps materials/decals (Game looks good)
	REMOVE_SHADOWS = true,     -- Disables shadow casting (HUGE FPS Boost)
	REMOVE_REFLECTIONS = true, -- Makes shiny parts matte (FPS Boost)
	CLEAN_EFFECTS = true,      -- Removes Blur/DepthOfField (Clearer vision + FPS)
}

------------------------------------------------------
-- LIGHTING TUNING
------------------------------------------------------
-- We make the lighting "cheaper" to render, but brighten it so it doesn't look flat.
if CONFIG.REMOVE_SHADOWS then
	Lighting.GlobalShadows = false
	Lighting.ShadowSoftness = 0

	-- Boost ambient light so the game isn't dark without shadows
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
	Lighting.Ambient = Color3.fromRGB(120, 120, 120)
end

if CONFIG.CLEAN_EFFECTS then
	-- Remove expensive "Blur" and "DepthOfField" which lower FPS
	-- But KEEP "ColorCorrection" and "Bloom" so the game style remains
	for _, effect in ipairs(Lighting:GetChildren()) do
		if effect:IsA("BlurEffect") or effect:IsA("DepthOfFieldEffect") then
			effect.Enabled = false
		end
	end
end

------------------------------------------------------
-- OBJECT OPTIMIZER
------------------------------------------------------
local function OptimizeObject(inst)
	if inst:IsA("BasePart") or inst:IsA("MeshPart") then

		-- 1. Disable Shadows (The biggest performance saver)
		-- The part is still visible, but the sun won't calculate a shadow for it.
		if CONFIG.REMOVE_SHADOWS then
			inst.CastShadow = false
		end

		-- 2. Remove Reflection (Shiny objects are hard to render)
		if CONFIG.REMOVE_REFLECTIONS then
			inst.Reflectance = 0
		end

		-- Note: We do NOT change inst.Material here. 
		-- This keeps your wood looking like wood, and grass looking like grass.

	elseif inst:IsA("ParticleEmitter") or inst:IsA("Fire") or inst:IsA("Smoke") then
		-- Optional: Lower particle count instead of removing them
		-- inst.Rate = inst.Rate / 2 
	end
end

------------------------------------------------------
-- EXECUTION
------------------------------------------------------

-- 1. Optimize existing world (Runs once on load)
task.spawn(function()
	-- Chunk the work so the game doesn't freeze while loading
	for i, obj in ipairs(Workspace:GetDescendants()) do
		OptimizeObject(obj)
		if i % 300 == 0 then task.wait() end
	end
end)

-- 2. Optimize new parts (StreamingEnabled compatible)
Workspace.DescendantAdded:Connect(function(obj)
	-- Short delay to let the object properties load first
	task.delay(0.1, function()
		OptimizeObject(obj)
	end)
end)

print(":: Visual Optimizer: High FPS / High Quality ::")