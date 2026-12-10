local Camera = workspace.CurrentCamera
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local setSettingEvent = ReplicatedStorage:WaitForChild("SetPlayerSetting")

local WIND_DIRECTION = Vector3.new(
	player:GetAttribute("WindDirX") or 1,
	player:GetAttribute("WindDirY") or 0,
	player:GetAttribute("WindDirZ") or 0.3
)
local WIND_SPEED = player:GetAttribute("WindSpeed") or 20
local WIND_POWER = player:GetAttribute("WindPower") or 0.5
local WIND_ENABLED = player:GetAttribute("WindEnabled")
if WIND_ENABLED == nil then WIND_ENABLED = true end

local DEFAULT_SPAWN_RATE = 15
local DEFAULT_LIFETIME = 2


local WindLines = require(script.WindLines)
local WindShake = require(script.WindShake)

WindLines:Init({
	Direction = WIND_DIRECTION;
	Speed = WIND_SPEED;
	Lifetime = DEFAULT_LIFETIME;
	SpawnRate = DEFAULT_SPAWN_RATE;
})

WindShake:SetDefaultSettings({
	WindSpeed = WIND_SPEED;
	WindDirection = WIND_DIRECTION;
	WindPower = WIND_POWER;
})
WindShake:Init()

local function applyWindEnabled(on)
	if on then
		WindLines.SpawnRate = DEFAULT_SPAWN_RATE
		WindLines.Speed = WIND_SPEED
		WindLines.Lifetime = DEFAULT_LIFETIME
		-- restore effective speed/power
		if WindLines.Resume then pcall(function() WindLines:Resume() end) end
		if WindShake.Resume then pcall(function() WindShake:Resume() end) end
		WindShake:UpdateAllObjectSettings({Speed = WIND_SPEED, Power = WIND_POWER})
		WindShake:SetDefaultSettings({Speed = WIND_SPEED, Power = WIND_POWER})
	else
		WindLines.SpawnRate = 0
		WindLines.Speed = 0
		-- force existing streaks to die immediately
		WindLines.Lifetime = 0
		task.defer(function()
			-- keep lifetime at minimal while disabled
			if player:GetAttribute("WindEnabled") == false then
				WindLines.Lifetime = 0.01
			end
		end)
		if WindLines.Pause then pcall(function() WindLines:Pause() end) end
		if WindLines.Clear then pcall(function() WindLines:Clear() end) end
		-- locally mute without changing saved values
		WindShake:UpdateAllObjectSettings({Speed = 0, Power = 0})
		WindShake:SetDefaultSettings({Speed = 0, Power = 0})
		if WindShake.Pause then pcall(function() WindShake:Pause() end) end
	end
end

-- Initialize enabled/disabled state from attribute
applyWindEnabled(WIND_ENABLED == true)

player:GetAttributeChangedSignal("WindEnabled"):Connect(function()
	local on = player:GetAttribute("WindEnabled") ~= false
	applyWindEnabled(on)
end)