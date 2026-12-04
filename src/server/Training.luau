-- Training
-- ========
-- Every player gets their own plot in the Training Grounds (20 plots, one per
-- player). Lifting the equipment on YOUR plot makes you stronger, and strength
-- makes you dig harder (see Config.DigMultiplier).
--
-- Bigger equipment needs more strength before you can lift it, and gives more
-- strength per lift. Power Training (bought with Robux) multiplies every lift.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Training = {}

local plots = {}
local owners = {} -- plot index -> player
local plotOf = {} -- player -> plot index

local function updateSign(index)
	local owner = owners[index]
	plots[index].sign.Text = if owner then ("%s's Gym\n💪"):format(owner.DisplayName) else ("Plot %d\nFree"):format(index)
end

local function claim(player)
	if plotOf[player] then
		return
	end
	for index = 1, #plots do
		if not owners[index] then
			owners[index] = player
			plotOf[player] = index
			player:SetAttribute("Plot", index)
			updateSign(index)
			return
		end
	end
end

local function release(player)
	local index = plotOf[player]
	if index then
		owners[index] = nil
		plotOf[player] = nil
		updateSign(index)
	end
end

-- Sends a player to stand on their own plot.
function Training.TeleportHome(player)
	local index = plotOf[player]
	local character = player.Character
	if index and character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(plots[index].spawn)
		return true
	end
	return false
end

-- api = {
--   train: the "Train" RemoteFunction
--   getData(player)
--   pushState(player)
--   checkAchievements(player)
-- }
function Training.Setup(trainingPlots, api)
	plots = trainingPlots
	Players.PlayerAdded:Connect(claim)
	Players.PlayerRemoving:Connect(release)
	for _, player in ipairs(Players:GetPlayers()) do
		claim(player)
	end

	local lastLift = {}
	local pushPending = {}
	Players.PlayerRemoving:Connect(function(player)
		lastLift[player] = nil
		pushPending[player] = nil
	end)

	-- Returns: true, strength gained, new strength   OR   false, reason
	api.train.OnServerInvoke = function(player, equipId)
		local data = api.getData(player)
		local equipment = Config.TrainingById[equipId]
		local index = plotOf[player]
		if not data or not equipment or not index then
			return false, "Your plot isn't ready yet."
		end
		local part = plots[index].equipment[equipment.id]
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position - part.Position).Magnitude > 14 then
			return false, ("Walk up to the %s on your own plot!"):format(equipment.name)
		end
		if data.strength < equipment.needs then
			return false, ("You need %s strength to lift the %s."):format(Config.Short(equipment.needs), equipment.name)
		end
		local now = os.clock()
		if lastLift[player] and now - lastLift[player] < Config.TRAIN_COOLDOWN * 0.8 then
			return false -- lifting faster than allowed: quietly ignore
		end
		lastLift[player] = now

		local gain = equipment.gain * Config.TrainingMultiplier(data.trainingTier)
		data.strength += gain
		api.checkAchievements(player)
		-- Send the full update at most once a second (lifting is fast)
		if not pushPending[player] then
			pushPending[player] = true
			task.delay(1, function()
				pushPending[player] = nil
				if player.Parent then
					api.pushState(player)
				end
			end)
		end
		return true, gain, data.strength
	end
end

return Training
