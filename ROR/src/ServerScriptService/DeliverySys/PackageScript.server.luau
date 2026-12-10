local toolName = "Package"
local deliveryEvent = game.ReplicatedStorage.Remotes.DeliveryRemote

local function deliverTool(player)
	local backpack = player.Backpack

	if not backpack:FindFirstChild(toolName) then
		local tool = game:GetService("ReplicatedStorage"):WaitForChild("Delivery"):WaitForChild("Package")
		if tool then
			tool = tool:Clone()
			tool.Parent = backpack

			local transparency = NumberSequence.new(0)
			tool.Handle.JobBeam.Transparency = transparency
		else
			print("Tool not found.")
		end
	else
		print("You already have this tool!")
	end
end

deliveryEvent.OnServerEvent:Connect(deliverTool)

game.Players.PlayerAdded:Connect(function(player)
	deliverTool(player)
end)
