do
	game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	local StarterGui = game:GetService('StarterGui')
	local Players = game:GetService('Players')
	local function disableBackpack()
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
	end
	disableBackpack()
	local lp = Players.LocalPlayer
	if lp then
		lp.CharacterAdded:Connect(function()
			task.defer(disableBackpack)
		end)
	end

	local CurrentSlotEquipped = ""

	--< variables >--
	local uis = game:GetService("UserInputService")
	local player = game.Players.LocalPlayer
	local char = workspace:WaitForChild(player.Name) -- added WaitForChild
	local bp = player.Backpack
	local hum = char:WaitForChild("Humanoid")

	local frame = script.Parent:WaitForChild("Frame")
	local inventory = script.Parent:WaitForChild("Inventory")
	local ScrollFrame =  inventory.ImageLabel.ScrollingFrame

	frame.Visible = true

	-- Make frame a drop target for placing tools back into toolbar
	pcall(function()
		frame.Active = true
		frame.MouseEnter:Connect(function()
			PasteItem = frame
		end)
		frame.MouseLeave:Connect(function()
			if PasteItem == frame then PasteItem = nil end
		end)
	end)

	--<Properties>--
	local equippedTransparency = 0.6
	local unequippedTrnasparency = 1

	local Dragging = false

	local ItemDragged  =  nil
	local PasteItem = nil

	local mouse =  player:GetMouse()
	local MouseGui = script.Parent:WaitForChild("Template")


	local OwnedTools = {}
	-- Ensure drop targets receive input (must run after inventory/ScrollFrame exist)
	pcall(function()
		if inventory then inventory.Active = true end
		if inventory:FindFirstChild("ImageLabel") then
			inventory.ImageLabel.Active = true
			inventory.ImageLabel.MouseEnter:Connect(function()
				PasteItem = inventory
			end)
			inventory.ImageLabel.MouseLeave:Connect(function()
				if PasteItem == inventory then PasteItem = nil end
			end)
		end
		if ScrollFrame then
			ScrollFrame.Active = true
			ScrollFrame.MouseEnter:Connect(function()
				PasteItem = inventory
			end)
			ScrollFrame.MouseLeave:Connect(function()
				if PasteItem == inventory then PasteItem = nil end
			end)
		end
	end)
	local MaxVisibleSlots = 9 -- Maximum number of slots that can be visible
	local SlotTemplate = frame:FindFirstChild("1") -- Assuming slot 1 exists

	-- Cooldown UI helpers (fixed 68x64 centered overlay shrinking bottom->top)
	local function ensureSlotCooldown(slotBtn)
		if not slotBtn then return end
		-- remove old thin bar if present
		local oldBack = slotBtn:FindFirstChild("CDBack")
		if oldBack then oldBack:Destroy() end
		-- create or get cover
		local cover = slotBtn:FindFirstChild("CDCover")
		if not cover then
			cover = Instance.new("Frame")
			cover.Name = "CDCover"
			-- fixed-size container centered in the slot
			cover.AnchorPoint = Vector2.new(0.5, 0.5)
			cover.Position = UDim2.fromScale(0.5, 0.55)
			cover.Size = UDim2.new(0, 69, 0, 62)
			cover.BackgroundTransparency = 1 -- container transparent; inner fill handles visuals
			cover.BorderSizePixel = 0
			cover.ZIndex = (slotBtn.ZIndex or 1) + 1
			cover.Parent = slotBtn
			-- no UICorner per user request
			-- inner fill that actually animates bottom->top
			local fill = Instance.new("Frame")
			fill.Name = "CDFill"
			fill.AnchorPoint = Vector2.new(0.5, 1)
			fill.Position = UDim2.fromScale(0.5, 1)
			fill.Size = UDim2.new(1, 0, 0, 0) -- hidden by default
			fill.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			fill.BackgroundTransparency = 0.35
			fill.BorderSizePixel = 0
			fill.ZIndex = cover.ZIndex
			fill.Parent = cover
			-- no UICorner per user request
		end
		return cover
	end

	local function updateSlotCooldown(slotBtn, tool)
		local cover = ensureSlotCooldown(slotBtn)
		if not cover then return end
		local fill = cover:FindFirstChild("CDFill")
		if not fill then
			-- recover if missing
			fill = Instance.new("Frame")
			fill.Name = "CDFill"
			fill.AnchorPoint = Vector2.new(0.5, 1)
			fill.Position = UDim2.fromScale(0.5, 1)
			fill.Size = UDim2.new(1, 0, 0, 0)
			fill.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			fill.BackgroundTransparency = 0.35
			fill.BorderSizePixel = 0
			fill.ZIndex = cover.ZIndex
			fill.Parent = cover
			-- no UICorner per user request
		end
		if not tool or tool == "" or not tool:IsA("Tool") then
			fill.Size = UDim2.new(1, 0, 0, 0)
			cover.Visible = false
			return
		end
		local cd = tool:GetAttribute("Cooldown")
		local cdEnd = tool:GetAttribute("CooldownEnd")
		if type(cd) ~= "number" or type(cdEnd) ~= "number" then
			fill.Size = UDim2.new(1, 0, 0, 0)
			cover.Visible = false
			return
		end
		local remain = math.max(0, cdEnd - os.clock())
		local alpha = 0
		if cd > 0 then alpha = math.clamp(remain / cd, 0, 1) end
		if alpha > 0 then
			cover.Visible = true
			fill.Size = UDim2.new(1, 0, alpha, 0)
		else
			fill.Size = UDim2.new(1, 0, 0, 0)
			cover.Visible = false
		end
	end

	-- Function to update the toolbar UI with current tools
	local function UpdateToolbarUI()
		if Dragging then return end
		for i = 1, MaxVisibleSlots do
			local slot = frame:FindFirstChild(tostring(i))
			if slot then
				-- update number label
				if slot:FindFirstChild("Number") then
					slot.Number.Text = tostring(i)
				end
				local tool = OwnedTools[i]
				if tool ~= nil and tool ~= "" then
					slot.Visible = true
					slot.Item.Value = tool
					slot.ToolName.Text = tool.Name
					ensureSlotCooldown(slot)
					updateSlotCooldown(slot, tool)
				else
					slot.Item.Value = nil
					slot.ToolName.Text = ""
					slot.Visible = false
				end
				-- selection highlight
				if CurrentSlotEquipped == i then
					slot:FindFirstChild("Selected").Visible = true
					slot.Transparency = equippedTransparency
				else
					slot:FindFirstChild("Selected").Visible = false
					slot.Transparency = unequippedTrnasparency
				end
			end
		end
	end

	local function PlaceToolIntoToolbar(fromIndex)
		if not fromIndex or not OwnedTools[fromIndex] or OwnedTools[fromIndex] == "" then return end
		local targetIndex = nil
		for i = 1, MaxVisibleSlots do
			if OwnedTools[i] == nil or OwnedTools[i] == "" then
				targetIndex = i
				break
			end
		end
		if targetIndex then
			OwnedTools[targetIndex] = OwnedTools[fromIndex]
			OwnedTools[fromIndex] = ""
			UpdateToolbarUI()
		end
	end

	local function MoveToolToInventory(fromIndex)
		if not fromIndex or not OwnedTools[fromIndex] or OwnedTools[fromIndex] == "" then return end
		local targetIndex = nil
		for i = 10, #OwnedTools do
			if OwnedTools[i] == "" then
				targetIndex = i
				break
			end
		end
		if targetIndex then
			OwnedTools[targetIndex] = OwnedTools[fromIndex]
		else
			table.insert(OwnedTools, OwnedTools[fromIndex])
		end
		OwnedTools[fromIndex] = ""
		UpdateToolbarUI()
	end

	-- Initialize with one empty slot
	table.insert(OwnedTools, "")
	local function SelectToolGui(except,reset,NewTool)
		for i,v in pairs(frame:GetChildren())do
			if v:IsA("ImageButton") then
				v:FindFirstChild("Selected").Visible = false
				v.Transparency = unequippedTrnasparency
			end
		end

		for i,v in pairs(ScrollFrame:GetChildren())do
			if v:IsA("ImageButton")then
				v:FindFirstChild("Selected").Visible = false
			end
		end

		if reset then
			CurrentSlotEquipped = ""
		else
			if char:GetAttribute("Knocked") then return end
			if CurrentSlotEquipped ~= except then
				local selectedPart = frame:FindFirstChild(tostring(except))
				if selectedPart then
					CurrentSlotEquipped = except
					script.Select:Play()
					selectedPart:FindFirstChild("Selected").Visible = true
					selectedPart.Transparency = equippedTransparency
				else
					CurrentSlotEquipped = except
					script.Select:Play()
					local selectedPartScroll = ScrollFrame:FindFirstChild(tostring(except)) or ScrollFrame:WaitForChild(tostring(except), 0.1)
					if selectedPartScroll then
						selectedPartScroll:FindFirstChild("Selected").Visible = true
					end
				end
			elseif CurrentSlotEquipped == except then
				CurrentSlotEquipped = ""
			end
		end
		if  NewTool ==  nil then
			local ToolForEquipping = OwnedTools[CurrentSlotEquipped]
			local shouldEquip = true
			pcall(function()
				if typeof(ToolForEquipping) == "Instance" then
					local isAbility = ToolForEquipping:GetAttribute("IsAbility")
					local ev = ToolForEquipping:FindFirstChild("ActivateAbility")
					if isAbility == true or (ev and ev:IsA("BindableEvent")) then
						shouldEquip = false
					end
				end
			end)
			if shouldEquip then
				script.Toolbar:FireServer(CurrentSlotEquipped,ToolForEquipping)
			end
			-- Fire ability activation directly if the tool exposes the BindableEvent
			pcall(function()
				if typeof(ToolForEquipping) == "Instance" then
					local ev = ToolForEquipping:FindFirstChild("ActivateAbility")
					if ev and ev:IsA("BindableEvent") then
						ev:Fire()
					end
				end
			end)
			-- If it's an ability (not equipping), clear selection visuals so it doesn't look equipped
			if not shouldEquip then
				CurrentSlotEquipped = ""
				UpdateToolbarUI()
			end
		end
	end

	local function ToolAdded(child,parent)
		if child:IsA("Tool") and not table.find(OwnedTools,child) then
			local emptySpot = table.find(OwnedTools,"")
			if emptySpot then
				OwnedTools[emptySpot] = child
			else
				table.insert(OwnedTools,child)
			end

			if parent == char then
				local toolIndex = table.find(OwnedTools,child)
				if toolIndex then
					SelectToolGui(toolIndex,nil,true)
				end
			end

			UpdateToolbarUI()
		end
	end

	local function CheckForTools()
		OwnedTools = {""}
		for i,v in pairs(bp:GetChildren())do
			ToolAdded(v,bp)
		end
		for i,v in pairs(char:GetChildren())do
			ToolAdded(v,char)
		end
		UpdateToolbarUI()
	end

	local function ToolParentChanged()
		for i,v in pairs(OwnedTools)do
			if v ~= "" then
				if v.Parent ~= char and v.Parent ~= bp then
					table.remove(OwnedTools,i)
					if ScrollFrame:FindFirstChild(tostring(i))then
						ScrollFrame:FindFirstChild(tostring(i)):Destroy()
					end
					table.insert(OwnedTools,i,"")
				end
			end
		end
	end

	for i,v in pairs(frame:GetChildren())do
		if v:IsA("ImageButton") then
			v.ToolName.TextScaled = true
			if v.Item.Value ~= nil then
				v.ToolName.Text = tostring(v.Item.Value)
			else
				v.ToolName.Text = ""
			end
		end
	end
	CheckForTools()
	UpdateToolbarUI()

	for i,v in pairs(frame:GetChildren())do
		if v:IsA("ImageButton") then
			v.Item.Changed:Connect(function()
				if v.Item.Value ~= nil then
					v.ToolName.Text = tostring(v.Item.Value)
				else
					v.ToolName.Text = ""
				end
			end)
			v.MouseButton2Click:Connect(function()
				if v.Item.Value ~= nil and inventory.Visible == true then
					local guiPlace = tonumber(v.Name)
					if OwnedTools[#OwnedTools + 1] == nil then
						table.insert(OwnedTools, "")
					end
					if OwnedTools[#OwnedTools] == "" then
						table.remove(OwnedTools, #OwnedTools)
						table.insert(OwnedTools, #OwnedTools + 1, OwnedTools[guiPlace])
						table.remove(OwnedTools, guiPlace)
						table.insert(OwnedTools, guiPlace, "")
						UpdateToolbarUI()
					end
				end
			end)

			v.InputBegan:Connect(function(input)
				if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and inventory.Visible == true and ItemDragged == nil and Dragging == false and v.Item.Value ~= nil then
					Dragging =  true
					v.Visible = false

					ItemDragged = tonumber(v.Name)
					MouseGui.Number.Text = v.Number.Text
					MouseGui.ToolName.Text = v.ToolName.Text
					MouseGui.ToolName.TextScaled = true
					MouseGui.Visible = true
					MouseGui.Position = uis:GetMouseLocation()
				end
			end)		
			v.InputEnded:Connect(function(input)
				if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and Dragging == true and ItemDragged == tonumber(v.Name) then
					Dragging =  false
					v.Visible = true
					v:FindFirstChild("Selected").Visible =  false
					v.Transparency = unequippedTrnasparency
					MouseGui.Visible = false

					if PasteItem == nil then
						-- No explicit target: place into first empty toolbar slot
						PlaceToolIntoToolbar(ItemDragged)
					else
						if PasteItem == inventory then
							MoveToolToInventory(ItemDragged)
						else
							local PasteItemIndex = tonumber(PasteItem.Name)
							if PasteItemIndex then
								table.insert(OwnedTools,PasteItemIndex,OwnedTools[ItemDragged])
								table.remove(OwnedTools,ItemDragged+1)
								table.insert(OwnedTools,ItemDragged+1,OwnedTools[PasteItemIndex+1])
								table.remove(OwnedTools,PasteItemIndex+1)
								v:Destroy()
							else
								-- Dropped on frame/background: place into first empty toolbar slot
								PlaceToolIntoToolbar(ItemDragged)
							end
						end
					end

					ItemDragged = nil
				end
			end)
		end
	end

	uis.InputBegan:Connect(function(Input,GP)
		if (GP) then return end
		local s1 = frame:FindFirstChild("1")
		local s2 = frame:FindFirstChild("2")
		local s3 = frame:FindFirstChild("3")
		local s4 = frame:FindFirstChild("4")
		local s5 = frame:FindFirstChild("5")
		local s6 = frame:FindFirstChild("6")
		local s7 = frame:FindFirstChild("7")
		local s8 = frame:FindFirstChild("8")
		local s9 = frame:FindFirstChild("9")
		if(Input.KeyCode == Enum.KeyCode.One) and s1 and s1.Item.Value ~= nil then
			SelectToolGui(1)
		elseif(Input.KeyCode == Enum.KeyCode.Two) and s2 and s2.Item.Value ~= nil then
			SelectToolGui(2)
		elseif(Input.KeyCode == Enum.KeyCode.Three) and s3 and s3.Item.Value ~= nil then
			SelectToolGui(3)
		elseif(Input.KeyCode == Enum.KeyCode.Four) and s4 and s4.Item.Value ~= nil then	
			SelectToolGui(4)
		elseif(Input.KeyCode == Enum.KeyCode.Five) and s5 and s5.Item.Value ~= nil then
			SelectToolGui(5)
		elseif(Input.KeyCode == Enum.KeyCode.Six) and s6 and s6.Item.Value ~= nil then
			SelectToolGui(6)
		elseif(Input.KeyCode == Enum.KeyCode.Seven) and s7 and s7.Item.Value ~= nil then
			SelectToolGui(7)
		elseif(Input.KeyCode == Enum.KeyCode.Eight) and s8 and s8.Item.Value ~= nil then
			SelectToolGui(8)
		elseif(Input.KeyCode == Enum.KeyCode.Nine) and s9 and s9.Item.Value ~= nil then
			SelectToolGui(9)
		elseif (Input.KeyCode == Enum.KeyCode.Backquote) then

			if inventory.Visible == false and char:GetAttribute("Knocked") then return end
			inventory.Visible = not inventory.Visible

			if inventory.Visible ==  true then
				script.Open:Play()
			end
		elseif (Input.KeyCode == Enum.KeyCode.Backspace) then
			SelectToolGui(1,"true")
		end
	end)

	char.ChildAdded:Connect(function(child)
		ToolAdded(child,char)
	end)

	bp.ChildAdded:Connect(function(child)
		ToolAdded(child,bp)
	end)


	local function upDateToolBar()
		UpdateToolbarUI()
	end


	local function CreateButtonForTool(i,v)
		local template =   inventory.ImageLabel.ScrollingFrame.Template

		local NewButton =  template:Clone()
		NewButton.Parent = template.Parent
		NewButton.Visible =  true
		NewButton.ToolName.Text = tostring(v.Name)
		NewButton.ToolName.TextScaled = true
		NewButton.Name = tostring(i) 

		NewButton.MouseButton2Click:Connect(function()
			if table.find(OwnedTools,"")then
				local NewEmptySpot = table.find(OwnedTools,"")

				if NewEmptySpot < 10 then
					script.Switch:Play()
					table.remove(OwnedTools,NewEmptySpot)
					table.insert(OwnedTools,NewEmptySpot,v)
					table.remove(OwnedTools,i)
					table.insert(OwnedTools,i,"")
					NewButton:Destroy()
				end
			end
		end)

		local gui =  NewButton	

		gui.InputBegan:Connect(function(input)
			if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and inventory.Visible == true and ItemDragged == nil and Dragging == false  then
				Dragging =  true
				gui.Visible = false

				ItemDragged = tonumber(gui.Name)
				MouseGui.Number.Text = ""
				MouseGui.ToolName.Text = gui.ToolName.Text
				MouseGui.ToolName.TextScaled = true
				MouseGui.Visible = true
			end
		end)		
		gui.InputEnded:Connect(function(input)
			if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and Dragging == true and ItemDragged == tonumber(gui.Name) then
				Dragging =  false
				gui.Visible = true
				gui:FindFirstChild("Selected").Visible =  false
				gui.Transparency = unequippedTrnasparency
				MouseGui.Visible = false

				if PasteItem == nil then
					-- No explicit target: place into first empty toolbar slot
					PlaceToolIntoToolbar(ItemDragged)
				else
					if PasteItem == inventory then
						MoveToolToInventory(ItemDragged)
					else
						local PasteItemIndex = tonumber(PasteItem.Name)
						if PasteItemIndex then
							table.insert(OwnedTools,PasteItemIndex,OwnedTools[ItemDragged])
							table.remove(OwnedTools,ItemDragged+1)
							table.insert(OwnedTools,ItemDragged+1,OwnedTools[PasteItemIndex+1])
							table.remove(OwnedTools,PasteItemIndex+1)
							gui:Destroy()
						else
							-- Dropped on frame/background: place into first empty toolbar slot
							PlaceToolIntoToolbar(ItemDragged)
						end
					end
				end

				ItemDragged = nil
			end
		end)
	end


	inventory.MouseEnter:Connect(function()
		PasteItem = inventory
	end)

	inventory.MouseLeave:Connect(function()
		PasteItem = nil
	end)

	for i,gui in pairs(frame:GetChildren()) do
		if gui:IsA("ImageButton")then
			gui.Activated:Connect(function()
				if Dragging then return end
				if inventory.Visible == true then return end
				if gui.Item.Value == nil then return end
				SelectToolGui(tonumber(gui.Name))
			end)

			gui.MouseEnter:Connect(function()
				PasteItem = gui
			end)
			gui.MouseLeave:Connect(function()
				if PasteItem == gui then
					PasteItem = nil
				end
			end)

			gui.MouseButton2Click:Connect(function()
				if gui.Item.Value ~= nil and inventory.Visible == true then
					local guiPlace = tonumber(gui.Name)

					if OwnedTools[10] == ""then
						table.remove(OwnedTools,10)
						table.insert(OwnedTools,10,OwnedTools[guiPlace])

						if CurrentSlotEquipped == tonumber(gui.Name) then
							SelectToolGui(true,true)
						end


					elseif OwnedTools[10] ~= "" then
						local Once =  false
						for i,v in pairs(OwnedTools)do
							if i > 10 and Once == false then
								if v == "" then
									Once = true
									table.remove(OwnedTools,i)
									table.insert(OwnedTools,i,OwnedTools[guiPlace])	
									if CurrentSlotEquipped == tonumber(gui.Name) then
										SelectToolGui(true,true)
									end

									break
								end

							end
						end

						if Once == false then
							table.insert(OwnedTools,#OwnedTools+1,OwnedTools[guiPlace])
						end
					end
					table.remove(OwnedTools,guiPlace)
					table.insert(OwnedTools,guiPlace,"")
				end
			end)

			gui.InputBegan:Connect(function(input)
				if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and inventory.Visible == true and ItemDragged == nil and Dragging == false and gui.Item.Value ~= nil then
					Dragging =  true
					gui.Visible = false

					ItemDragged = tonumber(gui.Name)
					MouseGui.Number.Text = gui.Number.Text
					MouseGui.ToolName.Text = gui.ToolName.Text
					MouseGui.ToolName.TextScaled = true
					MouseGui.Visible = true
				end
			end)		
			gui.InputEnded:Connect(function(input)
				if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and Dragging == true and ItemDragged == tonumber(gui.Name) then
					Dragging =  false
					gui.Visible = true
					gui:FindFirstChild("Selected").Visible =  false
					gui.Transparency = unequippedTrnasparency
					MouseGui.Visible = false

					if PasteItem ~= nil then
						if PasteItem == inventory then
							MoveToolToInventory(ItemDragged)
						else
							local PasteItemIndex = tonumber(PasteItem.Name)
							if ItemDragged < PasteItemIndex then
								table.insert(OwnedTools,PasteItemIndex,OwnedTools[ItemDragged])
								table.remove(OwnedTools,ItemDragged)
								table.insert(OwnedTools,ItemDragged,OwnedTools[PasteItemIndex])
								table.remove(OwnedTools,PasteItemIndex+1)
								if CurrentSlotEquipped == ItemDragged then
									SelectToolGui(PasteItemIndex,nil,true)
								end
							else
								table.insert(OwnedTools,PasteItemIndex,OwnedTools[ItemDragged])
								table.remove(OwnedTools,ItemDragged+1)
								table.insert(OwnedTools,ItemDragged+1,OwnedTools[PasteItemIndex+1])
								table.remove(OwnedTools,PasteItemIndex+1)
								if CurrentSlotEquipped == ItemDragged then
									SelectToolGui(PasteItemIndex,nil,true)
								end
							end
						end
					end

					ItemDragged = nil
				end
			end)
		end
	end


	local function DragGui()		
		local pos = uis:GetMouseLocation()
		script.Parent.Template.Position = UDim2.new(0,pos.X - 10,0,pos.Y + 30)
	end

	local function upDateInventory()
		for i,v in pairs(OwnedTools)do
			if  ScrollFrame:FindFirstChild(tostring(i)) ==  nil then
				if i>9 and v ~= "" then
					CreateButtonForTool(i,v)
				end
			else
				if v ~= ""then
					ScrollFrame:FindFirstChild(tostring(i)).ToolName.Text = v.Name
				else
					ScrollFrame:FindFirstChild(tostring(i)).ToolName.Text = ""
				end
			end
		end
	end
	game:GetService('RunService').Heartbeat:Connect(function()
		DragGui()
		ToolParentChanged()
		upDateToolBar()
		upDateInventory()

		if char:GetAttribute("Knocked") then
			if inventory.Visible then
				inventory.Visible = false
				script.Open:Play() -- Or just close silently, but providing feedback might be better
			end
			if CurrentSlotEquipped ~= "" then
				SelectToolGui("", true)
			end
		end

		-- Update cooldown overlays for visible slots
		for i = 1, MaxVisibleSlots do
			local slot = frame:FindFirstChild(tostring(i))
			if slot then
				local tool = OwnedTools[i]
				updateSlotCooldown(slot, tool)
			end
		end

	end)

end
