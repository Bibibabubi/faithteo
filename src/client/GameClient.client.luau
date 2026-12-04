-- GameClient
-- ==========
-- Runs on each player's own device. It draws the screen (coins, backpack,
-- shop) and turns clicks/taps into "please mine this block" requests to the
-- server. It never decides anything important itself; it just asks.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cutscene = require(script.Parent:WaitForChild("Cutscene"))
local OwnerMenu = require(script.Parent:WaitForChild("OwnerMenu"))
local Social = require(script.Parent:WaitForChild("Social"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local ShopUI = require(script.Parent:WaitForChild("ShopUI"))
local TrainingUI = require(script.Parent:WaitForChild("TrainingUI"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MineBlock = Remotes:WaitForChild("MineBlock")
local Notify = Remotes:WaitForChild("Notify")
local StateUpdate = Remotes:WaitForChild("StateUpdate")
local RequestState = Remotes:WaitForChild("RequestState")
local GoToSurface = Remotes:WaitForChild("GoToSurface")
local BlockBroken = Remotes:WaitForChild("BlockBroken")
local RareFind = Remotes:WaitForChild("RareFind")
local Buy = Remotes:WaitForChild("Buy")
local Announce = Remotes:WaitForChild("Announce")
local AchievementUnlocked = Remotes:WaitForChild("AchievementUnlocked")
local EquipTitle = Remotes:WaitForChild("EquipTitle")
local EventState = Remotes:WaitForChild("EventState")
local GoTo = Remotes:WaitForChild("GoTo")
local UseTNT = Remotes:WaitForChild("UseTNT")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

-- What the server last told us about ourselves.
local state = {
	coins = 0,
	pickaxe = 1,
	backpack = 1,
	strength = 0,
	trainingTier = 0,
	tnt = {},
	tntStock = {},
	tntRestockAt = 0,
	tradesOn = true,
	inventory = {},
	used = 0,
	capacity = Config.Backpacks[1].capacity,
	bestDepth = 0,
	totalMined = 0,
	totalEarned = 0,
	harvests = 0,
	mutations = 0,
	mined = {},
	achievements = {},
	title = "",
	rarest = "",
	robuxPickaxe = false,
}

-- 1234567 -> "1.2M" (K thousands, M millions, B billions, T trillions...)
local formatNumber = Config.Short

-- UI HELPERS --------------------------------------------------------------
local FONT = Enum.Font.FredokaOne
local PANEL_COLOR = Color3.fromRGB(30, 30, 45)

local function make(className, props, parent)
	local inst = Instance.new(className)
	for prop, value in pairs(props) do
		(inst :: any)[prop] = value
	end
	inst.Parent = parent
	return inst
end

local function round(parent, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius or 12) }, parent)
end

local function label(parent, props)
	local base = {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return make("TextLabel", base, parent)
end

local function button(parent, text, color, props)
	local base = {
		Text = text,
		Font = FONT,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = color,
		AutoButtonColor = true,
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	local btn = make("TextButton", base, parent)
	round(btn, 10)
	make("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btn)
	-- A shiny top-to-bottom shade, a little grow when you point at it, and a squish when pressed
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 200)) }, btn)
	local scale = make("UIScale", {}, btn)
	btn.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	btn.Activated:Connect(function()
		scale.Scale = 0.9
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	return btn
end

-- SCREEN ------------------------------------------------------------------
local gui = make("ScreenGui", { Name = "GameUI", ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))

-- Stats panel (top-left)
local panel = make("Frame", {
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.fromOffset(240, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = PANEL_COLOR,
	BackgroundTransparency = 0.2,
}, gui)
round(panel)
make("UIPadding", {
	PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
	PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, panel)


local bagLabel = label(panel, { Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 2 })
local pickLabel = label(panel, { Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 3 })

local itemsLabel = label(panel, {
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	LayoutOrder = 5,
	TextScaled = false,
	TextSize = 15,
	TextWrapped = true,
	TextColor3 = Color3.fromRGB(200, 200, 215),
	Font = Enum.Font.GothamMedium,
})

-- Buttons (right side, middle; away from the mobile jump button)
local buttonColumn = make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0),
	Size = UDim2.fromOffset(130, 304),
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, buttonColumn)

local robuxButton = button(buttonColumn, "💎 Robux Shop", Color3.fromRGB(0, 170, 110), { Size = UDim2.fromOffset(130, 44), LayoutOrder = 1 })
local statsButton = button(buttonColumn, "📊 Stats", Color3.fromRGB(150, 90, 230), { Size = UDim2.fromOffset(130, 44), LayoutOrder = 2 })
local surfaceButton = button(buttonColumn, "⬆️ Surface", Color3.fromRGB(70, 140, 240), { Size = UDim2.fromOffset(130, 44), LayoutOrder = 5 })

-- Money (bottom-left, raised above the phone joystick), with your strength just above it
local moneyPanel = make("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -150),
	Size = UDim2.fromOffset(230, 86),
	BackgroundColor3 = PANEL_COLOR,
	BackgroundTransparency = 0.2,
}, gui)
round(moneyPanel)
local strengthLabel = label(moneyPanel, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 30),
	TextColor3 = Color3.fromRGB(255, 160, 90) })
local coinsLabel = label(moneyPanel, { Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 0, 38),
	TextColor3 = Color3.fromRGB(255, 215, 70) })

-- Top of the screen: Sell / Shop / Plot buttons in the middle, depth on the right
local topBar = make("ScreenGui", { Name = "TopBarUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2 },
	player:WaitForChild("PlayerGui"))
local topButtons = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.fromOffset(390, 44),
	BackgroundTransparency = 1,
}, topBar)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, topButtons)
local sellButton = button(topButtons, "💰 Sell", Color3.fromRGB(60, 190, 100), { Size = UDim2.fromOffset(120, 44), LayoutOrder = 1 })
local shopButton = button(topButtons, "🛒 Shop", Color3.fromRGB(245, 170, 40), { Size = UDim2.fromOffset(120, 44), LayoutOrder = 2 })
local plotButton = button(topButtons, "🏠 Plot", Color3.fromRGB(230, 90, 60), { Size = UDim2.fromOffset(120, 44), LayoutOrder = 3 })
local depthLabel = label(topBar, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 10),
	Size = UDim2.fromOffset(260, 34),
	Text = "⬇️ Depth 0",
	TextXAlignment = Enum.TextXAlignment.Right,
	TextStrokeTransparency = 0.3,
	TextColor3 = Color3.fromRGB(150, 210, 255),
})

-- Pop-up messages (top-centre)
local toast = label(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 20),
	Size = UDim2.fromOffset(500, 44),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 0.2,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.new(0, 0, 0),
})

-- Owner events (Mutation Event, Luck) with a countdown, under the banner
local eventLabel = label(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 114),
	Size = UDim2.fromOffset(560, 26),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 0.2,
	TextColor3 = Color3.fromRGB(255, 220, 120),
	Visible = false,
	ZIndex = 5,
})

-- Big banner for achievements and amazing finds (just under the messages)
local banner = label(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.fromOffset(640, 40),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 1,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.new(0, 0, 0),
	ZIndex = 5,
})

-- Shop window (centre, hidden until opened): TNT, pickaxes, bags and the
-- Robux shop. It lives in ShopUI.
local shopUI = ShopUI.Create(gui, {
	make = make,
	button = button,
	label = label,
	round = round,
	formatNumber = formatNumber,
	panelColor = PANEL_COLOR,
})
local shop = shopUI.window

-- Stats & achievements window (centre, hidden until opened)
local statsWindow = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(680, 430),
	BackgroundColor3 = PANEL_COLOR,
	Visible = false,
}, gui)
round(statsWindow, 16)
label(statsWindow, { Text = "📊 Stats & Achievements", Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -80, 0, 36) })
local statsClose = button(statsWindow, "X", Color3.fromRGB(220, 60, 60), {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(40, 40),
})
local totalsLabel = label(statsWindow, {
	Position = UDim2.fromOffset(16, 56),
	Size = UDim2.fromOffset(250, 110),
	TextScaled = false,
	TextSize = 15,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.GothamMedium,
	TextColor3 = Color3.fromRGB(220, 220, 235),
})
label(statsWindow, { Text = "Everything you've mined", Position = UDim2.fromOffset(16, 170), Size = UDim2.fromOffset(250, 22),
	TextColor3 = Color3.fromRGB(180, 180, 200) })
local minedList = make("ScrollingFrame", {
	Position = UDim2.fromOffset(16, 196),
	Size = UDim2.fromOffset(250, 220),
	BackgroundColor3 = Color3.fromRGB(22, 22, 34),
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, statsWindow)
round(minedList, 8)
make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, minedList)
make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, minedList)

label(statsWindow, { Text = "🏆 Achievements", Position = UDim2.fromOffset(282, 56), Size = UDim2.fromOffset(200, 26),
	TextColor3 = Color3.fromRGB(255, 215, 90) })
local removeTitleButton = button(statsWindow, "Take off title", Color3.fromRGB(110, 110, 125), {
	Position = UDim2.fromOffset(536, 56),
	Size = UDim2.fromOffset(128, 26),
})
local achievementList = make("ScrollingFrame", {
	Position = UDim2.fromOffset(282, 88),
	Size = UDim2.fromOffset(382, 328),
	BackgroundColor3 = Color3.fromRGB(22, 22, 34),
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, statsWindow)
round(achievementList, 8)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, achievementList)
make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10) }, achievementList)

-- UPDATING THE SCREEN -------------------------------------------------------
local toastId = 0
local function showToast(text, color)
	toastId += 1
	local myId = toastId
	toast.Text = text
	toast.TextColor3 = color or Color3.new(1, 1, 1)
	toast.TextTransparency = 0
	toast.TextStrokeTransparency = 0.2
	task.delay(2.5, function()
		if toastId == myId then
			TweenService:Create(toast, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local bannerId = 0
local function showBanner(text, color)
	bannerId += 1
	local myId = bannerId
	banner.Text = text
	banner.TextColor3 = color or Color3.new(1, 1, 1)
	banner.TextTransparency = 0
	banner.TextStrokeTransparency = 0.1
	task.delay(5, function()
		if bannerId == myId then
			TweenService:Create(banner, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local function refreshShop()
	shopUI.Refresh(state)
end

-- What each achievement asks you to do, in words
local STAT_WORDS = {
	totalMined = "Mine %s blocks",
	bestDepth = "Reach depth %s",
	totalEarned = "Earn %s coins from selling",
	harvests = "Harvest %s times on the farm",
	strength = "Reach %s strength",
	mutations = "Find %s mutated ores",
}
local function describe(achievement)
	local goal = formatNumber(achievement.goal)
	if achievement.kind == "ore" then
		return ("Mine %s %s"):format(goal, Config.OreById[achievement.ore].name)
	elseif achievement.kind == "rarity" then
		return ("Find %s %s ore"):format(goal, achievement.rarity)
	end
	return (STAT_WORDS[achievement.stat] or "%s"):format(goal)
end

local function progressOf(achievement)
	if achievement.kind == "ore" then
		return state.mined[achievement.ore] or 0
	elseif achievement.kind == "rarity" then
		local n = 0
		for oreId, count in pairs(state.mined) do
			local ore = Config.OreById[oreId]
			if ore and ore.rarity == achievement.rarity then
				n += count
			end
		end
		return n
	end
	return state[achievement.stat] or 0
end

local function refreshStats()
	if not statsWindow.Visible then
		return
	end
	local rarest = Config.OreById[state.rarest]
	totalsLabel.Text = table.concat({
		("Blocks mined: %s"):format(formatNumber(state.totalMined)),
		("Coins earned: %s"):format(formatNumber(state.totalEarned)),
		("Deepest dig: %d"):format(state.bestDepth),
		("Rarest find: %s"):format(if rarest then rarest.name .. " (" .. rarest.rarity .. ")" else "nothing yet"),
		("Farm harvests: %d"):format(state.harvests),
		("Strength: %s (digs x%.1f)"):format(formatNumber(state.strength), Config.DigMultiplier(state.strength)),
		("Power Training: %dx"):format(Config.TrainingMultiplier(state.trainingTier)),
		("Mutated finds: %s"):format(formatNumber(state.mutations or 0)),
		("Title: %s"):format(if state.title ~= "" then state.title else "none"),
	}, "\n")
	removeTitleButton.Visible = state.title ~= ""

	for _, child in ipairs(minedList:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local any = false
	for i = #Config.Ores, 1, -1 do
		local ore = Config.Ores[i]
		local count = state.mined[ore.id]
		if count and count > 0 then
			any = true
			label(minedList, {
				Text = ("%s  ×%s"):format(ore.name, formatNumber(count)),
				Size = UDim2.new(1, 0, 0, 22),
				LayoutOrder = #Config.Ores - i,
				TextColor3 = Config.RarityById[ore.rarity].color,
				Font = Enum.Font.GothamBold,
			})
		end
	end
	if not any then
		label(minedList, { Text = "Nothing yet. Go dig!", Size = UDim2.new(1, 0, 0, 22), TextColor3 = Color3.fromRGB(180, 180, 200) })
	end

	for _, child in ipairs(achievementList:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for i, achievement in ipairs(Config.Achievements) do
		local done = state.achievements[achievement.id] == true
		local card = make("Frame", {
			Size = UDim2.new(1, 0, 0, 62),
			LayoutOrder = (if done then 0 else 1000) + i,
			BackgroundColor3 = if done then Color3.fromRGB(50, 70, 50) else Color3.fromRGB(45, 45, 62),
		}, achievementList)
		round(card, 8)
		label(card, {
			Text = (if done then "✅ " else "") .. achievement.name,
			Position = UDim2.fromOffset(8, 4),
			Size = UDim2.new(1, -110, 0, 22),
			TextColor3 = if done then Color3.fromRGB(170, 255, 160) else Color3.new(1, 1, 1),
		})
		local progress = math.min(progressOf(achievement), achievement.goal)
		local reward = ("+%s 💰"):format(formatNumber(achievement.reward))
		if achievement.title then
			reward ..= ("  •  title: %s"):format(achievement.title)
		end
		label(card, {
			Text = ("%s  (%s / %s)\n%s"):format(describe(achievement), formatNumber(progress), formatNumber(achievement.goal), reward),
			Position = UDim2.fromOffset(8, 26),
			Size = UDim2.new(1, -110, 0, 32),
			TextScaled = false,
			TextSize = 12,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Font = Enum.Font.GothamMedium,
			TextColor3 = Color3.fromRGB(200, 200, 215),
		})
		if done and achievement.title then
			local wearing = state.title == achievement.title
			local wear = button(card, if wearing then "Wearing" else "Wear title",
				if wearing then Color3.fromRGB(110, 110, 125) else Color3.fromRGB(60, 160, 230), {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.fromOffset(92, 32),
			})
			wear.Activated:Connect(function()
				EquipTitle:FireServer(achievement.id)
			end)
		end
	end
end

-- Coins count up smoothly, and a "+123" floats up when you earn some
local shownCoins = nil
local coinTween = nil
local coinValue = Instance.new("NumberValue")
coinValue.Changed:Connect(function(value)
	coinsLabel.Text = "💰 " .. formatNumber(value)
end)
local function animateCoins(target)
	if shownCoins == nil then
		shownCoins = target
		coinValue.Value = target
		coinsLabel.Text = "💰 " .. formatNumber(target)
		return
	end
	if target == shownCoins then
		return
	end
	local gained = target - shownCoins
	shownCoins = target
	if coinTween then
		coinTween:Cancel()
	end
	coinTween = TweenService:Create(coinValue, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Value = target })
	coinTween:Play()
	if gained > 0 then
		local plus = label(gui, {
			Text = "+" .. formatNumber(gained),
			Position = UDim2.new(0, 252, 1, -198),
			Size = UDim2.fromOffset(200, 28),
			TextColor3 = Color3.fromRGB(255, 220, 90),
			TextStrokeTransparency = 0.2,
		})
		TweenService:Create(plus, TweenInfo.new(1.2), { Position = UDim2.new(0, 252, 1, -238), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		Debris:AddItem(plus, 1.3)
	end
end

local function refreshStrength()
	strengthLabel.Text = ("💪 %s  (digs x%.1f)"):format(formatNumber(state.strength or 0), Config.DigMultiplier(state.strength))
end

local function refreshPanel()
	animateCoins(state.coins)
	refreshStrength()
	bagLabel.Text = ("🎒 %d / %d"):format(state.used, state.capacity)
	bagLabel.TextColor3 = if state.used >= state.capacity then Color3.fromRGB(255, 120, 90) else Color3.new(1, 1, 1)
	pickLabel.Text = "⛏️ " .. Config.PickaxeFor(state).name

	-- List what's in the backpack, most valuable first.
	local parts = {}
	for i = #Config.Ores, 1, -1 do
		local ore = Config.Ores[i]
		local count = state.inventory[ore.id]
		if count and count > 0 then
			table.insert(parts, ("%s ×%d"):format(ore.name, count))
		end
	end
	itemsLabel.Text = if #parts > 0 then table.concat(parts, "  •  ") else "Backpack is empty"
	refreshShop()
	refreshStats()
end

local socialRefresh = nil -- set up further down, once the Players window exists
StateUpdate.OnClientEvent:Connect(function(newState)
	state = newState
	refreshPanel()
	if socialRefresh then
		socialRefresh()
	end
end)

Notify.OnClientEvent:Connect(showToast)

AchievementUnlocked.OnClientEvent:Connect(function(achievementId)
	local achievement = Config.AchievementById[achievementId]
	if not achievement then
		return
	end
	local text = ("🏆 %s!  +%s coins"):format(achievement.name, formatNumber(achievement.reward))
	if achievement.title then
		text ..= ("  •  New title: %s"):format(achievement.title)
	end
	showBanner(text, Color3.fromRGB(255, 215, 90))
end)

-- Someone in the server found something incredibly rare
Announce.OnClientEvent:Connect(function(finderName, oreId)
	local ore = Config.OreById[oreId]
	if not ore or finderName == player.Name then
		return -- the finder gets the full cutscene instead
	end
	showBanner(("🌟 %s found a %s (%s)!"):format(finderName, ore.name, ore.rarity), Config.RarityById[ore.rarity].color)
end)

-- BUTTONS -----------------------------------------------------------------
shopButton.Activated:Connect(function()
	shop.Visible = not shop.Visible
	statsWindow.Visible = false
end)
sellButton.Activated:Connect(function()
	GoTo:FireServer("sell")
end)
plotButton.Activated:Connect(function()
	GoTo:FireServer("plot")
end)
robuxButton.Activated:Connect(function()
	shop.Visible = true
	shopUI.ShowTab("robux")
	statsWindow.Visible = false
end)
statsButton.Activated:Connect(function()
	statsWindow.Visible = not statsWindow.Visible
	shop.Visible = false
	refreshStats()
end)
statsClose.Activated:Connect(function()
	statsWindow.Visible = false
end)
removeTitleButton.Activated:Connect(function()
	EquipTitle:FireServer(nil)
end)

surfaceButton.Activated:Connect(function()
	GoToSurface:FireServer()
end)



local ui = { make = make, button = button, label = label, round = round, showToast = showToast, formatNumber = formatNumber }

-- Players window, trading, feedback and chat messages
socialRefresh = Social.Init(gui, ui, buttonColumn, function()
	return state
end)

-- The Owner Menu (only shows up for the game's owner)
OwnerMenu.Init(gui, ui)

-- Clouds, butterflies, the headlamp and the mine zones
Effects.Init({ showBanner = showBanner })

-- The LIFT button at your plot's training equipment
TrainingUI.Init(gui, {
	make = make,
	round = round,
	button = button,
	label = label,
	getState = function()
		return state
	end,
	onStrength = function(strength)
		state.strength = strength
		refreshStrength()
	end,
	toast = showToast,
})

-- Every window gets a soft shine, and pops open with a little bounce
local function decorate(frame)
	if not frame:IsA("Frame") or frame:FindFirstChild("WindowShine") then
		return
	end
	make("UIGradient", { Name = "WindowShine", Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 195)) }, frame)
	if not frame.Visible then
		local scale = make("UIScale", {}, frame)
		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if frame.Visible then
				scale.Scale = 0.85
				TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end)
	end
end
for _, child in ipairs(gui:GetChildren()) do
	decorate(child)
end

-- MINING ------------------------------------------------------------------
-- A white outline shows which block you're about to hit.
local outline = make("SelectionBox", {
	LineThickness = 0.06,
	Color3 = Color3.new(1, 1, 1),
	SurfaceTransparency = 1,
}, workspace)

local function getRoot()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function getTargetBlock()
	local target = mouse.Target
	if target and target:GetAttribute("OreId") == nil and target.Parent and target.Parent:IsA("BasePart") then
		target = target.Parent -- pointed at a gem poking out: mine the block it's in
	end
	if not target or target:GetAttribute("OreId") == nil then
		return nil
	end
	local root = getRoot()
	if not root or (root.Position - target.Position).Magnitude > Config.MAX_REACH then
		return nil
	end
	return target
end

local function isHoldingPickaxe()
	local character = player.Character
	return character ~= nil and character:FindFirstChild("Pickaxe") ~= nil
end

local holding = false
local miningLoopRunning = false
local hookedTools = setmetatable({}, { __mode = "k" })

-- A quick wind-up, a hard strike, then back to rest.
local function swingAnimation(tool, baseGrip)
	-- Light up the pickaxe's glowing trail for the swing
	local trail = tool:FindFirstChild("SwingTrail", true)
	if trail then
		trail.Enabled = true
		task.delay(0.3, function()
			trail.Enabled = false
		end)
	end
	local windUp = TweenService:Create(tool, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Grip = baseGrip * CFrame.Angles(math.rad(25), 0, 0) })
	local strike = TweenService:Create(tool, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Grip = baseGrip * CFrame.Angles(math.rad(-60), 0, 0) })
	local recover = TweenService:Create(tool, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Grip = baseGrip })
	windUp.Completed:Once(function()
		strike:Play()
	end)
	strike.Completed:Once(function()
		recover:Play()
	end)
	windUp:Play()
end

-- Little crumbs that fly out when a block breaks.
local function crumbBurst(position, color)
	Effects.Dust(position, color)
	for _ = 1, 8 do
		local crumb = Instance.new("Part")
		crumb.Size = Vector3.one * (0.4 + math.random() * 0.6)
		crumb.CFrame = CFrame.new(position + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3)
			* CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		crumb.Color = color
		crumb.Material = Enum.Material.SmoothPlastic
		crumb.CanCollide = false
		crumb.CanQuery = false
		crumb.CanTouch = false
		crumb.Parent = workspace
		crumb.AssemblyLinearVelocity = Vector3.new(math.random(-12, 12), math.random(8, 20), math.random(-12, 12))
		crumb.AssemblyAngularVelocity = Vector3.new(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10))
		TweenService:Create(crumb, TweenInfo.new(0.8), { Transparency = 1, Size = Vector3.one * 0.1 }):Play()
		Debris:AddItem(crumb, 0.85)
	end
end

-- A pop-up over big or mutated finds, e.g. "HUGE GOLDEN RUBY  +1,200"
local function findPopup(position, info)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	anchor.Parent = workspace
	local billboard = make("BillboardGui", {
		Size = UDim2.fromOffset(320, 70),
		StudsOffset = Vector3.new(0, 3, 0),
		AlwaysOnTop = true,
		Adornee = anchor,
	}, anchor)
	local mutation = Config.MutationById[info.mutation or ""]
	local text = label(billboard, {
		Text = string.upper(info.name) .. (if info.bonus and info.bonus > 0 then ("\n+%s bonus coins"):format(formatNumber(info.bonus)) else ""),
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0,
		TextColor3 = if mutation then mutation.color else Color3.fromRGB(255, 230, 140),
	})
	TweenService:Create(billboard, TweenInfo.new(2.2), { StudsOffset = Vector3.new(0, 7, 0) }):Play()
	TweenService:Create(text, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.6),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 2.4)
end

BlockBroken.OnClientEvent:Connect(function(position, color, info)
	crumbBurst(position, color)
	if info then
		findPopup(position, info)
	end
end)

RareFind.OnClientEvent:Connect(function(oreId, position, sizeId, mutationId)
	holding = false -- stop mining while we celebrate
	Cutscene.Play(oreId, position, sizeId, mutationId)
end)

-- Owner events: show a live countdown at the top of the screen
local events = {}
local function formatClock(seconds)
	seconds = math.max(0, math.floor(seconds))
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end
EventState.OnClientEvent:Connect(function(newEvents)
	events = newEvents or {}
end)
task.spawn(function()
	while true do
		local now = workspace:GetServerTimeNow()
		local parts = {}
		if events.mutationEndsAt and events.mutationEndsAt > now then
			table.insert(parts, "🧬 MUTATION EVENT " .. formatClock(events.mutationEndsAt - now))
		end
		if events.luckEndsAt and events.luckEndsAt > now and (events.luck or 1) > 1 then
			table.insert(parts, ("🍀 LUCK x%d "):format(events.luck) .. formatClock(events.luckEndsAt - now))
		end
		for _, boost in ipairs(events.boosts or {}) do
			if boost.endsAt > now then
				table.insert(parts, boost.name .. " " .. formatClock(boost.endsAt - now))
			end
		end
		-- two events per line, so lots of admin abuse still fits
		local lines = {}
		for i = 1, #parts, 2 do
			table.insert(lines, table.concat({ parts[i], parts[i + 1] }, "     "))
		end
		eventLabel.Visible = #parts > 0
		eventLabel.Size = UDim2.fromOffset(560, 26 * math.max(1, #lines))
		eventLabel.Text = table.concat(lines, "\n")
		task.wait(0.5)
	end
end)

-- Keep mining for as long as the mouse button / finger is held down.
local function startMining(tool, baseGrip)
	if miningLoopRunning then
		return
	end
	miningLoopRunning = true
	task.spawn(function()
		while holding and tool.Parent == player.Character and not Cutscene.IsPlaying() do
			local block = getTargetBlock()
			if block then
				MineBlock:FireServer(block)
				Effects.HitSparks(mouse.Hit.Position, Config.PickaxeFor(state).tipColor)
				swingAnimation(tool, baseGrip)
			end
			task.wait(Config.PickaxeFor(state).cooldown)
		end
		miningLoopRunning = false
	end)
end

local function hookTool(tool)
	-- TNT: click a spot to throw it there
	if tool:IsA("Tool") and tool:GetAttribute("TntId") and not hookedTools[tool] then
		hookedTools[tool] = true
		tool.Activated:Connect(function()
			if not Cutscene.IsPlaying() then
				UseTNT:FireServer(tool:GetAttribute("TntId"), mouse.Hit.Position)
			end
		end)
		return
	end
	if not tool:IsA("Tool") or tool.Name ~= "Pickaxe" or hookedTools[tool] then
		return
	end
	hookedTools[tool] = true
	local baseGrip = tool.Grip
	tool.Activated:Connect(function()
		holding = true
		startMining(tool, baseGrip)
	end)
	tool.Deactivated:Connect(function()
		holding = false
	end)
	tool.Unequipped:Connect(function()
		holding = false
	end)
end

local function onCharacterAdded(character)
	mouse.TargetFilter = character -- don't let our own body block the aim
	holding = false
	local backpack = player:WaitForChild("Backpack")
	for _, child in ipairs(backpack:GetChildren()) do
		hookTool(child)
	end
	backpack.ChildAdded:Connect(hookTool)
	character.ChildAdded:Connect(hookTool)
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	onCharacterAdded(player.Character)
end

-- Every frame: update the outline and depth meter.
RunService.RenderStepped:Connect(function()
	outline.Adornee = if isHoldingPickaxe() then getTargetBlock() else nil

	local root = getRoot()
	if root then
		local depth = math.max(0, math.floor((3 - root.Position.Y) / Config.BLOCK_SIZE + 0.5))
		depthLabel.Text = ("⬇️ Depth %d  (best %d)"):format(depth, state.bestDepth)
	end
end)

refreshPanel()
RequestState:FireServer()
showToast("⛏️ Welcome to " .. Config.GAME_NAME .. "! Equip your pickaxe and dig!", Color3.fromRGB(255, 220, 90))
