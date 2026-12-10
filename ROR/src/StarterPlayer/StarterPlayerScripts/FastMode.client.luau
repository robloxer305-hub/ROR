local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

-- State caches so we can restore when FastMode is OFF
local original = {
	decals = {},        -- [Instance] = transparency
	textures = {},      -- [Instance] = transparency
	effects = {},       -- [Instance] = enabled
	post = {},          -- [Instance] = enabled (Lighting post effects)
	render = {},        -- [MeshPart] = RenderFidelity
}

local conns = {}

local function safeSet(obj, prop, value)
	local ok = pcall(function()
		obj[prop] = value
	end)
	return ok
end

local function isEffect(inst)
	return inst:IsA("ParticleEmitter")
		or inst:IsA("Beam")
		or inst:IsA("Trail")
		or inst:IsA("Fire")
		or inst:IsA("Smoke")
		or inst:IsA("Sparkles")
end

local function isPostEffect(inst)
	return inst:IsA("BloomEffect")
		or inst:IsA("DepthOfFieldEffect")
		or inst:IsA("ColorCorrectionEffect")
		or inst:IsA("SunRaysEffect")
		or inst:IsA("BlurEffect")
end

local function applyToInstance(inst)
	-- Decal / Texture: hide via Transparency = 1
	if inst:IsA("Decal") then
		if original.decals[inst] == nil then original.decals[inst] = inst.Transparency end
		safeSet(inst, "Transparency", 1)
		return
	end
	if inst:IsA("Texture") then
		if original.textures[inst] == nil then original.textures[inst] = inst.Transparency end
		safeSet(inst, "Transparency", 1)
		return
	end
	-- Effects: turn off Enabled
	if isEffect(inst) then
		if original.effects[inst] == nil then original.effects[inst] = inst.Enabled end
		safeSet(inst, "Enabled", false)
		return
	end
	-- MeshPart: lower render fidelity
	if inst:IsA("MeshPart") then
		if original.render[inst] == nil then original.render[inst] = inst.RenderFidelity end
		safeSet(inst, "RenderFidelity", Enum.RenderFidelity.Performance)
		return
	end
end

local function applyToLightingChild(inst)
	if isPostEffect(inst) then
		if original.post[inst] == nil then original.post[inst] = inst.Enabled end
		safeSet(inst, "Enabled", false)
	end
end

local function applyFastMode()
	-- Workspace content
	for _, d in ipairs(Workspace:GetDescendants()) do
		applyToInstance(d)
	end
	-- Lighting post effects
	for _, c in ipairs(Lighting:GetChildren()) do
		applyToLightingChild(c)
	end
	-- Additional lighting scalars for perf (client-side)
	safeSet(Lighting, "GlobalShadows", false)
	pcall(function()
		Lighting.EnvironmentSpecularScale = 0
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.Brightness = math.min(Lighting.Brightness, 1)
	end)
	pcall(function()
		Workspace.Terrain.WaterWaveSize = 0
		Workspace.Terrain.WaterWaveSpeed = 0
		Workspace.Terrain.WaterTransparency = 1
	end)
	-- Hook new additions while ON
	conns[#conns+1] = Workspace.DescendantAdded:Connect(applyToInstance)
	conns[#conns+1] = Lighting.ChildAdded:Connect(applyToLightingChild)
end

local function restoreInstance(inst)
	if original.decals[inst] ~= nil then
		safeSet(inst, "Transparency", original.decals[inst])
		original.decals[inst] = nil
		return
	end
	if original.textures[inst] ~= nil then
		safeSet(inst, "Transparency", original.textures[inst])
		original.textures[inst] = nil
		return
	end
	if original.effects[inst] ~= nil then
		safeSet(inst, "Enabled", original.effects[inst])
		original.effects[inst] = nil
		return
	end
	if original.render[inst] ~= nil then
		safeSet(inst, "RenderFidelity", original.render[inst])
		original.render[inst] = nil
		return
	end
end

local function clearConnections()
	for _, c in ipairs(conns) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(conns)
end

local function restoreFastMode()
	-- Restore tracked instances
	for inst, _ in pairs(original.decals) do restoreInstance(inst) end
	for inst, _ in pairs(original.textures) do restoreInstance(inst) end
	for inst, _ in pairs(original.effects) do restoreInstance(inst) end
	for inst, _ in pairs(original.post) do
		safeSet(inst, "Enabled", original.post[inst])
		original.post[inst] = nil
	end
	for inst, _ in pairs(original.render) do restoreInstance(inst) end
	clearConnections()
	-- Optionally restore Lighting scalars partially (keep conservative)
	pcall(function()
		Lighting.EnvironmentSpecularScale = 1
		Lighting.EnvironmentDiffuseScale = 1
	end)
end

local function setFastMode(on)
	if on then
		applyFastMode()
	else
		restoreFastMode()
	end
end

-- Initialize from attribute
local function isOn()
	return player:GetAttribute("FastMode") == true
end
setFastMode(isOn())

-- React to changes
player:GetAttributeChangedSignal("FastMode"):Connect(function()
	setFastMode(isOn())
end)
