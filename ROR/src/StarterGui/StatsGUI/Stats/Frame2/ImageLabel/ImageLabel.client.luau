local Players = game:GetService("Players")
local player = Players.LocalPlayer
local imageLabel = script.Parent

-- Configuration for the thumbnail
local userId = player.UserId
local thumbType = Enum.ThumbnailType.HeadShot -- Options: HeadShot, AvatarBust, AvatarThumbnail
local thumbSize = Enum.ThumbnailSize.Size420x420 -- Highest resolution available

-- Fetch the content ID (the URL for the image)
local content, isReady = Players:GetUserThumbnailAsync(userId, thumbType, thumbSize)

-- Apply the image to the label
if isReady then
	imageLabel.Image = content
else
	-- Fallback if the image takes a moment to load
	imageLabel.Image = content 
end