local lightpart = script.Parent
local pointlight = lightpart.SpotLight

while true do
	wait(0.1)
	if game.Lighting:GetMinutesAfterMidnight() > 6 * 60 then
		lightpart.Material = Enum.Material.Plastic
		pointlight.Enabled = false
	end
	if game.Lighting:GetMinutesAfterMidnight() > 18 * 60 then
				lightpart.Material = Enum.Material.Neon
		pointlight.Enabled = true
	end
end