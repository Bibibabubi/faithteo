-- TrainingUI
-- ==========
-- When you stand next to equipment on YOUR plot, a big "💪 LIFT" button
-- appears. Tap it (or hold it down) to lift; each lift floats a "+strength"
-- number. The "Lift" prompts only show on your own plot.
-- Next to the dumbbell, an "⬆️ Upgrade" button levels it up with coins.
-- On the left of the screen, "💪 Power Training" opens the Robux boosts.

local Debris = game:GetService("Debris")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Train = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Train")
local Buy = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Buy")

local TrainingUI = {}

local player = Players.LocalPlayer

local function dumbbellGain(state)
	local level = math.clamp(state.dumbbellLevel or 1, 1, #Config.DumbbellLevels)
	return Config.DumbbellLevels[level].gain
end

-- h = { make, round, button, label, getState, onStrength(newStrength), toast(text, color) }
function TrainingUI.Init(gui, h)
	local liftButton = h.button(gui, "💪 LIFT", Color3.fromRGB(230, 90, 60), {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -100),
		Size = UDim2.fromOffset(240, 66),
		Visible = false,
	})
	local upgradeButton = h.button(gui, "⬆️ Upgrade", Color3.fromRGB(60, 170, 90), {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0.5, 130, 1, -100),
		Size = UDim2.fromOffset(210, 66),
		Visible = false,
	})
	upgradeButton.Activated:Connect(function()
		local ok, message = Buy:InvokeServer("dumbbell")
		h.toast(message, if ok then Color3.fromRGB(120, 235, 140) else Color3.fromRGB(255, 160, 90))
	end)

	-- The equipment on my plot (found once my plot number is known)
	local myEquipment = {}
	local function findMyEquipment()
		table.clear(myEquipment)
		local plot = player:GetAttribute("Plot")
		local world = workspace:FindFirstChild("World")
		local grounds = world and world:FindFirstChild("TrainingGrounds")
		if not plot or not grounds then
			return
		end
		for _, item in ipairs(grounds:GetDescendants()) do
			if item:IsA("BasePart") and item:GetAttribute("EquipId") then
				local mine = item:GetAttribute("PlotIndex") == plot
				if mine then
					table.insert(myEquipment, item)
				end
				local prompt = item:FindFirstChild("LiftPrompt")
				if prompt then
					prompt.Enabled = mine -- only your own plot shows "Lift"
				end
			end
		end
	end
	player:GetAttributeChangedSignal("Plot"):Connect(findMyEquipment)
	task.spawn(function()
		local world = workspace:WaitForChild("World", 60)
		local grounds = world and world:WaitForChild("TrainingGrounds", 60)
		if not grounds then
			return
		end
		-- The equipment arrives a little after the folder, so keep the prompts right as it comes in
		grounds.DescendantAdded:Connect(function(item)
			if item:IsA("ProximityPrompt") and item.Name == "LiftPrompt" and item.Parent then
				local mine = item.Parent:GetAttribute("PlotIndex") == player:GetAttribute("Plot")
				item.Enabled = mine
				if mine and not table.find(myEquipment, item.Parent) then
					table.insert(myEquipment, item.Parent)
				end
			end
		end)
		findMyEquipment()
	end)

	local function floatText(text, color)
		local t = h.label(gui, {
			Text = text,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, math.random(-60, 60), 1, -170),
			Size = UDim2.fromOffset(220, 36),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = color,
			TextStrokeTransparency = 0.2,
		})
		TweenService:Create(t, TweenInfo.new(0.9), {
			Position = t.Position + UDim2.fromOffset(0, -70),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		Debris:AddItem(t, 1)
	end

	local function bounce(part)
		local home = part:GetAttribute("HomeCFrame") or part.CFrame
		part:SetAttribute("HomeCFrame", home)
		part.CFrame = home + Vector3.new(0, 0.6, 0)
		TweenService:Create(part, TweenInfo.new(0.25, Enum.EasingStyle.Bounce), { CFrame = home }):Play()
	end

	local busy = false
	local function lift(part)
		if busy or not part then
			return
		end
		busy = true
		local ok, gain, strength = Train:InvokeServer(part:GetAttribute("EquipId"))
		busy = false
		if ok then
			h.onStrength(strength)
			floatText("+" .. Config.Short(gain) .. " 💪", Color3.fromRGB(255, 190, 90))
			bounce(part)
		elseif typeof(gain) == "string" then
			h.toast(gain, Color3.fromRGB(255, 160, 90))
		end
	end

	-- The nearest piece of my equipment I'm standing next to
	local nearest = nil
	local function updateNearest()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		nearest = nil
		if root then
			local best = 11
			for _, part in ipairs(myEquipment) do
				local distance = (part.Position - root.Position).Magnitude
				if distance < best then
					best, nearest = distance, part
				end
			end
		end
		if nearest then
			local equipment = Config.TrainingById[nearest:GetAttribute("EquipId")]
			local state = h.getState()
			if state.strength < equipment.needs then
				liftButton.Text = ("🔒 %s needs %s 💪"):format(equipment.name, Config.Short(equipment.needs))
				liftButton.BackgroundColor3 = Color3.fromRGB(110, 110, 125)
			else
				local base = if equipment.id == "dumbbell" then dumbbellGain(state) else equipment.gain
				local gain = base * Config.TrainingMultiplier(state.trainingTier)
				liftButton.Text = ("💪 LIFT  +%s"):format(Config.Short(gain))
				liftButton.BackgroundColor3 = Color3.fromRGB(230, 90, 60)
			end
		end
		liftButton.Visible = nearest ~= nil
		-- The Upgrade button only shows at the dumbbell
		local atDumbbell = nearest ~= nil and nearest:GetAttribute("EquipId") == "dumbbell"
		upgradeButton.Visible = atDumbbell
		if atDumbbell then
			local state = h.getState()
			local level = state.dumbbellLevel or 1
			local nextLevel = Config.DumbbellLevels[level + 1]
			if nextLevel then
				upgradeButton.Text = ("⬆️ Lv %d → %d  💰 %s"):format(level, level + 1, Config.Short(nextLevel.price))
				upgradeButton.BackgroundColor3 = if state.coins >= nextLevel.price then Color3.fromRGB(60, 170, 90) else Color3.fromRGB(110, 110, 125)
			else
				upgradeButton.Text = ("🏆 Lv %d (max)"):format(level)
				upgradeButton.BackgroundColor3 = Color3.fromRGB(70, 120, 90)
			end
		end
	end
	local since, sinceScan = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		sinceScan += dt
		if since >= 0.2 then
			since = 0
			updateNearest()
		end
		-- Still missing some of my equipment? Look again every second.
		if sinceScan >= 1 and #myEquipment < #Config.Training then
			sinceScan = 0
			findMyEquipment()
		end
	end)

	-- Hold the button to keep lifting
	local holding = false
	liftButton.MouseButton1Down:Connect(function()
		if holding then
			return
		end
		holding = true
		task.spawn(function()
			while holding and nearest do
				lift(nearest)
				task.wait(Config.TRAIN_COOLDOWN)
			end
			holding = false
		end)
	end)
	liftButton.MouseButton1Up:Connect(function()
		holding = false
	end)
	liftButton.MouseLeave:Connect(function()
		holding = false
	end)

	-- 💪 POWER TRAINING (Robux): a button on the left, above the Owner Menu ---------------
	local powerButton = h.button(gui, "💪 Power Training", Color3.fromRGB(230, 110, 40), {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, -70),
		Size = UDim2.fromOffset(150, 50),
	})
	local window = h.make("Frame", {
		Name = "PowerTraining",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(760, 250),
		BackgroundColor3 = Color3.fromRGB(30, 30, 45),
		Visible = false,
	}, gui)
	h.round(window, 16)
	h.label(window, { Text = "💪 Power Training", Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -80, 0, 36) })
	h.label(window, {
		Text = "Every lift on your plot gives more strength. Buy them in order; each one replaces the last.",
		Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 20), TextScaled = false, TextSize = 14,
		Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(200, 200, 215),
	})
	local close = h.button(window, "X", Color3.fromRGB(220, 60, 60), {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(40, 40),
	})
	close.Activated:Connect(function()
		window.Visible = false
	end)
	local tierButtons = {}
	for tier, step in ipairs(Config.PowerTraining) do
		local card = h.make("Frame", {
			Position = UDim2.fromOffset(16 + (tier - 1) * 148, 78),
			Size = UDim2.fromOffset(138, 156),
			BackgroundColor3 = Color3.fromRGB(50, 50, 70),
		}, window)
		h.round(card)
		h.make("UIStroke", { Color = Color3.fromRGB(255, 140, 60), Thickness = 2 }, card)
		h.label(card, { Text = ("%dx"):format(step.multiplier), Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 50),
			TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.fromRGB(255, 160, 80) })
		h.label(card, { Text = "strength per lift", Position = UDim2.fromOffset(8, 60), Size = UDim2.new(1, -16, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Center, TextScaled = false, TextSize = 13, Font = Enum.Font.GothamMedium,
			TextColor3 = Color3.fromRGB(220, 220, 235) })
		local b = h.button(card, ("%d Robux"):format(step.robux), Color3.fromRGB(0, 170, 110), {
			Position = UDim2.new(0, 8, 1, -46), Size = UDim2.new(1, -16, 0, 38),
		})
		b.Activated:Connect(function()
			local state = h.getState()
			if state.trainingTier >= tier then
				h.toast(("You already have %dx Power Training! 💪"):format(Config.TrainingMultiplier(state.trainingTier)), Color3.fromRGB(120, 235, 140))
			elseif tier > state.trainingTier + 1 then
				h.toast(("Get %dx Power Training first!"):format(Config.PowerTraining[state.trainingTier + 1].multiplier), Color3.fromRGB(255, 160, 90))
			elseif step.productId ~= 0 then
				MarketplaceService:PromptProductPurchase(player, step.productId)
			end
		end)
		tierButtons[tier] = b
	end
	local function refreshPower()
		local state = h.getState()
		for tier, b in pairs(tierButtons) do
			if state.trainingTier >= tier then
				b.Text = "✅ Owned"
				b.BackgroundColor3 = Color3.fromRGB(70, 120, 90)
			elseif tier == state.trainingTier + 1 then
				b.Text = ("%d Robux"):format(Config.PowerTraining[tier].robux)
				b.BackgroundColor3 = Color3.fromRGB(0, 170, 110)
			else
				b.Text = "🔒 Locked"
				b.BackgroundColor3 = Color3.fromRGB(110, 110, 125)
			end
		end
		powerButton.Text = if state.trainingTier > 0 then ("💪 Power %dx"):format(Config.TrainingMultiplier(state.trainingTier)) else "💪 Power Training"
	end
	powerButton.Activated:Connect(function()
		refreshPower()
		window.Visible = not window.Visible
	end)
	task.spawn(function()
		while true do
			refreshPower()
			task.wait(1)
		end
	end)

	-- Pressing E (or tapping the prompt) lifts too
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name ~= "LiftPrompt" or not prompt.Parent then
			return
		end
		if prompt.Parent:GetAttribute("PlotIndex") ~= player:GetAttribute("Plot") then
			h.toast("That's someone else's plot! Press 🏠 Plot to go to yours.", Color3.fromRGB(255, 160, 90))
			return
		end
		lift(prompt.Parent)
	end)
end

return TrainingUI
