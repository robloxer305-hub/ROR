-- You can modify these.

	-- Choose your BrickColors. Use the name, and put it inside quotes like below.
	colortable = {
	"Bright blue",
	"Bright red",
    "Bright green",
	"Bright yellow",
	"Bright orange",
	"Cyan",
	"Bright violet",
	"Carnation pink",
	"white",
	"Brown",
	"Dark stone grey",
	"Black",
	}
	-- Determines what model gets painted.
	tgt = script.Parent
	-- Rename this if your colorable parts are a different name.
	-- Don't use "Part" unless this script is in a paint model.	
	paintpart = "Color"

--  !! This is the uneditable piece. !!

	randomize = math.random(1,#colortable)

for index, child in pairs(tgt:GetChildren()) do -- Generic for, yay!
    if child:IsA("BasePart") and child.Name == paintpart then -- This will root out false positives
	child.BrickColor = BrickColor.new(colortable[randomize])
else end	
end

print("Painted car '" .. tgt.Name  .. "' " .. colortable[randomize] .. ". Destroying script")
script:Destroy()