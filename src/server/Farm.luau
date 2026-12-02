-- Farm
-- ====
-- The gem farm. Hold a gem from your hotbar, walk up to an empty plot and
-- press the prompt to plant it. It grows for a while (rarer gems take longer).
-- When it's ready, come back and harvest 2 or 3 of that gem!
--
-- Only the person who planted a gem can harvest it.
-- Plots empty out when the server restarts or the planter leaves.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local GemShapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GemShapes"))

local Farm = {}

local function formatTime(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

local function heldOre(player)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local oreId = tool and tool:GetAttribute("OreId")
	local ore = oreId and Config.OreById[oreId]
	if ore and ore.hotbar then
		return ore
	end
	return nil
end

-- api = {
--   takeItem(player, oreId) -> true if one was removed from their backpack
--   giveItems(player, oreId, amount)
--   notify(player, text, color)
--   onHarvest(player)
-- }
function Farm.Setup(plots, api)
	local states = {}

	for _, plot in ipairs(plots) do
		local state = { plot = plot }
		states[plot] = state

		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = "Gem Plot"
		prompt.ActionText = "Plant held gem"
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = plot
		state.prompt = prompt

		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(200, 50)
		billboard.StudsOffset = Vector3.new(0, 6, 0)
		billboard.MaxDistance = 60
		billboard.Parent = plot
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(220, 255, 200)
		label.TextStrokeTransparency = 0
		label.Text = "Empty plot"
		label.Parent = billboard
		state.label = label

		prompt.Triggered:Connect(function(player)
			if not state.owner then
				local ore = heldOre(player)
				if not ore then
					api.notify(player, "🌱 Hold a gem from your hotbar to plant it!", Color3.fromRGB(255, 200, 120))
					return
				end
				if not api.takeItem(player, ore.id) then
					return
				end
				Farm._plant(state, player, ore)
				api.notify(player, ("🌱 Planted %s! Come back in %s."):format(ore.name, formatTime(state.growSeconds)),
					Color3.fromRGB(150, 255, 140))
				return
			end

			if state.owner ~= player then
				api.notify(player, ("That plot belongs to %s."):format(state.owner.Name), Color3.fromRGB(255, 170, 120))
				return
			end

			local remaining = state.plantedAt + state.growSeconds - os.clock()
			if remaining > 0 then
				api.notify(player, ("%s is still growing: %s left"):format(state.ore.name, formatTime(remaining)))
				return
			end

			local amount = math.random(Config.FARM_HARVEST_MIN, Config.FARM_HARVEST_MAX)
			api.giveItems(player, state.ore.id, amount)
			api.notify(player, ("🧺 Harvested %d %s!"):format(amount, state.ore.name), Color3.fromRGB(150, 255, 140))
			api.onHarvest(player)
			Farm._clear(state)
		end)
	end

	-- Update the growing crystals and the countdown labels.
	task.spawn(function()
		while true do
			local now = os.clock()
			for _, state in pairs(states) do
				if state.owner then
					local progress = math.clamp((now - state.plantedAt) / state.growSeconds, 0, 1)
					for _, crystal in ipairs(state.crystals) do
						local full = crystal:GetAttribute("FullSize")
						crystal.Size = full * (0.15 + 0.85 * progress)
						crystal.CFrame = crystal:GetAttribute("BaseCFrame") * CFrame.new(0, crystal.Size.Y / 2, 0)
					end
					if state.shape then
						local scale = 0.15 + 0.85 * progress
						state.shape:ScaleTo(scale)
						state.shape:PivotTo(CFrame.new(state.top + Vector3.new(0, 2 * scale + 0.1, 0)) * CFrame.Angles(0, now % (math.pi * 2), 0))
					end
					if progress >= 1 then
						state.label.Text = ("✅ %s is ready!\n(%s's)"):format(state.ore.name, state.owner.Name)
						state.prompt.ActionText = "Harvest"
						if not state.sparkles then
							state.sparkles = Instance.new("Sparkles")
							state.sparkles.SparkleColor = state.ore.color
							state.sparkles.Parent = if state.shape then state.shape.PrimaryPart else state.crystals[1]
						end
					else
						state.label.Text = ("%s  %s\n(%s's)"):format(state.ore.name,
							formatTime(state.plantedAt + state.growSeconds - now), state.owner.Name)
						state.prompt.ActionText = "Check"
					end
				end
			end
			task.wait(0.5)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		for _, state in pairs(states) do
			if state.owner == player then
				Farm._clear(state)
			end
		end
	end)
end

function Farm._plant(state, player, ore)
	state.owner = player
	state.ore = ore
	state.plantedAt = os.clock()
	state.growSeconds = Config.GrowSeconds[ore.rarity] or 60
	state.crystals = {}
	state.label.TextColor3 = Config.RarityById[ore.rarity].color

	local top = state.plot.Position + Vector3.new(0, state.plot.Size.Y / 2, 0)
	state.top = top
	if ore.shape then
		-- Shaped gems grow as their own shape, slowly spinning
		local model, rainbowParts = GemShapes.Build(ore)
		for _, part in ipairs(rainbowParts) do
			CollectionService:AddTag(part, "Rainbow")
		end
		model:ScaleTo(0.15)
		model:PivotTo(CFrame.new(top + Vector3.new(0, 0.4, 0)))
		model.Parent = state.plot
		state.shape = model
		return
	end
	local layout = {
		{ Vector3.new(1.2, 3.4, 1.2), CFrame.new(0, 0, 0) },
		{ Vector3.new(0.9, 2.4, 0.9), CFrame.new(1.2, 0, 0.6) * CFrame.Angles(0, 0, math.rad(-22)) },
		{ Vector3.new(0.8, 2.0, 0.8), CFrame.new(-1.1, 0, -0.5) * CFrame.Angles(math.rad(15), 0, math.rad(25)) },
	}
	for _, info in ipairs(layout) do
		local crystal = Instance.new("Part")
		crystal.Name = "GrowingGem"
		crystal.Anchored = true
		crystal.CanCollide = false
		crystal.CanQuery = false
		crystal.Color = ore.color
		crystal.Material = Enum.Material.Neon
		crystal:SetAttribute("FullSize", info[1])
		crystal:SetAttribute("BaseCFrame", CFrame.new(top) * info[2])
		crystal.Size = info[1] * 0.15
		crystal.CFrame = CFrame.new(top) * info[2]
		if ore.rainbow then
			CollectionService:AddTag(crystal, "Rainbow")
		end
		if ore.glitch then
			CollectionService:AddTag(crystal, "Glitch")
		end
		crystal.Parent = state.plot
		table.insert(state.crystals, crystal)
	end
end

function Farm._clear(state)
	for _, crystal in ipairs(state.crystals or {}) do
		crystal:Destroy()
	end
	if state.shape then
		state.shape:Destroy()
	end
	state.shape = nil
	state.crystals = nil
	state.sparkles = nil
	state.owner = nil
	state.ore = nil
	state.label.Text = "Empty plot"
	state.label.TextColor3 = Color3.fromRGB(220, 255, 200)
	state.prompt.ActionText = "Plant held gem"
end

return Farm
