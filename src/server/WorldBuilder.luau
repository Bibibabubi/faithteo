-- WorldBuilder
-- ============
-- Builds the pretty world AROUND the mine: grassy hills, trees, flowers,
-- a pond, a fence, the entrance arch, the market stall, the spawn plaza,
-- the gem farm, the leaderboard boards, a fountain, lanterns, clouds,
-- fireflies and the Training Grounds (20 gym plots, one per player).
-- It also runs the day-night cycle.
-- It also adds soft glow and richer colour to the lighting.
-- (Your sky is left exactly as it is.)
--
-- Everything is made from Roblox's built-in materials, so nothing can
-- go missing or break.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local WorldBuilder = {}

local BS = Config.BLOCK_SIZE
local HALF_X = Config.MINE_WIDTH * BS / 2
local HALF_Z = Config.MINE_LENGTH * BS / 2

local GROUND_SIZE = 200 -- grass stretches this far from the middle
local ENTRANCE_HALF = 14 -- half the width of the gap in the fence
local SPAWN_POS = Vector3.new(0, 0, HALF_Z + 26)
local SELL_POS = Vector3.new(-26, 0, HALF_Z + 26)
local POND_POS = Vector3.new(85, 0, -80)
local FARM_POS = Vector3.new(52, 0, HALF_Z + 26) -- east of spawn, down a short path
local FARM_SIZE = Vector3.new(36, 0, 30)

-- Same "seed" = the trees and rocks land in the same places every time.
local rng = Random.new(2026)

local WOOD = Color3.fromRGB(120, 82, 50)
local DARK_WOOD = Color3.fromRGB(90, 60, 38)

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for prop, value in pairs(props) do
		(p :: any)[prop] = value
	end
	p.Parent = parent
	return p
end

local function addLight(parent, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

local function addText(surfacePart, face, text, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = surfacePart
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Parent = gui
end

-- LIGHTING ------------------------------------------------------------------
local function setupLighting()
	Lighting.EnvironmentDiffuseScale = 1 -- lets metals and gems reflect the sky
	Lighting.EnvironmentSpecularScale = 1
	Lighting.Ambient = Color3.fromRGB(60, 55, 72) -- so deep tunnels aren't pitch black

	local function effect(className, name, props)
		local e = Lighting:FindFirstChild(name) or Instance.new(className)
		e.Name = name
		for prop, value in pairs(props) do
			(e :: any)[prop] = value
		end
		e.Parent = Lighting
	end
	effect("BloomEffect", "GemBurrowBloom", { Intensity = 0.6, Size = 28, Threshold = 1.4 }) -- glowing gems
	effect("ColorCorrectionEffect", "GemBurrowColour", { Saturation = 0.18, Contrast = 0.06, Brightness = 0.01 })
	effect("SunRaysEffect", "GemBurrowSunRays", { Intensity = 0.05, Spread = 0.7 })
end

-- TERRAIN (real grass with hills and a pond) ---------------------------------
local function buildTerrain()
	local terrain = workspace.Terrain
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(95, 175, 75))
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(225, 205, 150))
	pcall(function()
		(terrain :: any).Decoration = true -- little grass blades (if your Studio allows it)
	end)

	-- Four slabs of grass that leave a square hole for the mine.
	-- Smooth terrain draws a completely full top layer about 2 studs higher
	-- than you'd expect, which buried the sell pad and paths. So the top
	-- layer is only half filled, keeping the grass flat at ground level (0).
	local G = GROUND_SIZE
	local function slab(size, pos)
		terrain:FillBlock(CFrame.new(pos.X, -6, pos.Z), Vector3.new(size.X, 4, size.Z), Enum.Material.Grass)
		terrain:FillBlock(CFrame.new(pos.X, -3, pos.Z), Vector3.new(size.X, 2, size.Z), Enum.Material.Grass)
	end
	slab(Vector3.new(2 * G, 4, G - HALF_Z), Vector3.new(0, -2, (HALF_Z + G) / 2))
	slab(Vector3.new(2 * G, 4, G - HALF_Z), Vector3.new(0, -2, -(HALF_Z + G) / 2))
	slab(Vector3.new(G - HALF_X, 4, 2 * HALF_Z), Vector3.new((HALF_X + G) / 2, -2, 0))
	slab(Vector3.new(G - HALF_X, 4, 2 * HALF_Z), Vector3.new(-(HALF_X + G) / 2, -2, 0))

	-- A ring of rolling hills around the edge.
	for i = 1, 16 do
		local angle = (i / 16) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local dist = rng:NextNumber(165, 190)
		local radius = rng:NextNumber(26, 38)
		terrain:FillBall(Vector3.new(math.cos(angle) * dist, -radius * 0.6, math.sin(angle) * dist), radius, Enum.Material.Grass)
	end

	-- A little pond with a sandy edge.
	terrain:FillCylinder(CFrame.new(POND_POS + Vector3.new(0, -2, 0)), 4, 17, Enum.Material.Sand)
	terrain:FillCylinder(CFrame.new(POND_POS + Vector3.new(0, -4, 0)), 8, 13, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(POND_POS + Vector3.new(0, -10, 0)), 4, 14, Enum.Material.Sand)
	terrain:FillCylinder(CFrame.new(POND_POS + Vector3.new(0, -5, 0)), 6, 13, Enum.Material.Water)
end

-- PLACING DECORATIONS ---------------------------------------------------------
local function isClear(x, z, margin)
	if math.abs(x) < HALF_X + 12 + margin and math.abs(z) < HALF_Z + 12 + margin then
		return false -- the mine and fence
	end
	if x > -45 and x < 20 and z > HALF_Z + 7 and z < HALF_Z + 52 then
		return false -- spawn plaza, market stall and leaderboards
	end
	if math.abs(x - FARM_POS.X) < FARM_SIZE.X / 2 + 6 + margin and math.abs(z - FARM_POS.Z) < FARM_SIZE.Z / 2 + 6 + margin then
		return false -- the gem farm
	end
	if (Vector3.new(x, 0, z) - POND_POS).Magnitude < 22 + margin then
		return false -- the pond
	end
	if x > -100 - margin and x < 100 + margin and z > 76 - margin and z < 190 + margin then
		return false -- the Training Grounds and the path to them
	end
	return true
end

local function randomSpot(minRadius, maxRadius, margin)
	for _ = 1, 40 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(minRadius, maxRadius)
		local x, z = math.cos(angle) * r, math.sin(angle) * r
		if isClear(x, z, margin) then
			return Vector3.new(x, 0, z)
		end
	end
	return nil
end

local function buildTree(parent, pos, blossom)
	local model = Instance.new("Model")
	model.Name = if blossom then "BlossomTree" else "Tree"
	local height = rng:NextNumber(9, 14)
	part(model, {
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, 1.8, 1.8),
		CFrame = CFrame.new(pos + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(105, 70, 45),
		Material = Enum.Material.Wood,
	})
	for _ = 1, 3 do
		local size = rng:NextNumber(7, 10)
		local leafColor = if blossom
			then Color3.fromHSV(rng:NextNumber(0.9, 0.97), rng:NextNumber(0.25, 0.4), 1)
			else Color3.fromHSV(rng:NextNumber(0.24, 0.32), rng:NextNumber(0.55, 0.7), rng:NextNumber(0.5, 0.7))
		part(model, {
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * size,
			Position = pos + Vector3.new(rng:NextNumber(-2.5, 2.5), height + rng:NextNumber(-1, 2.5), rng:NextNumber(-2.5, 2.5)),
			Color = leafColor,
			Material = Enum.Material.LeafyGrass,
			CanCollide = false,
		})
	end
	model.Parent = parent
end

local function buildRock(parent, pos)
	local size = Vector3.new(rng:NextNumber(3, 7), rng:NextNumber(2, 4), rng:NextNumber(3, 6))
	local grey = rng:NextNumber(0.42, 0.6)
	part(parent, {
		Name = "Rock",
		Size = size,
		CFrame = CFrame.new(pos + Vector3.new(0, size.Y * 0.3, 0))
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi), rng:NextNumber(-0.3, 0.3)),
		Color = Color3.new(grey, grey, grey * 1.05),
		Material = Enum.Material.Rock,
	})
end

local FLOWER_COLORS = {
	Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 210, 60), Color3.fromRGB(170, 110, 255),
	Color3.fromRGB(255, 255, 255), Color3.fromRGB(90, 170, 255), Color3.fromRGB(255, 150, 60),
}

local function buildFlower(parent, pos)
	local height = rng:NextNumber(0.9, 1.5)
	part(parent, {
		Name = "Stem",
		Size = Vector3.new(0.2, height, 0.2),
		Position = pos + Vector3.new(0, height / 2, 0),
		Color = Color3.fromRGB(70, 150, 60),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	part(parent, {
		Name = "Petals",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * rng:NextNumber(0.7, 1.1),
		Position = pos + Vector3.new(0, height + 0.2, 0),
		Color = FLOWER_COLORS[rng:NextInteger(1, #FLOWER_COLORS)],
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
end

-- THE MINE'S FENCE AND ENTRANCE ARCH -------------------------------------------
local function fenceSegment(parent, from, to)
	local length = (to - from).Magnitude
	local posts = math.max(1, math.ceil(length / 8.5))
	for i = 0, posts do
		part(parent, {
			Name = "FencePost",
			Size = Vector3.new(0.8, 4.5, 0.8),
			Position = from:Lerp(to, i / posts) + Vector3.new(0, 2.25, 0),
			Color = DARK_WOOD,
			Material = Enum.Material.Wood,
		})
	end
	for _, height in ipairs({ 1.8, 3.6 }) do
		local up = Vector3.new(0, height, 0)
		part(parent, {
			Name = "FenceRail",
			Size = Vector3.new(0.4, 0.5, length),
			CFrame = CFrame.lookAt((from + to) / 2 + up, to + up),
			Color = WOOD,
			Material = Enum.Material.WoodPlanks,
		})
	end
end

local function buildFenceAndArch(parent)
	local edge = HALF_X + 3 -- sits on top of the mine's stone wall
	local zEdge = HALF_Z + 3
	fenceSegment(parent, Vector3.new(-edge, 0, -zEdge), Vector3.new(edge, 0, -zEdge))
	fenceSegment(parent, Vector3.new(edge, 0, -zEdge), Vector3.new(edge, 0, zEdge))
	fenceSegment(parent, Vector3.new(-edge, 0, zEdge), Vector3.new(-edge, 0, -zEdge))
	-- The side facing spawn has a gap: that's the way in.
	fenceSegment(parent, Vector3.new(edge, 0, zEdge), Vector3.new(ENTRANCE_HALF, 0, zEdge))
	fenceSegment(parent, Vector3.new(-ENTRANCE_HALF, 0, zEdge), Vector3.new(-edge, 0, zEdge))

	-- Entrance arch with lanterns and a sign
	for _, x in ipairs({ -ENTRANCE_HALF, ENTRANCE_HALF }) do
		part(parent, {
			Name = "ArchPost",
			Size = Vector3.new(1.6, 13, 1.6),
			Position = Vector3.new(x, 6.5, zEdge),
			Color = DARK_WOOD,
			Material = Enum.Material.Wood,
		})
		local lantern = part(parent, {
			Name = "Lantern",
			Size = Vector3.new(1.1, 1.5, 1.1),
			Position = Vector3.new(x, 10.5, zEdge + 1.35),
			Color = Color3.fromRGB(255, 200, 90),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		addLight(lantern, Color3.fromRGB(255, 190, 110), 22, 1.5)
	end
	part(parent, {
		Name = "ArchBeam",
		Size = Vector3.new(ENTRANCE_HALF * 2 + 4, 1.6, 2),
		Position = Vector3.new(0, 13.4, zEdge),
		Color = DARK_WOOD,
		Material = Enum.Material.Wood,
	})
	for _, x in ipairs({ -7, 7 }) do
		part(parent, {
			Name = "SignChain",
			Size = Vector3.new(0.2, 0.6, 0.2),
			Position = Vector3.new(x, 12.4, zEdge),
			Color = Color3.fromRGB(60, 60, 65),
			Material = Enum.Material.Metal,
		})
	end
	local sign = part(parent, {
		Name = "Sign",
		Size = Vector3.new(18, 3.6, 0.5),
		Position = Vector3.new(0, 10.3, zEdge),
		Color = WOOD,
		Material = Enum.Material.WoodPlanks,
	})
	local title = "⛏ " .. string.upper(Config.GAME_NAME) .. " ⛏"
	addText(sign, Enum.NormalId.Front, title, Color3.fromRGB(255, 220, 120))
	addText(sign, Enum.NormalId.Back, title, Color3.fromRGB(255, 220, 120))
end

-- SPAWN PLAZA AND MARKET STALL -----------------------------------------------
local function buildSpawn(parent)
	part(parent, {
		Name = "Plaza",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 24, 24),
		CFrame = CFrame.new(SPAWN_POS + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(165, 160, 152),
		Material = Enum.Material.Cobblestone,
	})
	-- Stone paths to the mine entrance and to the market stall
	local pathLength = SPAWN_POS.Z - 11 - (HALF_Z + 3)
	part(parent, {
		Name = "PathToMine",
		Size = Vector3.new(8, 0.2, pathLength),
		Position = Vector3.new(0, 0.1, HALF_Z + 3 + pathLength / 2),
		Color = Color3.fromRGB(150, 145, 138),
		Material = Enum.Material.Cobblestone,
	})
	part(parent, {
		Name = "PathToShop",
		Size = Vector3.new(10, 0.2, 5),
		Position = Vector3.new((SELL_POS.X + 6 + SPAWN_POS.X - 11) / 2, 0.1, SPAWN_POS.Z),
		Color = Color3.fromRGB(150, 145, 138),
		Material = Enum.Material.Cobblestone,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SurfaceSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.Position = SPAWN_POS + Vector3.new(0, 0.8, 0)
	spawn.Color = Color3.fromRGB(235, 230, 220)
	spawn.Material = Enum.Material.Marble
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Duration = 0 -- no force field bubble
	spawn.Neutral = true
	spawn.Parent = parent
	return spawn
end

local function buildMarketStall(parent)
	local pad = part(parent, {
		Name = "SellPad",
		Size = Vector3.new(12, 0.6, 12),
		Position = SELL_POS + Vector3.new(0, 0.3, 0),
		Color = Color3.fromRGB(70, 210, 120),
		Material = Enum.Material.Neon,
	})

	for _, corner in ipairs({ Vector3.new(5.6, 0, 5.6), Vector3.new(-5.6, 0, 5.6), Vector3.new(5.6, 0, -5.6), Vector3.new(-5.6, 0, -5.6) }) do
		part(parent, {
			Name = "StallPost",
			Size = Vector3.new(0.8, 9, 0.8),
			Position = SELL_POS + corner + Vector3.new(0, 5.1, 0),
			Color = DARK_WOOD,
			Material = Enum.Material.Wood,
		})
	end

	-- Striped awning
	for i = 0, 5 do
		part(parent, {
			Name = "Awning",
			Size = Vector3.new(2.2, 0.4, 13.5),
			Position = SELL_POS + Vector3.new(-5.5 + i * 2.2, 9.8, 0),
			Color = if i % 2 == 0 then Color3.fromRGB(220, 60, 70) else Color3.fromRGB(250, 240, 225),
			Material = Enum.Material.Fabric,
		})
	end

	-- Counter with gems on display
	part(parent, {
		Name = "Counter",
		Size = Vector3.new(1.6, 3, 10),
		Position = SELL_POS + Vector3.new(-5.2, 2.1, 0),
		Color = WOOD,
		Material = Enum.Material.WoodPlanks,
	})
	local displayGems = { "Gold", "Ruby", "Emerald", "Sapphire", "Diamond" }
	for i, oreId in ipairs(displayGems) do
		local ore = Config.OreById[oreId]
		part(parent, {
			Name = "DisplayGem",
			Size = Vector3.new(0.8, 1.1, 0.8),
			CFrame = CFrame.new(SELL_POS + Vector3.new(-5.2, 4.2, -4 + (i - 1) * 2)) * CFrame.Angles(0, math.rad(45), math.rad(10)),
			Color = ore.color,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(220, 60)
	billboard.StudsOffset = Vector3.new(0, 12, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 150
	billboard.Parent = pad
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "💰 STEP HERE TO SELL"
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = billboard

	return pad
end

-- THE GEM FARM ----------------------------------------------------------------
-- A fenced field east of spawn with plots to plant gems in.
-- (Planting and growing is handled by the Farm script; this just builds it.)
local function buildFarm(parent)
	local farm = Instance.new("Folder")
	farm.Name = "GemFarm"
	farm.Parent = parent

	local west = FARM_POS.X - FARM_SIZE.X / 2
	local east = FARM_POS.X + FARM_SIZE.X / 2
	local north = FARM_POS.Z - FARM_SIZE.Z / 2
	local south = FARM_POS.Z + FARM_SIZE.Z / 2

	-- A short stone path from the plaza to the farm gate
	local pathStart = SPAWN_POS.X + 11
	part(farm, {
		Name = "PathToFarm",
		Size = Vector3.new(west - pathStart, 0.2, 6),
		Position = Vector3.new((pathStart + west) / 2, 0.1, FARM_POS.Z),
		Color = Color3.fromRGB(150, 145, 138),
		Material = Enum.Material.Cobblestone,
	})

	-- Soft farm ground
	part(farm, {
		Name = "FarmGround",
		Size = Vector3.new(FARM_SIZE.X, 0.2, FARM_SIZE.Z),
		Position = FARM_POS + Vector3.new(0, 0.1, 0),
		Color = Color3.fromRGB(120, 160, 70),
		Material = Enum.Material.LeafyGrass,
	})

	-- Fence with a gate gap on the side facing spawn
	local gateHalf = 4
	fenceSegment(farm, Vector3.new(west, 0, north), Vector3.new(east, 0, north))
	fenceSegment(farm, Vector3.new(east, 0, north), Vector3.new(east, 0, south))
	fenceSegment(farm, Vector3.new(east, 0, south), Vector3.new(west, 0, south))
	fenceSegment(farm, Vector3.new(west, 0, south), Vector3.new(west, 0, FARM_POS.Z + gateHalf))
	fenceSegment(farm, Vector3.new(west, 0, FARM_POS.Z - gateHalf), Vector3.new(west, 0, north))

	-- Gate sign
	for _, dz in ipairs({ -gateHalf, gateHalf }) do
		part(farm, {
			Name = "GatePost",
			Size = Vector3.new(1, 8, 1),
			Position = Vector3.new(west, 4, FARM_POS.Z + dz),
			Color = DARK_WOOD,
			Material = Enum.Material.Wood,
		})
	end
	local sign = part(farm, {
		Name = "FarmSign",
		Size = Vector3.new(0.5, 2.4, gateHalf * 2 + 2),
		Position = Vector3.new(west, 8.2, FARM_POS.Z),
		Color = WOOD,
		Material = Enum.Material.WoodPlanks,
	})
	addText(sign, Enum.NormalId.Left, "🌱 GEM FARM", Color3.fromRGB(170, 255, 140))
	addText(sign, Enum.NormalId.Right, "🌱 GEM FARM", Color3.fromRGB(170, 255, 140))

	-- Plots: 4 across, 2 rows
	local plots = {}
	local columns = 4
	local rows = math.ceil(Config.FARM_PLOTS / columns)
	for i = 1, Config.FARM_PLOTS do
		local col = (i - 1) % columns
		local row = math.floor((i - 1) / columns)
		local x = west + 8 + col * ((FARM_SIZE.X - 12) / (columns - 1))
		local z = FARM_POS.Z + (row - (rows - 1) / 2) * 12
		part(farm, {
			Name = "PlotBorder",
			Size = Vector3.new(7, 0.8, 7),
			Position = Vector3.new(x, 0.4, z),
			Color = DARK_WOOD,
			Material = Enum.Material.WoodPlanks,
		})
		local plot = part(farm, {
			Name = "Plot" .. i,
			Size = Vector3.new(6, 1, 6),
			Position = Vector3.new(x, 0.5, z),
			Color = Color3.fromRGB(85, 58, 38),
			Material = Enum.Material.Ground,
		})
		table.insert(plots, plot)
	end
	return plots
end

-- LEADERBOARD BOARDS ----------------------------------------------------------
-- Three big boards behind the spawn plaza. The Leaderboards script fills them in.
local function buildLeaderboards(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Leaderboards"
	folder.Parent = parent
	local boards = {}
	local z = SPAWN_POS.Z + 18
	for i, kind in ipairs({ "Coins", "Depth", "Rarest" }) do
		local x = SPAWN_POS.X + (i - 2) * 15
		for _, dx in ipairs({ -5.5, 5.5 }) do
			part(folder, {
				Name = "BoardPost",
				Size = Vector3.new(0.8, 18, 0.8),
				Position = Vector3.new(x + dx, 9, z + 0.4),
				Color = DARK_WOOD,
				Material = Enum.Material.Wood,
			})
		end
		boards[kind] = part(folder, {
			Name = kind .. "Board",
			Size = Vector3.new(11, 13, 0.4),
			Position = Vector3.new(x, 10.5, z),
			Color = Color3.fromRGB(30, 30, 45),
			Material = Enum.Material.SmoothPlastic,
		})
	end
	return boards
end

-- TRAINING GROUNDS (north of spawn, behind the leaderboards) ---------------------------
-- 20 plots in two rows facing each other across an aisle. Each plot has a
-- Dumbbell, a Bench Press, a Boulder and a Titan Tire, and a sign with its owner.
local TRAIN_PATH_X = 27
local TRAIN_ROW_Z = { 128, 166 }
local TRAIN_AISLE_Z = 147

local function buildEquipment(folder, frame, equipment, plotIndex)
	local main
	local metal, plate = Color3.fromRGB(70, 70, 80), Color3.fromRGB(35, 35, 40)
	if equipment.id == "dumbbell" then
		main = part(folder, { Name = "DumbbellRack", Size = Vector3.new(3, 1, 1.6), CFrame = frame * CFrame.new(0, 0.5, 0),
			Color = metal, Material = Enum.Material.Metal })
		part(folder, { Name = "Bar", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 0.3, 0.3),
			CFrame = frame * CFrame.new(0, 1.35, 0), Color = Color3.fromRGB(190, 190, 200), Material = Enum.Material.Metal })
		for _, dx in ipairs({ -1.05, 1.05 }) do
			part(folder, { Name = "Weight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 1.1, 1.1),
				CFrame = frame * CFrame.new(dx, 1.35, 0), Color = plate, Material = Enum.Material.SmoothPlastic })
		end
	elseif equipment.id == "bench" then
		main = part(folder, { Name = "BenchPad", Size = Vector3.new(1.6, 0.6, 4), CFrame = frame * CFrame.new(0, 1.4, 0),
			Color = Color3.fromRGB(150, 30, 40), Material = Enum.Material.Fabric })
		for _, dz in ipairs({ -1.5, 1.5 }) do
			part(folder, { Name = "Leg", Size = Vector3.new(0.3, 1.1, 0.3), CFrame = frame * CFrame.new(0, 0.55, dz), Color = metal,
				Material = Enum.Material.Metal })
		end
		for _, dx in ipairs({ -2.2, 2.2 }) do
			part(folder, { Name = "Upright", Size = Vector3.new(0.25, 3, 0.25), CFrame = frame * CFrame.new(dx, 1.5, -1.4), Color = metal,
				Material = Enum.Material.Metal })
		end
		part(folder, { Name = "Barbell", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5.6, 0.25, 0.25),
			CFrame = frame * CFrame.new(0, 3, -1.4), Color = Color3.fromRGB(190, 190, 200), Material = Enum.Material.Metal })
		for _, dx in ipairs({ -2.6, 2.6 }) do
			part(folder, { Name = "Plate", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 1.8, 1.8),
				CFrame = frame * CFrame.new(dx, 3, -1.4), Color = plate, Material = Enum.Material.SmoothPlastic })
		end
	elseif equipment.id == "boulder" then
		main = part(folder, { Name = "Boulder", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), CFrame = frame * CFrame.new(0, 2, 0),
			Color = Color3.fromRGB(120, 115, 110), Material = Enum.Material.Slate })
	else
		main = part(folder, { Name = "TitanTire", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.8, 5.2, 5.2),
			CFrame = frame * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(28, 28, 30),
			Material = Enum.Material.SmoothPlastic })
		part(folder, { Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.9, 2.4, 2.4),
			CFrame = frame * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(200, 170, 40),
			Material = Enum.Material.Metal })
	end
	main:SetAttribute("PlotIndex", plotIndex)
	main:SetAttribute("EquipId", equipment.id)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LiftPrompt"
	prompt.ActionText = "Lift 💪"
	prompt.ObjectText = equipment.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = main

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(150, 40)
	tag.StudsOffset = Vector3.new(0, 3.2, 0)
	tag.MaxDistance = 45
	tag.Parent = main
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Text = if equipment.needs > 0 then ("%s\n💪 needs %s"):format(equipment.name, Config.Short(equipment.needs))
		else equipment.name .. "\n💪 anyone"
	text.Parent = tag
	return main
end

local function buildTrainingGrounds(parent)
	local folder = Instance.new("Folder")
	folder.Name = "TrainingGrounds"
	folder.Parent = parent

	-- Path from spawn, and the floor
	local pathStart, pathEnd = SPAWN_POS.Z + 6, TRAIN_ROW_Z[1] - 12
	part(folder, { Name = "PathToTraining", Size = Vector3.new(6, 0.2, pathEnd - pathStart),
		Position = Vector3.new(TRAIN_PATH_X, 0.1, (pathStart + pathEnd) / 2), Color = Color3.fromRGB(150, 145, 138),
		Material = Enum.Material.Cobblestone })
	part(folder, { Name = "GymFloor", Size = Vector3.new(186, 0.2, 64),
		Position = Vector3.new(0, 0.1, TRAIN_AISLE_Z), Color = Color3.fromRGB(95, 95, 105), Material = Enum.Material.Concrete })

	-- Entrance arch
	for _, dx in ipairs({ -4.5, 4.5 }) do
		part(folder, { Name = "ArchPost", Size = Vector3.new(1.2, 12, 1.2), Position = Vector3.new(TRAIN_PATH_X + dx, 6, pathEnd),
			Color = DARK_WOOD, Material = Enum.Material.Wood })
	end
	local archSign = part(folder, { Name = "ArchSign", Size = Vector3.new(12, 3, 0.6), Position = Vector3.new(TRAIN_PATH_X, 11, pathEnd),
		Color = Color3.fromRGB(200, 60, 60), Material = Enum.Material.SmoothPlastic })
	addText(archSign, Enum.NormalId.Front, "💪 TRAINING GROUNDS", Color3.new(1, 1, 1))
	addText(archSign, Enum.NormalId.Back, "💪 TRAINING GROUNDS", Color3.new(1, 1, 1))

	local plots = {}
	for i = 1, Config.TRAINING_PLOTS do
		local row = if i <= Config.TRAINING_PLOTS / 2 then 1 else 2
		local col = (i - 1) % (Config.TRAINING_PLOTS / 2)
		local centre = Vector3.new(-81 + col * 18, 0, TRAIN_ROW_Z[row])
		local towardAisle = if row == 1 then Vector3.zAxis else -Vector3.zAxis
		local frame = CFrame.lookAt(centre, centre + towardAisle) -- the plot's front (-Z) faces the aisle

		local plotFolder = Instance.new("Folder")
		plotFolder.Name = "Plot" .. i
		plotFolder.Parent = folder
		part(plotFolder, { Name = "Mat", Size = Vector3.new(15, 0.3, 18), CFrame = frame * CFrame.new(0, 0.25, 0),
			Color = Color3.fromHSV((i / Config.TRAINING_PLOTS) % 1, 0.45, 0.6), Material = Enum.Material.Fabric })
		part(plotFolder, { Name = "SignPost", Size = Vector3.new(0.6, 8, 0.6), CFrame = frame * CFrame.new(0, 4, 8.6),
			Color = DARK_WOOD, Material = Enum.Material.Wood })
		local board = part(plotFolder, { Name = "Sign", Size = Vector3.new(11, 3.4, 0.4), CFrame = frame * CFrame.new(0, 8.4, 8.4),
			Color = Color3.fromRGB(30, 30, 45), Material = Enum.Material.SmoothPlastic })
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.Parent = board
		local signText = Instance.new("TextLabel")
		signText.Size = UDim2.fromScale(1, 1)
		signText.BackgroundTransparency = 1
		signText.TextScaled = true
		signText.Font = Enum.Font.FredokaOne
		signText.TextColor3 = Color3.fromRGB(255, 220, 120)
		signText.Text = ("Plot %d\nFree"):format(i)
		signText.Parent = gui

		local spots = {
			dumbbell = CFrame.new(-4, 0.4, -2.5),
			bench = CFrame.new(4, 0.4, -2.5),
			boulder = CFrame.new(-4, 0.4, 4.5),
			tire = CFrame.new(4, 0.4, 4.5),
		}
		local equipmentParts = {}
		for _, equipment in ipairs(Config.Training) do
			equipmentParts[equipment.id] = buildEquipment(plotFolder, frame * spots[equipment.id], equipment, i)
		end
		plots[i] = {
			index = i,
			sign = signText,
			spawn = frame * CFrame.new(0, 3.5, -7.5) * CFrame.Angles(0, math.rad(180), 0), -- standing at the front, facing in
			equipment = equipmentParts,
		}
	end
	return plots
end

-- FOUNTAIN (beside the plaza, near the mine entrance) --------------------------------
local FOUNTAIN_POS = Vector3.new(-14, 0, HALF_Z + 12)

local function buildFountain(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Fountain"
	folder.Parent = parent
	local function cylinder(name, radius, height, y, props)
		local c = part(folder, {
			Name = name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(height, radius * 2, radius * 2),
			CFrame = CFrame.new(FOUNTAIN_POS + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		})
		for prop, value in pairs(props) do
			(c :: any)[prop] = value
		end
		return c
	end
	local stone = Color3.fromRGB(190, 185, 175)
	cylinder("Rim", 5, 1.4, 0.7, { Color = stone, Material = Enum.Material.Cobblestone })
	cylinder("Water", 4.4, 0.2, 1.35, { Color = Color3.fromRGB(90, 170, 255), Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false })
	cylinder("Pillar", 0.7, 3.4, 2.4, { Color = stone, Material = Enum.Material.Marble })
	cylinder("Bowl", 1.8, 0.5, 4.2, { Color = stone, Material = Enum.Material.Marble })
	local top = cylinder("TopWater", 1.5, 0.15, 4.5, { Color = Color3.fromRGB(110, 190, 255), Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false })

	-- Water spraying up and falling back down
	local spray = Instance.new("ParticleEmitter")
	spray.Color = ColorSequence.new(Color3.fromRGB(200, 235, 255), Color3.fromRGB(120, 190, 255))
	spray.Transparency = NumberSequence.new(0.2, 0.9)
	spray.Size = NumberSequence.new(0.35, 0.15)
	spray.Speed = NumberRange.new(9, 12)
	spray.SpreadAngle = Vector2.new(14, 14)
	spray.Acceleration = Vector3.new(0, -28, 0)
	spray.Lifetime = NumberRange.new(0.8, 1)
	spray.Rate = 60
	spray.EmissionDirection = Enum.NormalId.Top
	spray.Parent = top
	addLight(top, Color3.fromRGB(150, 210, 255), 14, 0.8)

	-- A few lucky coins at the bottom
	for i = 1, 7 do
		local a = i * 0.9
		part(folder, {
			Name = "Coin",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.12, 0.6, 0.6),
			CFrame = CFrame.new(FOUNTAIN_POS + Vector3.new(math.cos(a) * 2.6, 1.28, math.sin(a) * 2.6)) * CFrame.Angles(0, a, math.rad(90)),
			Color = Color3.fromRGB(255, 205, 60),
			Material = Enum.Material.Foil,
			CanCollide = false,
		})
	end
end

-- LANTERNS along the paths (they glow at night) -------------------------------------
local function buildLanterns(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Lanterns"
	folder.Parent = parent
	local spots = {}
	for _, angle in ipairs({ 45, 135, 225, 315 }) do -- around the plaza
		local a = math.rad(angle)
		table.insert(spots, SPAWN_POS + Vector3.new(math.cos(a) * 13.5, 0, math.sin(a) * 13.5))
	end
	for _, x in ipairs({ 17, 25, 33 }) do -- the farm path
		table.insert(spots, Vector3.new(x, 0, SPAWN_POS.Z - 4.5))
	end
	table.insert(spots, Vector3.new(-5.5, 0, HALF_Z + 7)) -- the mine path
	table.insert(spots, Vector3.new(5.5, 0, HALF_Z + 7))
	table.insert(spots, Vector3.new(-15, 0, SPAWN_POS.Z + 4)) -- the shop path
	for _, spot in ipairs(spots) do
		part(folder, {
			Name = "LanternPost",
			Size = Vector3.new(0.5, 6, 0.5),
			Position = spot + Vector3.new(0, 3, 0),
			Color = Color3.fromRGB(45, 40, 45),
			Material = Enum.Material.Metal,
		})
		part(folder, {
			Name = "LanternCap",
			Size = Vector3.new(1.5, 0.3, 1.5),
			Position = spot + Vector3.new(0, 7.15, 0),
			Color = Color3.fromRGB(45, 40, 45),
			Material = Enum.Material.Metal,
		})
		local glow = part(folder, {
			Name = "LanternGlow",
			Size = Vector3.new(1.1, 1.1, 1.1),
			Position = spot + Vector3.new(0, 6.45, 0),
			Color = Color3.fromRGB(255, 210, 120),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		local light = addLight(glow, Color3.fromRGB(255, 200, 120), 20, 1.4)
		light.Name = "LanternLight"
	end
	return folder
end

-- CLOUDS (your screen makes them drift slowly across the sky) ------------------------
local function buildClouds(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Clouds"
	folder.Parent = parent
	for _ = 1, 14 do
		local model = Instance.new("Model")
		model.Name = "Cloud"
		local centre = Vector3.new(rng:NextNumber(-240, 240), rng:NextNumber(115, 160), rng:NextNumber(-240, 240))
		for k = 1, rng:NextInteger(4, 7) do
			local size = rng:NextNumber(10, 22)
			local cloudPart = part(model, {
				Name = "Puff",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * size,
				Position = centre + Vector3.new(rng:NextNumber(-14, 14), rng:NextNumber(-3, 4), rng:NextNumber(-8, 8)),
				Color = Color3.new(1, 1, 1),
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.12,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
			})
			if k == 1 then
				model.PrimaryPart = cloudPart
			end
		end
		model.Parent = folder
	end
end

-- FIREFLIES (they come out at night) ---------------------------------------------------
local function buildFireflies(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Fireflies"
	folder.Parent = parent
	for _ = 1, 24 do
		local spot = randomSpot(40, 140, 0)
		if spot then
			local holder = part(folder, {
				Name = "FireflySpot",
				Size = Vector3.new(14, 6, 14),
				Position = spot + Vector3.new(0, 4, 0),
				Transparency = 1,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
			})
			local flies = Instance.new("ParticleEmitter")
			flies.Name = "Fireflies"
			flies.Color = ColorSequence.new(Color3.fromRGB(220, 255, 120))
			flies.LightEmission = 1
			flies.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 0) })
			flies.Lifetime = NumberRange.new(3, 5)
			flies.Rate = 4
			flies.Speed = NumberRange.new(0.3, 1)
			flies.SpreadAngle = Vector2.new(180, 180)
			flies.Enabled = false
			flies.Parent = holder
		end
	end
	return folder
end

-- DAY AND NIGHT -------------------------------------------------------------------------
-- A full day takes 12 minutes: 8 minutes of daytime, 4 of night.
-- At night the lanterns light up and the fireflies come out.
local function startDayNight(lanterns, fireflies)
	Lighting.ClockTime = 9
	task.spawn(function()
		local wasNight = nil
		while true do
			local t = Lighting.ClockTime
			local isNight = t >= 18.5 or t < 6
			-- hours per real second: daytime is 12 hours in 8 minutes, night 12 hours in 4 minutes
			local step = (if isNight then 12 / 240 else 12 / 480) * 0.5
			Lighting.ClockTime = (t + step) % 24
			if isNight ~= wasNight then
				wasNight = isNight
				for _, light in ipairs(lanterns:GetDescendants()) do
					if light:IsA("PointLight") then
						light.Brightness = if isNight then 2 else 0.6
					end
				end
				for _, flies in ipairs(fireflies:GetDescendants()) do
					if flies:IsA("ParticleEmitter") then
						flies.Enabled = isNight
					end
				end
				Lighting.OutdoorAmbient = if isNight then Color3.fromRGB(70, 75, 110) else Color3.fromRGB(128, 128, 128)
			end
			task.wait(0.5)
		end
	end)
end

-- BUILD IT ALL -----------------------------------------------------------------
function WorldBuilder.Build(parent)
	setupLighting()
	buildTerrain()

	local spawn = buildSpawn(parent)
	local sellPad = buildMarketStall(parent)
	buildFenceAndArch(parent)
	local farmPlots = buildFarm(parent)
	local boards = buildLeaderboards(parent)
	local trainingPlots = buildTrainingGrounds(parent)
	buildFountain(parent)
	local lanterns = buildLanterns(parent)
	buildClouds(parent)
	local fireflies = buildFireflies(parent)
	startDayNight(lanterns, fireflies)

	local nature = Instance.new("Folder")
	nature.Name = "Nature"
	nature.Parent = parent

	for i = 1, 34 do
		local spot = randomSpot(72, 155, 6)
		if spot then
			buildTree(nature, spot, i % 5 == 0) -- every 5th tree is a pink blossom tree
		end
	end
	for _ = 1, 22 do
		local spot = randomSpot(64, 160, 3)
		if spot then
			buildRock(nature, spot)
		end
	end
	for _ = 1, 26 do -- little patches of flowers
		local centre = randomSpot(62, 140, 2)
		if centre then
			for _ = 1, rng:NextInteger(3, 6) do
				buildFlower(nature, centre + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)))
			end
		end
	end

	return {
		spawn = spawn,
		sellPad = sellPad,
		farmPlots = farmPlots,
		boards = boards,
		trainingPlots = trainingPlots,
	}
end

return WorldBuilder
