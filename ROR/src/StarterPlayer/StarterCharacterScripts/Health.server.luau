local hum : Humanoid = script.Parent.Humanoid
local lasthealth = 100
local healtimer = 20

hum.HealthChanged:Connect(function(health)
	if lasthealth < health then
		healtimer = 10
	end
	
	lasthealth = health
end)

while task.wait(1) do
	if script.Parent:HasTag('Knocked') then
		continue
	end
	
	healtimer -= 1
	
	if healtimer <= 0 then
		hum.Health += 1
	end
end