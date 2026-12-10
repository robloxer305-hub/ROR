Switch = script.Parent.Parent.PowerSwitch.IsOn
Motor = script.Parent.Motor

function Active()
	if Switch.Value == 1 then
		Motor.MotorSound:Play()
		Motor.MotorSound.PlaybackSpeed = 0
		
			while true do
			Motor.BottomParamB = Motor.BottomParamB + 0.01
			Motor.MotorSound.PlaybackSpeed =  Motor.BottomParamB
			wait()
			if  Motor.BottomParamB >= 1.35 then break end
			if Switch.Value == 2 then break end			
			end	
			
	elseif Switch.Value == 2 then
		Motor.MotorSound:Play()
		
			while true do
			Motor.BottomParamB = Motor.BottomParamB + 0.0075
			Motor.MotorSound.PlaybackSpeed =  Motor.BottomParamB
			wait()
			if  Motor.BottomParamB >= 1.7 then break end
			if Switch.Value == 3 then break end			
			end	
			
	elseif Switch.Value == 3 then
		Motor.MotorSound:Play()
		
			while true do
			Motor.BottomParamB = Motor.BottomParamB + 0.0075
			Motor.MotorSound.PlaybackSpeed =  Motor.BottomParamB
			wait()
			if  Motor.BottomParamB >= 2.15 then break end
			if Switch.Value == 0 then break end			
			end				
							
	elseif Switch.Value == 0 then
		
			while true do
			script.Parent.Motor.BottomParamB = Motor.BottomParamB - 0.025
			Motor.MotorSound.PlaybackSpeed =  Motor.BottomParamB
			wait()
			if Switch.Value == 1 then break end
			if Motor.BottomParamB <= 0 then break end
			end
			Motor.BottomParamB = 0
	end
	end
Switch.Changed:connect(Active)