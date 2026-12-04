-- TrainingUI
-- ==========
-- When you stand next to equipment on YOUR plot, a big "💪 LIFT" button
-- appears. Tap it (or hold it down) to lift; each lift floats a "+strength"
-- number. The "Lift" prompts only show on your own plot.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Train = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Train")

local TrainingUI = {}

local player = Players.LocalPlayer

-- h = { button, label, getState, onStrength(newStrength), toast(text, color) }
function TrainingUI.Init(gui, h)
	local liftButton = h.button(gui, "💪 LIFT", Color3.fromRGB(230, 90, 60), {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -100),
		Size = UDim2.fromOffset(240, 66),
		Visible = false,
	})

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
				local gain = equipment.gain * Config.TrainingMultiplier(state.trainingTier)
				liftButton.Text = ("💪 LIFT  +%s"):format(Config.Short(gain))
				liftButton.BackgroundColor3 = Color3.fromRGB(230, 90, 60)
			end
		end
		liftButton.Visible = nearest ~= nil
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
