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
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local MineBlock = Remotes:WaitForChild("MineBlock")
local Notify = Remotes:WaitForChild("Notify")
local StateUpdate = Remotes:WaitForChild("StateUpdate")
local RequestState = Remotes:WaitForChild("RequestState")
local GoToSurface = Remotes:WaitForChild("GoToSurface")
local BlockBroken = Remotes:WaitForChild("BlockBroken")
local RareFind = Remotes:WaitForChild("RareFind")
local Buy = Remotes:WaitForChild("Buy")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

-- What the server last told us about ourselves.
local state = {
	coins = 0,
	pickaxe = 1,
	backpack = 1,
	inventory = {},
	used = 0,
	capacity = Config.Backpacks[1].capacity,
	bestDepth = 0,
}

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

local coinsLabel = label(panel, { Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1, TextColor3 = Color3.fromRGB(255, 215, 70) })
local bagLabel = label(panel, { Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 2 })
local pickLabel = label(panel, { Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 3 })
local depthLabel = label(panel, { Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 4 })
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
	Size = UDim2.fromOffset(130, 110),
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", { Padding = UDim.new(0, 10) }, buttonColumn)
local shopButton = button(buttonColumn, "🛒 Shop", Color3.fromRGB(245, 170, 40), { Size = UDim2.fromOffset(130, 50) })
local surfaceButton = button(buttonColumn, "⬆️ Surface", Color3.fromRGB(70, 140, 240), { Size = UDim2.fromOffset(130, 50) })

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

-- Shop window (centre, hidden until opened)
local shop = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(460, 290),
	BackgroundColor3 = PANEL_COLOR,
	Visible = false,
}, gui)
round(shop, 16)
label(shop, {
	Text = "🛒 Shop",
	Position = UDim2.fromOffset(16, 10),
	Size = UDim2.new(1, -80, 0, 40),
})
local closeButton = button(shop, "X", Color3.fromRGB(220, 60, 60), {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(40, 40),
})

local function shopCard(xScale, title)
	local card = make("Frame", {
		Position = UDim2.new(xScale, 12, 0, 62),
		Size = UDim2.new(0.5, -18, 1, -74),
		BackgroundColor3 = Color3.fromRGB(50, 50, 70),
	}, shop)
	round(card)
	label(card, { Text = title, Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 24), TextColor3 = Color3.fromRGB(180, 180, 200) })
	local nameLabel = label(card, { Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 30) })
	local statLabel = label(card, {
		Position = UDim2.fromOffset(10, 74),
		Size = UDim2.new(1, -20, 0, 50),
		TextScaled = false,
		TextSize = 16,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.GothamMedium,
	})
	local buyButton = button(card, "Buy", Color3.fromRGB(60, 190, 100), {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 44),
	})
	return nameLabel, statLabel, buyButton
end

local pickName, pickStats, pickBuy = shopCard(0, "Next pickaxe")
local bagName, bagStats, bagBuy = shopCard(0.5, "Next backpack")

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

local function refreshShop()
	local nextPick = Config.Pickaxes[state.pickaxe + 1]
	if nextPick then
		local current = Config.Pickaxes[state.pickaxe]
		pickName.Text = nextPick.name
		pickStats.Text = ("Power %d → %d\nSwings faster!"):format(current.power, nextPick.power)
		pickBuy.Text = ("Buy: %d 💰"):format(nextPick.price)
		pickBuy.BackgroundColor3 = if state.coins >= nextPick.price then Color3.fromRGB(60, 190, 100) else Color3.fromRGB(110, 110, 125)
	else
		pickName.Text = Config.Pickaxes[state.pickaxe].name
		pickStats.Text = "You have the best pickaxe!"
		pickBuy.Text = "MAXED 🏆"
		pickBuy.BackgroundColor3 = Color3.fromRGB(110, 110, 125)
	end

	local nextBag = Config.Backpacks[state.backpack + 1]
	if nextBag then
		bagName.Text = nextBag.name
		bagStats.Text = ("Carry %d → %d blocks"):format(state.capacity, nextBag.capacity)
		bagBuy.Text = ("Buy: %d 💰"):format(nextBag.price)
		bagBuy.BackgroundColor3 = if state.coins >= nextBag.price then Color3.fromRGB(60, 190, 100) else Color3.fromRGB(110, 110, 125)
	else
		bagName.Text = Config.Backpacks[state.backpack].name
		bagStats.Text = "You have the biggest bag!"
		bagBuy.Text = "MAXED 🏆"
		bagBuy.BackgroundColor3 = Color3.fromRGB(110, 110, 125)
	end
end

local function refreshPanel()
	coinsLabel.Text = ("💰 %d coins"):format(state.coins)
	bagLabel.Text = ("🎒 %d / %d"):format(state.used, state.capacity)
	bagLabel.TextColor3 = if state.used >= state.capacity then Color3.fromRGB(255, 120, 90) else Color3.new(1, 1, 1)
	pickLabel.Text = "⛏️ " .. Config.Pickaxes[state.pickaxe].name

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
end

StateUpdate.OnClientEvent:Connect(function(newState)
	state = newState
	refreshPanel()
end)

Notify.OnClientEvent:Connect(showToast)

-- BUTTONS -----------------------------------------------------------------
shopButton.Activated:Connect(function()
	shop.Visible = not shop.Visible
end)
closeButton.Activated:Connect(function()
	shop.Visible = false
end)
surfaceButton.Activated:Connect(function()
	GoToSurface:FireServer()
end)

local function tryBuy(kind)
	local ok, message = Buy:InvokeServer(kind)
	showToast(message, if ok then Color3.fromRGB(90, 230, 120) else Color3.fromRGB(255, 140, 100))
end
pickBuy.Activated:Connect(function()
	tryBuy("pickaxe")
end)
bagBuy.Activated:Connect(function()
	tryBuy("backpack")
end)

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

BlockBroken.OnClientEvent:Connect(crumbBurst)

RareFind.OnClientEvent:Connect(function(oreId, position)
	holding = false -- stop mining while we celebrate
	Cutscene.Play(oreId, position)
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
				swingAnimation(tool, baseGrip)
			end
			task.wait(Config.Pickaxes[state.pickaxe].cooldown)
		end
		miningLoopRunning = false
	end)
end

local function hookTool(tool)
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
		depthLabel.Text = ("⬇️ Depth %d   (best %d)"):format(depth, state.bestDepth)
	end
end)

refreshPanel()
RequestState:FireServer()
showToast("⛏️ Welcome to " .. Config.GAME_NAME .. "! Equip your pickaxe and dig!", Color3.fromRGB(255, 220, 90))
