--// Service Variables
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

--// UI Variables
local GUI = script.Parent
local EXPBAR = GUI:WaitForChild("Expbar") -- the fill bar

--// Player Stats
local PLR = Players.LocalPlayer
local STATS = PLR:WaitForChild("Stats")
local EXP = STATS:WaitForChild("Exp")
local LEVEL = STATS:WaitForChild("Level")

--// Other Variables
local TweenInfoBar = TweenInfo.new(.1, Enum.EasingStyle.Linear, Enum.EasingDirection.In)

local BASE_EXP_REQUIRED = 100
local EXP_GROWTH_RATE = 1.25

-- Capture the designed full-size of the bar so we scale up to this, not to 1
local FULL_X_SCALE = EXPBAR.Size.X.Scale
local FULL_X_OFFSET = EXPBAR.Size.X.Offset

--// Helper Functions
local function getExpRequired(level)
	return math.floor(BASE_EXP_REQUIRED * (EXP_GROWTH_RATE ^ (level - 1)))
end

local function updateExp()
	local required = getExpRequired(LEVEL.Value)
	local ratio = math.clamp(EXP.Value / required, 0, 1)

	local currentYScale = EXPBAR.Size.Y.Scale
	local currentYOffset = EXPBAR.Size.Y.Offset
	local tween = TweenService:Create(EXPBAR, TweenInfoBar, {
		Size = UDim2.new(FULL_X_SCALE * ratio, 0, currentYScale, currentYOffset)
	})
	tween:Play()

end

--// Event Connections
EXP:GetPropertyChangedSignal("Value"):Connect(updateExp)
LEVEL:GetPropertyChangedSignal("Value"):Connect(updateExp)

--// Init
EXPBAR.Size = UDim2.new(0, 0, EXPBAR.Size.Y.Scale, EXPBAR.Size.Y.Offset)
updateExp()
