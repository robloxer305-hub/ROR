--!nocheck
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local PLACE_FILE = "ROR.rbxl"
local OUTPUT_DIR = "src"

local ALLOWED_SERVICES = {
	Workspace = true,
    NetworkClient = true,
	ReplicatedFirst = true,
	ReplicatedStorage = true,
	ServerScriptService = true,
	ServerStorage = true,
	StarterGui = true,
	StarterPack = true,
	StarterPlayer = true,
	Lighting = true,
	SoundService = true,
	Teams = true,
	TextChatService = true,
	Players = true,
	MaterialService = true,
}

local function sanitizeName(name: string): string
	local cleaned = name:gsub('[<>:"/\\|%?%*]', "_")
	return cleaned ~= "" and cleaned or "Unnamed"
end

local function cleanDir(dirPath: string)
	if not fs.isDir(dirPath) then
		return
	end
	for _, entry in fs.readDir(dirPath) do
		local fullPath = `{dirPath}/{entry}`
		if fs.isDir(fullPath) then
			cleanDir(fullPath)
			fs.removeDir(fullPath)
		else
			fs.removeFile(fullPath)
		end
	end
end

local function dumpInstance(instance: any, currentPath: string)
	local safeName = sanitizeName(instance.Name)

	if instance:IsA("Script") or instance:IsA("LocalScript") or instance:IsA("ModuleScript") then
		local suffix = if instance:IsA("LocalScript")
			then ".client.luau"
			elseif instance:IsA("ModuleScript") then ".luau"
			else ".server.luau"

		local children = instance:GetChildren()
		if #children > 0 then
			local folderPath = `{currentPath}/{safeName}`
			fs.writeDir(folderPath)
			fs.writeFile(`{folderPath}/init{suffix}`, instance.Source or "")
			for _, child in children do
				dumpInstance(child, folderPath)
			end
		else
			fs.writeFile(`{currentPath}/{safeName}{suffix}`, instance.Source or "")
		end
	elseif instance:IsA("Folder") or instance:IsA("StarterPlayerScripts") or instance:IsA("StarterCharacterScripts") then
		local folderPath = `{currentPath}/{safeName}`
		fs.writeDir(folderPath)
		for _, child in instance:GetChildren() do
			dumpInstance(child, folderPath)
		end
	else
		local children = instance:GetChildren()
		if #children > 0 then
			local folderPath = `{currentPath}/{safeName}`
			fs.writeDir(folderPath)
			for _, child in children do
				dumpInstance(child, folderPath)
			end
		end
	end
end

print("Reading " .. PLACE_FILE .. "...")
local raw = fs.readFile(PLACE_FILE)
print("Deserializing place...")
local place = roblox.deserializePlace(raw)

print("Cleaning " .. OUTPUT_DIR .. "...")
cleanDir(OUTPUT_DIR)
fs.writeDir(OUTPUT_DIR)

for _, service in place:GetChildren() do
	if ALLOWED_SERVICES[service.Name] then
		local serviceName = sanitizeName(service.Name)
		local serviceDir = `{OUTPUT_DIR}/{serviceName}`
		fs.writeDir(serviceDir)
		for _, child in service:GetChildren() do
			dumpInstance(child, serviceDir)
		end
	end
end

print("Done! Cleaned ./src and extracted only allowed services.")