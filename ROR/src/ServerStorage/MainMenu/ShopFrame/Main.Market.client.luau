-- LocalScript under your ScreenGui (or parent of buttons+frames)

-- grab the GUI elements
local screenGui        = script.Parent
local CharachterShopFrame    = screenGui:WaitForChild("CharachterShopFrame")
local ShopFrame         = screenGui:WaitForChild("ShopFrame")
local GamePassFrame       = screenGui:WaitForChild("GamePassFrame")

local ClothesButton   = screenGui:WaitForChild("ClothesButton")
local EmotesButton        = screenGui:WaitForChild("EmotesButton")
local spinsButton      = screenGui:WaitForChild("SpinsButton")

-- utility to show one frame and hide the rest
local function showOnly(targetFrame)
	CharachterShopFrame.Visible = (targetFrame == CharachterShopFrame)
	ShopFrame.Visible      = (targetFrame == ShopFrame)
	GamePassFrame.Visible    = (targetFrame == GamePassFrame)
end

-- wire up the buttons
ClothesButton.MouseButton1Click:Connect(function()
	showOnly(CharachterShopFrame)
end)

EmotesButton.MouseButton1Click:Connect(function()
	showOnly(ShopFrame)
end)

spinsButton.MouseButton1Click:Connect(function()
	showOnly(GamePassFrame)
end)

-- optionally: initialize to show one by default
showOnly(CharachterShopFrame)
