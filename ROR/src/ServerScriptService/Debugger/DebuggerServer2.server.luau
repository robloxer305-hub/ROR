-- Server Script (ServerScriptService)

local Players = game:GetService("Players")

local function printAttributeSet(header, instance)
	print("---- "..header.." ----")
	for _, name in ipairs(instance:GetAttributes()) do
		print(name, "=", instance:GetAttribute(name))
	end
	if #instance:GetAttributes() == 0 then
		print("No attributes found.")
	end
end

local function handlePlayer(player)
	print("\n=== Player Joined:", player.Name, "===")

	-- Print player-level attributes
	printAttributeSet("Player Attributes", player)

	-- Listen for player attribute changes
	player.AttributeChanged:Connect(function(attr)
		print("Player Attribute Changed:", player.Name, attr, "=", player:GetAttribute(attr))
	end)

	-- Character load
	player.CharacterAdded:Connect(function(character)
		task.wait(0.2) -- allow attributes to load

		print("\n=== Character Spawned For:", player.Name, "===")

		-- Print character attributes
		printAttributeSet("Character Attributes", character)

		-- Listen for character attribute changes
		character.AttributeChanged:Connect(function(attr)
			print("Character Attribute Changed:", player.Name, attr, "=", character:GetAttribute(attr))
		end)
	end)
end

Players.PlayerAdded:Connect(handlePlayer)
