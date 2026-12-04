-- OwnerMenu
-- =========
-- The admin panel for the game's owner (set in Config.OWNER_NAMES).
-- A "👑 Owner Menu" button sits on the left side of the screen. It has 3 tabs:
--   ORES:     pick any ore and GIVE it to yourself, PLACE blocks of it to mine,
--             or preview its cutscene; set your coins; max upgrades; reset the mine
--   PLAYERS:  type (or tap) a player's name, then GIFT them ores or coins,
--             KICK them, BAN them, or UNBAN someone
--   EVENTS:   admin abuse for everyone: a Mutation Event (ores mutate way more
--             often) and Luck boosts (rare gems way more common), for a few minutes;
--             Golden Hour, Speed Rush, One-Hit Mining, Bottomless Backpack and
--             Low Gravity; instant Meteor Shower, Coin Rain and Fireworks;
--             and MEGA ADMIN ABUSE (everything at once)
--   FEEDBACK: read what players sent with the 💬 Feedback button
--
-- Everyone else never sees this button. Even if they did, the server
-- checks who's asking before doing anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local OwnerAction = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("OwnerAction")

local OwnerMenu = {}

-- ui = { make, button, label, round, showToast } from GameClient
function OwnerMenu.Init(gui, ui)
	if not Config.IsOwner(Players.LocalPlayer) then
		return
	end
	local make, button, label, round = ui.make, ui.button, ui.label, ui.round

	local function run(action, ...)
		local ok, message = OwnerAction:InvokeServer(action, ...)
		if typeof(message) == "string" then
			ui.showToast(message, if ok then Color3.fromRGB(200, 150, 255) else Color3.fromRGB(255, 140, 100))
		end
		return ok, message
	end

	local openButton = button(gui, "👑 Owner Menu", Color3.fromRGB(150, 60, 220), {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(150, 50),
	})

	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 172, 0.5, 0),
		Size = UDim2.fromOffset(400, 490),
		BackgroundColor3 = Color3.fromRGB(30, 22, 45),
		Visible = false,
	}, gui)
	round(panel, 16)
	make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(180, 110, 255) }, panel)
	label(panel, { Text = "👑 Owner Menu", Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 32),
		TextColor3 = Color3.fromRGB(230, 190, 255) })

	local function page()
		return make("Frame", {
			Position = UDim2.fromOffset(14, 86),
			Size = UDim2.new(1, -28, 0, 392),
			BackgroundTransparency = 1,
			Visible = false,
		}, panel)
	end
	local orePage, playerPage, eventPage, feedbackPage = page(), page(), page(), page()
	local tntPage = page()

	local function box(parent, placeholder, text, position, size)
		local textBox = make("TextBox", {
			PlaceholderText = placeholder,
			Text = text,
			Position = position,
			Size = size,
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			TextColor3 = Color3.new(1, 1, 1),
			PlaceholderColor3 = Color3.fromRGB(150, 150, 165),
			BackgroundColor3 = Color3.fromRGB(20, 15, 30),
			ClearTextOnFocus = false,
		}, parent)
		round(textBox, 8)
		return textBox
	end
	local function scroller(parent, position, size)
		local list = make("ScrollingFrame", {
			Position = position,
			Size = size,
			BackgroundColor3 = Color3.fromRGB(20, 15, 30),
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
		}, parent)
		round(list, 8)
		make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8) }, list)
		return list
	end

	local purple = Color3.fromRGB(130, 70, 210)
	local grey = Color3.fromRGB(80, 70, 100)

	-- ORES TAB ---------------------------------------------------------------
	local selectedLabel = label(orePage, { Text = "Pick an ore:", Size = UDim2.new(1, 0, 0, 22), TextColor3 = Color3.fromRGB(200, 200, 215) })
	local oreList = scroller(orePage, UDim2.fromOffset(0, 26), UDim2.new(1, 0, 0, 150))
	make("UIGridLayout", { CellSize = UDim2.fromOffset(112, 30), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }, oreList)

	local selectedOre = nil
	local oreButtons = {}
	for i = #Config.Ores, 1, -1 do -- rarest first
		local ore = Config.Ores[i]
		local b = button(oreList, ore.name, Color3.fromRGB(55, 45, 75), {
			LayoutOrder = #Config.Ores - i,
			TextColor3 = Config.RarityById[ore.rarity].color,
		})
		oreButtons[ore.id] = b
		b.Activated:Connect(function()
			selectedOre = ore.id
			for id, other in pairs(oreButtons) do
				other.BackgroundColor3 = if id == ore.id then Color3.fromRGB(120, 70, 190) else Color3.fromRGB(55, 45, 75)
			end
			selectedLabel.Text = ("Selected: %s (%s)"):format(ore.name, ore.rarity)
		end)
	end

	label(orePage, { Text = "Amount:", Position = UDim2.fromOffset(0, 186), Size = UDim2.fromOffset(64, 30), TextColor3 = Color3.fromRGB(200, 200, 215) })
	local amountBox = box(orePage, "10", "10", UDim2.fromOffset(66, 186), UDim2.fromOffset(56, 30))

	-- Size and mutation pickers: tap to cycle through the choices
	local sizeChoices = { "Random" }
	for _, size in ipairs(Config.Sizes) do
		table.insert(sizeChoices, size.id)
	end
	local mutationChoices = { "Random", "None" }
	for _, mutation in ipairs(Config.Mutations) do
		table.insert(mutationChoices, mutation.id)
	end
	local sizeIndex, mutationIndex = 1, 1
	local sizeButton = button(orePage, "Size: Random", grey, { Position = UDim2.fromOffset(128, 186), Size = UDim2.fromOffset(118, 30) })
	local mutationButton = button(orePage, "Mutation: Random", grey, { Position = UDim2.fromOffset(252, 186), Size = UDim2.fromOffset(120, 30) })
	sizeButton.Activated:Connect(function()
		sizeIndex = sizeIndex % #sizeChoices + 1
		sizeButton.Text = "Size: " .. sizeChoices[sizeIndex]
	end)
	mutationButton.Activated:Connect(function()
		mutationIndex = mutationIndex % #mutationChoices + 1
		local choice = mutationChoices[mutationIndex]
		mutationButton.Text = "Mutation: " .. choice
		local mutation = Config.MutationById[choice]
		mutationButton.TextColor3 = if mutation then mutation.color else Color3.new(1, 1, 1)
	end)

	local give = button(orePage, "Give to bag", purple, { Position = UDim2.fromOffset(0, 224), Size = UDim2.fromOffset(118, 38) })
	local place = button(orePage, "Place blocks", purple, { Position = UDim2.fromOffset(127, 224), Size = UDim2.fromOffset(118, 38) })
	local preview = button(orePage, "Cutscene", purple, { Position = UDim2.fromOffset(254, 224), Size = UDim2.fromOffset(118, 38) })
	give.Activated:Connect(function()
		run("give", selectedOre, amountBox.Text, sizeChoices[sizeIndex], mutationChoices[mutationIndex])
	end)
	place.Activated:Connect(function()
		run("place", selectedOre, amountBox.Text, sizeChoices[sizeIndex], mutationChoices[mutationIndex])
	end)
	preview.Activated:Connect(function()
		panel.Visible = false
		run("cutscene", selectedOre)
	end)

	local coinsBox = box(orePage, "coins", "1000000", UDim2.fromOffset(0, 272), UDim2.fromOffset(210, 34))
	local setCoins = button(orePage, "💰 Set my coins", Color3.fromRGB(220, 160, 30), { Position = UDim2.fromOffset(218, 272), Size = UDim2.fromOffset(154, 34) })
	setCoins.Activated:Connect(function()
		run("setCoins", coinsBox.Text)
	end)

	local actions = {
		{ "🏆 Max upgrades", "maxUpgrades" },
		{ "🗑️ Empty bag", "clearBag" },
		{ "⛏️ Reset mine", "resetMine" },
		{ "⬆️ To surface", "surface" },
	}
	for i, info in ipairs(actions) do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local b = button(orePage, info[1], grey, {
			Position = UDim2.fromOffset(col * 190, 316 + row * 40),
			Size = UDim2.fromOffset(182, 34),
		})
		b.Activated:Connect(function()
			run(info[2])
		end)
	end

	-- PLAYERS TAB --------------------------------------------------------------
	label(playerPage, { Text = "Player name:", Size = UDim2.new(1, 0, 0, 22), TextColor3 = Color3.fromRGB(200, 200, 215) })
	local nameBox = box(playerPage, "type a name, or tap one below", "", UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 32))
	label(playerPage, { Text = "In this server:", Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 20), TextColor3 = Color3.fromRGB(170, 170, 190) })
	local onlineList = scroller(playerPage, UDim2.fromOffset(0, 84), UDim2.new(1, 0, 0, 92))
	make("UIGridLayout", { CellSize = UDim2.fromOffset(118, 28), CellPadding = UDim2.fromOffset(4, 4) }, onlineList)

	local function refreshOnline()
		for _, child in ipairs(onlineList:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		local ok, names = OwnerAction:InvokeServer("players")
		if ok and type(names) == "table" then
			for _, name in ipairs(names) do
				local b = button(onlineList, name, Color3.fromRGB(55, 45, 75), {})
				b.Activated:Connect(function()
					nameBox.Text = name
				end)
			end
		end
	end

	label(playerPage, { Text = "Gift (uses the ore picked on the Ores tab):", Position = UDim2.fromOffset(0, 184), Size = UDim2.new(1, 0, 0, 20),
		TextColor3 = Color3.fromRGB(170, 170, 190) })
	local giftAmountBox = box(playerPage, "amount", "1", UDim2.fromOffset(0, 208), UDim2.fromOffset(110, 32))
	local giftOre = button(playerPage, "🎁 Gift ore", Color3.fromRGB(200, 90, 170), { Position = UDim2.fromOffset(118, 208), Size = UDim2.fromOffset(122, 32) })
	local giftCoins = button(playerPage, "🎁 Gift coins", Color3.fromRGB(220, 160, 30), { Position = UDim2.fromOffset(248, 208), Size = UDim2.fromOffset(124, 32) })
	giftOre.Activated:Connect(function()
		run("giftOre", nameBox.Text, selectedOre, giftAmountBox.Text)
	end)
	giftCoins.Activated:Connect(function()
		run("giftCoins", nameBox.Text, giftAmountBox.Text)
	end)

	local reasonBox = box(playerPage, "reason (optional)", "", UDim2.fromOffset(0, 256), UDim2.new(1, 0, 0, 32))
	local red = Color3.fromRGB(210, 70, 70)
	local kick = button(playerPage, "👢 Kick", red, { Position = UDim2.fromOffset(0, 298), Size = UDim2.fromOffset(118, 36) })
	local ban = button(playerPage, "⛔ Ban", Color3.fromRGB(150, 30, 40), { Position = UDim2.fromOffset(127, 298), Size = UDim2.fromOffset(118, 36) })
	local unban = button(playerPage, "✅ Unban", Color3.fromRGB(60, 160, 90), { Position = UDim2.fromOffset(254, 298), Size = UDim2.fromOffset(118, 36) })
	kick.Activated:Connect(function()
		run("kick", nameBox.Text, reasonBox.Text)
		task.wait(0.5)
		refreshOnline()
	end)
	-- Banning asks for a second tap, just in case
	local banArmed = false
	ban.Activated:Connect(function()
		if not banArmed then
			banArmed = true
			ban.Text = "Tap to confirm"
			task.delay(3, function()
				banArmed = false
				ban.Text = "⛔ Ban"
			end)
			return
		end
		banArmed = false
		ban.Text = "⛔ Ban"
		run("ban", nameBox.Text, reasonBox.Text)
		task.wait(0.5)
		refreshOnline()
	end)
	unban.Activated:Connect(function()
		run("unban", nameBox.Text)
	end)
	label(playerPage, { Text = "Bans last forever until you unban. Unban works even when they're offline.",
		Position = UDim2.fromOffset(0, 342), Size = UDim2.new(1, 0, 0, 36), TextScaled = false, TextSize = 13, TextWrapped = true,
		Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(160, 160, 180) })

	-- EVENTS TAB (admin abuse!) -----------------------------------------------------
	label(eventPage, { Text = "How many minutes:", Size = UDim2.fromOffset(170, 30), TextColor3 = Color3.fromRGB(200, 200, 215) })
	local minutesBox = box(eventPage, "5", tostring(Config.EVENT_DEFAULT_MINUTES), UDim2.fromOffset(176, 0), UDim2.fromOffset(80, 30))
	local mutationEvent = button(eventPage, "🧬 Start a Mutation Event", Color3.fromRGB(200, 70, 220),
		{ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 44) })
	mutationEvent.Activated:Connect(function()
		run("mutationEvent", minutesBox.Text)
	end)
	local luckLevels = { { "🍀 Luck x5", 5 }, { "🍀 Luck x25", 25 }, { "🍀 Luck x100!", 100 } }
	for i, level in ipairs(luckLevels) do
		local b = button(eventPage, level[1], Color3.fromRGB(60, 170, 90), {
			Position = UDim2.fromOffset((i - 1) * 126, 98), Size = UDim2.fromOffset(120, 44),
		})
		b.Activated:Connect(function()
			run("luckEvent", level[2], minutesBox.Text)
		end)
	end
	-- More admin abuse: 3 per row
	local abuses = {
		{ "💰 Golden Hour", Color3.fromRGB(215, 170, 30), "boost", "golden" },
		{ "⚡ Speed Rush", Color3.fromRGB(40, 160, 220), "boost", "speed" },
		{ "💥 One-Hit Mining", Color3.fromRGB(230, 100, 40), "boost", "onehit" },
		{ "🎒 Bottomless Bag", Color3.fromRGB(130, 90, 220), "boost", "bottomless" },
		{ "🌙 Low Gravity", Color3.fromRGB(90, 110, 190), "boost", "lowgravity" },
		{ "🌠 Meteor Shower", Color3.fromRGB(200, 80, 30), "meteorShower" },
		{ "💸 Coin Rain", Color3.fromRGB(70, 170, 80), "coinRain" },
		{ "🎆 Fireworks", Color3.fromRGB(200, 70, 160), "fireworks" },
		{ "😈 MEGA ABUSE", Color3.fromRGB(170, 20, 60), "megaAbuse" },
	}
	for i, abuse in ipairs(abuses) do
		local b = button(eventPage, abuse[1], abuse[2], {
			Position = UDim2.fromOffset(((i - 1) % 3) * 126, 152 + math.floor((i - 1) / 3) * 50), Size = UDim2.fromOffset(120, 44),
		})
		b.Activated:Connect(function()
			if abuse[3] == "boost" then
				run("boost", abuse[4], minutesBox.Text)
			elseif abuse[3] == "megaAbuse" then
				run("megaAbuse", minutesBox.Text)
			else
				run(abuse[3])
			end
		end)
	end
	local stopEvents = button(eventPage, "🛑 Stop all events", Color3.fromRGB(210, 70, 70),
		{ Position = UDim2.fromOffset(0, 304), Size = UDim2.new(1, 0, 0, 36) })
	stopEvents.Activated:Connect(function()
		run("stopEvents")
	end)
	label(eventPage, {
		Text = "Everything here is for EVERYONE in the server. Timed events last the minutes above. 🧬 ores mutate 15x more • 🍀 rare gems more common • 🌠 💸 🎆 happen straight away • 😈 turns it ALL on.",
		Position = UDim2.fromOffset(0, 346), Size = UDim2.new(1, 0, 0, 46), TextScaled = false, TextSize = 12, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(170, 170, 190),
	})

	-- FEEDBACK TAB ---------------------------------------------------------------
	local refresh = button(feedbackPage, "🔄 Refresh", grey, { Size = UDim2.fromOffset(130, 30) })
	local feedbackCount = label(feedbackPage, { Text = "", Position = UDim2.fromOffset(140, 0), Size = UDim2.new(1, -140, 0, 30),
		TextColor3 = Color3.fromRGB(170, 170, 190) })
	local feedbackList = scroller(feedbackPage, UDim2.fromOffset(0, 38), UDim2.new(1, 0, 0, 350))
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, feedbackList)

	local function escape(text)
		return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
	end
	local function loadFeedback()
		for _, child in ipairs(feedbackList:GetChildren()) do
			if child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		local ok, list = OwnerAction:InvokeServer("feedback")
		if not ok or type(list) ~= "table" then
			feedbackCount.Text = "Couldn't load feedback."
			return
		end
		feedbackCount.Text = if #list == 0 then "No feedback yet." else (#list .. " message" .. (if #list == 1 then "" else "s"))
		for i, entry in ipairs(list) do
			label(feedbackList, {
				Text = ("<b>%s</b>  <font color=\"#a0a0b4\">%s</font>\n%s"):format(escape(entry.name or "?"),
					os.date("%d %b %Y, %H:%M", entry.at or 0), escape(entry.text or "")),
				RichText = true,
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextScaled = false,
				TextSize = 14,
				TextWrapped = true,
				Font = Enum.Font.GothamMedium,
				TextColor3 = Color3.fromRGB(230, 230, 240),
			})
		end
	end
	refresh.Activated:Connect(loadFeedback)

	-- TNT TAB: choose what's in the TNT shop ----------------------------------------
	label(tntPage, { Text = "Put TNT in the shop for everyone:", Size = UDim2.new(1, 0, 0, 26), TextColor3 = Color3.fromRGB(200, 200, 215) })
	label(tntPage, { Text = "How many each:", Position = UDim2.fromOffset(0, 32), Size = UDim2.fromOffset(150, 30),
		TextColor3 = Color3.fromRGB(200, 200, 215) })
	local tntAmountBox = box(tntPage, "5", "5", UDim2.fromOffset(156, 32), UDim2.fromOffset(70, 30))
	for i, tnt in ipairs(Config.TNT) do
		local col, row = (i - 1) % 2, (i - 1) // 2
		local b = button(tntPage, tnt.name, Color3.fromRGB(55, 45, 75), {
			Position = UDim2.fromOffset(col * 188, 72 + row * 46),
			Size = UDim2.fromOffset(182, 40),
			TextColor3 = tnt.color,
		})
		b.Activated:Connect(function()
			run("tntStock", tnt.id, tntAmountBox.Text)
		end)
	end
	local everything = button(tntPage, "💣 Everything in stock", Color3.fromRGB(200, 80, 40),
		{ Position = UDim2.fromOffset(0, 264), Size = UDim2.new(0.5, -4, 0, 40) })
	everything.Activated:Connect(function()
		run("tntStockAll", tntAmountBox.Text)
	end)
	local randomStock = button(tntPage, "🎲 Random restock", Color3.fromRGB(70, 120, 200),
		{ Position = UDim2.new(0.5, 4, 0, 264), Size = UDim2.new(0.5, -4, 0, 40) })
	randomStock.Activated:Connect(function()
		run("tntRestock")
	end)
	label(tntPage, {
		Text = "Tap a TNT to put that many in the shop for every player (type 0 to take it out). The shop still restocks by itself every 5 minutes.",
		Position = UDim2.fromOffset(0, 316), Size = UDim2.new(1, 0, 0, 60), TextScaled = false, TextSize = 13, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(170, 170, 190),
	})

	-- TABS -------------------------------------------------------------------------
	local tabs = {
		{ "⛏️ Ores", orePage },
		{ "👥 Players", playerPage, refreshOnline },
		{ "⚡ Events", eventPage },
		{ "💣 TNT", tntPage },
		{ "💬 Feedback", feedbackPage, loadFeedback },
	}
	local tabButtons = {}
	local function show(index)
		for i, tab in ipairs(tabs) do
			tab[2].Visible = i == index
			tabButtons[i].BackgroundColor3 = if i == index then Color3.fromRGB(150, 80, 230) else Color3.fromRGB(60, 50, 85)
		end
		if tabs[index][3] then
			task.spawn(tabs[index][3])
		end
	end
	for i, tab in ipairs(tabs) do
		tabButtons[i] = button(panel, tab[1], Color3.fromRGB(60, 50, 85), {
			Position = UDim2.fromOffset(14 + (i - 1) * 75, 46),
			Size = UDim2.fromOffset(71, 32),
		})
		tabButtons[i].Activated:Connect(function()
			show(i)
		end)
	end
	show(1)

	openButton.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
end

return OwnerMenu
