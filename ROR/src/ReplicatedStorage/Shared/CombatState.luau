local CollectionService = game:GetService("CollectionService")

local CombatState = {}

CombatState.Tags = table.freeze({
	PerfectDodge = "PerfectDodge",
	M1Immunity = "Immunity",
	M2Immunity = "M2Immunity",
	AirImmunity = "AirDown",
	AbilityImmunity = "AbilityImmunity",
})

function CombatState.isPerfectDodging(model: Instance?): boolean
	if not model or not model:IsA("Instance") then
		return false
	end
	if model:FindFirstChild(CombatState.Tags.PerfectDodge) then
		return true
	end
	if model:GetAttribute(CombatState.Tags.PerfectDodge) == true then
		return true
	end
	return CollectionService:HasTag(model, CombatState.Tags.PerfectDodge)
end

function CombatState.createInCombatTracker(duration: number?)
	duration = duration or 30

	local lastHit = setmetatable({}, {__mode = "k"})
	local timers = setmetatable({}, {__mode = "k"})

	local Tracker = {}

	function Tracker.mark(character: Model)
		if not character or character.Parent == nil then
			return
		end

		character:SetAttribute("InCombat", true)
		lastHit[character] = time()

		if timers[character] then
			task.cancel(timers[character])
		end

		timers[character] = task.delay(duration, function()
			if character.Parent then
				character:SetAttribute("InCombat", false)
			end
			lastHit[character] = nil
			timers[character] = nil
		end)
	end

	function Tracker.clear(character: Instance)
		if timers[character] then
			task.cancel(timers[character])
			timers[character] = nil
		end
		lastHit[character] = nil
		if character:IsDescendantOf(workspace) then
			character:SetAttribute("InCombat", false)
		end
	end

	function Tracker.getLastHit(character: Instance): number?
		return lastHit[character]
	end

	return table.freeze(Tracker)
end

return table.freeze(CombatState)
