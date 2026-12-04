-- GameServer
-- ==========
-- The "brain" of Gem Burrow. This runs on Roblox's servers, not on the
-- player's device, so it is the one place that decides what really happens:
-- whether a block breaks, how many coins you have, whether you can afford
-- an upgrade. The player's device only ASKS; the server decides.
-- That's what stops cheating.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local GemShapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GemShapes"))
local MineGenerator = require(script.Parent:WaitForChild("MineGenerator"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Farm = require(script.Parent:WaitForChild("Farm"))
local Leaderboards = require(script.Parent:WaitForChild("Leaderboards"))
local Admin = require(script.Parent:WaitForChild("Admin"))
local Trading = require(script.Parent:WaitForChild("Trading"))
local Training = require(script.Parent:WaitForChild("Training"))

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
local ChatAnnounce = newRemote("RemoteEvent", "ChatAnnounce") -- server: "post this in the chat"
local ViewInventory = newRemote("RemoteFunction", "ViewInventory") -- client: "show me this player's stuff"
local SetTradesOn = newRemote("RemoteEvent", "SetTradesOn") -- client: "turn my trade requests on/off"
local SendFeedback = newRemote("RemoteFunction", "SendFeedback") -- client: "here's my feedback"
local EventState = newRemote("RemoteEvent", "EventState") -- server: "these events are running"
local EventFx = newRemote("RemoteEvent", "EventFx") -- server: "show coin rain / fireworks"
local Train = newRemote("RemoteFunction", "Train") -- client: "lift this equipment on my plot"
local UseTNT = newRemote("RemoteEvent", "UseTNT") -- client: "throw this TNT at this spot"
local GoTo = newRemote("RemoteEvent", "GoTo") -- client: "take me to the sell pad / my plot"
local tradeRemotes = {}
for _, name in ipairs({ "TradeRequest", "TradeInvite", "TradeRespond", "TradeUpdate", "TradeSetOffer", "TradeAccept", "TradeCancel" }) do
	tradeRemotes[name] = newRemote("RemoteEvent", name)
end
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


-- Posts a message in everyone's chat, e.g. "asvgcxz found a Dragon Eye!"
local function announceInChat(text, color)
	ChatAnnounce:FireAllClients(text, (color or Color3.new(1, 1, 1)):ToHex())
end

-- OWNER EVENTS: Mutation Event and Luck boost ---------------------------------
-- Times use the server clock everyone shares, so the countdowns match.
local events = { mutationEndsAt = 0, luckEndsAt = 0, luck = 1, boosts = {} }

local function now()
	return workspace:GetServerTimeNow()
end

-- More admin abuse: timed boosts for everyone in the server
local BOOSTS = {
	{ id = "golden", name = "💰 GOLDEN HOUR", start = "Selling pays 3x!", color = Color3.fromRGB(255, 210, 60) },
	{ id = "speed", name = "⚡ SPEED RUSH", start = "Everyone is super fast!", color = Color3.fromRGB(90, 220, 255) },
	{ id = "onehit", name = "💥 ONE-HIT MINING", start = "Every block breaks in one swing!", color = Color3.fromRGB(255, 120, 60) },
	{ id = "bottomless", name = "🎒 BOTTOMLESS BACKPACK", start = "No backpack limit!", color = Color3.fromRGB(170, 130, 255) },
	{ id = "lowgravity", name = "🌙 LOW GRAVITY", start = "Moon jumps for everyone!", color = Color3.fromRGB(200, 220, 255) },
}
local BoostById = {}
for _, boost in ipairs(BOOSTS) do
	BoostById[boost.id] = boost
end

local function boostOn(id)
	return now() < (events.boosts[id] or 0)
end

-- TNT shop stock: which TNT each player may still buy before the next restock
local tntStock = {} -- TNT id -> how many each player may buy this round
local tntBought = {} -- player -> { TNT id -> bought this round }
local tntRestockAt = 0

local function tntLeft(player, id)
	local bought = if tntBought[player] then (tntBought[player][id] or 0) else 0
	return math.max(0, (tntStock[id] or 0) - bought)
end

local function tntStockFor(player)
	local left = {}
	for _, tnt in ipairs(Config.TNT) do
		left[tnt.id] = tntLeft(player, tnt.id)
	end
	return left
end

local function mutationEventOn()
	return now() < events.mutationEndsAt
end

local function sendEvents(player)
	local state = {
		mutationEndsAt = if mutationEventOn() then events.mutationEndsAt else nil,
		luckEndsAt = if events.luck > 1 then events.luckEndsAt else nil,
		luck = events.luck,
		boosts = {},
	}
	for _, boost in ipairs(BOOSTS) do
		if boostOn(boost.id) then
			table.insert(state.boosts, { name = boost.name, endsAt = events.boosts[boost.id] })
		end
	end
	if player then
		EventState:FireClient(player, state)
	else
		EventState:FireAllClients(state)
	end
end

-- SIZES AND MUTATIONS ------------------------------------------------------------
-- forcedSize / forcedMutation come from blocks the owner placed.
-- forcedMutation "None" means "definitely no mutation".
local function rollSize(ore, forcedSize)
	if forcedSize and Config.SizeById[forcedSize] then
		return Config.SizeById[forcedSize]
	end
	if ore.size and Config.SizeById[ore.size] then
		return Config.SizeById[ore.size] -- e.g. the Crown T-Rex is always Very Big
	end
	local total = 0
	for _, size in ipairs(Config.Sizes) do
		total += size.weight
	end
	local roll = math.random() * total
	for _, size in ipairs(Config.Sizes) do
		roll -= size.weight
		if roll <= 0 then
			return size
		end
	end
	return Config.SizeById.Medium
end

local function rollMutation(forcedMutation)
	if forcedMutation == "None" then
		return nil
	end
	if forcedMutation and Config.MutationById[forcedMutation] then
		return Config.MutationById[forcedMutation]
	end
	local eventOn = mutationEventOn()
	local boost = if eventOn then Config.MUTATION_EVENT_BOOST else 1
	for i = #Config.Mutations, 1, -1 do -- rarest first
		local mutation = Config.Mutations[i]
		local chance = mutation.chance * boost + (if eventOn then mutation.eventChance or 0 else 0)
		if math.random() < chance then
			return mutation
		end
	end
	return nil
end

-- "Huge Golden Ruby"
local function describeFind(ore, size, mutation)
	local words = {}
	if size and size.id ~= "Medium" then
		table.insert(words, size.id)
	end
	if mutation then
		table.insert(words, mutation.id)
	end
	table.insert(words, ore.name)
	return table.concat(words, " ")
end

local function pushState(player)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	StateUpdate:FireClient(player, {
		coins = data.coins,
		pickaxe = data.pickaxe,
		robuxPickaxe = data.robuxPickaxe,
		backpack = data.backpack,
		strength = data.strength,
		trainingTier = data.trainingTier,
		dumbbellLevel = data.dumbbellLevel,
		plot = player:GetAttribute("Plot"),
		tnt = data.tnt,
		tntStock = tntStockFor(player),
		tntRestockAt = tntRestockAt,
		tradesOn = data.tradesOn,
		inventory = data.inventory,
		used = countItems(data.inventory),
		capacity = capacityOf(data),
		bestDepth = data.bestDepth,
		totalMined = data.totalMined,
		totalEarned = data.totalEarned,
		harvests = data.harvests,
		mutations = data.mutations,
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
		leaderstats.Strength.Value = data.strength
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
	if ore.shape then
		-- A mini version of the gem's special shape, held in your hand
		handle.Transparency = 1
		local shape, rainbowParts = GemShapes.Build(ore)
		shape:ScaleTo(0.32)
		shape:PivotTo(handle.CFrame * CFrame.new(0, 0.3, 0))
		for _, part in ipairs(rainbowParts) do
			game:GetService("CollectionService"):AddTag(part, "Rainbow")
		end
		for _, part in ipairs(shape:GetChildren()) do
			part.Anchored = false
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
			part.Parent = tool
		end
		shape:Destroy()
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
	local info = if level == "robux" then Config.ROBUX_PICKAXE else Config.Pickaxes[level]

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

	-- A glowing trail that streaks behind the head when you swing
	local trailStart = Instance.new("Attachment")
	trailStart.Name = "TrailStart"
	trailStart.Position = Vector3.new(0, 1.85, 1.3)
	trailStart.Parent = handle
	local trailEnd = Instance.new("Attachment")
	trailEnd.Name = "TrailEnd"
	trailEnd.Position = Vector3.new(0, 1.85, -1.3)
	trailEnd.Parent = handle
	local trail = Instance.new("Trail")
	trail.Name = "SwingTrail"
	trail.Attachment0 = trailStart
	trail.Attachment1 = trailEnd
	trail.Color = ColorSequence.new(info.headColor, info.tipColor)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.LightEmission = 0.7
	trail.Lifetime = 0.22
	trail.FaceCamera = true
	trail.Enabled = false -- your own screen switches it on while you swing
	trail.Parent = handle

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

-- 3D models of every pickaxe, so the shop can show them spinning
do
	local previews = Instance.new("Folder")
	previews.Name = "PickaxeModels"
	for level in ipairs(Config.Pickaxes) do
		local model = makePickaxe(level)
		model.Name = tostring(level)
		model.Parent = previews
	end
	local robuxModel = makePickaxe("robux")
	robuxModel.Name = "robux"
	robuxModel.Parent = previews
	previews.Parent = ReplicatedStorage
end

local function pickaxeLevel(data)
	return if data.robuxPickaxe then "robux" else data.pickaxe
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
		makePickaxe(pickaxeLevel(data)).Parent = starterGear
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack and character then
		local tool = makePickaxe(pickaxeLevel(data))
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

-- Breaks (or chips) a block for a player and gives them what was inside.
-- Used by the pickaxe and by TNT. quiet = skip the crumbs (TNT does its own boom).
-- Returns: broken, ore
local function collectBlock(player, data, part, power, quiet)
	local blockPosition = part.Position
	local blockColor = part.Color
	local depth = part:GetAttribute("GridY")
	local forcedSize, forcedMutation = part:GetAttribute("ForceSize"), part:GetAttribute("ForceMutation")
	local broken, ore = MineGenerator.Damage(part, power)
	if not broken then
		return false, ore
	end

	-- Ores and gems get a random size and maybe a mutation. Bigger and
	-- mutated finds pay bonus coins straight away.
	local size, mutation = Config.SizeById.Medium, nil
	local findInfo = nil
	if ore.style then
		size = rollSize(ore, forcedSize)
		mutation = rollMutation(forcedMutation)
		local bonus = math.floor(ore.value * (size.multiplier * (if mutation then mutation.multiplier else 1) - 1))
		if bonus > 0 then
			data.coins += bonus
			data.totalEarned += bonus
		end
		if mutation then
			data.mutations += 1
		end
		if size.multiplier > 1 or mutation then
			findInfo = { name = describeFind(ore, size, mutation), bonus = bonus, size = size.id, mutation = mutation and mutation.id }
		end
	end

	-- Crumbs fly out in the ore's colour (or the rock's colour for plain rock)
	if not quiet or findInfo then
		BlockBroken:FireClient(player, blockPosition, if ore.style then ore.color else blockColor, findInfo)
	end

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
		RareFind:FireClient(player, ore.id, blockPosition, size.id, mutation and mutation.id)
	end
	-- Secret and rarer finds get a big banner for everyone in the server
	if Config.RarityRank[ore.rarity] >= Config.RarityRank.Secret then
		Announce:FireAllClients(player.Name, ore.id)
	end
	-- Legendary and rarer finds are posted in the chat
	if Config.RarityRank[ore.rarity] >= Config.RarityRank[Config.CHAT_ANNOUNCE_RARITY] then
		announceInChat(("💎 %s found a %s! (%s)"):format(player.Name, describeFind(ore, size, mutation), ore.rarity), Config.RarityById[ore.rarity].color)
	elseif mutation and mutation.multiplier >= 5 then
		announceInChat(("🧬 %s found a %s!"):format(player.Name, describeFind(ore, size, mutation)), mutation.color)
	end
	return true, ore
end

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

	local pickaxe = Config.PickaxeFor(data)
	local now = os.clock()
	if lastSwing[player] and now - lastSwing[player] < pickaxe.cooldown * 0.8 then
		return -- swinging faster than the pickaxe allows
	end
	lastSwing[player] = now

	if not boostOn("bottomless") and countItems(data.inventory) >= capacityOf(data) then
		if not lastFullWarning[player] or now - lastFullWarning[player] > 3 then
			lastFullWarning[player] = now
			Notify:FireClient(player, "🎒 Backpack full! Go back up and sell.", Color3.fromRGB(255, 170, 60))
		end
		return
	end

	-- Strength from training multiplies the pickaxe's power
	local power = if boostOn("onehit") then 1e9 else pickaxe.power * Config.DigMultiplier(data.strength)
	local broken, ore = collectBlock(player, data, part, power, false)
	if not broken then
		return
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
	if boostOn("golden") then
		total *= 3 -- Golden Hour!
	end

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

-- TNT ---------------------------------------------------------------------------
-- A stick of TNT for your hotbar. Click a spot in the mine to throw it.
local function makeTntTool(tnt)
	local tool = Instance.new("Tool")
	tool:SetAttribute("TntId", tnt.id)
	tool.ToolTip = tnt.name .. ": click a spot in the mine to throw it"
	tool.CanBeDropped = false
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.9, 1.6, 0.9)
	handle.Color = Color3.fromRGB(200, 40, 40)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	local band = Instance.new("Part")
	band.Name = "Band"
	band.Size = Vector3.new(0.95, 0.35, 0.95)
	band.Color = tnt.color
	band.Material = Enum.Material.Neon
	band.CanCollide = false
	band.Massless = true
	band.CFrame = handle.CFrame
	band.Parent = tool
	local fuse = Instance.new("Part")
	fuse.Name = "Fuse"
	fuse.Size = Vector3.new(0.12, 0.5, 0.12)
	fuse.Color = Color3.fromRGB(30, 30, 30)
	fuse.CanCollide = false
	fuse.Massless = true
	fuse.CFrame = handle.CFrame * CFrame.new(0, 1.05, 0)
	fuse.Parent = tool
	for _, piece in ipairs({ band, fuse }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = piece
		weld.Parent = piece
	end
	return tool
end

-- Keeps one TNT tool per kind you own in your hotbar, named with how many.
local function syncTntTools(player)
	local data = PlayerData.Get(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not data or not backpack then
		return
	end
	local existing = {}
	for _, container in ipairs({ backpack, player.Character }) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				local id = child:IsA("Tool") and child:GetAttribute("TntId")
				if id then
					existing[id] = child
				end
			end
		end
	end
	for _, tnt in ipairs(Config.TNT) do
		local count = data.tnt[tnt.id] or 0
		local tool = existing[tnt.id]
		if count > 0 then
			if not tool then
				tool = makeTntTool(tnt)
				tool.Parent = backpack
			end
			tool.Name = ("💣 %s x%d"):format(tnt.name, count)
		elseif tool then
			tool:Destroy()
		end
	end
end

local function pushStateToAll()
	for _, player in ipairs(Players:GetPlayers()) do
		pushState(player)
	end
end

-- Replaces the stock. Everyone can buy the new stock again.
local function setTntStock(newStock)
	table.clear(tntStock)
	for id, amount in pairs(newStock) do
		tntStock[id] = amount
	end
	table.clear(tntBought)
	pushStateToAll()
end

local function rollTntStock()
	local stock = {}
	for _, tnt in ipairs(Config.TNT) do
		if math.random() < tnt.chance then
			stock[tnt.id] = math.random(tnt.stock[1], tnt.stock[2])
		end
	end
	return stock
end

local function announceTntStock()
	local best = nil
	for _, tnt in ipairs(Config.TNT) do
		if (tntStock[tnt.id] or 0) > 0 then
			best = tnt
		end
	end
	Notify:FireAllClients("💣 The TNT shop has restocked!", Color3.fromRGB(255, 140, 60))
	if best and Config.RarityRank[best.id] and Config.RarityRank[best.id] >= Config.RarityRank.Legendary then
		announceInChat(("💣 %s is in stock in the TNT shop!"):format(best.name), best.color)
	end
end

-- Restock every 5 minutes
task.spawn(function()
	while true do
		tntRestockAt = now() + Config.TNT_RESTOCK_SECONDS
		setTntStock(rollTntStock())
		announceTntStock()
		task.wait(Config.TNT_RESTOCK_SECONDS)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	tntBought[player] = nil
end)

-- Throwing TNT: it flies to the spot, fizzes, then blows up every block around it.
local lastTnt = {}
UseTNT.OnServerEvent:Connect(function(player, tntId, target)
	local data = PlayerData.Get(player)
	local tnt = Config.TntById[tntId]
	if not data or not tnt or typeof(target) ~= "Vector3" or (data.tnt[tnt.id] or 0) < 1 then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if (root.Position - target).Magnitude > 70 then
		Notify:FireClient(player, "💣 Too far away! Throw it somewhere closer.", Color3.fromRGB(255, 170, 60))
		return
	end
	local clock = os.clock()
	if lastTnt[player] and clock - lastTnt[player] < 1 then
		return
	end
	lastTnt[player] = clock

	data.tnt[tnt.id] -= 1
	if data.tnt[tnt.id] <= 0 then
		data.tnt[tnt.id] = nil
	end
	syncTntTools(player)
	pushState(player)

	local bomb = Instance.new("Part")
	bomb.Name = "ThrownTNT"
	bomb.Size = Vector3.new(1.2, 2, 1.2)
	bomb.Color = Color3.fromRGB(200, 40, 40)
	bomb.Anchored = true
	bomb.CanCollide = false
	bomb.CanQuery = false
	bomb.CFrame = CFrame.new(root.Position + Vector3.new(0, 2, 0))
	local sparks = Instance.new("Sparkles")
	sparks.SparkleColor = tnt.color
	sparks.Parent = bomb
	local glow = Instance.new("PointLight")
	glow.Color = tnt.color
	glow.Range = 12
	glow.Parent = bomb
	bomb.Parent = workspace
	TweenService:Create(bomb, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { CFrame = CFrame.new(target + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()

	task.delay(1.7, function()
		bomb:Destroy()
		local radius = tnt.radius * Config.BLOCK_SIZE
		local boom = Instance.new("Explosion") -- just for looks: it can't hurt anyone or knock things over
		boom.BlastPressure = 0
		boom.BlastRadius = radius
		boom.DestroyJointRadiusPercent = 0
		boom.ExplosionType = Enum.ExplosionType.NoCraters
		boom.Position = target
		boom.Parent = workspace

		local got, full = 0, false
		-- Breaking blocks uncovers new ones, so look again a few times
		for _ = 1, 8 do
			local blocks = MineGenerator.BlocksInRadius(target, radius)
			if #blocks == 0 then
				break
			end
			for i, block in ipairs(blocks) do
				if not boostOn("bottomless") and countItems(data.inventory) >= capacityOf(data) then
					full = true
					break
				end
				if block.Parent and collectBlock(player, data, block, 1e9, true) then
					got += 1
				end
				if i % 40 == 0 then
					task.wait() -- big blasts: spread the work out so the game doesn't freeze
				end
			end
			if full then
				break
			end
		end
		if player.Parent then
			syncHotbar(player)
			checkAchievements(player)
			pushState(player)
			Notify:FireClient(player, ("💥 %s broke %d blocks!%s"):format(tnt.name, got, if full then " Your backpack is full!" else ""),
				tnt.color)
		end
	end)
end)

-- SHOP ------------------------------------------------------------------
Buy.OnServerInvoke = function(player, kind, itemId)
	local data = PlayerData.Get(player)
	if not data then
		return false, "Still loading..."
	end

	if kind == "dumbbell" then
		local nextLevel = Config.DumbbellLevels[(data.dumbbellLevel or 1) + 1]
		if not nextLevel then
			return false, "Your Dumbbell is already max level! 🏆"
		end
		if data.coins < nextLevel.price then
			return false, ("You need %s more coins."):format(Config.Short(nextLevel.price - data.coins))
		end
		data.coins -= nextLevel.price
		data.dumbbellLevel = (data.dumbbellLevel or 1) + 1
		Training.UpdateDumbbell(player)
		pushState(player)
		return true, ("💪 Dumbbell upgraded to Level %d! +%s strength per lift."):format(data.dumbbellLevel, Config.Short(nextLevel.gain))
	end

	if kind == "tnt" then
		local tnt = Config.TntById[itemId]
		if not tnt then
			return false, "Unknown TNT."
		end
		if tntLeft(player, tnt.id) <= 0 then
			return false, ("%s is sold out! The shop restocks every 5 minutes."):format(tnt.name)
		end
		if data.coins < tnt.price then
			return false, ("You need %s more coins."):format(Config.Short(tnt.price - data.coins))
		end
		data.coins -= tnt.price
		tntBought[player] = tntBought[player] or {}
		tntBought[player][tnt.id] = (tntBought[player][tnt.id] or 0) + 1
		data.tnt[tnt.id] = (data.tnt[tnt.id] or 0) + 1
		syncTntTools(player)
		pushState(player)
		return true, ("💣 You got a %s! It's in your hotbar."):format(tnt.name)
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
		return false, ("You need %s more coins."):format(Config.Short(nextItem.price - data.coins))
	end

	data.coins -= nextItem.price
	data[field] += 1
	if kind == "pickaxe" then
		givePickaxe(player)
	end
	pushState(player)
	return true, ("🎉 You got the %s!"):format(nextItem.name)
end

-- ROBUX SHOP ----------------------------------------------------------------
-- The Robux pickaxe is a Game Pass: once bought, it's yours forever.
local function giveRobuxPickaxe(player)
	local data = PlayerData.Get(player)
	if not data or data.robuxPickaxe then
		return
	end
	data.robuxPickaxe = true
	givePickaxe(player)
	pushState(player)
	Notify:FireClient(player, ("💎 You got the %s! Power %d!"):format(Config.ROBUX_PICKAXE.name, Config.ROBUX_PICKAXE.power), Color3.fromRGB(110, 220, 255))
	announceInChat(("💎 %s got the %s!"):format(player.Name, Config.ROBUX_PICKAXE.name), Color3.fromRGB(110, 220, 255))
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and passId == Config.ROBUX_PICKAXE.passId and passId ~= 0 then
		giveRobuxPickaxe(player)
	end
end)

-- Coin packs are Developer Products. Roblox calls this after each purchase,
-- and keeps calling until we say the coins were given.
MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and PlayerData.Get(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- they'll get it next time they join
	end
	if table.find(data.receipts, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- already given
	end
	local pack, trainingTier = nil, nil
	for _, candidate in ipairs(Config.CoinPacks) do
		if candidate.productId ~= 0 and candidate.productId == receipt.ProductId then
			pack = candidate
		end
	end
	for tier, step in ipairs(Config.PowerTraining) do
		if step.productId ~= 0 and step.productId == receipt.ProductId then
			trainingTier = tier
		end
	end
	if not pack and not trainingTier then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if pack then
		data.coins += pack.coins
	end
	if trainingTier then
		data.trainingTier = math.max(data.trainingTier, trainingTier)
	end
	table.insert(data.receipts, receipt.PurchaseId)
	while #data.receipts > 50 do
		table.remove(data.receipts, 1)
	end
	if PlayerData.Save(player) == false then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- couldn't save: Roblox will ask again
	end
	pushState(player)
	if pack then
		Notify:FireClient(player, ("%s: +%s coins! Thank you! 💖"):format(pack.name, Config.Short(pack.coins)), Color3.fromRGB(255, 220, 80))
	else
		local multiplier = Config.TrainingMultiplier(trainingTier)
		Notify:FireClient(player, ("💪 %dx Power Training! Every lift now gives %dx strength!"):format(multiplier, multiplier), Color3.fromRGB(255, 140, 60))
		announceInChat(("💪 %s got %dx Power Training!"):format(player.Name, multiplier), Color3.fromRGB(255, 140, 60))
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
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

-- TRADING, LOOKING AT OTHER PLAYERS, FEEDBACK ---------------------------------
Trading.Setup(tradeRemotes, {
	getData = PlayerData.Get,
	syncHotbar = syncHotbar,
	pushState = pushState,
	notify = function(player, text, color)
		Notify:FireClient(player, text, color)
	end,
})

SetTradesOn.OnServerEvent:Connect(function(player, on)
	local data = PlayerData.Get(player)
	if data then
		data.tradesOn = on == true
		pushState(player)
	end
end)

-- Anyone can look at what another player is carrying
ViewInventory.OnServerInvoke = function(_, targetName)
	local target = typeof(targetName) == "string" and Players:FindFirstChild(targetName)
	local data = target and target:IsA("Player") and PlayerData.Get(target)
	if not data then
		return nil
	end
	return {
		name = target.Name,
		inventory = data.inventory,
		rarest = data.rarest,
		strength = data.strength,
		bestDepth = data.bestDepth,
		title = data.title,
		tradesOn = data.tradesOn,
		pickaxe = Config.PickaxeFor(data).name,
	}
end

SendFeedback.OnServerInvoke = function(player, text)
	return Admin.AddFeedback(player, text)
end

-- OWNER MENU ----------------------------------------------------------------
-- Only the owners listed in Config can use these. The check happens HERE on
-- the server, so nobody else can sneak in, even with a hacked device.
local ownerActions = {}

-- Finds a player in this server by name (capital letters don't matter)
local function findPlayer(name)
	if typeof(name) ~= "string" or name == "" then
		return nil
	end
	name = string.lower(name)
	for _, other in ipairs(Players:GetPlayers()) do
		if string.lower(other.Name) == name or string.lower(other.DisplayName) == name then
			return other
		end
	end
	return nil
end

function ownerActions.players()
	local names = {}
	for _, other in ipairs(Players:GetPlayers()) do
		table.insert(names, other.Name)
	end
	return true, names
end

function ownerActions.giftOre(player, _, targetName, oreId, amount)
	local target = findPlayer(targetName)
	local targetData = target and PlayerData.Get(target)
	local ore = Config.OreById[oreId]
	amount = math.clamp(math.floor(tonumber(amount) or 1), 1, 100000)
	if not targetData then
		return false, "No player called that is in this server."
	end
	if not ore then
		return false, "Pick an ore on the Ores tab first."
	end
	targetData.inventory[ore.id] = (targetData.inventory[ore.id] or 0) + amount
	syncHotbar(target)
	pushState(target)
	Notify:FireClient(target, ("🎁 %s gifted you %d %s!"):format(player.Name, amount, ore.name), Color3.fromRGB(255, 200, 255))
	return true, ("Gifted %d %s to %s."):format(amount, ore.name, target.Name)
end

function ownerActions.giftCoins(player, _, targetName, amount)
	local target = findPlayer(targetName)
	local targetData = target and PlayerData.Get(target)
	amount = math.clamp(math.floor(tonumber(amount) or 0), 1, 1e12)
	if not targetData then
		return false, "No player called that is in this server."
	end
	targetData.coins += amount
	pushState(target)
	Notify:FireClient(target, ("🎁 %s gifted you %d coins!"):format(player.Name, amount), Color3.fromRGB(255, 220, 90))
	return true, ("Gifted %d coins to %s."):format(amount, target.Name)
end

function ownerActions.kick(_, _, targetName, reason)
	local target = findPlayer(targetName)
	if not target then
		return false, "No player called that is in this server."
	end
	if Config.IsOwner(target) then
		return false, "You can't kick an owner."
	end
	target:Kick("You were kicked by the owner." .. (if typeof(reason) == "string" and reason ~= "" then " Reason: " .. reason else ""))
	return true, ("Kicked %s."):format(target.Name)
end

function ownerActions.ban(player, _, targetName, reason)
	if typeof(targetName) ~= "string" or targetName == "" then
		return false, "Type a name first."
	end
	local target = findPlayer(targetName)
	local userId = target and target.UserId
	if not userId then
		local ok, id = pcall(function()
			return Players:GetUserIdFromNameAsync(targetName)
		end)
		if not ok then
			return false, "Couldn't find a Roblox player with that name."
		end
		userId = id
	end
	if target and Config.IsOwner(target) then
		return false, "You can't ban an owner."
	end
	Admin.Ban(userId, if target then target.Name else targetName, player.Name)
	if target then
		target:Kick("You are banned from this game." .. (if typeof(reason) == "string" and reason ~= "" then " Reason: " .. reason else ""))
	end
	return true, ("Banned %s."):format(targetName)
end

function ownerActions.unban(_, _, targetName)
	if typeof(targetName) ~= "string" or targetName == "" then
		return false, "Type a name first."
	end
	local userId = Admin.FindTestBan(targetName) -- a Studio test player?
	if not userId then
		local ok, id = pcall(function()
			return Players:GetUserIdFromNameAsync(targetName)
		end)
		if not ok then
			return false, "Couldn't find a Roblox player with that name."
		end
		userId = id
	end
	Admin.Unban(userId)
	return true, ("Unbanned %s. They can join again."):format(targetName)
end

function ownerActions.feedback()
	return true, Admin.GetFeedback()
end

-- ADMIN ABUSE EVENTS (everyone in the server benefits) -------------------------------
local function eventMinutes(minutes)
	return math.clamp(tonumber(minutes) or Config.EVENT_DEFAULT_MINUTES, 0.5, 120)
end

function ownerActions.mutationEvent(player, _, minutes)
	minutes = eventMinutes(minutes)
	events.mutationEndsAt = now() + minutes * 60
	sendEvents()
	Notify:FireAllClients(("🧬 MUTATION EVENT for %s minutes! Ores mutate way more often!"):format(tostring(minutes)), Color3.fromRGB(255, 120, 255))
	announceInChat(("🧬 %s started a MUTATION EVENT for %s minutes!"):format(player.Name, tostring(minutes)), Color3.fromRGB(255, 120, 255))
	return true, "Mutation Event started!"
end

function ownerActions.luckEvent(player, _, multiplier, minutes)
	minutes = eventMinutes(minutes)
	events.luck = math.clamp(math.floor(tonumber(multiplier) or 5), 2, 100)
	events.luckEndsAt = now() + minutes * 60
	MineGenerator.SetLuck(events.luck)
	sendEvents()
	Notify:FireAllClients(("🍀 LUCK x%d for %s minutes! Rare gems everywhere!"):format(events.luck, tostring(minutes)), Color3.fromRGB(120, 255, 140))
	announceInChat(("🍀 %s started LUCK x%d for %s minutes!"):format(player.Name, events.luck, tostring(minutes)), Color3.fromRGB(120, 255, 140))
	return true, ("Luck x%d started!"):format(events.luck)
end

-- Timed boosts: Golden Hour, Speed Rush, One-Hit Mining, Bottomless Backpack, Low Gravity
local function startBoost(player, id, minutes)
	local boost = BoostById[id]
	if not boost then
		return false, "Unknown event."
	end
	events.boosts[id] = now() + minutes * 60
	sendEvents()
	Notify:FireAllClients(("%s for %s minutes! %s"):format(boost.name, tostring(minutes), boost.start), boost.color)
	announceInChat(("%s started %s for %s minutes!"):format(player.Name, boost.name, tostring(minutes)), boost.color)
	return true, boost.name .. " started!"
end

function ownerActions.boost(player, _, id, minutes)
	return startBoost(player, id, eventMinutes(minutes))
end

-- 🌠 METEOR SHOWER: flaming meteors crash around spawn and turn into rare gem blocks
local TweenService = game:GetService("TweenService")
local METEOR_RARITIES = { { "Legendary", 40 }, { "Mythic", 30 }, { "Secret", 15 }, { "???", 10 }, { "Qurora", 5 } }

local function randomMeteorOre()
	local total = 0
	for _, entry in ipairs(METEOR_RARITIES) do
		total += entry[2]
	end
	local roll = math.random() * total
	local rarity = METEOR_RARITIES[1][1]
	for _, entry in ipairs(METEOR_RARITIES) do
		roll -= entry[2]
		if roll <= 0 then
			rarity = entry[1]
			break
		end
	end
	local choices = {}
	for _, ore in ipairs(Config.Ores) do
		if ore.rarity == rarity and ore.style then
			table.insert(choices, ore)
		end
	end
	return choices[math.random(#choices)]
end

local function groundBelow(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -500, 0), params)
end

local function dropMeteor(centre, groundY)
	local ore = randomMeteorOre()
	if not ore then
		return
	end
	-- Find a flat, open spot on the ground (not on a roof, not down the mine)
	local spot = nil
	for _ = 1, 8 do
		local angle = math.random() * math.pi * 2
		local distance = math.random(18, 45)
		local hit = groundBelow(centre.X + math.cos(angle) * distance, centre.Z + math.sin(angle) * distance)
		if hit and hit.Normal.Y > 0.9 and math.abs(hit.Position.Y - groundY) < 3 then
			spot = hit.Position
			break
		end
	end
	if not spot then
		return
	end
	local rock = Instance.new("Part")
	rock.Name = "Meteor"
	rock.Shape = Enum.PartType.Ball
	rock.Size = Vector3.new(5, 5, 5)
	rock.Material = Enum.Material.Neon
	rock.Color = Color3.fromRGB(255, 120, 30)
	rock.Anchored = true
	rock.CanCollide = false
	rock.CanQuery = false
	rock.CanTouch = false
	rock.Position = spot + Vector3.new(70, 200, 30)
	local fire = Instance.new("Fire")
	fire.Size = 12
	fire.Heat = 20
	fire.Parent = rock
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 150, 60)
	glow.Range = 30
	glow.Brightness = 2
	glow.Parent = rock
	rock.Parent = workspace
	local fall = TweenService:Create(rock, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = spot + Vector3.new(0, 2, 0) })
	fall.Completed:Connect(function()
		rock:Destroy()
		local boom = Instance.new("Explosion") -- just for looks: it can't hurt anyone or knock things over
		boom.BlastPressure = 0
		boom.BlastRadius = 10
		boom.DestroyJointRadiusPercent = 0
		boom.Position = spot
		boom.Parent = workspace
		MineGenerator.PlaceBlock(ore.id, spot + Vector3.new(0, Config.BLOCK_SIZE / 2, 0))
	end)
	fall:Play()
end

function ownerActions.meteorShower(player)
	local centre = MineGenerator.GetSurfacePosition()
	local groundHit = groundBelow(centre.X, centre.Z)
	local groundY = if groundHit then groundHit.Position.Y else centre.Y - 4
	Notify:FireAllClients("🌠 METEOR SHOWER! Rare gems are falling around spawn!", Color3.fromRGB(255, 150, 60))
	announceInChat(("🌠 %s called down a METEOR SHOWER!"):format(player.Name), Color3.fromRGB(255, 150, 60))
	for i = 1, 10 do
		task.delay(i * 0.7, dropMeteor, centre, groundY)
	end
	return true, "Meteors incoming!"
end

-- 💸 COIN RAIN: everyone gets paid (10% of what they have, at least 10,000)
function ownerActions.coinRain(player)
	for _, other in ipairs(Players:GetPlayers()) do
		local data = PlayerData.Get(other)
		if data then
			local amount = math.max(10000, math.floor(data.coins * 0.1))
			data.coins += amount
			data.totalEarned += amount
			EventFx:FireClient(other, "coinrain", amount)
			pushState(other)
		end
	end
	announceInChat(("💸 %s made it RAIN COINS on everyone!"):format(player.Name), Color3.fromRGB(255, 220, 80))
	return true, "Coin rain sent!"
end

-- 🎆 FIREWORKS over spawn
function ownerActions.fireworks(player)
	EventFx:FireAllClients("fireworks")
	announceInChat(("🎆 %s started a FIREWORKS SHOW at spawn!"):format(player.Name), Color3.fromRGB(255, 140, 220))
	return true, "Fireworks!"
end

-- 💣 TNT SHOP: the owner picks what's in stock
function ownerActions.tntStock(_, _, tntId, amount)
	local tnt = Config.TntById[tntId]
	amount = math.clamp(math.floor(tonumber(amount) or 0), 0, 99)
	if not tnt then
		return false, "Pick a TNT."
	end
	tntStock[tnt.id] = if amount > 0 then amount else nil
	for _, bought in pairs(tntBought) do
		bought[tnt.id] = nil -- everyone can buy the new amount
	end
	pushStateToAll()
	return true, if amount > 0 then ("%s: %d in stock for everyone."):format(tnt.name, amount) else ("%s removed from the shop."):format(tnt.name)
end

function ownerActions.tntRestock()
	setTntStock(rollTntStock())
	announceTntStock()
	return true, "TNT shop restocked at random."
end

function ownerActions.tntStockAll(_, _, amount)
	amount = math.clamp(math.floor(tonumber(amount) or 5), 1, 99)
	local stock = {}
	for _, tnt in ipairs(Config.TNT) do
		stock[tnt.id] = amount
	end
	setTntStock(stock)
	announceTntStock()
	return true, ("Every TNT is in stock (%d each)!"):format(amount)
end

-- 😈 MEGA ADMIN ABUSE: every event at once
function ownerActions.megaAbuse(player, _, minutes)
	minutes = eventMinutes(minutes)
	for _, boost in ipairs(BOOSTS) do
		events.boosts[boost.id] = now() + minutes * 60
	end
	events.mutationEndsAt = now() + minutes * 60
	events.luck = 25
	events.luckEndsAt = now() + minutes * 60
	MineGenerator.SetLuck(events.luck)
	sendEvents()
	Notify:FireAllClients(("😈 MEGA ADMIN ABUSE for %s minutes! EVERYTHING IS ON!"):format(tostring(minutes)), Color3.fromRGB(255, 60, 120))
	announceInChat(("😈 %s unleashed MEGA ADMIN ABUSE: every event at once for %s minutes!"):format(player.Name, tostring(minutes)), Color3.fromRGB(255, 60, 120))
	ownerActions.meteorShower(player)
	ownerActions.fireworks(player)
	return true, "MEGA ADMIN ABUSE unleashed! 😈"
end

-- Keeps Speed Rush and Low Gravity applied (and switches them off), and ends boosts on time
task.spawn(function()
	local starter = game:GetService("StarterPlayer")
	while true do
		task.wait(0.5)
		local eventFast = boostOn("speed")
		for _, p in ipairs(Players:GetPlayers()) do
			local fast = eventFast
			local wantSpeed = if fast then starter.CharacterWalkSpeed * 2 else starter.CharacterWalkSpeed
			local humanoid = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			-- a speed of 0 means a cutscene has frozen the player; leave that alone
			if humanoid and humanoid.WalkSpeed > 0 and humanoid.WalkSpeed ~= wantSpeed then
				humanoid.WalkSpeed = wantSpeed
				humanoid.JumpPower = if fast then starter.CharacterJumpPower * 1.6 else starter.CharacterJumpPower
				humanoid.JumpHeight = if fast then starter.CharacterJumpHeight * 2.5 else starter.CharacterJumpHeight
			end
		end
		local wantGravity = if boostOn("lowgravity") then 60 else 196.2
		if workspace.Gravity ~= wantGravity then
			workspace.Gravity = wantGravity
		end
		for id, endsAt in pairs(events.boosts) do
			if endsAt > 0 and now() >= endsAt then
				events.boosts[id] = 0
				sendEvents()
				Notify:FireAllClients(BoostById[id].name .. " is over.")
			end
		end
	end
end)

function ownerActions.stopEvents()
	events.mutationEndsAt = 0
	events.luckEndsAt = 0
	events.luck = 1
	events.boosts = {}
	MineGenerator.SetLuck(1)
	sendEvents()
	Notify:FireAllClients("The events are over.")
	return true, "All events stopped."
end

-- Ends the Luck event when its time runs out (new blocks go back to normal)
task.spawn(function()
	while true do
		task.wait(1)
		if events.luck > 1 and now() >= events.luckEndsAt then
			events.luck = 1
			MineGenerator.SetLuck(1)
			sendEvents()
			Notify:FireAllClients("🍀 The Luck event is over.")
		end
	end
end)

-- The Owner Menu sends "Random" when no size/mutation is picked
local function pickedSize(sizeId)
	return if Config.SizeById[sizeId] then sizeId else nil
end
local function pickedMutation(mutationId)
	return if mutationId == "None" or Config.MutationById[mutationId] then mutationId else nil
end

function ownerActions.give(player, data, oreId, amount, sizeId, mutationId)
	local ore = Config.OreById[oreId]
	amount = math.clamp(math.floor(tonumber(amount) or 1), 1, 100000)
	if not ore then
		return false, "Pick an ore first."
	end
	data.inventory[ore.id] = (data.inventory[ore.id] or 0) + amount
	syncHotbar(player)
	-- A picked size or mutation pays its bonus coins, just like mining one
	local size = Config.SizeById[pickedSize(sizeId) or "Medium"]
	local mutation = Config.MutationById[pickedMutation(mutationId) or ""]
	local bonus = math.floor(ore.value * (size.multiplier * (if mutation then mutation.multiplier else 1) - 1)) * amount
	if bonus > 0 then
		data.coins += bonus
		return true, ("Gave you %d %s (+%d bonus coins)."):format(amount, describeFind(ore, size, mutation), bonus)
	end
	return true, ("Gave you %d %s."):format(amount, ore.name)
end

function ownerActions.place(player, data, oreId, amount, sizeId, mutationId)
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
		MineGenerator.PlaceBlock(ore.id, Vector3.new(spot.X, root.Position.Y - 3 + size / 2, spot.Z), pickedSize(sizeId), pickedMutation(mutationId))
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

-- The Sell and Plot buttons at the top of the screen
GoTo.OnServerEvent:Connect(function(player, where)
	local clock = os.clock()
	if lastTeleport[player] and clock - lastTeleport[player] < 2 then
		return
	end
	lastTeleport[player] = clock
	local character = player.Character
	if not (character and character:FindFirstChild("HumanoidRootPart")) then
		return
	end
	if where == "sell" then
		-- landing on the sell pad sells your backpack
		character:PivotTo(CFrame.new(world.sellPad.Position + Vector3.new(math.random(-2, 2), 4, math.random(-2, 2))))
	elseif where == "plot" then
		Training.TeleportHome(player)
	end
end)

-- THE TRAINING GROUNDS ----------------------------------------------------------
Training.Setup(world.trainingPlots, {
	train = Train,
	getData = PlayerData.Get,
	pushState = pushState,
	checkAchievements = checkAchievements,
})

-- PLAYERS JOINING AND LEAVING ---------------------------------------------
local function onPlayerAdded(player)
	if not Config.IsOwner(player) and Admin.IsBanned(player.UserId) then
		player:Kick("You are banned from this game.")
		return
	end
	local data = PlayerData.Load(player)
	if not data then
		return
	end

	-- Bought the Robux pickaxe Game Pass on the website, or before saving worked?
	if Config.ROBUX_PICKAXE.passId ~= 0 and not data.robuxPickaxe then
		local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, Config.ROBUX_PICKAXE.passId)
		if ok and owns then
			data.robuxPickaxe = true
		end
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
	local strength = Instance.new("IntValue")
	strength.Name = "Strength"
	strength.Parent = leaderstats
	leaderstats.Parent = player

	local function onCharacter(character)
		character:WaitForChild("Head", 10)
		player:WaitForChild("Backpack", 10)
		syncHotbar(player)
		syncTntTools(player)
		Training.UpdateDumbbell(player)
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
	sendEvents(player)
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
