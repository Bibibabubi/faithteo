-- ShopUI
-- ======
-- The shop window, with tabs:
--   ⛏️ PICKAXES:  every pickaxe on display, spinning in 3D. Buy them in order.
--   🎒 BACKPACKS: every backpack, also bought in order.
--   🧪 POTIONS:   10-minute boosts just for you (speed, power, coins, mutations).
--   🔁 REBIRTH:   reset for a permanent money multiplier.
--   💎 ROBUX SHOP: the Supreme Starlight Pickaxe and coin packs.
-- The server checks every purchase; this file only shows things and asks.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Buy = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Buy")

local ShopUI = {}

local player = Players.LocalPlayer

local GREEN = Color3.fromRGB(60, 190, 100)
local GREY = Color3.fromRGB(110, 110, 125)
local OWNED = Color3.fromRGB(70, 120, 90)
local CARD = Color3.fromRGB(50, 50, 70)
local ROBUX_GREEN = Color3.fromRGB(0, 170, 110)

-- h = { make, button, label, round, formatNumber, panelColor }
function ShopUI.Create(gui, h)
	local make, button, label, round, fmt = h.make, h.button, h.label, h.round, h.formatNumber

	local window = make("Frame", {
		Name = "Shop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(780, 480),
		BackgroundColor3 = h.panelColor,
		Visible = false,
	}, gui)
	round(window, 16)
	label(window, { Text = "🛒 Shop", Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -80, 0, 40) })
	local close = button(window, "X", Color3.fromRGB(220, 60, 60), {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 40),
	})
	close.Activated:Connect(function()
		window.Visible = false
	end)

	-- A message line at the bottom ("You got the Iron Pickaxe!")
	local status = label(window, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -32, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Color3.fromRGB(200, 200, 215),
		Text = "",
	})
	local function say(text, good)
		status.Text = text or ""
		status.TextColor3 = if good then Color3.fromRGB(110, 235, 140) else Color3.fromRGB(255, 150, 110)
	end

	local state = nil
	local refresh -- defined below

	local function ask(kind, itemId)
		local ok, message = Buy:InvokeServer(kind, itemId)
		say(message, ok)
	end

	-- TABS --------------------------------------------------------------------------
	local pages, tabButtons = {}, {}
	local TABS = {
		{ "pickaxes", "⛏️ Pickaxes", Color3.fromRGB(90, 150, 230) },
		{ "backpacks", "🎒 Backpacks", Color3.fromRGB(150, 110, 220) },
		{ "potions", "🧪 Potions", Color3.fromRGB(200, 90, 170) },
		{ "rebirth", "🔁 Rebirth", Color3.fromRGB(230, 120, 40) },
		{ "robux", "💎 Robux Shop", ROBUX_GREEN },
	}
	local function showTab(id)
		for _, tab in ipairs(TABS) do
			pages[tab[1]].Visible = tab[1] == id
			tabButtons[tab[1]].BackgroundColor3 = if tab[1] == id then tab[3] else Color3.fromRGB(60, 55, 80)
		end
		say("")
	end
	for i, tab in ipairs(TABS) do
		local b = button(window, tab[2], Color3.fromRGB(60, 55, 80), {
			Position = UDim2.new((i - 1) / #TABS, 16 - (i - 1) * 32 / #TABS, 0, 56),
			Size = UDim2.new(1 / #TABS, -62 / #TABS, 0, 36),
		})
		b.Activated:Connect(function()
			showTab(tab[1])
		end)
		tabButtons[tab[1]] = b
		pages[tab[1]] = make("ScrollingFrame", {
			Position = UDim2.fromOffset(16, 102),
			Size = UDim2.new(1, -32, 1, -140),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 8,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			Visible = false,
		}, window)
	end

	local function grid(page, cellW, cellH)
		make("UIGridLayout", {
			CellSize = UDim2.fromOffset(cellW, cellH),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, page)
		make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }, page)
	end

	local function card(page, order, color)
		local c = make("Frame", { BackgroundColor3 = color or CARD, LayoutOrder = order }, page)
		round(c)
		return c
	end

	local function text(parent, content, y, height, size, color, font)
		return label(parent, {
			Text = content,
			Position = UDim2.fromOffset(8, y),
			Size = UDim2.new(1, -16, 0, height),
			TextScaled = size == nil,
			TextSize = size or 14,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = color or Color3.new(1, 1, 1),
			Font = font or Enum.Font.GothamBold,
		})
	end

	-- 3D PICKAXE PREVIEWS (they spin while the shop is open) -----------------------------
	local spinners = {}
	local function preview(parent, key, position, size)
		local viewport = make("ViewportFrame", {
			Position = position,
			Size = size,
			BackgroundColor3 = Color3.fromRGB(28, 28, 42),
			Ambient = Color3.fromRGB(170, 170, 190),
			LightColor = Color3.new(1, 1, 1),
			LightDirection = Vector3.new(-1, -1, -0.5),
		}, parent)
		round(viewport, 8)
		task.spawn(function()
			local folder = ReplicatedStorage:WaitForChild("PickaxeModels", 30)
			local source = folder and folder:WaitForChild(key, 10)
			if not source then
				return
			end
			local model = Instance.new("Model")
			for _, part in ipairs(source:GetChildren()) do
				if part:IsA("BasePart") then
					local copy = part:Clone()
					for _, extra in ipairs(copy:GetChildren()) do
						if not extra:IsA("DataModelMesh") then
							extra:Destroy() -- trails, sparkles and welds aren't needed in a picture
						end
					end
					copy.Parent = model
				end
			end
			model.Parent = viewport
			local camera = Instance.new("Camera")
			camera.FieldOfView = 35
			camera.Parent = viewport
			viewport.CurrentCamera = camera
			local box, extents = model:GetBoundingBox()
			table.insert(spinners, { camera = camera, centre = box.Position, distance = extents.Magnitude * 1.55, phase = #spinners * 0.7 })
		end)
		return viewport
	end
	RunService.RenderStepped:Connect(function()
		if not window.Visible then
			return
		end
		local t = os.clock()
		for _, s in ipairs(spinners) do
			local a = t * 0.9 + s.phase
			s.camera.CFrame = CFrame.lookAt(s.centre + Vector3.new(math.sin(a) * s.distance, s.distance * 0.2, math.cos(a) * s.distance), s.centre)
		end
	end)

	-- ⛏️ PICKAXES --------------------------------------------------------------------
	grid(pages.pickaxes, 170, 230)
	local pickCards = {}
	local function pickaxeCard(order, key, info, priceText)
		local c = card(pages.pickaxes, order)
		preview(c, key, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 100))
		text(c, info.name, 112, 34, 15)
		text(c, ("⚡ Power %s"):format(fmt(info.power)), 148, 18, 13, Color3.fromRGB(255, 220, 120), Enum.Font.GothamMedium)
		local price = text(c, priceText, 168, 18, 13, Color3.fromRGB(200, 200, 215), Enum.Font.GothamMedium)
		local b = button(c, "", GREY, { Position = UDim2.new(0, 8, 1, -44), Size = UDim2.new(1, -16, 0, 36) })
		return { card = c, button = b, price = price }
	end
	for level, info in ipairs(Config.Pickaxes) do
		local entry = pickaxeCard(level, tostring(level), info, if info.price == 0 then "Free" else ("💰 " .. fmt(info.price)))
		entry.button.Activated:Connect(function()
			if state and level == state.pickaxe + 1 then
				ask("pickaxe")
			elseif state and level > state.pickaxe + 1 then
				say(("Buy the %s first!"):format(Config.Pickaxes[state.pickaxe + 1].name), false)
			end
		end)
		pickCards[level] = entry
	end

	-- The Robux pickaxe: shown in the pickaxe display too, and in the Robux shop
	local function buyRobuxPickaxe()
		if state and state.robuxPickaxe then
			say("You already own it! 💎", true)
		elseif Config.ROBUX_PICKAXE.passId == 0 then
			say("The Robux pickaxe is coming soon!", false)
		else
			MarketplaceService:PromptGamePassPurchase(player, Config.ROBUX_PICKAXE.passId)
		end
	end
	local robuxPickCard = pickaxeCard(#Config.Pickaxes + 1, "robux", Config.ROBUX_PICKAXE, ("💎 %d Robux"):format(Config.ROBUX_PICKAXE.robux))
	make("UIStroke", { Color = Color3.fromRGB(110, 220, 255), Thickness = 2 }, robuxPickCard.card)
	robuxPickCard.button.Activated:Connect(buyRobuxPickaxe)

	-- 🎒 BACKPACKS -------------------------------------------------------------------
	grid(pages.backpacks, 170, 170)
	local bagCards = {}
	for level, info in ipairs(Config.Backpacks) do
		local c = card(pages.backpacks, level)
		-- bigger bags get a bigger bag picture
		label(c, { Text = "🎒", Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 22 + level * 5),
			TextXAlignment = Enum.TextXAlignment.Center })
		text(c, info.name, 76, 24, 15)
		text(c, ("Holds %s blocks"):format(fmt(info.capacity)), 100, 18, 13, Color3.fromRGB(190, 220, 255), Enum.Font.GothamMedium)
		local b = button(c, "", GREY, { Position = UDim2.new(0, 8, 1, -44), Size = UDim2.new(1, -16, 0, 36) })
		b.Activated:Connect(function()
			if state and level == state.backpack + 1 then
				ask("backpack")
			elseif state and level > state.backpack + 1 then
				say(("Buy the %s first!"):format(Config.Backpacks[state.backpack + 1].name), false)
			end
		end)
		bagCards[level] = b
	end

	-- 🧪 POTIONS ---------------------------------------------------------------------
	grid(pages.potions, 172, 250)
	local potionCards = {}
	for i, potion in ipairs(Config.Potions) do
		local c = card(pages.potions, i)
		make("UIStroke", { Color = potion.color, Thickness = 2 }, c)
		label(c, { Text = "🧪", Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 56), TextXAlignment = Enum.TextXAlignment.Center })
		text(c, potion.name, 70, 26, 16, potion.color)
		text(c, potion.text, 98, 36, 13, Color3.fromRGB(220, 220, 235), Enum.Font.GothamMedium)
		text(c, ("Lasts %d minutes. Buy again for more time."):format(Config.POTION_MINUTES), 136, 32, 11, Color3.fromRGB(160, 160, 180), Enum.Font.GothamMedium)
		local timer = text(c, "", 170, 20, 14, Color3.fromRGB(120, 255, 150))
		local b = button(c, ("💰 %s"):format(fmt(potion.price)), GREY, { Position = UDim2.new(0, 8, 1, -44), Size = UDim2.new(1, -16, 0, 36) })
		b.Activated:Connect(function()
			ask("potion", potion.id)
		end)
		potionCards[potion.id] = { button = b, timer = timer }
	end
	local potionsReceivedAt = os.clock()
	task.spawn(function()
		while true do
			if state then
				for id, entry in pairs(potionCards) do
					local left = math.floor(((state.potionsLeft or {})[id] or 0) - (os.clock() - potionsReceivedAt))
					entry.timer.Text = if left > 0 then ("Active: %d:%02d left"):format(left // 60, left % 60) else ""
				end
			end
			task.wait(1)
		end
	end)

	-- 🔁 REBIRTH ---------------------------------------------------------------------
	local rebirthCard = card(pages.rebirth, 1)
	rebirthCard.Size = UDim2.new(1, -12, 0, 250)
	local rebirthTitle = text(rebirthCard, "", 16, 40, 28, Color3.fromRGB(255, 190, 90))
	local rebirthInfo = text(rebirthCard, "", 64, 110, 17, Color3.fromRGB(225, 225, 240), Enum.Font.GothamMedium)
	local rebirthButton = button(rebirthCard, "", GREY, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(320, 50) })
	local rebirthArmed = false
	rebirthButton.Activated:Connect(function()
		if not state then
			return
		end
		if state.coins < Config.RebirthCost(state.rebirths) then
			ask("rebirth") -- the server explains how many coins are missing
			return
		end
		-- Rebirth wipes your coins, so it asks for a second tap first
		if not rebirthArmed then
			rebirthArmed = true
			rebirthButton.Text = "Tap again to rebirth!"
			task.delay(3, function()
				rebirthArmed = false
				refresh()
			end)
			return
		end
		rebirthArmed = false
		ask("rebirth")
		refresh()
	end)

	-- 💎 ROBUX SHOP ------------------------------------------------------------------
	local robuxPage = pages.robux
	local big = card(robuxPage, 1)
	big.Position = UDim2.fromOffset(2, 2)
	big.Size = UDim2.fromOffset(300, 320)
	make("UIStroke", { Color = Color3.fromRGB(110, 220, 255), Thickness = 3 }, big)
	text(big, "💎 " .. Config.ROBUX_PICKAXE.name, 8, 26, 17, Color3.fromRGB(150, 230, 255))
	preview(big, "robux", UDim2.fromOffset(10, 38), UDim2.new(1, -20, 0, 150))
	text(big, ("⚡ Power %s (the strongest in the game!)\nSwings super fast • Keep it forever, even after rebirths"):format(fmt(Config.ROBUX_PICKAXE.power)),
		194, 62, 13, Color3.fromRGB(230, 230, 245), Enum.Font.GothamMedium)
	local bigButton = button(big, "", ROBUX_GREEN, { Position = UDim2.new(0, 10, 1, -54), Size = UDim2.new(1, -20, 0, 44) })
	bigButton.Activated:Connect(buyRobuxPickaxe)

	label(robuxPage, { Text = "🪙 Coin packs", Position = UDim2.fromOffset(316, 2), Size = UDim2.fromOffset(300, 26) })
	for i, pack in ipairs(Config.CoinPacks) do
		local col, row = (i - 1) % 2, (i - 1) // 2
		local c = card(robuxPage, i + 1)
		c.Position = UDim2.fromOffset(316 + col * 202, 34 + row * 146)
		c.Size = UDim2.fromOffset(192, 136)
		text(c, pack.name, 8, 24, 16)
		text(c, ("+%s coins"):format(fmt(pack.coins)), 36, 28, 20, Color3.fromRGB(255, 220, 80))
		local b = button(c, ("%d Robux"):format(pack.robux), ROBUX_GREEN, { Position = UDim2.new(0, 8, 1, -46), Size = UDim2.new(1, -16, 0, 38) })
		b.Activated:Connect(function()
			if pack.productId == 0 then
				say("Coin packs are coming soon!", false)
			else
				MarketplaceService:PromptProductPurchase(player, pack.productId)
			end
		end)
	end

	-- UPDATE EVERYTHING FROM THE LATEST STATE ------------------------------------------------
	local function setButton(b, words, color)
		b.Text = words
		b.BackgroundColor3 = color
	end

	refresh = function()
		if not state then
			return
		end
		for level, entry in pairs(pickCards) do
			local info = Config.Pickaxes[level]
			if level == state.pickaxe and not state.robuxPickaxe then
				setButton(entry.button, "⭐ Using", OWNED)
			elseif level <= state.pickaxe then
				setButton(entry.button, "✅ Owned", OWNED)
			elseif level == state.pickaxe + 1 then
				setButton(entry.button, "Buy 💰 " .. fmt(info.price), if state.coins >= info.price then GREEN else GREY)
			else
				setButton(entry.button, "🔒 Locked", GREY)
			end
		end
		local robuxWords = if state.robuxPickaxe then "⭐ Using" else ("💎 %d Robux"):format(Config.ROBUX_PICKAXE.robux)
		setButton(robuxPickCard.button, robuxWords, if state.robuxPickaxe then OWNED else ROBUX_GREEN)
		setButton(bigButton, if state.robuxPickaxe then "✅ You own it!" else ("Buy for %d Robux"):format(Config.ROBUX_PICKAXE.robux),
			if state.robuxPickaxe then OWNED else ROBUX_GREEN)

		for level, b in pairs(bagCards) do
			local info = Config.Backpacks[level]
			if level == state.backpack then
				setButton(b, "⭐ Using", OWNED)
			elseif level < state.backpack then
				setButton(b, "✅ Owned", OWNED)
			elseif level == state.backpack + 1 then
				setButton(b, "Buy 💰 " .. fmt(info.price), if state.coins >= info.price then GREEN else GREY)
			else
				setButton(b, "🔒 Locked", GREY)
			end
		end

		for id, entry in pairs(potionCards) do
			entry.button.BackgroundColor3 = if state.coins >= Config.PotionById[id].price then GREEN else GREY
		end

		local cost = Config.RebirthCost(state.rebirths)
		rebirthTitle.Text = ("🔁 Rebirth %d"):format(state.rebirths + 1)
		rebirthInfo.Text = ("Every sale earns x%s → x%s coins, forever.\n\nResets your coins, pickaxe, backpack and bag.\nKeeps your stats, achievements, titles, potions and the Robux pickaxe.")
			:format(tostring(Config.MoneyMultiplier(state.rebirths)), tostring(Config.MoneyMultiplier(state.rebirths + 1)))
		if not rebirthArmed then
			setButton(rebirthButton, ("Rebirth for 💰 %s"):format(fmt(cost)), if state.coins >= cost then Color3.fromRGB(230, 120, 40) else GREY)
		end
	end

	showTab("pickaxes")

	return {
		window = window,
		ShowTab = showTab,
		Refresh = function(newState)
			state = newState
			potionsReceivedAt = os.clock()
			refresh()
		end,
	}
end

return ShopUI
