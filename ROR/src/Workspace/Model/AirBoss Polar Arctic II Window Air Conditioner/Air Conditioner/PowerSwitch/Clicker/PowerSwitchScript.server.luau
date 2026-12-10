IsOn = 0
function onClicked()
	if IsOn == 0 then
	IsOn = 1
	script.Parent.Click:Play()	
 	script.Parent.Parent.Speed1.Transparency = 0
	script.Parent.Parent.Speed2.Transparency = 1
 	script.Parent.Parent.Speed3.Transparency = 1
 	script.Parent.Parent.ACon.Transparency = 0
 	script.Parent.Parent.ACoff.Transparency = 1

	script.Parent.Parent.IsOn.Value = 1
	elseif IsOn == 1 then
	IsOn = 2
	script.Parent.Click:Play()		
 	script.Parent.Parent.Speed1.Transparency = 0
	script.Parent.Parent.Speed2.Transparency = 0
 	script.Parent.Parent.Speed3.Transparency = 1
	script.Parent.Parent.IsOn.Value = 2
	elseif IsOn == 2 then
	IsOn = 3
	script.Parent.Click:Play()		
 	script.Parent.Parent.Speed1.Transparency = 0
	script.Parent.Parent.Speed2.Transparency = 0
 	script.Parent.Parent.Speed3.Transparency = 0
	script.Parent.Parent.IsOn.Value = 3
	elseif IsOn == 3 then
	IsOn = 0
	script.Parent.Click:Play()		
 	script.Parent.Parent.Speed1.Transparency = 1
	script.Parent.Parent.Speed2.Transparency = 1
 	script.Parent.Parent.Speed3.Transparency = 1
 	script.Parent.Parent.ACon.Transparency = 1
 	script.Parent.Parent.ACoff.Transparency = 0
	script.Parent.Parent.IsOn.Value = 0	
	end
end
script.Parent.ClickDetector.MouseClick:connect(onClicked)