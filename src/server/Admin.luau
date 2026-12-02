-- Admin
-- =====
-- Two things the owner needs that must be remembered forever:
--   • the BAN LIST (banned players are kicked as soon as they join)
--   • FEEDBACK that players send from the 💬 Feedback button
-- Both are saved in DataStores, so they work across every server.
-- If DataStores aren't available, bans last until the server closes and
-- feedback is kept for this server only.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Admin = {}

local banStore, feedbackStore
pcall(function()
	banStore = DataStoreService:GetDataStore("GemBurrow_Bans_v1")
	feedbackStore = DataStoreService:GetDataStore("GemBurrow_Feedback_v1")
end)

local bannedHere = {} -- this server's copy, in case DataStores are down
local testBans = {} -- Studio test players (Player1, Player2...), by lower-case name
local feedbackHere = {}
local lastFeedback = {}

local MAX_FEEDBACK_KEPT = 200

-- BANS --------------------------------------------------------------------
function Admin.IsBanned(userId)
	if bannedHere[userId] then
		return true
	end
	if banStore and userId > 0 then
		local ok, value = pcall(function()
			return banStore:GetAsync("ban_" .. userId)
		end)
		if ok and value then
			bannedHere[userId] = true
			return true
		end
	end
	return false
end

-- Studio test players have negative ids. Their bans are only remembered until
-- the test ends, so a test ban never sticks around.
function Admin.Ban(userId, name, byName)
	bannedHere[userId] = true
	if userId < 0 then
		testBans[string.lower(name)] = userId
		return
	end
	if banStore then
		pcall(function()
			banStore:SetAsync("ban_" .. userId, { name = name, by = byName, at = os.time() })
		end)
	end
end

-- If this name belongs to a banned Studio test player, returns their id.
function Admin.FindTestBan(name)
	return testBans[string.lower(name)]
end

function Admin.Unban(userId)
	bannedHere[userId] = nil
	for name, id in pairs(testBans) do
		if id == userId then
			testBans[name] = nil
		end
	end
	if banStore and userId > 0 then
		local ok = pcall(function()
			banStore:RemoveAsync("ban_" .. userId)
		end)
		return ok
	end
	return true
end

-- FEEDBACK ------------------------------------------------------------------
function Admin.AddFeedback(player, text)
	if typeof(text) ~= "string" then
		return false, "Type something first."
	end
	text = text:gsub("^%s+", ""):gsub("%s+$", "")
	if #text < 3 then
		return false, "Type a little more first."
	end
	text = string.sub(text, 1, Config.FEEDBACK_MAX_LENGTH)
	local now = os.clock()
	if lastFeedback[player] and now - lastFeedback[player] < Config.FEEDBACK_COOLDOWN_SECONDS then
		return false, "Thanks! Please wait a minute before sending more."
	end

	-- Roblox requires text that other people will read to be filtered first.
	local ok, filtered = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return false, "Couldn't send that right now. Try again in a moment."
	end

	lastFeedback[player] = now
	local entry = { name = player.Name, userId = player.UserId, text = filtered, at = os.time() }
	table.insert(feedbackHere, 1, entry)
	if feedbackStore then
		pcall(function()
			feedbackStore:UpdateAsync("all", function(list)
				list = list or {}
				table.insert(list, 1, entry)
				while #list > MAX_FEEDBACK_KEPT do
					table.remove(list)
				end
				return list
			end)
		end)
	end
	return true, "💬 Thank you! Your feedback was sent."
end

function Admin.GetFeedback()
	if feedbackStore then
		local ok, list = pcall(function()
			return feedbackStore:GetAsync("all")
		end)
		if ok and type(list) == "table" then
			return list
		end
	end
	return feedbackHere
end

return Admin
