local RemoteEvent = game.ReplicatedStorage.Remotes:WaitForChild("Opengui") --Variable for the Remote Event in Replicated Storage

RemoteEvent.OnClientEvent:Connect(function() --Code runs when the Remote Event is fired
	script.Parent.Frame.Visible = true --Makes the frame visible
end)