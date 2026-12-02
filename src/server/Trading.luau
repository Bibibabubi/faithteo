-- Trading
-- =======
-- Lets two players swap hotbar gems and coins.
--
-- How a trade goes:
--   1. You send a trade request to someone (they must have trades turned ON).
--   2. They accept (they have a few seconds to answer).
--   3. You both pick what to offer. Changing an offer un-readies both players.
--   4. When BOTH press Accept, the server checks that everyone still has what
--      they offered, then swaps everything in one go.
--
-- The server checks every step, so nobody can trade away things they don't have.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Trading = {}

local activeTrade = {} -- [player] = session
local invites = {} -- [target] = { from = player, expires = time }

local function emptyOffer()
	return { items = {}, coins = 0 }
end

local function partnerOf(session, player)
	return if session.a == player then session.b else session.a
end

-- Keeps only things this player really has: hotbar gems they own enough of,
-- and no more coins than they have.
local function cleanOffer(data, items, coins)
	local offer = emptyOffer()
	if type(items) == "table" then
		for oreId, count in pairs(items) do
			local ore = Config.OreById[oreId]
			count = math.floor(tonumber(count) or 0)
			if ore and ore.hotbar and count > 0 then
				offer.items[oreId] = math.min(count, data.inventory[oreId] or 0)
				if offer.items[oreId] <= 0 then
					offer.items[oreId] = nil
				end
			end
		end
	end
	offer.coins = math.clamp(math.floor(tonumber(coins) or 0), 0, math.floor(data.coins))
	return offer
end

local function stillHas(data, offer)
	for oreId, count in pairs(offer.items) do
		if (data.inventory[oreId] or 0) < count then
			return false
		end
	end
	return data.coins >= offer.coins
end

-- remotes = { TradeRequest, TradeInvite, TradeRespond, TradeUpdate, TradeSetOffer, TradeAccept, TradeCancel }
-- api = { getData(player), syncHotbar(player), pushState(player), notify(player, text, color) }
function Trading.Setup(remotes, api)
	local function sendUpdate(session)
		for _, player in ipairs({ session.a, session.b }) do
			local other = partnerOf(session, player)
			remotes.TradeUpdate:FireClient(player, {
				partner = other.Name,
				mine = session.offers[player],
				theirs = session.offers[other],
				myReady = session.ready[player] == true,
				theirReady = session.ready[other] == true,
			})
		end
	end

	local function endTrade(session, message, color)
		for _, player in ipairs({ session.a, session.b }) do
			activeTrade[player] = nil
			if player.Parent then
				remotes.TradeUpdate:FireClient(player, nil)
				if message then
					api.notify(player, message, color)
				end
			end
		end
	end

	remotes.TradeRequest.OnServerEvent:Connect(function(player, targetName)
		local target = typeof(targetName) == "string" and Players:FindFirstChild(targetName)
		if not target or target == player or not target:IsA("Player") then
			return
		end
		local targetData = api.getData(target)
		if activeTrade[player] then
			api.notify(player, "Finish your current trade first.")
			return
		end
		if not targetData or targetData.tradesOn == false then
			api.notify(player, ("%s has trade requests turned off."):format(target.Name), Color3.fromRGB(255, 170, 120))
			return
		end
		if activeTrade[target] then
			api.notify(player, ("%s is busy trading right now."):format(target.Name))
			return
		end
		invites[target] = { from = player, expires = os.clock() + Config.TRADE_INVITE_SECONDS }
		remotes.TradeInvite:FireClient(target, player.Name, Config.TRADE_INVITE_SECONDS)
		api.notify(player, ("🤝 Trade request sent to %s."):format(target.Name))
	end)

	remotes.TradeRespond.OnServerEvent:Connect(function(player, fromName, accept)
		local invite = invites[player]
		invites[player] = nil
		if not invite or invite.from.Name ~= fromName or os.clock() > invite.expires then
			return
		end
		local from = invite.from
		if not accept then
			api.notify(from, ("%s said no to the trade."):format(player.Name))
			return
		end
		if not from.Parent or activeTrade[from] or activeTrade[player] then
			api.notify(player, "That trade isn't available any more.")
			return
		end
		local session = { a = from, b = player, offers = { [from] = emptyOffer(), [player] = emptyOffer() }, ready = {} }
		activeTrade[from] = session
		activeTrade[player] = session
		sendUpdate(session)
	end)

	remotes.TradeSetOffer.OnServerEvent:Connect(function(player, items, coins)
		local session = activeTrade[player]
		local data = api.getData(player)
		if not session or not data then
			return
		end
		session.offers[player] = cleanOffer(data, items, coins)
		session.ready = {} -- the deal changed, so both must accept again
		sendUpdate(session)
	end)

	remotes.TradeAccept.OnServerEvent:Connect(function(player)
		local session = activeTrade[player]
		if not session then
			return
		end
		session.ready[player] = true
		local a, b = session.a, session.b
		if not (session.ready[a] and session.ready[b]) then
			sendUpdate(session)
			return
		end

		local dataA, dataB = api.getData(a), api.getData(b)
		local offerA, offerB = session.offers[a], session.offers[b]
		if not dataA or not dataB or not stillHas(dataA, offerA) or not stillHas(dataB, offerB) then
			endTrade(session, "Trade cancelled: someone no longer has what they offered.", Color3.fromRGB(255, 140, 100))
			return
		end

		local function move(fromData, toData, offer)
			for oreId, count in pairs(offer.items) do
				fromData.inventory[oreId] -= count
				if fromData.inventory[oreId] <= 0 then
					fromData.inventory[oreId] = nil
				end
				toData.inventory[oreId] = (toData.inventory[oreId] or 0) + count
			end
			fromData.coins -= offer.coins
			toData.coins += offer.coins
		end
		move(dataA, dataB, offerA)
		move(dataB, dataA, offerB)

		for _, player2 in ipairs({ a, b }) do
			api.syncHotbar(player2)
			api.pushState(player2)
		end
		endTrade(session, "🤝 Trade complete!", Color3.fromRGB(120, 230, 150))
	end)

	remotes.TradeCancel.OnServerEvent:Connect(function(player)
		local session = activeTrade[player]
		if session then
			endTrade(session, ("Trade cancelled by %s."):format(player.Name))
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		invites[player] = nil
		local session = activeTrade[player]
		if session then
			endTrade(session, ("Trade cancelled: %s left."):format(player.Name))
		end
	end)
end

-- Used by the shop and selling: you can't sell or rebirth in the middle of a trade.
function Trading.IsTrading(player)
	return activeTrade[player] ~= nil
end

return Trading
