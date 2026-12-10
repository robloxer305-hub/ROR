-- DamagePopup_Server.lua
-- Server-side damage numbers with projectile-style fall
-- No remotes, no fading

local TweenService = game:GetService("TweenService")

-------------------------------------------------
-- DAMAGE POPUP
-------------------------------------------------

local function createDamagePopup(hrp, damage)
	if not hrp or not hrp.Parent then return end

	-- BillboardGui
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "DamagePopup"
	billboard.Size = UDim2.fromScale(2.5, 1)
	billboard.AlwaysOnTop = true
	billboard.Adornee = hrp
	billboard.StudsOffset = Vector3.new(0, 0.5, 0)
	billboard.Parent = workspace

	-- Text
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "-" .. damage
	text.TextScaled = true
	text.Font = Enum.Font.Michroma
	text.TextColor3 = Color3.fromRGB(255, 80, 80)
	text.TextStrokeTransparency = 0.15
	text.TextStrokeColor3 = Color3.new(0, 0, 0)
	text.Parent = billboard

	-- Motion values
	local x = math.random(-30, 30) / 10      -- horizontal distance
	local peakY = math.random(30, 36) / 10   -- height
	local fallY = -4.5                       -- how far it falls down

	-- 1) Launch out of HRP
	local launchTween = TweenService:Create(
		billboard,
		TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ StudsOffset = Vector3.new(x, peakY, 0) }
	)

	-- 2) Small apex hang
	local hangTween = TweenService:Create(
		billboard,
		TweenInfo.new(0.12, Enum.EasingStyle.Linear),
		{ StudsOffset = Vector3.new(x * 1.1, peakY - 0.2, 0) }
	)

	-- 3) Gravity fall
	local fallTween = TweenService:Create(
		billboard,
		TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ StudsOffset = Vector3.new(x * 1.6, fallY, 0) }
	)

	-- Play safely after replication
	task.defer(function()
		launchTween:Play()
		launchTween.Completed:Once(function()
			hangTween:Play()
			hangTween.Completed:Once(function()
				fallTween:Play()
			end)
		end)
	end)

	-- Cleanup
	task.delay(1.6, function()
		if billboard then
			billboard:Destroy()
		end
	end)
end

-------------------------------------------------
-- HUMANOID HOOK
-------------------------------------------------

local function hookHumanoid(humanoid)
	local lastHealth = humanoid.Health

	humanoid.HealthChanged:Connect(function(newHealth)
		if newHealth < lastHealth then
			local damage = math.floor(lastHealth - newHealth)
			if damage > 0 then
				local character = humanoid.Parent
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				if hrp then
					createDamagePopup(hrp, damage)
				end
			end
		end
		lastHealth = newHealth
	end)
end

-------------------------------------------------
-- EXISTING HUMANOIDS
-------------------------------------------------

for _, obj in ipairs(workspace:GetDescendants()) do
	if obj:IsA("Humanoid") then
		hookHumanoid(obj)
	end
end

-------------------------------------------------
-- NEW HUMANOIDS
-------------------------------------------------

workspace.DescendantAdded:Connect(function(obj)
	if obj:IsA("Humanoid") then
		hookHumanoid(obj)
	end
end)
