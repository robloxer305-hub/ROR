local RemoteEvent = game.ReplicatedStorage.Remotes:WaitForChild("Opengui2") --Variable for Remote Event
local prox = script.Parent.ProximityPrompt --Variable for Proximity Prompt

prox.Triggered:Connect(function(player) --Code runs when the Player triggers the Proximity Prompt
	RemoteEvent:FireClient(player) --Fires the Remote Event
end)