local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local backpack = player:WaitForChild("Backpack")
local stylesFolder = ReplicatedStorage:WaitForChild("Styles")
local label = script.Parent

local function updateStyle()
	local foundStyle = "None"

	-- Look through everything in the inventory
	for _, item in ipairs(backpack:GetChildren()) do
		-- Check if the item is a tool AND exists in the Styles folder
		if item:IsA("Tool") and stylesFolder:FindFirstChild(item.Name) then
			foundStyle = item.Name
			break -- Stop searching once we find the style
		end
	end

	label.Text = "Style: " .. foundStyle
end

-- Update whenever items are added or removed from inventory
backpack.ChildAdded:Connect(updateStyle)
backpack.ChildRemoved:Connect(updateStyle)

-- Run once at the start
updateStyle()