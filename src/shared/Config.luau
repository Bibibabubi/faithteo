-- Config
-- ======
-- Every number that shapes Gem Burrow lives here.
-- Want gems to be worth more? Pickaxes cheaper? A deeper mine?
-- Change it here. You won't need to touch the other scripts.

local Config = {}

Config.GAME_NAME = "Gem Burrow"

-- THE OWNER --------------------------------------------------------------
-- These players get the Owner Menu (spawn ores, set coins, and so on).
Config.OWNER_NAMES = { "asvgcxz" }

-- THE MINE -------------------------------------------------------------
Config.BLOCK_SIZE = 6 -- each block is a 6 x 6 x 6 stud cube
Config.MINE_WIDTH = 16 -- blocks across (left/right)
Config.MINE_LENGTH = 16 -- blocks across (forward/back)
Config.MINE_DEPTH = 120 -- how many layers deep the mine goes
Config.MINE_RESET_SECONDS = 600 -- a fresh mine every 10 minutes

-- MINING ---------------------------------------------------------------
Config.MAX_REACH = 22 -- how far away (in studs) you can mine a block

-- SAVING ---------------------------------------------------------------
Config.AUTOSAVE_SECONDS = 120
Config.DATASTORE_NAME = "GemBurrow_PlayerData_v1"

-- LEADERBOARDS -----------------------------------------------------------
Config.LEADERBOARD_REFRESH_SECONDS = 60
Config.LEADERBOARD_SIZE = 10

-- RARITIES (from most common to rarest) ------------------------------------
-- The order matters: lower in the list = rarer.
Config.Rarities = {
	{ id = "Common", color = Color3.fromRGB(200, 200, 205) },
	{ id = "Uncommon", color = Color3.fromRGB(95, 220, 110) },
	{ id = "Rare", color = Color3.fromRGB(80, 165, 255) },
	{ id = "Epic", color = Color3.fromRGB(190, 95, 255) },
	{ id = "Legendary", color = Color3.fromRGB(255, 190, 40) },
	{ id = "Mythic", color = Color3.fromRGB(255, 80, 125) },
	{ id = "Secret", color = Color3.fromRGB(120, 255, 225) },
	{ id = "???", color = Color3.fromRGB(255, 255, 255) },
	{ id = "Qurora", color = Color3.fromRGB(255, 150, 255), rainbow = true },
	{ id = "Funky", color = Color3.fromRGB(255, 200, 60), rainbow = true },
}

-- ORES -----------------------------------------------------------------
-- rarity    = one of the rarities above
-- hardness  = how many "hits" it takes with the weakest pickaxe
-- value     = coins you get when you sell one
-- minDepth / maxDepth = which layers it can appear on
-- weight    = how common it is (bigger = more common)
-- style     = "ore" shows chunks in the rock, "gem" shows glowing crystals
-- hotbar    = true means it shows up in your hotbar and can be planted on the farm
-- shape     = a special glowing shape for the gem (see GemShapes): "star", "flame",
--             "orb", "eye", "heart", "ring", "pearl", "fang" or "tiki"
-- cutscene  = the celebration when found: "rare", "epic", "legendary", "mythic",
--             "secret", "unknown", "qurora" or "tiki" (delete it to turn the cutscene off)
Config.Ores = {
	-- Plain rock (makes up most of the mine)
	{ id = "Dirt", name = "Dirt", rarity = "Common", color = Color3.fromRGB(120, 84, 54), material = Enum.Material.Ground,
		hardness = 1, value = 1, minDepth = 1, maxDepth = 15, weight = 100 },
	{ id = "Stone", name = "Stone", rarity = "Common", color = Color3.fromRGB(128, 126, 130), material = Enum.Material.Slate,
		hardness = 2, value = 2, minDepth = 10, maxDepth = 60, weight = 100 },
	{ id = "DeepRock", name = "Deep Rock", rarity = "Common", color = Color3.fromRGB(58, 56, 72), material = Enum.Material.Basalt,
		hardness = 4, value = 3, minDepth = 50, maxDepth = 95, weight = 100 },
	{ id = "AbyssRock", name = "Abyss Rock", rarity = "Common", color = Color3.fromRGB(42, 30, 60), material = Enum.Material.Basalt,
		hardness = 6, value = 5, minDepth = 85, maxDepth = 120, weight = 100 },

	-- Ores
	{ id = "Coal", name = "Coal", rarity = "Common", color = Color3.fromRGB(28, 28, 30), material = Enum.Material.Slate, style = "ore",
		hardness = 3, value = 5, minDepth = 3, maxDepth = 50, weight = 14 },
	{ id = "Copper", name = "Copper", rarity = "Uncommon", color = Color3.fromRGB(215, 120, 60), material = Enum.Material.Metal, style = "ore",
		hardness = 4, value = 10, minDepth = 8, maxDepth = 70, weight = 10, hotbar = true },
	{ id = "Iron", name = "Iron", rarity = "Uncommon", color = Color3.fromRGB(225, 205, 185), material = Enum.Material.Metal, style = "ore",
		hardness = 6, value = 20, minDepth = 15, maxDepth = 100, weight = 8, hotbar = true },
	{ id = "Gold", name = "Gold", rarity = "Rare", color = Color3.fromRGB(255, 200, 40), material = Enum.Material.Foil, style = "ore",
		hardness = 8, value = 50, minDepth = 22, weight = 5, cutscene = "rare", hotbar = true },

	-- Gems
	{ id = "Ruby", name = "Ruby", rarity = "Epic", color = Color3.fromRGB(235, 35, 70), material = Enum.Material.Glass, style = "gem",
		hardness = 12, value = 120, minDepth = 30, weight = 2.5, cutscene = "epic", hotbar = true },
	{ id = "Emerald", name = "Emerald", rarity = "Epic", color = Color3.fromRGB(40, 215, 100), material = Enum.Material.Glass, style = "gem",
		hardness = 14, value = 160, minDepth = 36, weight = 2, cutscene = "epic", hotbar = true },
	{ id = "Sapphire", name = "Sapphire", rarity = "Epic", color = Color3.fromRGB(45, 100, 240), material = Enum.Material.Glass, style = "gem",
		hardness = 16, value = 220, minDepth = 40, weight = 1.6, cutscene = "epic", hotbar = true },
	{ id = "Diamond", name = "Diamond", rarity = "Legendary", color = Color3.fromRGB(175, 240, 255), material = Enum.Material.Neon, style = "gem",
		hardness = 20, value = 400, minDepth = 45, weight = 1.2, cutscene = "legendary", hotbar = true },
	{ id = "DinoGem", name = "Dino Gem", rarity = "Legendary", color = Color3.fromRGB(255, 150, 30), material = Enum.Material.Glass, style = "gem",
		hardness = 24, value = 650, minDepth = 55, weight = 0.9, cutscene = "legendary", hotbar = true },
	{ id = "RainbowCrystal", name = "Rainbow Crystal", rarity = "Mythic", color = Color3.fromRGB(255, 120, 255), material = Enum.Material.Neon, style = "gem",
		hardness = 30, value = 2500, minDepth = 52, weight = 0.15, cutscene = "mythic", rainbow = true, hotbar = true },
	{ id = "AuraFang", name = "Crystal Aura Fang", rarity = "Mythic", color = Color3.fromRGB(140, 225, 255), material = Enum.Material.Neon, style = "gem",
		hardness = 34, value = 3500, minDepth = 65, weight = 0.2, cutscene = "mythic", hotbar = true, shape = "fang" },
	{ id = "Starfall", name = "Starfall Shard", rarity = "Mythic", color = Color3.fromRGB(255, 235, 140), material = Enum.Material.Neon, style = "gem",
		hardness = 38, value = 5000, minDepth = 70, weight = 0.12, cutscene = "mythic", hotbar = true, shape = "star" },
	{ id = "Ouroboros", name = "Ouroboros Gem", rarity = "Secret", color = Color3.fromRGB(40, 255, 140), material = Enum.Material.Neon, style = "gem",
		hardness = 45, value = 12000, minDepth = 80, weight = 0.06, cutscene = "secret", hotbar = true, shape = "ring" },
	{ id = "VoidPearl", name = "Void Pearl", rarity = "Secret", color = Color3.fromRGB(110, 50, 200), material = Enum.Material.Neon, style = "gem",
		hardness = 50, value = 15000, minDepth = 90, weight = 0.05, cutscene = "secret", hotbar = true, shape = "pearl" },
	{ id = "PhoenixEmber", name = "Phoenix Ember", rarity = "Secret", color = Color3.fromRGB(255, 110, 30), material = Enum.Material.Neon, style = "gem",
		hardness = 55, value = 20000, minDepth = 85, weight = 0.04, cutscene = "secret", hotbar = true, shape = "flame" },
	{ id = "GlitchShard", name = "Glitch Shard", rarity = "???", color = Color3.fromRGB(255, 40, 200), material = Enum.Material.Neon, style = "gem",
		hardness = 60, value = 40000, minDepth = 100, weight = 0.02, cutscene = "unknown", glitch = true, hotbar = true },
	{ id = "NebulaOrb", name = "Nebula Orb", rarity = "???", color = Color3.fromRGB(130, 90, 255), material = Enum.Material.Neon, style = "gem",
		hardness = 65, value = 60000, minDepth = 100, weight = 0.015, cutscene = "unknown", hotbar = true, shape = "orb" },
	{ id = "QuroraHeart", name = "Qurora Heart", rarity = "Qurora", color = Color3.fromRGB(255, 245, 255), material = Enum.Material.Neon, style = "gem",
		hardness = 80, value = 250000, minDepth = 110, weight = 0.006, cutscene = "qurora", rainbow = true, hotbar = true, shape = "heart" },
	{ id = "DragonEye", name = "Dragon Eye", rarity = "Qurora", color = Color3.fromRGB(255, 60, 60), material = Enum.Material.Neon, style = "gem",
		hardness = 90, value = 400000, minDepth = 108, weight = 0.005, cutscene = "qurora", hotbar = true, shape = "eye" },
	{ id = "TikiTikiFunk", name = "Tiki Tiki Funk", rarity = "Funky", color = Color3.fromRGB(255, 170, 40), material = Enum.Material.Neon, style = "gem",
		hardness = 120, value = 1500000, minDepth = 115, weight = 0.002, cutscene = "tiki", hotbar = true, shape = "tiki" },
}

-- PICKAXES (bought in order, one after another) --------------------------
-- power    = damage per hit
-- cooldown = seconds between swings (smaller = faster)
-- The rest is just how it looks.
Config.Pickaxes = {
	{ name = "Wooden Pickaxe", power = 1, cooldown = 0.35, price = 0,
		headColor = Color3.fromRGB(160, 110, 65), headMaterial = Enum.Material.Wood,
		tipColor = Color3.fromRGB(185, 135, 85),
		handleColor = Color3.fromRGB(110, 72, 42), handleMaterial = Enum.Material.Wood,
		gripColor = Color3.fromRGB(200, 180, 140) },
	{ name = "Stone Pickaxe", power = 2, cooldown = 0.32, price = 60,
		headColor = Color3.fromRGB(125, 125, 130), headMaterial = Enum.Material.Slate,
		tipColor = Color3.fromRGB(160, 160, 165),
		handleColor = Color3.fromRGB(110, 72, 42), handleMaterial = Enum.Material.Wood,
		gripColor = Color3.fromRGB(120, 80, 50) },
	{ name = "Iron Pickaxe", power = 4, cooldown = 0.28, price = 300,
		headColor = Color3.fromRGB(190, 195, 205), headMaterial = Enum.Material.Metal,
		tipColor = Color3.fromRGB(235, 238, 245),
		handleColor = Color3.fromRGB(80, 55, 38), handleMaterial = Enum.Material.WoodPlanks,
		gripColor = Color3.fromRGB(45, 45, 55) },
	{ name = "Golden Pickaxe", power = 7, cooldown = 0.24, price = 1200,
		headColor = Color3.fromRGB(255, 195, 40), headMaterial = Enum.Material.Foil,
		tipColor = Color3.fromRGB(255, 235, 150),
		handleColor = Color3.fromRGB(60, 40, 30), handleMaterial = Enum.Material.WoodPlanks,
		gripColor = Color3.fromRGB(150, 30, 40), gemColor = Color3.fromRGB(235, 35, 70) },
	{ name = "Diamond Pickaxe", power = 12, cooldown = 0.2, price = 5000,
		headColor = Color3.fromRGB(150, 230, 255), headMaterial = Enum.Material.Glass,
		tipColor = Color3.fromRGB(235, 252, 255),
		handleColor = Color3.fromRGB(40, 45, 60), handleMaterial = Enum.Material.Metal,
		gripColor = Color3.fromRGB(30, 90, 160), gemColor = Color3.fromRGB(220, 250, 255) },
	{ name = "Cosmic Pickaxe", power = 22, cooldown = 0.15, price = 20000,
		headColor = Color3.fromRGB(160, 70, 255), headMaterial = Enum.Material.Neon,
		tipColor = Color3.fromRGB(255, 140, 255),
		handleColor = Color3.fromRGB(25, 20, 40), handleMaterial = Enum.Material.Metal,
		gripColor = Color3.fromRGB(90, 40, 160), gemColor = Color3.fromRGB(120, 255, 255), sparkles = true },
	{ name = "Abyss Pickaxe", power = 40, cooldown = 0.12, price = 100000,
		headColor = Color3.fromRGB(45, 25, 80), headMaterial = Enum.Material.Basalt,
		tipColor = Color3.fromRGB(110, 50, 200),
		handleColor = Color3.fromRGB(15, 10, 25), handleMaterial = Enum.Material.Metal,
		gripColor = Color3.fromRGB(60, 255, 160), gemColor = Color3.fromRGB(40, 255, 140), sparkles = true },
	{ name = "Qurora Pickaxe", power = 75, cooldown = 0.1, price = 750000,
		headColor = Color3.fromRGB(255, 240, 255), headMaterial = Enum.Material.Neon,
		tipColor = Color3.fromRGB(255, 150, 255),
		handleColor = Color3.fromRGB(30, 20, 45), handleMaterial = Enum.Material.Metal,
		gripColor = Color3.fromRGB(255, 200, 255), gemColor = Color3.fromRGB(150, 255, 255), sparkles = true },
	{ name = "Dragon Pickaxe", power = 130, cooldown = 0.09, price = 3000000,
		headColor = Color3.fromRGB(200, 30, 40), headMaterial = Enum.Material.Neon,
		tipColor = Color3.fromRGB(255, 190, 60),
		handleColor = Color3.fromRGB(20, 15, 15), handleMaterial = Enum.Material.Metal,
		gripColor = Color3.fromRGB(120, 20, 20), gemColor = Color3.fromRGB(255, 220, 80), sparkles = true },
	{ name = "Nebula Pickaxe", power = 220, cooldown = 0.08, price = 10000000,
		headColor = Color3.fromRGB(110, 70, 255), headMaterial = Enum.Material.ForceField,
		tipColor = Color3.fromRGB(150, 230, 255),
		handleColor = Color3.fromRGB(10, 10, 30), handleMaterial = Enum.Material.Metal,
		gripColor = Color3.fromRGB(60, 40, 160), gemColor = Color3.fromRGB(255, 255, 255), sparkles = true },
	{ name = "Tiki Funk Pickaxe", power = 400, cooldown = 0.07, price = 40000000,
		headColor = Color3.fromRGB(255, 170, 40), headMaterial = Enum.Material.Neon,
		tipColor = Color3.fromRGB(60, 255, 120),
		handleColor = Color3.fromRGB(110, 60, 30), handleMaterial = Enum.Material.Wood,
		gripColor = Color3.fromRGB(255, 60, 160), gemColor = Color3.fromRGB(80, 220, 255), sparkles = true },
}

-- BACKPACKS (how many blocks you can carry before you must sell) ---------
Config.Backpacks = {
	{ name = "Pocket", capacity = 15, price = 0 },
	{ name = "Small Bag", capacity = 40, price = 80 },
	{ name = "Backpack", capacity = 100, price = 400 },
	{ name = "Big Backpack", capacity = 250, price = 1500 },
	{ name = "Mega Pack", capacity = 600, price = 6000 },
	{ name = "Bottomless Bag", capacity = 1500, price = 25000 },
	{ name = "Endless Vault", capacity = 4000, price = 120000 },
}

-- REBIRTH ------------------------------------------------------------------
-- Rebirthing resets your coins, pickaxe, backpack and bag, but every rebirth
-- makes ALL your sales worth more: 1 rebirth = 1.5x, 2 = 2x, 3 = 2.5x...
-- Your stats, achievements, titles and rarest find are kept.
Config.REBIRTH_BASE_COST = 1000000 -- the 1st rebirth; the 2nd costs 2x this, the 3rd 3x...
Config.REBIRTH_BONUS = 0.5 -- extra money per rebirth

function Config.RebirthCost(rebirths)
	return Config.REBIRTH_BASE_COST * (rebirths + 1)
end

function Config.MoneyMultiplier(rebirths)
	return 1 + Config.REBIRTH_BONUS * rebirths
end

-- CHAT, TRADING AND FEEDBACK ---------------------------------------------------
Config.CHAT_ANNOUNCE_RARITY = "Legendary" -- finds this rare or rarer are posted in chat
Config.TRADE_INVITE_SECONDS = 20 -- how long a trade request waits for an answer
Config.FEEDBACK_MAX_LENGTH = 500
Config.FEEDBACK_COOLDOWN_SECONDS = 60

-- THE FARM ---------------------------------------------------------------
-- Plant one hotbar gem, wait, then harvest more of the same gem.
Config.FARM_PLOTS = 8
Config.FARM_HARVEST_MIN = 2
Config.FARM_HARVEST_MAX = 3
Config.GrowSeconds = { -- by rarity: rarer gems take longer to grow
	Uncommon = 30, Rare = 60, Epic = 90, Legendary = 150,
	Mythic = 240, Secret = 360, ["???"] = 480, Qurora = 600, Funky = 900,
}

-- ACHIEVEMENTS -------------------------------------------------------------
-- kind = "ore"    -> mine `goal` of the ore `ore`
-- kind = "rarity" -> mine `goal` of anything with rarity `rarity`
-- kind = "stat"   -> reach `goal` in the stat `stat`
--                    (totalMined, bestDepth, totalEarned, harvests or rebirths)
-- reward = coins you get; title = a name tag you can wear above your head
Config.Achievements = {
	{ id = "FirstSparkle", name = "First Sparkle", kind = "rarity", rarity = "Epic", goal = 1, reward = 500 },
	{ id = "Copper100", name = "Copper Collector", kind = "ore", ore = "Copper", goal = 100, reward = 1000, title = "Copper Kid" },
	{ id = "Iron100", name = "Iron Will", kind = "ore", ore = "Iron", goal = 100, reward = 3000, title = "Iron Will" },
	{ id = "Gold100", name = "Gold Rush", kind = "ore", ore = "Gold", goal = 100, reward = 10000, title = "Gold Rusher" },
	{ id = "Diamond25", name = "Shine Bright", kind = "ore", ore = "Diamond", goal = 25, reward = 25000, title = "Diamond Hands" },
	{ id = "Dino10", name = "Jurassic Digger", kind = "ore", ore = "DinoGem", goal = 10, reward = 20000, title = "Dino Hunter" },
	{ id = "Blocks1000", name = "Busy Burrower", kind = "stat", stat = "totalMined", goal = 1000, reward = 5000, title = "Burrower" },
	{ id = "Blocks10000", name = "Mole Legend", kind = "stat", stat = "totalMined", goal = 10000, reward = 50000, title = "Mole Legend" },
	{ id = "Depth60", name = "Halfway Down", kind = "stat", stat = "bestDepth", goal = 60, reward = 2000 },
	{ id = "Depth120", name = "Rock Bottom", kind = "stat", stat = "bestDepth", goal = 120, reward = 20000, title = "Rock Bottom" },
	{ id = "Rich", name = "Rich Kid", kind = "stat", stat = "totalEarned", goal = 100000, reward = 10000, title = "Rich Kid" },
	{ id = "Farmer", name = "Green Thumb", kind = "stat", stat = "harvests", goal = 10, reward = 3000, title = "Gem Gardener" },
	{ id = "Mythic1", name = "Myth Maker", kind = "rarity", rarity = "Mythic", goal = 1, reward = 15000, title = "Myth Maker" },
	{ id = "Secret1", name = "Shh... Secret", kind = "rarity", rarity = "Secret", goal = 1, reward = 50000, title = "Secret Keeper" },
	{ id = "Unknown1", name = "???", kind = "rarity", rarity = "???", goal = 1, reward = 100000, title = "???" },
	{ id = "Qurora1", name = "QURORA", kind = "rarity", rarity = "Qurora", goal = 1, reward = 1000000, title = "✦ Qurora Finder ✦" },
	{ id = "Funky1", name = "TIKI TIKI FUNK!", kind = "rarity", rarity = "Funky", goal = 1, reward = 5000000, title = "🎵 Tiki Tiki Funky 🎵" },
	{ id = "Reborn1", name = "Born Again", kind = "stat", stat = "rebirths", goal = 1, reward = 50000, title = "Reborn" },
	{ id = "Reborn5", name = "Phoenix Rising", kind = "stat", stat = "rebirths", goal = 5, reward = 500000, title = "Phoenix" },
}

-- Quick lookups ----------------------------------------------------------
-- Config.OreById["Gold"] -> the Gold entry
-- Config.RarityRank["Epic"] -> 4 (bigger = rarer)
Config.OreById = {}
for _, ore in ipairs(Config.Ores) do
	Config.OreById[ore.id] = ore
end

Config.RarityRank = {}
Config.RarityById = {}
for i, rarity in ipairs(Config.Rarities) do
	Config.RarityRank[rarity.id] = i
	Config.RarityById[rarity.id] = rarity
end

Config.AchievementById = {}
for _, achievement in ipairs(Config.Achievements) do
	Config.AchievementById[achievement.id] = achievement
end

-- How rare an ore is: roughly "1 in how many blocks" at the deepest layer it appears on.
function Config.OddsOneIn(oreId)
	local ore = Config.OreById[oreId]
	if not ore then
		return nil
	end
	local depth = ore.maxDepth or Config.MINE_DEPTH
	local total = 0
	for _, other in ipairs(Config.Ores) do
		if depth >= other.minDepth and depth <= (other.maxDepth or Config.MINE_DEPTH) then
			total += other.weight
		end
	end
	return math.floor(total / ore.weight + 0.5)
end

-- Is this player one of the game's owners?
function Config.IsOwner(player)
	-- In a Studio test with several players ("Clients and Servers"), Player1
	-- counts as the owner so you can try the Owner Menu on Player2.
	-- Test players have negative ids, which never exist in the real game.
	if player.UserId == -1 and game:GetService("RunService"):IsStudio() then
		return true
	end
	for _, name in ipairs(Config.OWNER_NAMES) do
		if string.lower(player.Name) == string.lower(name) then
			return true
		end
	end
	return false
end

return Config
