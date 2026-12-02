-- GameServer
-- ==========
-- The "brain" of Gem Burrow. This runs on Roblox's servers, not on the
-- player's device, so it is the one place that decides what really happens:
-- whether a block breaks, how many coins you have, whether you can afford
-- an upgrade. The player's device only ASKS; the server decides.
-- That's what stops cheating.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local MineGenerator = require(script.Parent:WaitForChild("MineGenerator"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

-- REMOTES: the "phone lines" between players' devices and the server -----
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"

local function newRemote(className, name)
	local remote = Instance.new(className)
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local MineBlock = newRemote("RemoteEvent", "MineBlock") -- client: "I hit this block"
local Notify = newRemote("RemoteEvent", "Notify") -- server: "show this message"
local StateUpdate = newRemote("RemoteEvent", "StateUpdate") -- server: "here are your stats"
local RequestState = newRemote("RemoteEvent", "RequestState") -- client: "send me my stats"
local GoToSurface = newRemote("RemoteEvent", "GoToSurface") -- client: "take me up"
local Buy = newRemote("RemoteFunction", "Buy") -- client: "buy the next upgrade"
remotes.Parent = ReplicatedStorage

local world = MineGenerator.Build()

-- HELPERS ---------------------------------------------------------------
local function countItems(inventory)
	local n = 0
	for _, count in pairs(inventory) do
		n += count
	end
	return n
end

local function capacityOf(data)
	return Config.Backpacks[data.backpack].capacity
end

local function pushState(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	StateUpdate:FireClient(player, {
		coins = data.coins,
		pickaxe = data.pickaxe,
		backpack = data.backpack,
		inventory = data.inventory,
		used = countItems(data.inventory),
		capacity = capacityOf(data),
		bestDepth = data.bestDepth,
	})

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Coins.Value = data.coins
		leaderstats["Best Depth"].Value = data.bestDepth
	end
end

-- Builds a pickaxe out of two simple parts: a handle and a head.
local function makePickaxe(level)
	local info = Config.Pickaxes[level]

	local tool = Instance.new("Tool")
	tool.Name = "Pickaxe"
	tool.ToolTip = info.name
	tool.CanBeDropped = false
	tool.Grip = CFrame.new(0, -1.6, 0) -- hold it near the bottom of the handle

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.4, 4, 0.4)
	handle.Color = Color3.fromRGB(110, 70, 40)
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(0.5, 0.5, 3)
	head.Color = info.color
	head.Material = if info.neon then Enum.Material.Neon else Enum.Material.Metal
	head.CanCollide = false
	head.Massless = true
	head.CFrame = handle.CFrame * CFrame.new(0, 1.8, 0)
	head.Parent = tool

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = head
	weld.Parent = handle

	return tool
end

-- Gives the player their current pickaxe (replacing any old one).
-- StarterGear means they automatically get it back every time they respawn.
local function givePickaxe(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end

	local wasHolding = false
	local character = player.Character
	local containers = { player:FindFirstChild("StarterGear"), player:FindFirstChildOfClass("Backpack"), character }
	for _, container in ipairs(containers) do
		if container then
			local old = container:FindFirstChild("Pickaxe")
			if old then
				if container == character then
					wasHolding = true
				end
				old:Destroy()
			end
		end
	end

	local starterGear = player:FindFirstChild("StarterGear")
	if starterGear then
		makePickaxe(data.pickaxe).Parent = starterGear
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack and character then
		local tool = makePickaxe(data.pickaxe)
		tool.Parent = backpack
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if wasHolding and humanoid then
			humanoid:EquipTool(tool)
		end
	end
end

local function teleportToSurface(player)
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		local jitter = Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))
		character:PivotTo(CFrame.new(MineGenerator.GetSurfacePosition() + jitter))
	end
end

-- MINING ----------------------------------------------------------------
local lastSwing = {}
local lastFullWarning = {}

MineBlock.OnServerEvent:Connect(function(player, part)
	-- Check everything: never trust what a device sends us.
	if not MineGenerator.IsMineBlock(part) then
		return
	end
	local data = PlayerData.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	if not character:FindFirstChild("Pickaxe") then
		return -- must actually be holding the pickaxe
	end
	if (root.Position - part.Position).Magnitude > Config.MAX_REACH then
		return -- too far away
	end

	local pickaxe = Config.Pickaxes[data.pickaxe]
	local now = os.clock()
	if lastSwing[player] and now - lastSwing[player] < pickaxe.cooldown * 0.8 then
		return -- swinging faster than the pickaxe allows
	end
	lastSwing[player] = now

	if countItems(data.inventory) >= capacityOf(data) then
		if not lastFullWarning[player] or now - lastFullWarning[player] > 3 then
			lastFullWarning[player] = now
			Notify:FireClient(player, "🎒 Backpack full! Go back up and sell.", Color3.fromRGB(255, 170, 60))
		end
		return
	end

	local broken, ore = MineGenerator.Damage(part, pickaxe.power)
	if not broken then
		return
	end

	data.inventory[ore.id] = (data.inventory[ore.id] or 0) + 1
	data.totalMined += 1

	local depth = part:GetAttribute("GridY")
	if depth and depth > data.bestDepth then
		data.bestDepth = depth
		if depth % 10 == 0 then
			Notify:FireClient(player, ("⬇️ New record: depth %d!"):format(depth), Color3.fromRGB(120, 200, 255))
		end
	end

	if ore.rare then
		Notify:FireClient(player, ("✨ You found %s! ✨"):format(ore.name), ore.color)
	end

	pushState(player)
end)

-- SELLING ---------------------------------------------------------------
local selling = {}

local function sellAll(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end

	local total = 0
	for oreId, count in pairs(data.inventory) do
		local ore = Config.OreById[oreId]
		if ore then
			total += ore.value * count
		end
	end

	if total == 0 then
		Notify:FireClient(player, "Your backpack is empty. Go dig! ⛏️")
		return
	end

	data.coins += total
	data.inventory = {}
	Notify:FireClient(player, ("💰 Sold for %d coins!"):format(total), Color3.fromRGB(90, 230, 120))
	pushState(player)
end

world.sellPad.Touched:Connect(function(hit)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player or selling[player] then
		return
	end
	selling[player] = true
	sellAll(player)
	task.delay(1.5, function()
		selling[player] = nil
	end)
end)

-- SHOP ------------------------------------------------------------------
Buy.OnServerInvoke = function(player, kind)
	local data = PlayerData.Get(player)
	if not data then
		return false, "Still loading..."
	end

	local list, field
	if kind == "pickaxe" then
		list, field = Config.Pickaxes, "pickaxe"
	elseif kind == "backpack" then
		list, field = Config.Backpacks, "backpack"
	else
		return false, "Unknown item."
	end

	local nextItem = list[data[field] + 1]
	if not nextItem then
		return false, "You already have the best one! 🏆"
	end
	if data.coins < nextItem.price then
		return false, ("You need %d more coins."):format(nextItem.price - data.coins)
	end

	data.coins -= nextItem.price
	data[field] += 1
	if kind == "pickaxe" then
		givePickaxe(player)
	end
	pushState(player)
	return true, ("🎉 You got the %s!"):format(nextItem.name)
end

-- OTHER REQUESTS ----------------------------------------------------------
RequestState.OnServerEvent:Connect(pushState)

local lastTeleport = {}
GoToSurface.OnServerEvent:Connect(function(player)
	local now = os.clock()
	if lastTeleport[player] and now - lastTeleport[player] < 3 then
		return
	end
	lastTeleport[player] = now
	teleportToSurface(player)
end)

-- PLAYERS JOINING AND LEAVING ---------------------------------------------
local function onPlayerAdded(player)
	local data = PlayerData.Load(player)
	if not data then
		return
	end

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = leaderstats
	local best = Instance.new("IntValue")
	best.Name = "Best Depth"
	best.Parent = leaderstats
	leaderstats.Parent = player

	player.CharacterAdded:Connect(function()
		pushState(player)
	end)

	givePickaxe(player)
	pushState(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.Save(player)
	PlayerData.Release(player)
	lastSwing[player] = nil
	lastFullWarning[player] = nil
	lastTeleport[player] = nil
	selling[player] = nil
end)

-- Save everyone if the server shuts down.
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		PlayerData.Save(player)
	end
end)

-- Autosave, in case something unexpected happens.
task.spawn(function()
	while true do
		task.wait(Config.AUTOSAVE_SECONDS)
		for _, player in ipairs(Players:GetPlayers()) do
			PlayerData.Save(player)
		end
	end
end)

-- A fresh mine every few minutes, so there's always more to find.
task.spawn(function()
	while true do
		task.wait(Config.MINE_RESET_SECONDS - 10)
		Notify:FireAllClients("⏳ The mine refills in 10 seconds!", Color3.fromRGB(255, 220, 90))
		task.wait(10)
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Y < -1 then
				teleportToSurface(player)
			end
		end
		MineGenerator.Reset()
		Notify:FireAllClients("✨ Fresh mine! New gems are waiting!", Color3.fromRGB(255, 220, 90))
	end
end)
