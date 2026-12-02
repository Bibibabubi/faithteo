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
-- rare      = shows a celebration message when found
Config.Ores = {
	-- Plain rock (makes up most of the mine)
	{ id = "Dirt", name = "Dirt", color = Color3.fromRGB(115, 80, 50), material = Enum.Material.Ground,
		hardness = 1, value = 1, minDepth = 1, maxDepth = 10, weight = 100 },
	{ id = "Stone", name = "Stone", color = Color3.fromRGB(125, 125, 130), material = Enum.Material.Slate,
		hardness = 2, value = 2, minDepth = 6, maxDepth = 40, weight = 100 },
	{ id = "DeepRock", name = "Deep Rock", color = Color3.fromRGB(55, 55, 68), material = Enum.Material.Basalt,
		hardness = 4, value = 3, minDepth = 35, maxDepth = 60, weight = 100 },

	-- Ores
	{ id = "Coal", name = "Coal", color = Color3.fromRGB(35, 35, 35), material = Enum.Material.Slate,
		hardness = 3, value = 5, minDepth = 3, maxDepth = 35, weight = 14 },
	{ id = "Copper", name = "Copper", color = Color3.fromRGB(205, 115, 60), material = Enum.Material.Metal,
		hardness = 4, value = 10, minDepth = 8, maxDepth = 45, weight = 10 },
	{ id = "Iron", name = "Iron", color = Color3.fromRGB(210, 195, 180), material = Enum.Material.Metal,
		hardness = 6, value = 20, minDepth = 15, maxDepth = 60, weight = 8 },
	{ id = "Gold", name = "Gold", color = Color3.fromRGB(255, 200, 40), material = Enum.Material.Foil,
		hardness = 8, value = 50, minDepth = 22, maxDepth = 60, weight = 5, rare = true },

	-- Gems
	{ id = "Ruby", name = "Ruby", color = Color3.fromRGB(225, 30, 65), material = Enum.Material.Glass,
		hardness = 12, value = 120, minDepth = 30, weight = 2.5, rare = true },
	{ id = "Emerald", name = "Emerald", color = Color3.fromRGB(40, 205, 95), material = Enum.Material.Glass,
		hardness = 14, value = 160, minDepth = 36, weight = 2, rare = true },
	{ id = "Sapphire", name = "Sapphire", color = Color3.fromRGB(40, 90, 230), material = Enum.Material.Glass,
		hardness = 16, value = 220, minDepth = 40, weight = 1.6, rare = true },
	{ id = "Diamond", name = "Diamond", color = Color3.fromRGB(175, 240, 255), material = Enum.Material.Neon,
		hardness = 20, value = 400, minDepth = 45, weight = 1.2, rare = true },
	{ id = "RainbowCrystal", name = "Rainbow Crystal", color = Color3.fromRGB(255, 120, 255), material = Enum.Material.Neon,
		hardness = 30, value = 2500, minDepth = 52, weight = 0.15, rare = true, rainbow = true },
}

-- PICKAXES (bought in order, one after another) --------------------------
-- power    = damage per hit
-- cooldown = seconds between swings (smaller = faster)
Config.Pickaxes = {
	{ name = "Wooden Pickaxe", power = 1, cooldown = 0.35, price = 0, color = Color3.fromRGB(150, 100, 60) },
	{ name = "Stone Pickaxe", power = 2, cooldown = 0.32, price = 60, color = Color3.fromRGB(130, 130, 135) },
	{ name = "Iron Pickaxe", power = 4, cooldown = 0.28, price = 300, color = Color3.fromRGB(215, 215, 220) },
	{ name = "Golden Pickaxe", power = 7, cooldown = 0.24, price = 1200, color = Color3.fromRGB(255, 200, 40) },
	{ name = "Diamond Pickaxe", power = 12, cooldown = 0.2, price = 5000, color = Color3.fromRGB(150, 235, 255) },
	{ name = "Cosmic Pickaxe", power = 22, cooldown = 0.15, price = 20000, color = Color3.fromRGB(170, 80, 255), neon = true },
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
