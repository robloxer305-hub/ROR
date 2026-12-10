script:WaitForChild("Seat")
local C=game.Players.LocalPlayer.Character
local S=script.Seat.Value
local A=C.Animate
local WS={}
local HW={}

local LeanIn={
CFrame.new(0, 1.14900017, 0.258000016, 1, -3.31787385e-016, 1.88165849e-015, 2.97155396e-022, 0.98480773, 0.173648193, -1.9106861e-015, -0.173648193, 0.98480773), --Torso
CFrame.new(0, 1.49988317, -0.000556647778, 1, -4.76759258e-023, -3.2423824e-023, 4.46686114e-023, 0.99619472, -0.087155737, 3.64556732e-023, 0.087155737, 0.99619472), --Head
CFrame.new(-1.43356705, 0.265303612, -0.707622886, 0.987688363, -0.156433478, 3.03756634e-023, 0.050929904, 0.321556747, -0.945509553, 0.147911251, 0.933868766, 0.325564921), --Larm
CFrame.new(1.43356705, 0.265304089, -0.707622886, 0.987688363, 0.156433567, 4.2382986e-008, -0.0509298891, 0.321556747, -0.945509553, -0.14791134, 0.933868766, 0.325564921), --Rarm
CFrame.new(-0.96213913, -1.80122519, -1.02161586, 0.992545903, -0.120017275, -0.0211622044, 0.121405296, 0.988874793, 0.0858653039, 0.0106216175, -0.0877945423, 0.996074677), --Lleg
CFrame.new(0.96213913, -1.80122495, -1.02161658, 0.992545903, 0.12001726, 0.0211623125, -0.121405274, 0.988874793, 0.0858654827, -0.0106217042, -0.0877947211, 0.996074677) --Rleg
}

local LeanRight={
CFrame.new(0.298854828, 1.12325048, 0.26254034, 0.99619472, 0.087155737, 2.78333623e-009, -0.0858316422, 0.981060266, 0.173647776, 0.0151344389, -0.172987416, 0.984805346), --Torso
CFrame.new(-0.0914306641, 1.53194857, 0.0491700768, 0.862327278, -0.194353044, -0.467576951, 0.125371307, 0.976608455, -0.174722731, 0.49059394, 0.0920472369, 0.866515875), --Head
CFrame.new(-1.48981094, 0.115443468, -0.842987239, 0.993704081, 0.0759108514, 0.0824074224, 0.0527767465, 0.331662595, -0.941921234, -0.0988332182, 0.940336347, 0.325567663), --Larm
CFrame.new(1.29483414, 0.303791523, -0.511669457, 0.960572422, 0.273474187, 0.0501292087, -0.00622838736, 0.201421723, -0.979485035, -0.277960151, 0.940551579, 0.195182949), --Rarm
CFrame.new(-1.11898804, -1.88069582, -1.00439596, 0.974427938, -0.223244309, -0.0255650152, 0.224480718, 0.972204685, 0.0665403977, 0.00999965332, -0.0705775172, 0.997453749), --Lleg
CFrame.new(1.15502548, -1.77824378, -0.932802498, 0.927668929, 0.372922808, -0.0189763606, -0.372866631, 0.927862644, 0.00654045027, 0.0200464074, 0.00100833306, 0.999797344) --Rleg
}
local LeanLeft={
CFrame.new(-0.298854828, 1.12325048, 0.26254034, 0.99619472, -0.087155737, -2.783338e-009, 0.0858316422, 0.981060266, 0.173647776, -0.0151344389, -0.172987431, 0.984805346), --Torso
CFrame.new(0.0914344788, 1.53194904, 0.0491700768, 0.862327337, 0.194353044, 0.467576921, -0.125371307, 0.976608455, -0.174722746, -0.49059394, 0.0920472294, 0.866515934), --Head
CFrame.new(-1.29483414, 0.303792, -0.511669338, 0.960572362, -0.273474187, -0.0501292087, 0.00622837245, 0.201421723, -0.979485035, 0.277960181, 0.940551579, 0.195182949), --Larm
CFrame.new(1.48981094, 0.115444183, -0.842987359, 0.993704081, -0.0759108514, -0.0824074224, -0.0527767465, 0.331662595, -0.941921234, 0.0988332108, 0.940336347, 0.325567663), --Rarm
CFrame.new(-1.15502548, -1.77824354, -0.932802379, 0.927668929, -0.372922808, 0.0189763606, 0.37286666, 0.927862644, 0.00654044235, -0.0200464055, 0.00100832386, 0.999797344), --Lleg
CFrame.new(1.11898804, -1.88069534, -1.00439596, 0.974427938, 0.223244309, 0.0255650133, -0.224480718, 0.972204685, 0.0665403903, -0.00999965239, -0.0705775023, 0.997453749) --Rleg
}

local Idle={
CFrame.new(0.566169739, 0.894453526, 0.302883625, 0.984807789, 0.173648164, -5.16676948e-007, -0.171010077, 0.96984601, 0.17364642, 0.030153539, -0.17101185, 0.984807968), --Torso
CFrame.new(-0.138946533, 1.558671, -0.0179908276, 0.984807789, -0.172987387, 0.0151342805, 0.173648164, 0.981060147, -0.0858334228, -5.16676948e-007, 0.0871539414, 0.99619478), --Head
CFrame.new(-1.59151077, 0.189359188, -0.726816714, 0.952456295, 0.258902967, 0.160618037, 0.0754599869, 0.310294151, -0.947641015, -0.295186609, 0.914704621, 0.276007742), --Larm
CFrame.new(1.11422348, 0.44413662, -0.756388962, 0.885705829, 0.44919309, 0.117280558, 0.0694727823, 0.12153586, -0.990154266, -0.459024459, 0.885129809, 0.0764425397), --Rarm
CFrame.new(-1.23868942, -1.78679085, -0.829940856, 0.956385612, -0.291406542, 0.0202232152, 0.291914225, 0.950942159, -0.10244558, 0.0106208036, 0.103877537, 0.99453336), --Lleg
CFrame.new(1.40875244, -2.2126379, -0.607943952, 0.955117106, -0.284095228, 0.0839115456, 0.292021811, 0.950557053, -0.105662294, -0.0497459471, 0.125420481, 0.990855634) --Rleg
}

S.ChildRemoved:connect(function(child) if child.Name=="SeatWeld" then for i,v in pairs(WS) do if v~=0 then if v[4]~=nil then v[4]:Destroy() v[1].Part1=v[5] else if v[2]~=nil then v[1].C0=v[2] v[1].C1=v[3] else v[1]:Destroy() end end end end for i,v in pairs(HW) do v[1]:Destroy() v[2]:Destroy() v[3].Transparency=0 end A.Parent=C A.Disabled=false script:Destroy() end end)
function MW(x,y)
	local WW=Instance.new("Weld",x) WW.Part0=x WW.Part1=y return WW
end


if C:FindFirstChild("HumanoidRootPart")~=nil and C:FindFirstChild("Torso")~=nil then
	A.Disabled=true
	A.Parent=script
	S.SeatWeld.C0=CFrame.new()
	S.SeatWeld.C1=CFrame.new()
	C.HumanoidRootPart.RootJoint.Part1=nil
	table.insert(WS,{C.HumanoidRootPart.RootJoint,C.HumanoidRootPart.RootJoint.C0,C.HumanoidRootPart.RootJoint.C1,MW(C.HumanoidRootPart,C.Torso),C.Torso})
	if C.Torso:FindFirstChild("Neck")~=nil then
		local H=C.Head:Clone()
		H.Parent=S.Parent
		local WH=MW(C.Torso,H)
		WH.C0=C.Torso.Neck.C0
		WH.C1=C.Torso.Neck.C0
		C.Head.Transparency=1
		table.insert(HW,{H,WH,C.Head})
		table.insert(WS,{WH,nil,nil,nil,nil})
		for i,v in pairs(C.Head:GetChildren()) do
			if v:IsA("Weld") then
				local pp=v.Part1:Clone()
				pp.Parent=S.Parent
				v.Part1.Transparency=1
				local ww=MW(H,pp)
				ww.C0=v.C0
				ww.C1=v.C1
				table.insert(HW,{pp,ww,v.Part1})
			end
		end	
	else
		table.insert(WS,0)
	end
	if C.Torso:FindFirstChild("Left Shoulder")~=nil then
		C.Torso:FindFirstChild("Left Shoulder").Part1=nil
		table.insert(WS,{C.Torso:FindFirstChild("Left Shoulder"),C.Torso:FindFirstChild("Left Shoulder").C0,C.Torso:FindFirstChild("Left Shoulder").C1,MW(C.Torso,C:FindFirstChild("Left Arm")),C:FindFirstChild("Left Arm")})
	else
		table.insert(WS,0)
	end
	if C.Torso:FindFirstChild("Right Shoulder")~=nil then
		C.Torso:FindFirstChild("Right Shoulder").Part1=nil
		table.insert(WS,{C.Torso:FindFirstChild("Right Shoulder"),C.Torso:FindFirstChild("Right Shoulder").C0,C.Torso:FindFirstChild("Right Shoulder").C1,MW(C.Torso,C:FindFirstChild("Right Arm")),C:FindFirstChild("Right Arm")})
	else
		table.insert(WS,0)
	end
	if C.Torso:FindFirstChild("Left Hip")~=nil then
		C.Torso:FindFirstChild("Left Hip").Part1=nil
		table.insert(WS,{C.Torso:FindFirstChild("Left Hip"),C.Torso:FindFirstChild("Left Hip").C0,C.Torso:FindFirstChild("Left Hip").C1,MW(C.Torso,C:FindFirstChild("Left Leg")),C:FindFirstChild("Left Leg")})
	else
		table.insert(WS,0)
	end
	if C.Torso:FindFirstChild("Right Hip")~=nil then
		C.Torso:FindFirstChild("Right Hip").Part1=nil
		table.insert(WS,{C.Torso:FindFirstChild("Right Hip"),C.Torso:FindFirstChild("Right Hip").C0,C.Torso:FindFirstChild("Right Hip").C1,MW(C.Torso,C:FindFirstChild("Right Leg")),C:FindFirstChild("Right Leg")})
	else
		table.insert(WS,0)
	end
end

for i,v in pairs(WS) do
	if v[4]~=nil then
		v[4].C0=LeanIn[i]
		v[4].C1=CFrame.new()
	else
		v[1].C0=LeanIn[i]
		v[1].C1=CFrame.new()
	end
end

function getC(w,c)
	local ax,ay,az,ar00,ar01,ar02,ar10,ar11,ar12,ar20,ar21,ar22=CFrame.new().components(w.C0)
	local bx,by,bz,br00,br01,br02,br10,ar11,br12,br20,br21,br22=CFrame.new().components(c)
	local ca={ax,ay,az,ar00,ar01,ar02,ar10,ar11,ar12,ar20,ar21,ar22}
	local cb={bx,by,bz,br00,br01,br02,br10,ar11,br12,br20,br21,br22}
	local cd={}
	for i,v in pairs(ca) do
		table.insert(cd,(cb[i]-v)/10)
	end
	return cd
end
function tween(w,cd)
	local cx,cy,cz,cr00,cr01,cr02,cr10,cr11,cr12,cr20,cr21,cr22=CFrame.new().components(w.C0)
	local cc={cx,cy,cz,cr00,cr01,cr02,cr10,cr11,cr12,cr20,cr21,cr22}
	local ce={}
	for i,v in pairs(cc) do
		table.insert(ce,v+cd[i])
	end
	w.C0=CFrame.new(ce[1],ce[2],ce[3],ce[4],ce[5],ce[6],ce[7],ce[8],ce[9],ce[10],ce[11],ce[12])
end
function setPose(p)
	for i,v in pairs(WS) do
		if v[4]~=nil then
			tween(v[4],p[i])
		else
			tween(v[1],p[i])
		end
	end
end
function getPose(p)
	local ps={}
	for i,v in pairs(WS) do
		if v[4]~=nil then
			table.insert(ps,getC(v[4],p[i]))
		else
			table.insert(ps,getC(v[1],p[i]))
		end
	end
	return(ps)
end

local steer=S.Steer
local idling=false
local frame=0
pose=getPose(LeanIn)
while wait() do
	if S.Velocity.Magnitude<3 and not idling then
		idling=true
		frame=0
		pose=getPose(Idle)
	else
		if S.Velocity.Magnitude>3 and (S.Steer~=steer or idling==true) then
			steer=S.Steer
			frame=0
			if steer==0 then
				pose=getPose(LeanIn)
			elseif steer==1 then
				pose=getPose(LeanRight)
			else
				pose=getPose(LeanLeft)
			end
			idling=false
		end
	end
	if frame<10 then
		frame=frame+1
		setPose(pose)
	end
end