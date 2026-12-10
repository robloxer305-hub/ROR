-- Shared deterministic resolver for the ProfileService ModuleScript.
-- The search order is preserved so existing installations keep their current behavior.

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Resolver = {}

local function findModuleIn(container: Instance): ModuleScript?
	local direct = container:FindFirstChild("ProfileService")
	if direct and direct:IsA("ModuleScript") then
		return direct
	end

	local nested = container:FindFirstChild("ProfileService", true)
	if nested and nested:IsA("ModuleScript") then
		return nested
	end

	return nil
end

function Resolver.findModule(): ModuleScript
	local moduleScript = findModuleIn(ServerScriptService)
		or findModuleIn(ServerStorage)
		or findModuleIn(ReplicatedStorage)
		or findModuleIn(game)

	if not moduleScript then
		error("ProfileService ModuleScript not found in ServerScriptService, ServerStorage, ReplicatedStorage, or DataModel.")
	end

	return moduleScript
end

function Resolver.requireModule(): any
	return require(Resolver.findModule())
end

return table.freeze(Resolver)
