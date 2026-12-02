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
local Farm = require(script.Parent:WaitForChild("Farm"))
local Leaderboards = require(script.Parent:WaitForChild("Leaderboards"))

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
local BlockBroken = newRemote("RemoteEvent", "BlockBroken") -- server: "show crumbs here"
local RareFind = newRemote("RemoteEvent", "RareFind") -- server: "play the cutscene!"
local Announce = newRemote("RemoteEvent", "Announce") -- server: "someone found something amazing"
local AchievementUnlocked = newRemote("RemoteEvent", "AchievementUnlocked") -- server: "you earned an achievement"
local EquipTitle = newRemote("RemoteEvent", "EquipTitle") -- client: "wear this title"
local Buy = newRemote("RemoteFunction", "Buy") -- client: "buy the next upgrade"
local OwnerAction = newRemote("RemoteFunction", "OwnerAction") -- owner only: spawn ores, set coins...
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

local function multiplierOf(data)
	return Config.Multipliers[data.multiplier].multiplier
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
		multiplier = data.multiplier,
		inventory = data.inventory,
		used = countItems(data.inventory),
		capacity = capacityOf(data),
		bestDepth = data.bestDepth,
		totalMined = data.totalMined,
		totalEarned = data.totalEarned,
		harvests = data.harvests,
		mined = data.mined,
		achievements = data.achievements,
		title = data.title,
		rarest = data.rarest,
		isOwner = Config.IsOwner(player),
	})

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Coins.Value = data.coins
		leaderstats["Best Depth"].Value = data.bestDepth
		local rarest = Config.OreById[data.rarest]
		leaderstats.Rarest.Value = if rarest then rarest.name else "-"
	end
end

-- TITLES: a little name tag that floats above your head ---------------------
local function showTitle(player)
	local data = PlayerData.Get(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not data or not head then
		return
	end
	local tag = head:FindFirstChild("TitleTag")
	if data.title == "" then
		if tag then
			tag:Destroy()
		end
		return
	end
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = "TitleTag"
		tag.Size = UDim2.fromOffset(220, 30)
		tag.StudsOffset = Vector3.new(0, 2.6, 0)
		tag.MaxDistance = 80
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 215, 90)
		label.TextStrokeTransparency = 0
		label.Parent = tag
		tag.Parent = head
	end
	tag:FindFirstChild("Text").Text = data.title
end

-- HOTBAR: Copper and better show up as items you can hold ------------------
local function makeGemTool(ore)
	local tool = Instance.new("Tool")
	tool.CanBeDropped = false
	tool.ToolTip = ore.rarity .. " • worth " .. ore.value .. " coins"
	tool.Grip = CFrame.new(0, -0.4, 0)
	tool:SetAttribute("OreId", ore.id)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = if ore.style == "gem" then Vector3.new(0.8, 1.3, 0.8) else Vector3.new(1, 0.8, 1)
	handle.Color = ore.color
	handle.Material = if ore.style == "gem" then Enum.Material.Neon else ore.material
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool
	if ore.rainbow then
		game:GetService("CollectionService"):AddTag(handle, "Rainbow")
	end
	if ore.glitch then
		game:GetService("CollectionService"):AddTag(handle, "Glitch")
	end
	if Config.RarityRank[ore.rarity] >= Config.RarityRank.Mythic then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = ore.color
		sparkles.Parent = handle
	end
	return tool
end

local function syncHotbar(player)
	local data = PlayerData.Get(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not data or not backpack then
		return
	end
	local existing = {}
	for _, container in ipairs({ backpack, player.Character }) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				local oreId = child:IsA("Tool") and child:GetAttribute("OreId")
				if oreId then
					existing[oreId] = child
				end
			end
		end
	end
	for _, ore in ipairs(Config.Ores) do
		if ore.hotbar then
			local count = data.inventory[ore.id] or 0
			local tool = existing[ore.id]
			if count > 0 then
				if not tool then
					tool = makeGemTool(ore)
					tool.Parent = backpack
				end
				tool.Name = ("%s x%d"):format(ore.name, count)
			elseif tool then
				tool:Destroy()
			end
		end
	end
end

-- ACHIEVEMENTS ------------------------------------------------------------
local function progressOf(data, achievement)
	if achievement.kind == "ore" then
		return data.mined[achievement.ore] or 0
	elseif achievement.kind == "rarity" then
		local n = 0
		for oreId, count in pairs(data.mined) do
			local ore = Config.OreById[oreId]
			if ore and ore.rarity == achievement.rarity then
				n += count
			end
		end
		return n
	end
	return data[achievement.stat] or 0
end

local function checkAchievements(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	for _, achievement in ipairs(Config.Achievements) do
		if not data.achievements[achievement.id] and progressOf(data, achievement) >= achievement.goal then
			data.achievements[achievement.id] = true
			data.coins += achievement.reward
			if achievement.title then
				data.title = achievement.title -- wear your newest title straight away
				showTitle(player)
			end
			AchievementUnlocked:FireClient(player, achievement.id)
		end
	end
end

local function recordFind(data, ore, amount)
	data.mined[ore.id] = (data.mined[ore.id] or 0) + amount
	local current = Config.OreById[data.rarest]
	if not current or Leaderboards.OreScore(ore.id) > Leaderboards.OreScore(current.id) then
		data.rarest = ore.id
	end
end

-- Builds a pickaxe out of simple parts welded to the handle:
-- a grip wrap, a pommel, a collar, two curved arms with pointed tips,
-- and (for fancy pickaxes) set gems and sparkles.
local function makePickaxe(level)
	local info = Config.Pickaxes[level]

	local tool = Instance.new("Tool")
	tool.Name = "Pickaxe"
	tool.ToolTip = info.name
	tool.CanBeDropped = false
	tool.Grip = CFrame.new(0, -1.3, 0) -- hold it by the grip wrap

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.35, 4.2, 0.35)
	handle.Color = info.handleColor
	handle.Material = info.handleMaterial
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool

	local function piece(name, size, offset, color, material, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		if shape then
			p.Shape = shape
		end
		p.Color = color
		p.Material = material
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = handle.CFrame * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = p
		weld.Parent = p
		p.Parent = tool
		return p
	end

	-- Handle details
	piece("Grip", Vector3.new(0.45, 1.3, 0.45), CFrame.new(0, -1.3, 0), info.gripColor, Enum.Material.Fabric)
	piece("Pommel", Vector3.new(0.55, 0.3, 0.55), CFrame.new(0, -2.15, 0), info.headColor, info.headMaterial)

	-- The head: a collar plus two arms that curve down to sharp tips
	local headCenter = CFrame.new(0, 1.85, 0)
	local collar = piece("Collar", Vector3.new(0.6, 0.8, 0.8), headCenter, info.headColor, info.headMaterial)
	for _, side in ipairs({ 1, -1 }) do
		local armOffset = headCenter * CFrame.new(0, -0.1, 0.85 * side) * CFrame.Angles(math.rad(14 * side), 0, 0)
		piece("Arm", Vector3.new(0.45, 0.5, 1.4), armOffset, info.headColor, info.headMaterial)
		local tipOffset = armOffset * CFrame.new(0, -0.05, 0.85 * side) * CFrame.Angles(math.rad(14 * side), 0, 0)
		piece("Tip", Vector3.new(0.3, 0.32, 0.6), tipOffset, info.tipColor, info.headMaterial)
	end

	-- Fancy pickaxes have gems set into both sides of the head
	if info.gemColor then
		for _, side in ipairs({ 1, -1 }) do
			piece("Gem", Vector3.new(0.42, 0.42, 0.42), headCenter * CFrame.new(0.3 * side, 0, 0),
				info.gemColor, Enum.Material.Neon, Enum.PartType.Ball)
		end
	end

	if info.sparkles then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = info.tipColor
		sparkles.Parent = collar
		local light = Instance.new("PointLight")
		light.Color = info.headColor
		light.Range = 8
		light.Brightness = 1.5
		light.Parent = collar
	end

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

	local blockPosition = part.Position
	local blockColor = part.Color
	local depth = part:GetAttribute("GridY")
	local broken, ore = MineGenerator.Damage(part, pickaxe.power)
	if not broken then
		return
	end

	-- Crumbs fly out in the ore's colour (or the rock's colour for plain rock)
	BlockBroken:FireClient(player, blockPosition, if ore.style then ore.color else blockColor)

	data.inventory[ore.id] = (data.inventory[ore.id] or 0) + 1
	data.totalMined += 1
	recordFind(data, ore, 1)

	if depth and depth > data.bestDepth then
		data.bestDepth = depth
		if depth % 10 == 0 then
			Notify:FireClient(player, ("⬇️ New record: depth %d!"):format(depth), Color3.fromRGB(120, 200, 255))
		end
	end

	if ore.cutscene then
		RareFind:FireClient(player, ore.id, blockPosition)
	end
	-- Secret, ??? and Qurora finds are announced to everyone in the server
	if Config.RarityRank[ore.rarity] >= Config.RarityRank.Secret then
		Announce:FireAllClients(player.Name, ore.id)
	end

	if ore.hotbar then
		syncHotbar(player)
	end
	checkAchievements(player)
	pushState(player)
end)

-- SELLING ---------------------------------------------------------------
-- Sells everything in your backpack, EXCEPT the gem you're holding in your
-- hand. That way you can keep a gem to plant on the farm.
local selling = {}

local function sellAll(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end

	local character = player.Character
	local held = character and character:FindFirstChildOfClass("Tool")
	local keepId = held and held:GetAttribute("OreId")

	local total = 0
	local kept = {}
	for oreId, count in pairs(data.inventory) do
		local ore = Config.OreById[oreId]
		if oreId == keepId then
			kept[oreId] = count
		elseif ore then
			total += ore.value * count
		end
	end
	total *= multiplierOf(data)

	if total == 0 then
		if keepId then
			Notify:FireClient(player, "Nothing to sell. (You're holding a gem, so it was kept.)")
		else
			Notify:FireClient(player, "Your backpack is empty. Go dig! ⛏️")
		end
		return
	end

	data.coins += total
	data.totalEarned += total
	data.inventory = kept
	local message = ("💰 Sold for %d coins!"):format(total)
	if keepId then
		message ..= (" (Kept your %s)"):format(Config.OreById[keepId].name)
	end
	Notify:FireClient(player, message, Color3.fromRGB(90, 230, 120))
	syncHotbar(player)
	checkAchievements(player)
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
	elseif kind == "multiplier" then
		list, field = Config.Multipliers, "multiplier"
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

-- TITLES ------------------------------------------------------------------
EquipTitle.OnServerEvent:Connect(function(player, achievementId)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	if achievementId == nil then
		data.title = "" -- take the title off
	else
		local achievement = Config.AchievementById[achievementId]
		if not achievement or not achievement.title or not data.achievements[achievementId] then
			return -- you can only wear titles you've earned
		end
		data.title = achievement.title
	end
	showTitle(player)
	pushState(player)
end)

-- THE FARM ----------------------------------------------------------------
Farm.Setup(world.farmPlots, {
	takeItem = function(player, oreId)
		local data = PlayerData.Get(player)
		if not data or (data.inventory[oreId] or 0) < 1 then
			return false
		end
		data.inventory[oreId] -= 1
		if data.inventory[oreId] == 0 then
			data.inventory[oreId] = nil
		end
		syncHotbar(player)
		pushState(player)
		return true
	end,
	giveItems = function(player, oreId, amount)
		local data = PlayerData.Get(player)
		if not data then
			return
		end
		data.inventory[oreId] = (data.inventory[oreId] or 0) + amount
		recordFind(data, Config.OreById[oreId], amount)
		syncHotbar(player)
		pushState(player)
	end,
	notify = function(player, text, color)
		Notify:FireClient(player, text, color)
	end,
	onHarvest = function(player)
		local data = PlayerData.Get(player)
		if data then
			data.harvests += 1
			checkAchievements(player)
			pushState(player)
		end
	end,
})

-- LEADERBOARDS --------------------------------------------------------------
Leaderboards.Setup(world.boards, PlayerData.Get)

-- OWNER MENU ----------------------------------------------------------------
-- Only the owners listed in Config can use these. The check happens HERE on
-- the server, so nobody else can sneak in, even with a hacked device.
local ownerActions = {}

function ownerActions.give(player, data, oreId, amount)
	local ore = Config.OreById[oreId]
	amount = math.clamp(math.floor(tonumber(amount) or 1), 1, 100000)
	if not ore then
		return false, "Pick an ore first."
	end
	data.inventory[ore.id] = (data.inventory[ore.id] or 0) + amount
	syncHotbar(player)
	return true, ("Gave you %d %s."):format(amount, ore.name)
end

function ownerActions.place(player, data, oreId, amount)
	local ore = Config.OreById[oreId]
	amount = math.clamp(math.floor(tonumber(amount) or 1), 1, 25)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not ore or not root then
		return false, "Pick an ore first."
	end
	-- A neat grid of blocks just in front of you, sitting on the ground
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local facing = CFrame.lookAt(root.Position, root.Position + (if look.Magnitude > 0 then look else Vector3.zAxis))
	local size = Config.BLOCK_SIZE
	local columns = math.min(amount, 5)
	for i = 1, amount do
		local col = (i - 1) % columns
		local row = math.floor((i - 1) / columns)
		local offset = Vector3.new((col - (columns - 1) / 2) * (size + 0.5), 0, -(10 + row * (size + 0.5)))
		local spot = facing:PointToWorldSpace(offset)
		MineGenerator.PlaceBlock(ore.id, Vector3.new(spot.X, root.Position.Y - 3 + size / 2, spot.Z))
	end
	return true, ("Placed %d %s block%s. Mine them!"):format(amount, ore.name, if amount == 1 then "" else "s")
end

function ownerActions.setCoins(_, data, amount)
	data.coins = math.clamp(math.floor(tonumber(amount) or 0), 0, 1e12)
	return true, ("Coins set to %d."):format(data.coins)
end

function ownerActions.maxUpgrades(player, data)
	data.pickaxe = #Config.Pickaxes
	data.backpack = #Config.Backpacks
	data.multiplier = #Config.Multipliers
	givePickaxe(player)
	return true, "Everything maxed out! 🏆"
end

function ownerActions.clearBag(player, data)
	data.inventory = {}
	syncHotbar(player)
	return true, "Backpack emptied."
end

function ownerActions.resetMine()
	MineGenerator.Reset()
	return true, "Fresh mine!"
end

function ownerActions.cutscene(player, _, oreId)
	if not Config.OreById[oreId] then
		return false, "Pick an ore first."
	end
	RareFind:FireClient(player, oreId, nil)
	return true, "Playing the cutscene..."
end

function ownerActions.surface(player)
	teleportToSurface(player)
	return true, "Back to the surface."
end

OwnerAction.OnServerInvoke = function(player, action, ...)
	if not Config.IsOwner(player) then
		return false, "Only the owner can do that."
	end
	local data = PlayerData.Get(player)
	local handler = ownerActions[action]
	if not data or not handler then
		return false, "Unknown action."
	end
	local ok, message = handler(player, data, ...)
	pushState(player)
	return ok, message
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
	local rarest = Instance.new("StringValue")
	rarest.Name = "Rarest"
	rarest.Parent = leaderstats
	leaderstats.Parent = player

	local function onCharacter(character)
		character:WaitForChild("Head", 10)
		player:WaitForChild("Backpack", 10)
		syncHotbar(player)
		showTitle(player)
		pushState(player)
	end
	player.CharacterAdded:Connect(onCharacter)

	givePickaxe(player)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	checkAchievements(player) -- in case Config gained new achievements they already qualify for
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
