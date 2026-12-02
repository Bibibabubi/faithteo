-- OwnerMenu
-- =========
-- The admin panel for the game's owner (set in Config.OWNER_NAMES).
-- A "👑 Owner Menu" button sits on the left side of the screen. Press it to:
--   • pick any ore and GIVE it to yourself, PLACE blocks of it to mine,
--     or preview its cutscene
--   • set your coins to any number
--   • max out every upgrade, empty your bag, reset the mine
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

	local openButton = button(gui, "👑 Owner Menu", Color3.fromRGB(150, 60, 220), {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(150, 50),
	})

	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 172, 0.5, 0),
		Size = UDim2.fromOffset(390, 450),
		BackgroundColor3 = Color3.fromRGB(30, 22, 45),
		Visible = false,
	}, gui)
	round(panel, 16)
	make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(180, 110, 255) }, panel)
	label(panel, { Text = "👑 Owner Menu", Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 34),
		TextColor3 = Color3.fromRGB(230, 190, 255) })

	-- Ore picker
	local selectedLabel = label(panel, { Text = "Pick an ore:", Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 22),
		TextColor3 = Color3.fromRGB(200, 200, 215) })
	local list = make("ScrollingFrame", {
		Position = UDim2.fromOffset(14, 72),
		Size = UDim2.new(1, -28, 0, 150),
		BackgroundColor3 = Color3.fromRGB(20, 15, 30),
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
	}, panel)
	round(list, 8)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(112, 30), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }, list)

	local selectedOre = nil
	local oreButtons = {}
	for i = #Config.Ores, 1, -1 do -- rarest first
		local ore = Config.Ores[i]
		local rarityColor = Config.RarityById[ore.rarity].color
		local b = button(list, ore.name, Color3.fromRGB(55, 45, 75), {
			LayoutOrder = #Config.Ores - i,
			TextColor3 = rarityColor,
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

	local function box(placeholder, text, position, size)
		local textBox = make("TextBox", {
			PlaceholderText = placeholder,
			Text = text,
			Position = position,
			Size = size,
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextColor3 = Color3.new(1, 1, 1),
			PlaceholderColor3 = Color3.fromRGB(150, 150, 165),
			BackgroundColor3 = Color3.fromRGB(20, 15, 30),
			ClearTextOnFocus = false,
		}, panel)
		round(textBox, 8)
		return textBox
	end

	local function run(action, ...)
		local ok, message = OwnerAction:InvokeServer(action, ...)
		ui.showToast(message or "", if ok then Color3.fromRGB(200, 150, 255) else Color3.fromRGB(255, 140, 100))
	end

	-- Amount + ore actions
	label(panel, { Text = "Amount:", Position = UDim2.fromOffset(14, 232), Size = UDim2.fromOffset(80, 30),
		TextColor3 = Color3.fromRGB(200, 200, 215) })
	local amountBox = box("10", "10", UDim2.fromOffset(96, 232), UDim2.fromOffset(110, 30))

	local purple = Color3.fromRGB(130, 70, 210)
	local rowY = 270
	local give = button(panel, "Give to bag", purple, { Position = UDim2.fromOffset(14, rowY), Size = UDim2.fromOffset(116, 38) })
	local place = button(panel, "Place blocks", purple, { Position = UDim2.fromOffset(137, rowY), Size = UDim2.fromOffset(116, 38) })
	local preview = button(panel, "Cutscene", purple, { Position = UDim2.fromOffset(260, rowY), Size = UDim2.fromOffset(116, 38) })
	give.Activated:Connect(function()
		run("give", selectedOre, amountBox.Text)
	end)
	place.Activated:Connect(function()
		run("place", selectedOre, amountBox.Text)
	end)
	preview.Activated:Connect(function()
		panel.Visible = false
		run("cutscene", selectedOre)
	end)

	-- Coins
	local coinsBox = box("coins", "1000000", UDim2.fromOffset(14, 318), UDim2.fromOffset(200, 34))
	local setCoins = button(panel, "💰 Set coins", Color3.fromRGB(220, 160, 30), { Position = UDim2.fromOffset(222, 318), Size = UDim2.fromOffset(154, 34) })
	setCoins.Activated:Connect(function()
		run("setCoins", coinsBox.Text)
	end)

	-- Other powers
	local grey = Color3.fromRGB(80, 70, 100)
	local actions = {
		{ "🏆 Max upgrades", "maxUpgrades" },
		{ "🗑️ Empty bag", "clearBag" },
		{ "⛏️ Reset mine", "resetMine" },
		{ "⬆️ To surface", "surface" },
	}
	for i, info in ipairs(actions) do
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		local b = button(panel, info[1], grey, {
			Position = UDim2.fromOffset(14 + col * 185, 362 + row * 42),
			Size = UDim2.fromOffset(177, 36),
		})
		b.Activated:Connect(function()
			run(info[2])
		end)
	end

	openButton.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
end

return OwnerMenu
