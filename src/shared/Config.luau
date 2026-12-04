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
Config.MINE_DEPTH = 500 -- how many layers deep the mine goes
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
	{ id = "Primordial", color = Color3.fromRGB(255, 110, 40), rainbow = true },
	{ id = "Party", color = Color3.fromRGB(255, 90, 220), rainbow = true },
	{ id = "Abyss", color = Color3.fromRGB(150, 10, 35) },
}

-- Which cutscene each rarity gets (used for the new gems below)
Config.CutsceneForRarity = {
	Rare = "rare", Epic = "epic", Legendary = "legendary", Mythic = "mythic", Secret = "secret",
	["???"] = "unknown", Qurora = "qurora", Funky = "funky", Primordial = "primordial", Party = "partyrare", Abyss = "abyssrare",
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
		hardness = 6, value = 5, minDepth = 85, maxDepth = 150, weight = 100 },
	{ id = "MagmaRock", name = "Magma Rock", rarity = "Common", color = Color3.fromRGB(95, 35, 20), material = Enum.Material.CrackedLava,
		hardness = 10, value = 8, minDepth = 140, maxDepth = 250, weight = 100 },
	{ id = "FrostRock", name = "Frost Rock", rarity = "Common", color = Color3.fromRGB(150, 200, 230), material = Enum.Material.Glacier,
		hardness = 15, value = 12, minDepth = 240, maxDepth = 350, weight = 100 },
	{ id = "VoidStone", name = "Void Stone", rarity = "Common", color = Color3.fromRGB(28, 18, 45), material = Enum.Material.Slate,
		hardness = 22, value = 18, minDepth = 340, maxDepth = 450, weight = 100 },
	{ id = "CosmicRock", name = "Cosmic Rock", rarity = "Common", color = Color3.fromRGB(20, 25, 70), material = Enum.Material.Basalt,
		hardness = 30, value = 25, minDepth = 440, maxDepth = 500, weight = 100 },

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

-- THE DEEP GEMS (layers 20 to 500) ----------------------------------------------
-- { id, name, rarity, colour, shape (false = an ore with chunks), deepest-start layer,
--   weight, value, hardness, extras }
-- extras can include: rainbow = true, glitch = true, size = "Very Big" (always that size)
local DEEP_GEMS = {
	{ "Tin", "Tin", "Uncommon", { 190, 190, 200 }, false, 20, 9, 15, 5 },
	{ "Silver", "Silver", "Rare", { 220, 225, 235 }, false, 40, 5, 70, 10 },
	{ "Cobalt", "Cobalt", "Uncommon", { 60, 90, 220 }, false, 60, 8, 35, 9 },
	{ "Topaz", "Topaz", "Rare", { 255, 180, 60 }, "spikes", 60, 3, 150, 15 },
	{ "Amethyst", "Amethyst", "Rare", { 170, 90, 255 }, "spikes", 70, 3, 160, 15 },
	{ "Obsidian", "Obsidian", "Rare", { 45, 25, 60 }, false, 90, 5, 90, 14 },
	{ "Aquamarine", "Aquamarine", "Epic", { 90, 230, 240 }, "diamond", 130, 2, 450, 22 },
	{ "Platinum", "Platinum", "Epic", { 230, 230, 215 }, false, 150, 3, 400, 25 },
	{ "Moonstone", "Moonstone", "Epic", { 220, 230, 255 }, "crescent", 160, 1.6, 600, 26 },
	{ "ThunderShard", "Thunder Shard", "Epic", { 255, 240, 80 }, "bolt", 180, 1.4, 750, 28 },
	{ "Mythril", "Mythril", "Epic", { 120, 240, 220 }, false, 200, 2.5, 700, 32 },
	{ "MagmaCore", "Magma Core", "Legendary", { 255, 80, 20 }, "flame", 160, 0.9, 2200, 38 },
	{ "JungleLeaf", "Jungle Leaf Gem", "Legendary", { 80, 220, 80 }, "leaf", 200, 0.8, 2600, 40 },
	{ "CubeOfOrder", "Cube of Order", "Legendary", { 100, 200, 255 }, "cube", 220, 0.7, 3000, 42 },
	{ "FrostbiteCrystal", "Frostbite Crystal", "Legendary", { 160, 230, 255 }, "snowflake", 250, 0.8, 2500, 40 },
	{ "Adamantite", "Adamantite", "Legendary", { 200, 40, 80 }, false, 300, 1.5, 2000, 45 },
	{ "Sunstone", "Sunstone", "Mythic", { 255, 200, 40 }, "star", 200, 0.25, 8000, 50 },
	{ "GalaxySpiral", "Galaxy Spiral", "Mythic", { 150, 80, 255 }, "spiral", 260, 0.2, 10000, 55 },
	{ "MeteorHeart", "Meteor Heart", "Mythic", { 255, 120, 60 }, "orb", 280, 0.2, 11000, 58 },
	{ "KrakenPearl", "Kraken Pearl", "Mythic", { 40, 160, 200 }, "pearl", 300, 0.18, 13000, 60 },
	{ "BloodMoon", "Blood Moon", "Secret", { 220, 20, 40 }, "crescent", 300, 0.05, 40000, 70 },
	{ "StormEye", "Storm Eye", "Secret", { 120, 200, 255 }, "eye", 320, 0.045, 45000, 72 },
	{ "WyvernFang", "Wyvern Fang", "Secret", { 160, 255, 90 }, "fang", 330, 0.04, 50000, 75 },
	{ "FrozenStar", "Frozen Star", "Secret", { 200, 240, 255 }, "star", 350, 0.04, 55000, 78 },
	{ "BlackHole", "Black Hole", "???", { 25, 10, 45 }, "orb", 380, 0.012, 150000, 90 },
	{ "GlitchCube", "Glitch Cube", "???", { 255, 40, 200 }, "cube", 390, 0.011, 160000, 92, { glitch = true } },
	{ "TimeSpiral", "Time Spiral", "???", { 255, 220, 120 }, "spiral", 400, 0.01, 180000, 95 },
	{ "GhostCrown", "Ghost Crown", "???", { 200, 255, 240 }, "crown", 410, 0.009, 200000, 98 },
	{ "CelestialHeart", "Celestial Heart", "Qurora", { 255, 200, 255 }, "heart", 400, 0.004, 800000, 110, { rainbow = true } },
	{ "SolarFlare", "Solar Flare", "Qurora", { 255, 220, 60 }, "flame", 420, 0.0035, 900000, 115 },
	{ "LunarEclipse", "Lunar Eclipse", "Qurora", { 90, 60, 160 }, "crescent", 430, 0.003, 1000000, 120 },
	{ "InfinityRing", "Infinity Ring", "Qurora", { 255, 255, 255 }, "ring", 440, 0.003, 1100000, 125, { rainbow = true } },
	{ "DiscoDiamond", "Disco Diamond", "Funky", { 255, 120, 255 }, "diamond", 440, 0.0012, 4000000, 140, { rainbow = true } },
	{ "GrooveOrb", "Groove Orb", "Funky", { 120, 255, 200 }, "orb", 450, 0.001, 4500000, 145, { rainbow = true } },
	{ "BoogieBolt", "Boogie Bolt", "Funky", { 255, 255, 120 }, "bolt", 455, 0.001, 5000000, 150, { rainbow = true } },
	{ "AmberFossil", "Amber Fossil", "Primordial", { 255, 170, 40 }, "pearl", 460, 0.0005, 12000000, 170 },
	{ "RaptorClaw", "Raptor Claw", "Primordial", { 240, 230, 200 }, "fang", 470, 0.0004, 15000000, 180 },
	{ "DinoEgg", "Ancient Dino Egg", "Primordial", { 120, 200, 120 }, "pearl", 475, 0.0004, 18000000, 190 },
	{ "VolcanoHeart", "Volcano Heart", "Primordial", { 255, 60, 20 }, "flame", 480, 0.0003, 20000000, 200 },
	{ "CrownTRex", "Crown T-Rex", "Primordial", { 255, 200, 40 }, "trex", 490, 0.0002, 100000000, 250, { size = "Very Big", cutscene = "trex" } },

	-- The party update
	{ "Quartz", "Quartz", "Uncommon", { 240, 240, 250 }, "spikes", 25, 7, 18, 6 },
	{ "Jade", "Jade", "Rare", { 60, 180, 110 }, "spikes", 45, 3.5, 110, 12 },
	{ "Opal", "Opal", "Rare", { 230, 200, 255 }, "pearl", 55, 3, 140, 14 },
	{ "Garnet", "Garnet", "Epic", { 150, 20, 40 }, "diamond", 75, 2, 260, 18 },
	{ "Peridot", "Peridot", "Epic", { 170, 230, 60 }, "spikes", 95, 1.8, 320, 20 },
	{ "Glowshroom", "Glowshroom", "Epic", { 90, 255, 200 }, "mushroom", 120, 1.5, 500, 22 },
	{ "CoralCrystal", "Coral Crystal", "Legendary", { 255, 120, 140 }, "spikes", 140, 0.8, 1800, 35 },
	{ "RocketShard", "Rocket Shard", "Legendary", { 230, 230, 240 }, "rocket", 180, 0.7, 2800, 40 },
	{ "NeonNote", "Neon Note", "Legendary", { 80, 255, 255 }, "note", 200, 0.7, 3200, 42 },
	{ "StormCrystal", "Storm Crystal", "Legendary", { 150, 170, 255 }, "bolt", 230, 0.6, 3500, 44 },
	{ "AuroraShard", "Aurora Shard", "Mythic", { 120, 255, 200 }, "spikes", 240, 0.2, 12000, 55, { rainbow = true } },
	{ "CometTail", "Comet Tail", "Mythic", { 180, 230, 255 }, "star", 270, 0.18, 14000, 58 },
	{ "MermaidPearl", "Mermaid Pearl", "Mythic", { 120, 230, 220 }, "pearl", 290, 0.16, 16000, 60 },
	{ "RhythmNote", "Rhythm Note", "Mythic", { 255, 90, 200 }, "note", 310, 0.15, 18000, 62 },
	{ "ShadowFang", "Shadow Fang", "Secret", { 70, 45, 110 }, "fang", 340, 0.04, 60000, 80 },
	{ "PixelCube", "Pixel Cube", "Secret", { 80, 255, 120 }, "cube", 350, 0.035, 65000, 82 },
	{ "RocketCore", "Rocket Core", "Secret", { 255, 140, 40 }, "rocket", 360, 0.03, 70000, 84 },
	{ "NightmareEye", "Nightmare Eye", "???", { 160, 0, 255 }, "eye", 400, 0.009, 220000, 100 },
	{ "HypnoSpiral", "Hypno Spiral", "???", { 255, 255, 255 }, "spiral", 410, 0.008, 240000, 102, { rainbow = true } },
	{ "GhostMushroom", "Ghost Mushroom", "???", { 200, 255, 255 }, "mushroom", 420, 0.008, 250000, 104 },
	{ "StarlightCrown", "Starlight Crown", "Qurora", { 255, 240, 180 }, "crown", 440, 0.0025, 1300000, 130 },
	{ "NebulaHeart", "Nebula Heart", "Qurora", { 180, 120, 255 }, "heart", 450, 0.0025, 1400000, 132 },
	{ "Supernova", "Supernova", "Qurora", { 255, 255, 200 }, "star", 455, 0.002, 1600000, 135 },
	{ "BassDrop", "Bass Drop", "Funky", { 255, 80, 160 }, "note", 460, 0.0009, 6000000, 155, { rainbow = true } },
	{ "FunkyMushroom", "Funky Mushroom", "Funky", { 255, 200, 60 }, "mushroom", 465, 0.0008, 6500000, 158, { rainbow = true } },
	{ "MoonwalkMoon", "Moonwalk Moon", "Funky", { 220, 220, 255 }, "crescent", 470, 0.0008, 7000000, 160, { rainbow = true } },
	{ "SpinoSpike", "Spino Spike", "Primordial", { 60, 200, 150 }, "fang", 480, 0.00025, 25000000, 210 },
	{ "MeteorFossil", "Meteor Fossil", "Primordial", { 255, 90, 40 }, "orb", 485, 0.0002, 30000000, 220 },
	{ "ConfettiCluster", "Confetti Cluster", "Party", { 255, 120, 220 }, "spikes", 490, 0.0001, 150000000, 300, { rainbow = true } },
	{ "GlowStick", "Glow Stick Shard", "Party", { 120, 255, 120 }, "bolt", 492, 0.00008, 200000000, 320, { rainbow = true } },
	{ "PartyGem", "Party Gem", "Party", { 255, 255, 255 }, "disco", 495, 0.00003, 1000000000, 400, { size = "Very Big", cutscene = "party" } },

	-- The Abyss update: 60 more gems, getting spookier the deeper you go
	{ "Jasper", "Jasper", "Uncommon", { 190, 80, 50 }, "spikes", 15, 8, 14, 5 },
	{ "Opalite", "Opalite", "Uncommon", { 225, 235, 255 }, "pearl", 20, 7.5, 16, 6 },
	{ "Citrine", "Citrine", "Uncommon", { 250, 200, 60 }, "spikes", 25, 7, 18, 6 },
	{ "Lapis", "Lapis", "Uncommon", { 40, 70, 190 }, "cube", 30, 7, 20, 6 },
	{ "Agate", "Agate", "Uncommon", { 200, 140, 110 }, "orb", 35, 6.5, 22, 7 },
	{ "RoseQuartz", "Rose Quartz", "Uncommon", { 250, 180, 200 }, "heart", 40, 6, 24, 7 },
	{ "TigerEye", "Tiger Eye", "Rare", { 200, 140, 40 }, "eye", 45, 3.5, 110, 12 },
	{ "Turquoise", "Turquoise", "Rare", { 60, 210, 200 }, "spikes", 50, 3.4, 120, 12 },
	{ "Onyx", "Onyx", "Rare", { 30, 30, 35 }, "diamond", 55, 3.2, 130, 13 },
	{ "Seafoam", "Seafoam Crystal", "Rare", { 140, 240, 210 }, "spikes", 60, 3, 140, 13 },
	{ "Tanzanite", "Tanzanite", "Rare", { 90, 80, 220 }, "diamond", 65, 3, 150, 14 },
	{ "Spinel", "Spinel", "Rare", { 230, 40, 90 }, "spikes", 70, 2.8, 160, 14 },
	{ "Alexandrite", "Alexandrite", "Rare", { 60, 160, 120 }, "diamond", 75, 2.6, 175, 15 },
	{ "Bloodstone", "Bloodstone", "Epic", { 40, 90, 50 }, "orb", 80, 2, 280, 18 },
	{ "EmberCrystal", "Ember Crystal", "Epic", { 255, 110, 30 }, "flame", 90, 1.9, 320, 19 },
	{ "FrostFang", "Frost Fang", "Epic", { 170, 230, 255 }, "fang", 100, 1.8, 360, 20 },
	{ "ThunderOrb", "Thunder Orb", "Epic", { 255, 240, 90 }, "orb", 110, 1.7, 400, 20 },
	{ "StarlitLeaf", "Starlit Leaf", "Epic", { 120, 255, 160 }, "leaf", 115, 1.6, 430, 21 },
	{ "CoralHeart", "Coral Heart", "Epic", { 255, 130, 120 }, "heart", 120, 1.5, 460, 22 },
	{ "LuckyClover", "Lucky Clover", "Epic", { 60, 220, 90 }, "leaf", 125, 1.5, 500, 22 },
	{ "SunCrystal", "Sun Crystal", "Legendary", { 255, 210, 80 }, "star", 140, 0.8, 1900, 35 },
	{ "DragonScale", "Dragon Scale", "Legendary", { 220, 50, 40 }, "diamond", 155, 0.75, 2200, 37 },
	{ "PhoenixTear", "Phoenix Tear", "Legendary", { 255, 150, 60 }, "pearl", 170, 0.7, 2500, 38 },
	{ "KrakenInk", "Kraken Ink", "Legendary", { 40, 30, 90 }, "spiral", 185, 0.7, 2700, 40 },
	{ "CometRing", "Comet Ring", "Legendary", { 160, 220, 255 }, "ring", 200, 0.65, 3000, 41 },
	{ "NorthernLight", "Northern Light", "Legendary", { 100, 255, 200 }, "snowflake", 215, 0.6, 3300, 43 },
	{ "CrownShard", "Golden Crown Shard", "Legendary", { 255, 200, 50 }, "crown", 225, 0.6, 3600, 44 },
	{ "WraithCrystal", "Wraith Crystal", "Mythic", { 200, 220, 230 }, "spikes", 245, 0.2, 12500, 55 },
	{ "BoneShard", "Bone Shard", "Mythic", { 235, 225, 200 }, "fang", 260, 0.19, 13500, 57 },
	{ "CursedEye", "Cursed Eye", "Mythic", { 120, 255, 80 }, "eye", 275, 0.18, 15000, 58 },
	{ "PhantomFlame", "Phantom Flame", "Mythic", { 120, 200, 255 }, "flame", 290, 0.16, 16500, 60 },
	{ "HollowHeart", "Hollow Heart", "Mythic", { 90, 60, 80 }, "heart", 300, 0.15, 17500, 61 },
	{ "WitchMoon", "Witch Moon", "Mythic", { 170, 255, 120 }, "crescent", 315, 0.14, 19000, 62 },
	{ "ShadowPearl", "Shadow Pearl", "Secret", { 50, 30, 70 }, "pearl", 335, 0.04, 58000, 79 },
	{ "SpiderSilk", "Spider Silk Gem", "Secret", { 230, 230, 240 }, "spiral", 345, 0.038, 62000, 81 },
	{ "GraveLantern", "Grave Lantern", "Secret", { 120, 255, 170 }, "orb", 355, 0.035, 66000, 83 },
	{ "RavenFeather", "Raven Feather", "Secret", { 35, 35, 60 }, "leaf", 365, 0.032, 70000, 85 },
	{ "NightmareFang", "Nightmare Fang", "Secret", { 120, 0, 40 }, "fang", 375, 0.03, 74000, 87 },
	{ "CrimsonMoon", "Crimson Moon", "Secret", { 200, 20, 30 }, "crescent", 385, 0.028, 78000, 89 },
	{ "WhisperStone", "Whisper Stone", "???", { 150, 150, 170 }, "cube", 400, 0.009, 220000, 100 },
	{ "TheWatcher", "The Watcher", "???", { 255, 40, 40 }, "eye", 410, 0.0085, 240000, 102 },
	{ "LostSoul", "Lost Soul", "???", { 180, 230, 255 }, "orb", 420, 0.008, 255000, 104 },
	{ "CursedCrown", "Cursed Crown", "???", { 90, 255, 90 }, "crown", 425, 0.0075, 270000, 105 },
	{ "HauntedBell", "Haunted Bell", "???", { 200, 190, 150 }, "note", 430, 0.007, 285000, 106 },
	{ "EclipseHeart", "Eclipse Heart", "Qurora", { 40, 20, 60 }, "heart", 445, 0.0024, 1350000, 131 },
	{ "StarVortex", "Star Vortex", "Qurora", { 150, 110, 255 }, "spiral", 450, 0.0022, 1450000, 133 },
	{ "TwilightStar", "Twilight Star", "Qurora", { 255, 170, 220 }, "star", 455, 0.002, 1550000, 135 },
	{ "PrismCore", "Prism Core", "Qurora", { 255, 255, 255 }, "diamond", 458, 0.0019, 1650000, 136, { rainbow = true } },
	{ "DiscoNote", "Disco Note", "Funky", { 255, 120, 220 }, "note", 462, 0.0009, 6200000, 156, { rainbow = true } },
	{ "GroovyMushroom", "Groovy Mushroom", "Funky", { 120, 255, 200 }, "mushroom", 466, 0.00085, 6700000, 159, { rainbow = true } },
	{ "FunkBolt", "Funk Bolt", "Funky", { 255, 230, 60 }, "bolt", 470, 0.0008, 7200000, 161, { rainbow = true } },
	{ "MammothTusk", "Mammoth Tusk", "Primordial", { 240, 230, 210 }, "fang", 482, 0.00024, 26000000, 212 },
	{ "SaberTooth", "Saber Tooth", "Primordial", { 250, 245, 230 }, "fang", 486, 0.00022, 28000000, 216 },
	{ "TrilobiteFossil", "Trilobite Fossil", "Primordial", { 170, 120, 70 }, "spiral", 488, 0.0002, 31000000, 222 },
	{ "GlitterBomb", "Glitter Bomb", "Party", { 255, 200, 255 }, "spikes", 493, 0.00007, 250000000, 330, { rainbow = true } },
	{ "AbyssShard", "Abyss Shard", "Abyss", { 110, 10, 30 }, "spikes", 496, 0.00004, 1500000000, 420 },
	{ "DeepDarkEye", "Deep Dark Eye", "Abyss", { 200, 0, 30 }, "eye", 497, 0.00003, 2000000000, 440 },
	{ "VoidWraith", "Void Wraith", "Abyss", { 60, 0, 40 }, "spiral", 497, 0.00002, 3000000000, 460 },
	{ "AbyssGem", "Abyss Gem", "Abyss", { 120, 0, 25 }, "abyss", 498, 0.00001, 5000000000, 500, { size = "Very Big", cutscene = "abyss" } },
}
for _, g in ipairs(DEEP_GEMS) do
	local extras = g[10] or {}
	table.insert(Config.Ores, {
		id = g[1], name = g[2], rarity = g[3], color = Color3.fromRGB(g[4][1], g[4][2], g[4][3]),
		material = if g[5] then Enum.Material.Neon else Enum.Material.Metal,
		style = if g[5] then "gem" else "ore",
		shape = if g[5] and g[5] ~= "spikes" then g[5] else nil,
		minDepth = g[6], weight = g[7], value = g[8], hardness = g[9],
		cutscene = extras.cutscene or Config.CutsceneForRarity[g[3]],
		hotbar = true, rainbow = extras.rainbow, glitch = extras.glitch, size = extras.size,
	})
end

-- SIZES (rolled every time you mine an ore or gem) ---------------------------------
-- Bigger finds pay bonus coins straight away: Big = 2x its value, Huge = 4x...
Config.Sizes = {
	{ id = "Small", scale = 0.75, multiplier = 1, weight = 25 },
	{ id = "Medium", scale = 1, multiplier = 1, weight = 45 },
	{ id = "Big", scale = 1.25, multiplier = 2, weight = 18 },
	{ id = "Huge", scale = 1.6, multiplier = 4, weight = 9 },
	{ id = "Very Big", scale = 2, multiplier = 8, weight = 3 },
}

-- MUTATIONS (a rare extra roll on top of the size) --------------------------------
-- chance = how often it happens normally (0.03 = 3%). "Admin" only appears during
-- the owner's Mutation Event or when the owner spawns it.
Config.Mutations = {
	{ id = "Golden", multiplier = 2, chance = 0.03, color = Color3.fromRGB(255, 210, 60) },
	{ id = "Diamond", multiplier = 3, chance = 0.01, color = Color3.fromRGB(170, 240, 255) },
	{ id = "Rainbow", multiplier = 5, chance = 0.003, color = Color3.fromRGB(255, 120, 255) },
	{ id = "Galaxy", multiplier = 10, chance = 0.001, color = Color3.fromRGB(120, 90, 255) },
	{ id = "Admin", multiplier = 50, chance = 0, eventChance = 0.05, color = Color3.fromRGB(255, 60, 60) },
}
Config.MUTATION_EVENT_BOOST = 15 -- during a Mutation Event, mutations are this many times more likely
Config.EVENT_DEFAULT_MINUTES = 5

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
	{ name = "Fossil Pickaxe", power = 700, cooldown = 0.065, price = 150000000,
		headColor = Color3.fromRGB(240, 230, 200), headMaterial = Enum.Material.Marble,
		tipColor = Color3.fromRGB(255, 170, 40),
		handleColor = Color3.fromRGB(90, 60, 30), handleMaterial = Enum.Material.Wood,
		gripColor = Color3.fromRGB(60, 120, 60), gemColor = Color3.fromRGB(255, 170, 40), sparkles = true },
	{ name = "Crown Pickaxe", power = 1200, cooldown = 0.06, price = 600000000,
		headColor = Color3.fromRGB(255, 200, 40), headMaterial = Enum.Material.Neon,
		tipColor = Color3.fromRGB(255, 255, 255),
		handleColor = Color3.fromRGB(120, 20, 30), handleMaterial = Enum.Material.Fabric,
		gripColor = Color3.fromRGB(255, 255, 255), gemColor = Color3.fromRGB(255, 40, 80), sparkles = true },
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
	{ name = "Galaxy Vault", capacity = 10000, price = 2000000 },
	{ name = "Dino Den", capacity = 25000, price = 50000000 },
}

-- NUMBERS: 1500 -> "1.5K", 2300000 -> "2.3M", then B (billions), T (trillions)...
local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc" }
function Config.Short(n)
	n = math.floor(tonumber(n) or 0)
	if math.abs(n) < 1000 then
		return tostring(n)
	end
	local value, i = n, 1
	while math.abs(value) >= 1000 and i < #SUFFIXES do
		value /= 1000
		i += 1
	end
	local text
	if math.abs(value) >= 100 then
		text = tostring(math.floor(value))
	else
		text = ("%.1f"):format(math.floor(value * 10) / 10)
		text = (text:gsub("%.0$", ""))
	end
	return text .. SUFFIXES[i]
end

-- STRENGTH AND TRAINING --------------------------------------------------------
-- Train on your own plot to get stronger. Strength makes you dig harder:
-- every 500 strength adds +1x to your pickaxe's power.
Config.STRENGTH_PER_BONUS = 500
function Config.DigMultiplier(strength)
	return 1 + (strength or 0) / Config.STRENGTH_PER_BONUS
end

Config.TRAINING_PLOTS = 20 -- one plot per player (servers hold 20 players)
Config.TRAIN_COOLDOWN = 0.3 -- seconds between lifts
-- The equipment on every plot. Bigger equipment needs more strength to lift,
-- and gives much more strength per lift.
Config.Training = {
	{ id = "dumbbell", name = "Dumbbell", needs = 0, gain = 1 },
	{ id = "bench", name = "Bench Press", needs = 1000, gain = 6 },
	{ id = "boulder", name = "Boulder Lift", needs = 15000, gain = 40 },
	{ id = "tire", name = "Titan Tire", needs = 200000, gain = 300 },
}
-- The Dumbbell can be upgraded with coins. Each level gives more strength per lift.
Config.DumbbellLevels = {
	{ gain = 1, price = 0, color = Color3.fromRGB(35, 35, 40) },
	{ gain = 2, price = 300, color = Color3.fromRGB(120, 120, 130) },
	{ gain = 3, price = 1500, color = Color3.fromRGB(180, 110, 60) },
	{ gain = 5, price = 6000, color = Color3.fromRGB(200, 205, 215) },
	{ gain = 8, price = 25000, color = Color3.fromRGB(255, 200, 50) },
	{ gain = 12, price = 100000, color = Color3.fromRGB(40, 200, 110) },
	{ gain = 18, price = 400000, color = Color3.fromRGB(50, 110, 255) },
	{ gain = 25, price = 1500000, color = Color3.fromRGB(230, 30, 60) },
	{ gain = 35, price = 6000000, color = Color3.fromRGB(170, 70, 255) },
	{ gain = 50, price = 25000000, color = Color3.fromRGB(80, 240, 255) },
}

Config.TrainingById = {}
for _, equipment in ipairs(Config.Training) do
	Config.TrainingById[equipment.id] = equipment
end

-- POWER TRAINING (Robux): multiplies the strength you get from every lift.
-- Bought one step at a time; each step replaces the one before.
Config.PowerTraining = {
	{ multiplier = 2, robux = 2, productId = 3739482201 },
	{ multiplier = 4, robux = 4, productId = 3739482286 },
	{ multiplier = 6, robux = 8, productId = 3739482306 },
	{ multiplier = 8, robux = 16, productId = 3739482330 },
	{ multiplier = 10, robux = 32, productId = 3739482346 },
}
function Config.TrainingMultiplier(tier)
	local step = Config.PowerTraining[tier or 0]
	return if step then step.multiplier else 1
end

-- TNT ---------------------------------------------------------------------------
-- The TNT shop restocks every 5 minutes. Each kind has a chance to be in stock,
-- and how many of it each player may buy until the next restock.
-- radius = how many blocks around it get blown up.
Config.TNT_RESTOCK_SECONDS = 300
Config.TNT = {
	{ id = "Common", name = "Common TNT", price = 500, radius = 1, chance = 1, stock = { 4, 8 }, color = Color3.fromRGB(200, 200, 200) },
	{ id = "Uncommon", name = "Uncommon TNT", price = 2500, radius = 1.5, chance = 0.7, stock = { 3, 6 }, color = Color3.fromRGB(90, 220, 90) },
	{ id = "Rare", name = "Rare TNT", price = 10000, radius = 2, chance = 0.5, stock = { 2, 5 }, color = Color3.fromRGB(70, 150, 255) },
	{ id = "Epic", name = "Epic TNT", price = 40000, radius = 2.5, chance = 0.3, stock = { 2, 4 }, color = Color3.fromRGB(170, 80, 255) },
	{ id = "Legendary", name = "Legendary TNT", price = 150000, radius = 3, chance = 0.15, stock = { 1, 3 }, color = Color3.fromRGB(255, 200, 40) },
	{ id = "Mythic", name = "Mythic TNT", price = 600000, radius = 3.5, chance = 0.07, stock = { 1, 2 }, color = Color3.fromRGB(255, 90, 200) },
	{ id = "Ultra", name = "Ultra TNT", price = 2500000, radius = 4, chance = 0.03, stock = { 1, 1 }, color = Color3.fromRGB(255, 50, 50) },
	{ id = "Quasar", name = "Quasar TNT", price = 10000000, radius = 4.5, chance = 0.01, stock = { 1, 1 }, color = Color3.fromRGB(80, 240, 255) },
}
Config.TntById = {}
for _, tnt in ipairs(Config.TNT) do
	Config.TntById[tnt.id] = tnt
end

-- THE ROBUX SHOP -------------------------------------------------------------
-- Robux items need IDs from the Creator Hub (create.roblox.com):
--   the pickaxe is a Game Pass (bought once, kept forever),
--   the coin packs are Developer Products (can be bought again and again).
-- An ID of 0 means "not set up yet": the shop says "coming soon" for it.
Config.ROBUX_PICKAXE = {
	name = "Supreme Starlight Pickaxe", robux = 800, passId = 2108363866,
	power = 1500, cooldown = 0.055,
	headColor = Color3.fromRGB(110, 220, 255), headMaterial = Enum.Material.Neon,
	tipColor = Color3.fromRGB(255, 255, 255),
	handleColor = Color3.fromRGB(25, 25, 70), handleMaterial = Enum.Material.Metal,
	gripColor = Color3.fromRGB(255, 210, 70), gemColor = Color3.fromRGB(255, 110, 255), sparkles = true,
}
Config.CoinPacks = {
	{ name = "🪙 Coin Pouch", coins = 25000, robux = 25, productId = 3739028813 },
	{ name = "💰 Coin Sack", coins = 150000, robux = 99, productId = 3739028880 },
	{ name = "💎 Coin Chest", coins = 750000, robux = 299, productId = 3739028896 },
	{ name = "👑 Coin Vault", coins = 3000000, robux = 799, productId = 3739028913 },
}

-- The pickaxe someone is using: the Robux pickaxe if they own it, otherwise
-- the best one they've bought with coins. Works for saved data and the client's state.
function Config.PickaxeFor(t)
	if t.robuxPickaxe then
		return Config.ROBUX_PICKAXE
	end
	return Config.Pickaxes[t.pickaxe] or Config.Pickaxes[1]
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
	Mythic = 240, Secret = 360, ["???"] = 480, Qurora = 600, Funky = 900, Primordial = 1200, Party = 1500, Abyss = 1800,
}

-- ACHIEVEMENTS -------------------------------------------------------------
-- kind = "ore"    -> mine `goal` of the ore `ore`
-- kind = "rarity" -> mine `goal` of anything with rarity `rarity`
-- kind = "stat"   -> reach `goal` in the stat `stat`
--                    (totalMined, bestDepth, totalEarned, harvests, strength or mutations)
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
	{ id = "Strong1", name = "Getting Strong", kind = "stat", stat = "strength", goal = 1000, reward = 20000, title = "Gym Rat" },
	{ id = "Strong2", name = "Mountain Mover", kind = "stat", stat = "strength", goal = 100000, reward = 1000000, title = "💪 Titan" },
	{ id = "Depth250", name = "Into the Magma", kind = "stat", stat = "bestDepth", goal = 250, reward = 250000, title = "Lava Walker" },
	{ id = "Depth500", name = "The Very Bottom", kind = "stat", stat = "bestDepth", goal = 500, reward = 5000000, title = "Core Digger" },
	{ id = "Mutant50", name = "Mutant Collector", kind = "stat", stat = "mutations", goal = 50, reward = 500000, title = "Mutant" },
	{ id = "Primordial1", name = "Fossil Hunter", kind = "rarity", rarity = "Primordial", goal = 1, reward = 10000000, title = "Fossil Hunter" },
	{ id = "CrownTRex1", name = "KING OF EVERYTHING", kind = "ore", ore = "CrownTRex", goal = 1, reward = 100000000, title = "👑 T-REX KING 👑" },
	{ id = "Party1", name = "Let's Party!", kind = "rarity", rarity = "Party", goal = 1, reward = 200000000, title = "🎉 Party Starter" },
	{ id = "PartyGem1", name = "THE ULTIMATE PARTY", kind = "ore", ore = "PartyGem", goal = 1, reward = 1000000000, title = "🪩 PARTY KING 🪩" },
	{ id = "Abyss1", name = "Into the Abyss", kind = "rarity", rarity = "Abyss", goal = 1, reward = 2000000000, title = "🕳️ Abyss Walker" },
	{ id = "AbyssGem1", name = "STARED INTO THE ABYSS", kind = "ore", ore = "AbyssGem", goal = 1, reward = 5000000000, title = "👁️ ABYSS KING 👁️" },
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

Config.SizeById = {}
for _, size in ipairs(Config.Sizes) do
	Config.SizeById[size.id] = size
end
Config.MutationById = {}
for _, mutation in ipairs(Config.Mutations) do
	Config.MutationById[mutation.id] = mutation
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
