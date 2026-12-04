-- PlayerData
-- ==========
-- Remembers each player's coins, upgrades and backpack, and saves them with
-- Roblox DataStores so progress is still there next time they play.
--
-- Important safety rule: if loading someone's save FAILS, we never save over
-- it. Otherwise one bad moment could wipe out a child's hard-earned progress.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local PlayerData = {}

local profiles = {} -- [player] = { data = {...}, canSave = true/false }

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DATASTORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStores unavailable, so progress won't save:", result)
	end
end

local function newData()
	return {
		coins = 0,
		pickaxe = 1,
		backpack = 1,
		bestDepth = 0,
		totalMined = 0,
		totalEarned = 0, -- every coin ever earned from selling
		harvests = 0, -- how many times you've harvested on the farm
		strength = 0, -- from training on your plot; makes you dig harder
		trainingTier = 0, -- Power Training bought with Robux (0 = none, 1 = 2x ... 5 = 10x)
		dumbbellLevel = 1, -- upgraded with coins on your training plot
		tnt = {}, -- TNT you own, e.g. { Common = 3, Rare = 1 }
		tradesOn = true, -- can other players send you trade requests?
		mutations = 0, -- how many mutated ores you've found
		inventory = {}, -- e.g. { Coal = 3, Gold = 1 }
		mined = {}, -- everything you've EVER mined, e.g. { Gold = 120 }
		achievements = {}, -- e.g. { Gold100 = true }
		title = "", -- the title you're wearing above your head
		rarest = "", -- id of the rarest ore you've ever found
		robuxPickaxe = false, -- owns the Robux pickaxe Game Pass

		receipts = {}, -- recent Robux purchase IDs, so a purchase is never given twice
	}
end

local function saveKey(player)
	return "player_" .. player.UserId
end

function PlayerData.Load(player)
	local data = nil
	local canSave = false

	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(saveKey(player))
			end)
			if ok then
				canSave = true
				if type(result) == "table" then
					data = result
				end
				break
			end
			warn(("[PlayerData] Load attempt %d failed for %s: %s"):format(attempt, player.Name, tostring(result)))
			task.wait(2)
		end
	end

	if not canSave then
		warn("[PlayerData] Playing without saving for " .. player.Name
			.. ". (In Studio, turn on: Game Settings > Security > Enable Studio Access to API Services)")
	end

	data = data or newData()

	-- Fill in anything missing (useful when you add new features later).
	for k, v in pairs(newData()) do
		if data[k] == nil then
			data[k] = v
		end
	end
	data.pickaxe = math.clamp(data.pickaxe, 1, #Config.Pickaxes)
	data.backpack = math.clamp(data.backpack, 1, #Config.Backpacks)
	data.multiplier = nil -- the old coin multiplier upgrade
	data.rebirths = nil -- rebirth was removed: everyone sells at x1 now
	data.potions = nil -- potions were removed

	-- The player might have left while we were loading.
	if player.Parent == nil then
		return nil
	end

	profiles[player] = { data = data, canSave = canSave }
	return data
end

function PlayerData.Get(player)
	local profile = profiles[player]
	return profile and profile.data
end

-- Returns true if saved, false if saving failed, nil if saving is off (e.g. no DataStores).
function PlayerData.Save(player)
	local profile = profiles[player]
	if not profile or not profile.canSave or not store then
		return nil
	end
	local ok, err = pcall(function()
		store:SetAsync(saveKey(player), profile.data)
	end)
	if not ok then
		warn("[PlayerData] Save failed for " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

function PlayerData.Release(player)
	profiles[player] = nil
end

return PlayerData
