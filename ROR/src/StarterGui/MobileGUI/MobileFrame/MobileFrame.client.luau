local UserInputService = game:GetService("UserInputService")

local mobileFrame = script.Parent

local isMobile = UserInputService.TouchEnabled

mobileFrame.Visible = isMobile

if isMobile then
	warn("[MOBILE UI] Enabled")
else
	warn("[MOBILE UI] Disabled (PC Player)")
end
