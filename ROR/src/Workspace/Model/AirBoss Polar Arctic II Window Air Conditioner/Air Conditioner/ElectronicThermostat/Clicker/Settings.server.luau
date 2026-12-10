ThermostatSetting = 0
function onClicked()
	if ThermostatSetting == 0 then
		
	ThermostatSetting = 1 -- Mild
	
	script.Parent.Click:Play()	
 	script.Parent.Parent.Cool0.Transparency = 1
	script.Parent.Parent.Cool1.Transparency = 1
 	script.Parent.Parent.Mild0.Transparency = 0
	script.Parent.Parent.Mild1.Transparency = 0	
 	script.Parent.Parent.Heat0.Transparency = 1
	script.Parent.Parent.Heat1.Transparency = 1	
	
	script.Parent.Parent.ThermostatSetting.Value = 1
		
	elseif ThermostatSetting == 1 then

	ThermostatSetting = 2 -- Heat
	script.Parent.Click:Play()	
 	script.Parent.Parent.Cool0.Transparency = 1
	script.Parent.Parent.Cool1.Transparency = 1
 	script.Parent.Parent.Mild0.Transparency = 1
	script.Parent.Parent.Mild1.Transparency = 1	
 	script.Parent.Parent.Heat0.Transparency = 0
	script.Parent.Parent.Heat1.Transparency = 0		

	script.Parent.Parent.ThermostatSetting.Value = 2
		
	elseif ThermostatSetting == 2 then		
		
	ThermostatSetting = 0 -- Back to Cool
	
	script.Parent.Click:Play()
 	script.Parent.Parent.Cool0.Transparency = 0
	script.Parent.Parent.Cool1.Transparency = 0
 	script.Parent.Parent.Mild0.Transparency = 1
	script.Parent.Parent.Mild1.Transparency = 1	
 	script.Parent.Parent.Heat0.Transparency = 1
	script.Parent.Parent.Heat1.Transparency = 1				

	script.Parent.Parent.ThermostatSetting.Value = 0		
	
	end
end
script.Parent.ClickDetector.MouseClick:connect(onClicked)