-- MineGenerator
-- =============
-- Builds the world (grass, the pit, the sell pad) and the mine blocks.
--
-- Clever trick: a 16 x 16 x 60 mine would be 15,360 blocks, which is too many
-- for Roblox to handle smoothly. So we only create a block when it could
-- be SEEN, which means when a block next to it gets mined. The mine "grows"
-- as you dig, and only a few hundred blocks exist at any moment.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local MineGenerator = {}

local BS = Config.BLOCK_SIZE
local W, L, D = Config.MINE_WIDTH, Config.MINE_LENGTH, Config.MINE_DEPTH
local HALF_X = W * BS / 2
local HALF_Z = L * BS / 2

local NEIGHBORS = {
	{ 1, 0, 0 }, { -1, 0, 0 },
	{ 0, 1, 0 }, { 0, -1, 0 },
	{ 0, 0, 1 }, { 0, 0, -1 },
}

local blocksFolder: Folder
local spawnPoint: SpawnLocation
local generated = {} -- remembers every spot that has had a block (even if mined since)

local function key(x, y, z)
	return x .. "," .. y .. "," .. z
end

-- Grid spot (x, layer, z) -> position in the world.
-- Layer 1 is the top layer; its top face sits at height 0 (ground level).
local function gridToWorld(x, y, z)
	return Vector3.new(
		-HALF_X + (x - 0.5) * BS,
		-(y - 0.5) * BS,
		-HALF_Z + (z - 0.5) * BS
	)
end

-- Picks a random ore that's allowed at this depth, using the weights.
local function pickOre(depth)
	local choices = {}
	local total = 0
	for _, ore in ipairs(Config.Ores) do
		local maxDepth = ore.maxDepth or D
		if depth >= ore.minDepth and depth <= maxDepth then
			table.insert(choices, ore)
			total += ore.weight
		end
	end

	local roll = math.random() * total
	for _, ore in ipairs(choices) do
		roll -= ore.weight
		if roll <= 0 then
			return ore
		end
	end
	return choices[#choices]
end

local function createBlock(x, y, z)
	local k = key(x, y, z)
	if generated[k] then
		return
	end
	generated[k] = true

	local ore = pickOre(y)
	local part = Instance.new("Part")
	part.Name = ore.id
	part.Size = Vector3.new(BS, BS, BS)
	part.Position = gridToWorld(x, y, z)
	part.Anchored = true
	part.Color = ore.color
	part.Material = ore.material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part:SetAttribute("OreId", ore.id)
	part:SetAttribute("GridX", x)
	part:SetAttribute("GridY", y)
	part:SetAttribute("GridZ", z)
	part:SetAttribute("Health", ore.hardness)
	if ore.rainbow then
		CollectionService:AddTag(part, "Rainbow")
	end
	part.Parent = blocksFolder
end

local function generateTopLayer()
	for x = 1, W do
		for z = 1, L do
			createBlock(x, 1, z)
		end
	end
end

local function makePart(parent, props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for prop, value in pairs(props) do
		(part :: any)[prop] = value
	end
	part.Parent = parent
	return part
end

-- Builds everything. Called once when the server starts.
function MineGenerator.Build()
	-- The default Roblox templates come with a baseplate and spawn that would
	-- sit right on top of our mine, so we remove them.
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	for _, child in ipairs(workspace:GetChildren()) do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace

	blocksFolder = Instance.new("Folder")
	blocksFolder.Name = "MineBlocks"
	blocksFolder.Parent = workspace

	-- Grass around the pit: four slabs that leave a square hole in the middle.
	local G = 150 -- how far the grass stretches from the centre
	local grass = { Color = Color3.fromRGB(90, 170, 70), Material = Enum.Material.Grass }
	local function grassSlab(size, pos)
		makePart(world, { Name = "Grass", Size = size, Position = pos, Color = grass.Color, Material = grass.Material })
	end
	grassSlab(Vector3.new(2 * G, 2, G - HALF_Z), Vector3.new(0, -1, (HALF_Z + G) / 2))
	grassSlab(Vector3.new(2 * G, 2, G - HALF_Z), Vector3.new(0, -1, -(HALF_Z + G) / 2))
	grassSlab(Vector3.new(G - HALF_X, 2, 2 * HALF_Z), Vector3.new((HALF_X + G) / 2, -1, 0))
	grassSlab(Vector3.new(G - HALF_X, 2, 2 * HALF_Z), Vector3.new(-(HALF_X + G) / 2, -1, 0))

	-- Unbreakable walls and floor around the mine.
	local bedrock = { Color = Color3.fromRGB(30, 28, 35), Material = Enum.Material.Rock }
	local mineHeight = D * BS
	local function bedrockPart(name, size, pos)
		makePart(world, { Name = name, Size = size, Position = pos, Color = bedrock.Color, Material = bedrock.Material })
	end
	bedrockPart("WallEast", Vector3.new(BS, mineHeight, L * BS + 2 * BS), Vector3.new(HALF_X + BS / 2, -mineHeight / 2, 0))
	bedrockPart("WallWest", Vector3.new(BS, mineHeight, L * BS + 2 * BS), Vector3.new(-HALF_X - BS / 2, -mineHeight / 2, 0))
	bedrockPart("WallNorth", Vector3.new(W * BS, mineHeight, BS), Vector3.new(0, -mineHeight / 2, HALF_Z + BS / 2))
	bedrockPart("WallSouth", Vector3.new(W * BS, mineHeight, BS), Vector3.new(0, -mineHeight / 2, -HALF_Z - BS / 2))
	bedrockPart("Floor", Vector3.new(W * BS + 2 * BS, BS, L * BS + 2 * BS), Vector3.new(0, -mineHeight - BS / 2, 0))

	-- Where players appear.
	spawnPoint = Instance.new("SpawnLocation")
	spawnPoint.Name = "SurfaceSpawn"
	spawnPoint.Anchored = true
	spawnPoint.Size = Vector3.new(10, 1, 10)
	spawnPoint.Position = Vector3.new(0, 0.5, HALF_Z + 26)
	spawnPoint.Color = Color3.fromRGB(240, 240, 240)
	spawnPoint.Material = Enum.Material.SmoothPlastic
	spawnPoint.Duration = 0 -- no force field bubble
	spawnPoint.Neutral = true
	spawnPoint.Parent = world

	-- The sell pad: step on it to sell everything in your backpack.
	local sellPad = makePart(world, {
		Name = "SellPad",
		Size = Vector3.new(12, 1, 12),
		Position = Vector3.new(-26, 0.5, HALF_Z + 26),
		Color = Color3.fromRGB(60, 220, 110),
		Material = Enum.Material.Neon,
	})
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(220, 60)
	billboard.StudsOffset = Vector3.new(0, 6, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = sellPad
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "💰 STEP HERE TO SELL"
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = billboard

	generateTopLayer()

	-- Make Rainbow Crystals shimmer through every colour.
	task.spawn(function()
		while true do
			local hue = (os.clock() * 0.25) % 1
			for _, part in ipairs(CollectionService:GetTagged("Rainbow")) do
				part.Color = Color3.fromHSV(hue, 0.65, 1)
			end
			task.wait(0.1)
		end
	end)

	return { sellPad = sellPad }
end

-- Wipes the mine and starts fresh.
function MineGenerator.Reset()
	blocksFolder:ClearAllChildren()
	table.clear(generated)
	generateTopLayer()
end

function MineGenerator.IsMineBlock(part)
	return typeof(part) == "Instance" and part:IsA("BasePart") and part.Parent == blocksFolder
end

function MineGenerator.GetSurfacePosition()
	return spawnPoint.Position + Vector3.new(0, 4, 0)
end

-- Hits a block. Returns (wasBroken, oreInfo).
function MineGenerator.Damage(part, amount)
	local ore = Config.OreById[part:GetAttribute("OreId")]
	local health = part:GetAttribute("Health") - amount

	if health > 0 then
		part:SetAttribute("Health", health)
		-- The block fades a little with each hit so you can see progress.
		part.Transparency = 0.5 * (1 - health / ore.hardness)
		return false, ore
	end

	local x, y, z = part:GetAttribute("GridX"), part:GetAttribute("GridY"), part:GetAttribute("GridZ")
	part:Destroy()

	-- Reveal the blocks around the hole we just made.
	for _, offset in ipairs(NEIGHBORS) do
		local nx, ny, nz = x + offset[1], y + offset[2], z + offset[3]
		if nx >= 1 and nx <= W and ny >= 1 and ny <= D and nz >= 1 and nz <= L then
			createBlock(nx, ny, nz)
		end
	end

	return true, ore
end

return MineGenerator
