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
local GemShapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GemShapes"))
local MineGenerator = require(script.Parent:WaitForChild("MineGenerator"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Farm = require(script.Parent:WaitForChild("Farm"))
local Leaderboards = require(script.Parent:WaitForChild("Leaderboards"))
local Admin = require(script.Parent:WaitForChild("Admin"))
local Trading = require(script.Parent:WaitForChild("Trading"))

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

local function multiplierOf(data)
	return Config.MoneyMultiplier(data.rebirths)
end

-- Posts a message in everyone's chat, e.g. "asvgcxz found a Dragon Eye!"
local function announceInChat(text, color)
	ChatAnnounce:FireAllClients(text, (color or Color3.new(1, 1, 1)):ToHex())
end

-- OWNER EVENTS: Mutation Event and Luck boost ---------------------------------
-- Times use the server clock everyone shares, so the countdowns match.
local events = { mutationEndsAt = 0, luckEndsAt = 0, luck = 1 }

local function now()
	return workspace:GetServerTimeNow()
end

local function mutationEventOn()
	return now() < events.mutationEndsAt
end

local function sendEvents(player)
	local state = {
		mutationEndsAt = if mutationEventOn() then events.mutationEndsAt else nil,
		luckEndsAt = if events.luck > 1 then events.luckEndsAt else nil,
		luck = events.luck,
	}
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
		backpack = data.backpack,
		rebirths = data.rebirths,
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
		leaderstats.Rebirths.Value = data.rebirths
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
	local forcedSize, forcedMutation = part:GetAttribute("ForceSize"), part:GetAttribute("ForceMutation")
	local broken, ore = MineGenerator.Damage(part, pickaxe.power)
	if not broken then
		return
	end

	-- Ores and gems get a random size and maybe a mutation. Bigger and
	-- mutated finds pay bonus coins straight away.
	local size, mutation = Config.SizeById.Medium, nil
	local findInfo = nil
	if ore.style then
		size = rollSize(ore, forcedSize)
		mutation = rollMutation(forcedMutation)
		local bonus = math.floor(ore.value * (size.multiplier * (if mutation then mutation.multiplier else 1) - 1) * multiplierOf(data))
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
	BlockBroken:FireClient(player, blockPosition, if ore.style then ore.color else blockColor, findInfo)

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

-- REBIRTH ------------------------------------------------------------------
-- Costs coins, resets coins/pickaxe/backpack/bag, and makes every sale worth more.
local function rebirth(player, data)
	local cost = Config.RebirthCost(data.rebirths)
	if data.coins < cost then
		return false, ("You need %d more coins to rebirth."):format(cost - data.coins)
	end
	if Trading.IsTrading(player) then
		return false, "Finish your trade first."
	end
	data.rebirths += 1
	data.coins = 0
	data.pickaxe = 1
	data.backpack = 1
	data.inventory = {}
	givePickaxe(player)
	syncHotbar(player)
	teleportToSurface(player)
	checkAchievements(player)
	pushState(player)
	announceInChat(("🔁 %s rebirthed! Rebirth %d: money is now x%s"):format(player.Name, data.rebirths,
		tostring(Config.MoneyMultiplier(data.rebirths))), Color3.fromRGB(255, 200, 90))
	return true, ("🔁 Rebirth %d! Every sale now earns x%s coins."):format(data.rebirths, tostring(Config.MoneyMultiplier(data.rebirths)))
end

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
	elseif kind == "rebirth" then
		return rebirth(player, data)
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
		rebirths = data.rebirths,
		bestDepth = data.bestDepth,
		title = data.title,
		tradesOn = data.tradesOn,
		pickaxe = Config.Pickaxes[data.pickaxe].name,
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

function ownerActions.stopEvents()
	events.mutationEndsAt = 0
	events.luckEndsAt = 0
	events.luck = 1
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
	local bonus = math.floor(ore.value * (size.multiplier * (if mutation then mutation.multiplier else 1) - 1) * multiplierOf(data)) * amount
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
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = leaderstats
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
