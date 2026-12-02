-- Config
-- ======
-- Every number that shapes Gem Burrow lives here.
-- Want gems to be worth more? Pickaxes cheaper? A deeper mine?
-- Change it here. You won't need to touch the other scripts.

local Config = {}

Config.GAME_NAME = "Gem Burrow"

-- THE MINE -------------------------------------------------------------
Config.BLOCK_SIZE = 6 -- each block is a 6 x 6 x 6 stud cube
Config.MINE_WIDTH = 16 -- blocks across (left/right)
Config.MINE_LENGTH = 16 -- blocks across (forward/back)
Config.MINE_DEPTH = 60 -- how many layers deep the mine goes
Config.MINE_RESET_SECONDS = 600 -- a fresh mine every 10 minutes

-- MINING ---------------------------------------------------------------
Config.MAX_REACH = 22 -- how far away (in studs) you can mine a block

-- SAVING ---------------------------------------------------------------
Config.AUTOSAVE_SECONDS = 120
Config.DATASTORE_NAME = "GemBurrow_PlayerData_v1"

-- ORES -----------------------------------------------------------------
-- hardness  = how many "hits" it takes with the weakest pickaxe
-- value     = coins you get when you sell one
-- minDepth / maxDepth = which layers it can appear on
-- weight    = how common it is (bigger = more common)
-- style     = "ore" shows chunks in the rock, "gem" shows glowing crystals
-- cutscene  = plays a celebration when found: "rare", "epic", "legendary" or "mythic"
--             (delete the cutscene part from an ore to turn it off for that ore)
Config.Ores = {
	-- Plain rock (makes up most of the mine)
	{ id = "Dirt", name = "Dirt", color = Color3.fromRGB(120, 84, 54), material = Enum.Material.Ground,
		hardness = 1, value = 1, minDepth = 1, maxDepth = 10, weight = 100 },
	{ id = "Stone", name = "Stone", color = Color3.fromRGB(128, 126, 130), material = Enum.Material.Slate,
		hardness = 2, value = 2, minDepth = 6, maxDepth = 40, weight = 100 },
	{ id = "DeepRock", name = "Deep Rock", color = Color3.fromRGB(58, 56, 72), material = Enum.Material.Basalt,
		hardness = 4, value = 3, minDepth = 35, maxDepth = 60, weight = 100 },

	-- Ores
	{ id = "Coal", name = "Coal", color = Color3.fromRGB(28, 28, 30), material = Enum.Material.Slate, style = "ore",
		hardness = 3, value = 5, minDepth = 3, maxDepth = 35, weight = 14 },
	{ id = "Copper", name = "Copper", color = Color3.fromRGB(215, 120, 60), material = Enum.Material.Metal, style = "ore",
		hardness = 4, value = 10, minDepth = 8, maxDepth = 45, weight = 10 },
	{ id = "Iron", name = "Iron", color = Color3.fromRGB(225, 205, 185), material = Enum.Material.Metal, style = "ore",
		hardness = 6, value = 20, minDepth = 15, maxDepth = 60, weight = 8 },
	{ id = "Gold", name = "Gold", color = Color3.fromRGB(255, 200, 40), material = Enum.Material.Foil, style = "ore",
		hardness = 8, value = 50, minDepth = 22, maxDepth = 60, weight = 5, cutscene = "rare" },

	-- Gems
	{ id = "Ruby", name = "Ruby", color = Color3.fromRGB(235, 35, 70), material = Enum.Material.Glass, style = "gem",
		hardness = 12, value = 120, minDepth = 30, weight = 2.5, cutscene = "epic" },
	{ id = "Emerald", name = "Emerald", color = Color3.fromRGB(40, 215, 100), material = Enum.Material.Glass, style = "gem",
		hardness = 14, value = 160, minDepth = 36, weight = 2, cutscene = "epic" },
	{ id = "Sapphire", name = "Sapphire", color = Color3.fromRGB(45, 100, 240), material = Enum.Material.Glass, style = "gem",
		hardness = 16, value = 220, minDepth = 40, weight = 1.6, cutscene = "epic" },
	{ id = "Diamond", name = "Diamond", color = Color3.fromRGB(175, 240, 255), material = Enum.Material.Neon, style = "gem",
		hardness = 20, value = 400, minDepth = 45, weight = 1.2, cutscene = "legendary" },
	{ id = "RainbowCrystal", name = "Rainbow Crystal", color = Color3.fromRGB(255, 120, 255), material = Enum.Material.Neon, style = "gem",
		hardness = 30, value = 2500, minDepth = 52, weight = 0.15, cutscene = "mythic", rainbow = true },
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
}

-- BACKPACKS (how many blocks you can carry before you must sell) ---------
Config.Backpacks = {
	{ name = "Pocket", capacity = 15, price = 0 },
	{ name = "Small Bag", capacity = 40, price = 80 },
	{ name = "Backpack", capacity = 100, price = 400 },
	{ name = "Big Backpack", capacity = 250, price = 1500 },
	{ name = "Mega Pack", capacity = 600, price = 6000 },
	{ name = "Bottomless Bag", capacity = 1500, price = 25000 },
}

-- Quick lookup: Config.OreById["Gold"] -> the Gold entry
Config.OreById = {}
for _, ore in ipairs(Config.Ores) do
	Config.OreById[ore.id] = ore
end

return Config
