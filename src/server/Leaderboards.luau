-- Leaderboards
-- ============
-- Fills in the three boards behind spawn:
--   💰 Most Coins   ⬇️ Deepest Dig   💎 Rarest Find
--
-- Scores are shared across every server using Roblox "ordered" DataStores,
-- so the boards show the best players EVER, not just who's online.
-- If DataStores aren't available (for example in Studio with API access off),
-- the boards just show the players in this server.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Leaderboards = {}

local BOARDS = {
	Coins = { title = "💰 MOST COINS", store = "GemBurrow_Board_Coins_v1", color = Color3.fromRGB(255, 215, 70) },
	Depth = { title = "⬇️ DEEPEST DIG", store = "GemBurrow_Board_Depth_v1", color = Color3.fromRGB(120, 200, 255) },
	Rarest = { title = "💎 RAREST FIND", store = "GemBurrow_Board_Rarest_v1", color = Color3.fromRGB(255, 130, 255) },
}

-- Every ore gets a score: rarer rarity first, then more valuable.
-- e.g. Qurora Heart has the highest score of all.
local oreScore = {}
local scoreToOre = {}
do
	local sorted = table.clone(Config.Ores)
	table.sort(sorted, function(a, b)
		local ra, rb = Config.RarityRank[a.rarity], Config.RarityRank[b.rarity]
		if ra ~= rb then
			return ra < rb
		end
		return a.value < b.value
	end)
	for i, ore in ipairs(sorted) do
		oreScore[ore.id] = i
		scoreToOre[i] = ore.id
	end
end

function Leaderboards.OreScore(oreId)
	return oreScore[oreId] or 0
end

local function valueFor(kind, data)
	if kind == "Coins" then
		return math.floor(data.coins)
	elseif kind == "Depth" then
		return data.bestDepth
	end
	return oreScore[data.rarest] or 0
end

local function formatNumber(n)
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

local nameCache = {}
local function nameFor(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		nameCache[userId] = player.Name
		return player.Name
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	nameCache[userId] = if ok then name else ("Player " .. userId)
	return nameCache[userId]
end

-- Builds the text rows on one board.
local function buildBoardGui(boardPart, info)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = boardPart

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.13, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = info.color
	title.Text = info.title
	title.Parent = gui

	local rows = {}
	for i = 1, Config.LEADERBOARD_SIZE do
		local row = Instance.new("TextLabel")
		row.Position = UDim2.new(0.05, 0, 0.14 + (i - 1) * 0.083, 0)
		row.Size = UDim2.new(0.9, 0, 0.075, 0)
		row.BackgroundTransparency = 1
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = if i == 1 then Color3.fromRGB(255, 215, 70) elseif i <= 3 then Color3.fromRGB(230, 230, 240) else Color3.fromRGB(180, 180, 200)
		row.Text = ""
		row.Parent = gui
		rows[i] = row
	end
	return rows
end

local function showEntries(kind, rows, entries)
	for i, row in ipairs(rows) do
		local entry = entries[i]
		if not entry then
			row.Text = if i == 1 then "Nobody yet. Go dig!" else ""
			continue
		end
		local valueText
		if kind == "Coins" then
			valueText = formatNumber(entry.value) .. " 💰"
		elseif kind == "Depth" then
			valueText = "depth " .. entry.value
		else
			local ore = Config.OreById[scoreToOre[entry.value]]
			valueText = if ore then ore.name else "?"
		end
		row.Text = ("%d. %s  –  %s"):format(i, entry.name, valueText)
	end
end

-- getData(player) returns that player's save data (or nil while loading)
function Leaderboards.Setup(boardParts, getData)
	local stores = {}
	local rowsByKind = {}
	for kind, info in pairs(BOARDS) do
		rowsByKind[kind] = buildBoardGui(boardParts[kind], info)
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(info.store)
		end)
		if ok then
			stores[kind] = store
		end
	end

	local function submitAll()
		for _, player in ipairs(Players:GetPlayers()) do
			local data = getData(player)
			if data then
				for kind, store in pairs(stores) do
					pcall(function()
						store:SetAsync("u" .. player.UserId, valueFor(kind, data))
					end)
				end
			end
		end
	end

	local function localEntries(kind)
		local entries = {}
		for _, player in ipairs(Players:GetPlayers()) do
			local data = getData(player)
			if data and valueFor(kind, data) > 0 then
				table.insert(entries, { name = player.Name, value = valueFor(kind, data) })
			end
		end
		table.sort(entries, function(a, b)
			return a.value > b.value
		end)
		return entries
	end

	local function refresh()
		submitAll()
		for kind, rows in pairs(rowsByKind) do
			local entries = nil
			local store = stores[kind]
			if store then
				local ok, page = pcall(function()
					return store:GetSortedAsync(false, Config.LEADERBOARD_SIZE):GetCurrentPage()
				end)
				if not ok and string.find(tostring(page), "Studio") then
					stores[kind] = nil -- API access is off in Studio; stop trying
				end
				if ok then
					entries = {}
					for _, item in ipairs(page) do
						local userId = tonumber(string.sub(item.key, 2))
						if userId and item.value > 0 then
							table.insert(entries, { name = nameFor(userId), value = item.value })
						end
					end
				end
			end
			showEntries(kind, rows, entries or localEntries(kind))
		end
	end

	Leaderboards.SubmitAll = submitAll
	task.spawn(function()
		task.wait(5)
		while true do
			refresh()
			task.wait(Config.LEADERBOARD_REFRESH_SECONDS)
		end
	end)
end

return Leaderboards
