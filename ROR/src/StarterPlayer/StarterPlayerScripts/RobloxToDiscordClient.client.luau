local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local ChatRemote = ReplicatedStorage:WaitForChild("ChatRemote")

ChatRemote.OnClientEvent:Connect(function(playerName, message)
	-- Display as system message in Roblox chat
	StarterGui:SetCore("ChatMakeSystemMessage", {
		Text = "["..playerName.."]: "..message;
		Color = Color3.fromRGB(0, 255, 255);
		Font = Enum.Font.SourceSansBold;
		TextSize = 18;
	})
end)
