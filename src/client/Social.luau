-- Social
-- ======
-- Everything to do with other players:
--   👥 Players window: see who's in the server, look at their inventory 👀,
--      send them a trade request 🤝, and switch YOUR trade requests on or off
--   🤝 Trade window: pick gems and coins to offer; both press Accept to swap
--   💬 Feedback window: send ideas or bug reports to the game's owner
--   Chat: rare finds are posted in the chat for everyone

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Social = {}

local player = Players.LocalPlayer
local PANEL_COLOR = Color3.fromRGB(30, 30, 45)
local GREEN = Color3.fromRGB(60, 190, 100)
local RED = Color3.fromRGB(220, 60, 60)
local GREY = Color3.fromRGB(110, 110, 125)

-- ui = { make, button, label, round, showToast, formatNumber }
-- getState() returns the latest stats the server sent us
function Social.Init(gui, ui, buttonColumn, getState)
	local make, button, label, round = ui.make, ui.button, ui.label, ui.round

	local function window(title, size)
		local frame = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = size,
			BackgroundColor3 = PANEL_COLOR,
			Visible = false,
			ZIndex = 2,
		}, gui)
		round(frame, 16)
		local titleLabel = label(frame, { Text = title, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -80, 0, 34) })
		local close = button(frame, "X", RED, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 10),
			Size = UDim2.fromOffset(38, 38),
		})
		close.Activated:Connect(function()
			frame.Visible = false
		end)
		return frame, titleLabel, close
	end
	local function scroller(parent, position, size)
		local list = make("ScrollingFrame", {
			Position = position,
			Size = size,
			BackgroundColor3 = Color3.fromRGB(22, 22, 34),
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
		}, parent)
		round(list, 8)
		make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10) }, list)
		return list
	end
	local function clear(list)
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end

	-- PLAYERS WINDOW --------------------------------------------------------------
	local playersWindow = window("👥 Players", UDim2.fromOffset(480, 400))
	local tradeToggle = button(playersWindow, "Trades: ON", GREEN, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -56, 0, 12),
		Size = UDim2.fromOffset(130, 34),
	})
	tradeToggle.Activated:Connect(function()
		Remotes.SetTradesOn:FireServer(getState().tradesOn == false)
	end)
	local playerList = scroller(playersWindow, UDim2.fromOffset(16, 56), UDim2.new(1, -32, 1, -72))

	-- Inventory viewer (opens on top of the players list)
	local viewer, viewerTitle = window("👀", UDim2.fromOffset(440, 400))
	viewer.ZIndex = 3
	local viewerInfo = label(viewer, {
		Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 0, 70),
		TextScaled = false, TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(210, 210, 225),
	})
	local viewerList = scroller(viewer, UDim2.fromOffset(16, 124), UDim2.new(1, -32, 1, -140))

	local function viewInventory(name)
		local info = Remotes.ViewInventory:InvokeServer(name)
		if not info then
			ui.showToast("Couldn't look at that player right now.")
			return
		end
		viewerTitle.Text = ("👀 %s's stuff"):format(info.name)
		local rarest = Config.OreById[info.rarest]
		viewerInfo.Text = table.concat({
			("⛏️ %s   •   💪 Strength: %s   •   ⬇️ Deepest: %d"):format(info.pickaxe, Config.Short(info.strength or 0), info.bestDepth or 0),
			("💎 Rarest find: %s"):format(if rarest then rarest.name .. " (" .. rarest.rarity .. ")" else "nothing yet"),
			("🏷️ Title: %s   •   🤝 Trades: %s"):format(if info.title ~= "" then info.title else "none", if info.tradesOn == false then "off" else "on"),
		}, "\n")
		clear(viewerList)
		local any = false
		for i = #Config.Ores, 1, -1 do
			local ore = Config.Ores[i]
			local count = info.inventory[ore.id]
			if count and count > 0 then
				any = true
				label(viewerList, {
					Text = ("%s  ×%s   (%s)"):format(ore.name, ui.formatNumber(count), ore.rarity),
					Size = UDim2.new(1, 0, 0, 24),
					LayoutOrder = #Config.Ores - i,
					TextColor3 = Config.RarityById[ore.rarity].color,
					Font = Enum.Font.GothamBold,
				})
			end
		end
		if not any then
			label(viewerList, { Text = "Their backpack is empty.", Size = UDim2.new(1, 0, 0, 24), TextColor3 = Color3.fromRGB(180, 180, 200) })
		end
		viewer.Visible = true
	end

	local function refreshPlayers()
		local state = getState()
		local on = state.tradesOn ~= false
		tradeToggle.Text = if on then "Trades: ON" else "Trades: OFF"
		tradeToggle.BackgroundColor3 = if on then GREEN else GREY
		if not playersWindow.Visible then
			return
		end
		clear(playerList)
		for i, other in ipairs(Players:GetPlayers()) do
			local row = make("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(45, 45, 62), LayoutOrder = i }, playerList)
			round(row, 8)
			local stats = other:FindFirstChild("leaderstats")
			local strength = stats and stats:FindFirstChild("Strength")
			label(row, {
				Text = other.Name .. (if other == player then " (you)" else "") .. (if strength and strength.Value > 0 then ("  💪" .. Config.Short(strength.Value)) else ""),
				Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -220, 0, 28),
			})
			local view = button(row, "👀 View", Color3.fromRGB(70, 140, 240), {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -112, 0.5, 0), Size = UDim2.fromOffset(96, 30),
			})
			view.Activated:Connect(function()
				viewInventory(other.Name)
			end)
			if other ~= player then
				local trade = button(row, "🤝 Trade", Color3.fromRGB(245, 170, 40), {
					AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(96, 30),
				})
				trade.Activated:Connect(function()
					Remotes.TradeRequest:FireServer(other.Name)
				end)
			end
		end
	end
	Players.PlayerAdded:Connect(refreshPlayers)
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshPlayers)
	end)

	-- TRADE INVITE POP-UP ------------------------------------------------------------
	local invite = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.fromOffset(380, 110),
		BackgroundColor3 = Color3.fromRGB(45, 40, 70),
		Visible = false,
		ZIndex = 4,
	}, gui)
	round(invite, 14)
	make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(245, 170, 40) }, invite)
	local inviteText = label(invite, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 40),
		TextXAlignment = Enum.TextXAlignment.Center })
	local acceptInvite = button(invite, "Accept", GREEN, { Position = UDim2.fromOffset(40, 60), Size = UDim2.fromOffset(140, 38) })
	local declineInvite = button(invite, "No thanks", RED, { Position = UDim2.fromOffset(200, 60), Size = UDim2.fromOffset(140, 38) })
	local inviteFrom = nil
	local inviteId = 0
	Remotes.TradeInvite.OnClientEvent:Connect(function(fromName, seconds)
		inviteId += 1
		local myId = inviteId
		inviteFrom = fromName
		inviteText.Text = ("🤝 %s wants to trade!"):format(fromName)
		invite.Visible = true
		task.delay(seconds or 20, function()
			if inviteId == myId then
				invite.Visible = false
			end
		end)
	end)
	acceptInvite.Activated:Connect(function()
		invite.Visible = false
		Remotes.TradeRespond:FireServer(inviteFrom, true)
	end)
	declineInvite.Activated:Connect(function()
		invite.Visible = false
		Remotes.TradeRespond:FireServer(inviteFrom, false)
	end)

	-- TRADE WINDOW -------------------------------------------------------------------
	local tradeWindow, tradeTitle, tradeClose = window("🤝 Trading", UDim2.fromOffset(640, 430))
	tradeWindow.ZIndex = 3
	label(tradeWindow, { Text = "You offer:", Position = UDim2.fromOffset(16, 52), Size = UDim2.fromOffset(290, 24), TextColor3 = Color3.fromRGB(255, 215, 90) })
	local theirLabel = label(tradeWindow, { Text = "They offer:", Position = UDim2.fromOffset(334, 52), Size = UDim2.fromOffset(290, 24), TextColor3 = Color3.fromRGB(120, 200, 255) })
	local myList = scroller(tradeWindow, UDim2.fromOffset(16, 80), UDim2.fromOffset(290, 220))
	local theirList = scroller(tradeWindow, UDim2.fromOffset(334, 80), UDim2.fromOffset(290, 220))
	label(tradeWindow, { Text = "Coins:", Position = UDim2.fromOffset(16, 308), Size = UDim2.fromOffset(70, 30) })
	local coinsBox = make("TextBox", {
		Text = "0", PlaceholderText = "0", Position = UDim2.fromOffset(86, 308), Size = UDim2.fromOffset(220, 30),
		Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = Color3.fromRGB(22, 22, 34),
		ClearTextOnFocus = false,
	}, tradeWindow)
	round(coinsBox, 8)
	local theirCoins = label(tradeWindow, { Text = "", Position = UDim2.fromOffset(334, 308), Size = UDim2.fromOffset(290, 30),
		TextColor3 = Color3.fromRGB(255, 215, 70) })
	local statusLabel = label(tradeWindow, { Text = "", Position = UDim2.fromOffset(16, 346), Size = UDim2.new(1, -32, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.fromRGB(200, 200, 215) })
	local acceptTrade = button(tradeWindow, "✅ Accept", GREEN, { Position = UDim2.fromOffset(150, 378), Size = UDim2.fromOffset(160, 40) })
	local cancelTrade = button(tradeWindow, "Cancel", RED, { Position = UDim2.fromOffset(330, 378), Size = UDim2.fromOffset(160, 40) })

	local myOffer = { items = {}, coins = 0 }
	local function sendOffer()
		Remotes.TradeSetOffer:FireServer(myOffer.items, myOffer.coins)
	end
	local function drawMyList()
		clear(myList)
		local inventory = getState().inventory or {}
		local any = false
		for i = #Config.Ores, 1, -1 do
			local ore = Config.Ores[i]
			local have = inventory[ore.id] or 0
			if ore.hotbar and have > 0 then
				any = true
				local offered = myOffer.items[ore.id] or 0
				local row = make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = #Config.Ores - i }, myList)
				label(row, { Text = ("%s (%d)"):format(ore.name, have), Size = UDim2.new(1, -110, 1, 0),
					TextColor3 = Config.RarityById[ore.rarity].color, Font = Enum.Font.GothamBold })
				local minus = button(row, "-", GREY, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -74, 0, 2), Size = UDim2.fromOffset(28, 26) })
				label(row, { Text = tostring(offered), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -36, 0, 2), Size = UDim2.fromOffset(36, 26),
					TextXAlignment = Enum.TextXAlignment.Center })
				local plus = button(row, "+", GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(28, 26) })
				minus.Activated:Connect(function()
					myOffer.items[ore.id] = math.max(0, offered - 1)
					sendOffer()
				end)
				plus.Activated:Connect(function()
					myOffer.items[ore.id] = math.min(have, offered + 1)
					sendOffer()
				end)
			end
		end
		if not any then
			label(myList, { Text = "No hotbar gems to offer.", Size = UDim2.new(1, 0, 0, 24), TextColor3 = Color3.fromRGB(180, 180, 200) })
		end
	end
	coinsBox.FocusLost:Connect(function()
		myOffer.coins = math.max(0, math.floor(tonumber(coinsBox.Text) or 0))
		sendOffer()
	end)
	acceptTrade.Activated:Connect(function()
		Remotes.TradeAccept:FireServer()
	end)
	local function cancel()
		Remotes.TradeCancel:FireServer()
	end
	cancelTrade.Activated:Connect(cancel)
	tradeClose.Activated:Connect(cancel)

	Remotes.TradeUpdate.OnClientEvent:Connect(function(view)
		if not view then
			tradeWindow.Visible = false
			myOffer = { items = {}, coins = 0 }
			return
		end
		myOffer = { items = table.clone(view.mine.items), coins = view.mine.coins }
		tradeTitle.Text = ("🤝 Trading with %s"):format(view.partner)
		theirLabel.Text = ("%s offers:"):format(view.partner)
		if not coinsBox:IsFocused() then
			coinsBox.Text = tostring(myOffer.coins)
		end
		drawMyList()
		clear(theirList)
		local any = false
		for i = #Config.Ores, 1, -1 do
			local ore = Config.Ores[i]
			local count = view.theirs.items[ore.id]
			if count and count > 0 then
				any = true
				label(theirList, { Text = ("%s ×%d"):format(ore.name, count), Size = UDim2.new(1, 0, 0, 24), LayoutOrder = #Config.Ores - i,
					TextColor3 = Config.RarityById[ore.rarity].color, Font = Enum.Font.GothamBold })
			end
		end
		if not any then
			label(theirList, { Text = "Nothing yet...", Size = UDim2.new(1, 0, 0, 24), TextColor3 = Color3.fromRGB(180, 180, 200) })
		end
		theirCoins.Text = ("+ %s coins"):format(ui.formatNumber(view.theirs.coins))
		statusLabel.Text = ("You: %s     •     %s: %s"):format(if view.myReady then "✅ ready" else "not ready",
			view.partner, if view.theirReady then "✅ ready" else "not ready")
		acceptTrade.Text = if view.myReady then "Waiting..." else "✅ Accept"
		acceptTrade.BackgroundColor3 = if view.myReady then GREY else GREEN
		tradeWindow.Visible = true
		playersWindow.Visible = false
		viewer.Visible = false
	end)

	-- FEEDBACK WINDOW ------------------------------------------------------------------
	local feedbackWindow = window("💬 Send feedback", UDim2.fromOffset(480, 320))
	label(feedbackWindow, { Text = "Got an idea or found a bug? Tell the owner!", Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 0, 22),
		TextColor3 = Color3.fromRGB(200, 200, 215) })
	local feedbackBox = make("TextBox", {
		Text = "", PlaceholderText = "Type here...", MultiLine = true, TextWrapped = true, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(16, 78), Size = UDim2.new(1, -32, 0, 170),
		Font = Enum.Font.GothamMedium, TextSize = 16, TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = Color3.fromRGB(150, 150, 165), BackgroundColor3 = Color3.fromRGB(22, 22, 34),
	}, feedbackWindow)
	round(feedbackBox, 8)
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, feedbackBox)
	local counter = label(feedbackWindow, { Text = "0 / " .. Config.FEEDBACK_MAX_LENGTH, Position = UDim2.fromOffset(16, 260), Size = UDim2.fromOffset(150, 40),
		TextScaled = false, TextSize = 14, TextColor3 = Color3.fromRGB(160, 160, 180) })
	local send = button(feedbackWindow, "📨 Send", GREEN, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 260), Size = UDim2.fromOffset(150, 44) })
	feedbackBox:GetPropertyChangedSignal("Text"):Connect(function()
		if #feedbackBox.Text > Config.FEEDBACK_MAX_LENGTH then
			feedbackBox.Text = string.sub(feedbackBox.Text, 1, Config.FEEDBACK_MAX_LENGTH)
		end
		counter.Text = #feedbackBox.Text .. " / " .. Config.FEEDBACK_MAX_LENGTH
	end)
	send.Activated:Connect(function()
		local ok, message = Remotes.SendFeedback:InvokeServer(feedbackBox.Text)
		ui.showToast(message or "", if ok then GREEN else Color3.fromRGB(255, 140, 100))
		if ok then
			feedbackBox.Text = ""
			feedbackWindow.Visible = false
		end
	end)

	-- BUTTONS ---------------------------------------------------------------------------
	local playersButton = button(buttonColumn, "👥 Players", Color3.fromRGB(40, 170, 170), { Size = UDim2.fromOffset(130, 44), LayoutOrder = 3 })
	local feedbackButton = button(buttonColumn, "💬 Feedback", Color3.fromRGB(220, 90, 150), { Size = UDim2.fromOffset(130, 44), LayoutOrder = 4 })
	playersButton.Activated:Connect(function()
		playersWindow.Visible = not playersWindow.Visible
		viewer.Visible = false
		refreshPlayers()
	end)
	feedbackButton.Activated:Connect(function()
		feedbackWindow.Visible = not feedbackWindow.Visible
	end)

	-- CHAT ANNOUNCEMENTS -------------------------------------------------------------------
	Remotes.ChatAnnounce.OnClientEvent:Connect(function(text, hex)
		local ok = pcall(function()
			local channel = TextChatService:WaitForChild("TextChannels", 5):WaitForChild("RBXGeneral", 5)
			text = text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
			channel:DisplaySystemMessage(('<font color="#%s">%s</font>'):format(hex or "ffffff", text))
		end)
		if not ok then
			ui.showToast(text)
		end
	end)

	-- Called by GameClient whenever our stats change
	return function()
		refreshPlayers()
		if tradeWindow.Visible then
			drawMyList()
		end
	end
end

return Social
