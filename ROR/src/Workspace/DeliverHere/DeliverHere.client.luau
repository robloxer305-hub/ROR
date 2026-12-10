local function onPartTouched(part)
	local player = game.Players.LocalPlayer
	local deliverHere = game.Workspace:WaitForChild("DeliverHere")
	local here = deliverHere.Up:WaitForChild("Here")

	local enabled2 = not here.Enabled
	here.Enabled = enabled2
end

script.Parent.Touched:Connect(onPartTouched)
