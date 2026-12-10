local NEVER_BREAK_JOINTS = false

local function CallOnChildren(instance, callback)
	callback(instance)
	for _, child in ipairs(instance:GetChildren()) do
		CallOnChildren(child, callback)
	end
end

local function GetNearestParent(instance, className)
	local ancestor = instance
	repeat
		ancestor = ancestor.Parent
		if ancestor == nil then
			return nil
		end
	until ancestor:IsA(className)
	return ancestor
end

local function GetBricks(startInstance)
	local list = {}
	CallOnChildren(startInstance, function(item)
		if item:IsA("BasePart") then
			table.insert(list, item)
		end
	end)
	return list
end

local function Modify(instance, values)
	assert(type(values) == "table")
	for index, value in pairs(values) do
		if type(index) == "number" then
			value.Parent = instance
		else
			instance[index] = value
		end
	end
	return instance
end

local function Make(classType, properties)
	return Modify(Instance.new(classType), properties)
end

local Surfaces = {"TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface"}
local HingSurfaces = {"Hinge", "Motor", "SteppingMotor"}

local function HasWheelJoint(part)
	for _, surfaceName in ipairs(Surfaces) do
		for _, hingeName in ipairs(HingSurfaces) do
			if part[surfaceName].Name == hingeName then
				return true
			end
		end
	end
	return false
end

local function ShouldBreakJoints(part)
	if NEVER_BREAK_JOINTS then
		return false
	end
	if HasWheelJoint(part) then
		return false
	end
	local connected = part:GetConnectedParts()
	if #connected == 1 then
		return false
	end
	for _, item in ipairs(connected) do
		if HasWheelJoint(item) then
			return false
		elseif not item:IsDescendantOf(script.Parent) then
			return false
		end
	end
	return true
end

local function WeldTogether(part0, part1, jointType)
	jointType = jointType or "Weld"
	local relativeValue = part1:FindFirstChild("qRelativeCFrameWeldValue")
	local newWeld = part1:FindFirstChild("qCFrameWeldThingy") or Instance.new(jointType)
	Modify(newWeld, {
		Name = "qCFrameWeldThingy";
		Part0 = part0;
		Part1 = part1;
		C0 = CFrame.new();
		C1 = relativeValue and relativeValue.Value or part1.CFrame:ToObjectSpace(part0.CFrame);
		Parent = part1;
	})
	if not relativeValue then
		Make("CFrameValue", {
			Parent = part1;
			Name = "qRelativeCFrameWeldValue";
			Archivable = true;
			Value = newWeld.C1;
		})
	end
	return newWeld
end

local function WeldParts(parts, mainPart, jointType, doNotUnanchor)
	for _, part in ipairs(parts) do
		if ShouldBreakJoints(part) then
			part:BreakJoints()
		end
	end
	for _, part in ipairs(parts) do
		if part ~= mainPart then
			WeldTogether(mainPart, part, jointType, mainPart)
		end
	end
	if not doNotUnanchor then
		for _, part in ipairs(parts) do
			part.Anchored = false
		end
		mainPart.Anchored = false
	end
end

local function PerfectionWeld()
	local tool = GetNearestParent(script, "Tool")
	local parts = GetBricks(script.Parent)
	local primaryPart = tool and tool:FindFirstChild("Handle") and tool.Handle:IsA("BasePart") and tool.Handle
		or script.Parent:IsA("Model") and script.Parent.PrimaryPart
		or parts[1]
	if primaryPart then
		WeldParts(parts, primaryPart, "Weld", false)
	else
		warn("qWeld - Unable to weld part")
	end
	return tool
end

local tool = PerfectionWeld()
if tool and script.ClassName == "Script" then
	script.Parent.AncestryChanged:Connect(function()
		PerfectionWeld()
	end)
end
