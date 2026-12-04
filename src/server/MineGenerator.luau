-- MineGenerator
-- =============
-- Builds the mine: its stone walls, wall torches, and all the blocks.
-- (The world around it, like grass, trees and the shop, comes from WorldBuilder.)
--
-- Clever trick: a 16 x 16 x 120 mine would be 30,720 blocks, which is too many
-- for Roblox to handle smoothly. So we only create a block when it could
-- be SEEN, which means when a block next to it gets mined. The mine "grows"
-- as you dig, and only a few hundred blocks exist at any moment.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local GemShapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GemShapes"))
local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))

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

local FACES = {
	Vector3.xAxis, -Vector3.xAxis,
	Vector3.yAxis, -Vector3.yAxis,
	Vector3.zAxis, -Vector3.zAxis,
}

local luck = 1 -- the owner's Luck event makes rare ores more likely
local blocksFolder: Folder
local spawnPoint: SpawnLocation
local generated = {} -- remembers every spot that has had a block (even if mined since)
local liveBlocks = {} -- the blocks that exist right now, by grid spot (for TNT)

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
			local weight = ore.weight
			if luck > 1 and Config.RarityRank[ore.rarity] >= Config.RarityRank.Rare then
				weight *= luck
			end
			table.insert(choices, { ore = ore, weight = weight })
			total += weight
		end
	end

	local roll = math.random() * total
	for _, choice in ipairs(choices) do
		roll -= choice.weight
		local ore = choice.ore
		if roll <= 0 then
			return ore
		end
	end
	return choices[#choices].ore
end

-- Ores sit inside whatever plain rock is normal at that depth.
local function hostRockFor(depth)
	if depth <= 12 then
		return Config.OreById.Dirt
	elseif depth <= 55 then
		return Config.OreById.Stone
	elseif depth <= 90 then
		return Config.OreById.DeepRock
	elseif depth <= 145 then
		return Config.OreById.AbyssRock
	elseif depth <= 245 then
		return Config.OreById.MagmaRock
	elseif depth <= 345 then
		return Config.OreById.FrostRock
	elseif depth <= 445 then
		return Config.OreById.VoidStone
	end
	return Config.OreById.CosmicRock
end

-- Makes each block a slightly different shade, so the walls don't look flat.
local function vary(color, amount)
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * (1 + (math.random() * 2 - 1) * amount), 0, 1))
end

-- Adds chunks (for ores) or crystals (for gems) poking out of the block's faces.
local function addNuggets(block, ore)
	local isGem = ore.style == "gem"
	local count = if isGem then 7 else 9
	for _ = 1, count do
		local normal = FACES[math.random(1, #FACES)]
		local tangent1 = if math.abs(normal.Y) > 0.5 then Vector3.xAxis else Vector3.yAxis
		local tangent2 = normal:Cross(tangent1)
		local spread = BS / 2 - 1
		local pos = block.Position
			+ normal * (BS / 2 - 0.15)
			+ tangent1 * (math.random() * 2 - 1) * spread
			+ tangent2 * (math.random() * 2 - 1) * spread

		local nugget = Instance.new("Part")
		nugget.Name = "Nugget"
		if isGem then
			-- A crystal pointing out of the rock
			local up = if math.abs(normal.Y) > 0.5 then Vector3.zAxis else Vector3.yAxis
			nugget.Size = Vector3.new(0.7, 0.7, 1.4 + math.random() * 1.2)
			nugget.CFrame = CFrame.lookAt(pos, pos + normal, up)
				* CFrame.Angles(math.rad(math.random(-25, 25)), math.rad(math.random(-25, 25)), math.rad(math.random(0, 90)))
		else
			-- A lumpy chunk of ore
			local s = 0.8 + math.random() * 0.9
			nugget.Size = Vector3.new(s, s * 0.8, s)
			nugget.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		end
		nugget.Color = ore.color
		nugget.Material = ore.material
		nugget.Anchored = true
		nugget.CanCollide = false
		nugget.CanQuery = false -- clicks go "through" it to the block
		nugget.CanTouch = false
		nugget.CastShadow = false
		if ore.rainbow then
			CollectionService:AddTag(nugget, "Rainbow")
		end
		if ore.glitch then
			CollectionService:AddTag(nugget, "Glitch")
		end
		nugget.Parent = block
	end

	-- Gems glow, so you can spot them from down the tunnel.
	if isGem then
		local light = Instance.new("PointLight")
		light.Color = ore.color
		light.Range = 12
		light.Brightness = 1.3
		light.Shadows = false
		light.Parent = block
	end
end

-- Gems with a special shape sit inside a see-through "geode" block,
-- so you can spot the glowing shape from outside.
local function addShape(block, ore)
	block.Material = Enum.Material.Glass
	block.Transparency = 0.35
	block:SetAttribute("BaseTransparency", 0.35)
	local model, rainbowParts = GemShapes.Build(ore)
	model:ScaleTo(1.1)
	model:PivotTo(block.CFrame)
	for _, part in ipairs(rainbowParts) do
		CollectionService:AddTag(part, "Rainbow")
	end
	model.Parent = block

	local light = Instance.new("PointLight")
	light.Color = ore.color
	light.Range = 16
	light.Brightness = 2
	light.Shadows = false
	light.Parent = block
	if ore.rarity == "Party" then
		CollectionService:AddTag(light, "PartyLight") -- slowly cycles through every colour
	end
end

-- Little twinkles floating off gem blocks, so they catch your eye in the dark
local function addSparkle(block, ore)
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Color = ColorSequence.new(ore.color, Color3.new(1, 1, 1))
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Lifetime = NumberRange.new(0.8, 1.4)
	sparkle.Rate = 3
	sparkle.Speed = NumberRange.new(0.5, 1.5)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Parent = block
end

local function makeBlock(ore, position, depth)
	local part = Instance.new("Part")
	part.Name = ore.id
	part.Size = Vector3.new(BS, BS, BS)
	part.Position = position
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth

	if ore.style then
		-- Ore/gem: rock on the outside with treasure poking out.
		local host = hostRockFor(depth)
		part.Color = vary(host.color:Lerp(ore.color, 0.12), 0.06)
		part.Material = host.material
		if ore.shape then
			addShape(part, ore)
		else
			addNuggets(part, ore)
		end
		if ore.style == "gem" then
			addSparkle(part, ore)
		end
	else
		part.Color = vary(ore.color, 0.08)
		part.Material = ore.material
	end
	part:SetAttribute("OreId", ore.id)
	part:SetAttribute("Health", ore.hardness)
	return part
end

local function createBlock(x, y, z)
	local k = key(x, y, z)
	if generated[k] then
		return
	end
	generated[k] = true

	local part = makeBlock(pickOre(y), gridToWorld(x, y, z), y)
	part:SetAttribute("GridX", x)
	part:SetAttribute("GridY", y)
	part:SetAttribute("GridZ", z)
	part.Parent = blocksFolder
	liveBlocks[k] = part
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

-- Torches on the inside walls. They're hidden behind blocks at first
-- and appear as you dig down to them.
local function buildTorches(parent)
	local walls = {
		{ Vector3.new(HALF_X, 0, 0), -Vector3.xAxis },
		{ Vector3.new(-HALF_X, 0, 0), Vector3.xAxis },
		{ Vector3.new(0, 0, HALF_Z), -Vector3.zAxis },
		{ Vector3.new(0, 0, -HALF_Z), Vector3.zAxis },
	}
	for layer = 3, D, 8 do
		local y = -(layer - 0.5) * BS
		for _, wall in ipairs(walls) do
			local base = wall[1] + Vector3.new(0, y, 0) + wall[2] * 0.35
			makePart(parent, {
				Name = "TorchStick",
				Size = Vector3.new(0.4, 1.6, 0.4),
				Position = base,
				Color = Color3.fromRGB(90, 60, 38),
				Material = Enum.Material.Wood,
				CanCollide = false,
				CanQuery = false,
			})
			local flame = makePart(parent, {
				Name = "TorchFlame",
				Size = Vector3.new(0.6, 0.75, 0.6),
				Position = base + Vector3.new(0, 1.1, 0),
				Color = Color3.fromRGB(255, 160, 60),
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
			})
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 170, 90)
			light.Range = 18
			light.Brightness = 1.6
			light.Shadows = false
			light.Parent = flame
		end
	end
end

-- Glowing crystals growing out of the mine walls. Their colour matches the
-- zone: amber near the top, red in the magma, icy blue, purple, then cosmic.
local function zoneColor(layer)
	if layer <= 90 then
		return Color3.fromRGB(255, 190, 90)
	elseif layer <= 145 then
		return Color3.fromRGB(170, 90, 255)
	elseif layer <= 245 then
		return Color3.fromRGB(255, 80, 30)
	elseif layer <= 345 then
		return Color3.fromRGB(120, 220, 255)
	elseif layer <= 445 then
		return Color3.fromRGB(200, 60, 255)
	end
	return Color3.fromRGB(90, 160, 255)
end

local function buildWallCrystals(parent)
	local folder = Instance.new("Folder")
	folder.Name = "WallCrystals"
	local rng = Random.new(77)
	local walls = {
		{ Vector3.new(HALF_X, 0, 0), -Vector3.xAxis, Vector3.zAxis },
		{ Vector3.new(-HALF_X, 0, 0), Vector3.xAxis, Vector3.zAxis },
		{ Vector3.new(0, 0, HALF_Z), -Vector3.zAxis, Vector3.xAxis },
		{ Vector3.new(0, 0, -HALF_Z), Vector3.zAxis, Vector3.xAxis },
	}
	for layer = 6, D, 6 do
		local colour = zoneColor(layer)
		for _, wall in ipairs(walls) do
			local along = rng:NextNumber(-HALF_X + 4, HALF_X - 4)
			local base = wall[1] + wall[3] * along + Vector3.new(0, -(layer - 0.5) * BS + rng:NextNumber(-2, 2), 0)
			for k = 1, 2 do
				local size = Vector3.new(0.5, rng:NextNumber(1.2, 2.2), 0.5) * (if k == 1 then 1 else 0.7)
				local tilt = CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.4, 0.4))
				makePart(folder, {
					Name = "WallCrystal",
					Size = size,
					CFrame = CFrame.lookAt(base, base + wall[2]) * CFrame.Angles(math.rad(-70), 0, 0) * tilt * CFrame.new(k * 0.5 - 0.75, 0, 0),
					Color = colour,
					Material = Enum.Material.Neon,
					CanCollide = false,
					CanQuery = false,
					CanTouch = false,
					CastShadow = false,
				})
			end
		end
	end
	folder.Parent = parent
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

	-- Roblox deletes anything that falls below FallenPartsDestroyHeight.
	-- The mine goes much deeper than the usual -500, so lower it.
	pcall(function()
		workspace.FallenPartsDestroyHeight = -(D * BS + 200)
	end)

	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace

	blocksFolder = Instance.new("Folder")
	blocksFolder.Name = "MineBlocks"
	blocksFolder.Parent = workspace

	-- Grass, trees, fence, arch, shop stall, spawn plaza, farm, leaderboards
	local built = WorldBuilder.Build(world)
	spawnPoint = built.spawn

	-- Unbreakable walls and floor around the mine.
	local bedrockColor = Color3.fromRGB(42, 38, 48)
	local mineHeight = D * BS
	local function bedrockPart(name, size, pos)
		makePart(world, { Name = name, Size = size, Position = pos, Color = bedrockColor, Material = Enum.Material.Rock })
	end
	bedrockPart("WallEast", Vector3.new(BS, mineHeight, L * BS + 2 * BS), Vector3.new(HALF_X + BS / 2, -mineHeight / 2, 0))
	bedrockPart("WallWest", Vector3.new(BS, mineHeight, L * BS + 2 * BS), Vector3.new(-HALF_X - BS / 2, -mineHeight / 2, 0))
	bedrockPart("WallNorth", Vector3.new(W * BS, mineHeight, BS), Vector3.new(0, -mineHeight / 2, HALF_Z + BS / 2))
	bedrockPart("WallSouth", Vector3.new(W * BS, mineHeight, BS), Vector3.new(0, -mineHeight / 2, -HALF_Z - BS / 2))
	bedrockPart("Floor", Vector3.new(W * BS + 2 * BS, BS, L * BS + 2 * BS), Vector3.new(0, -mineHeight - BS / 2, 0))

	buildTorches(world)
	buildWallCrystals(world)
	generateTopLayer()

	-- Make rainbow gems shimmer through every colour, and glitchy gems flicker.
	task.spawn(function()
		while true do
			local hue = (os.clock() * 0.25) % 1
			for _, part in ipairs(CollectionService:GetTagged("Rainbow")) do
				part.Color = Color3.fromHSV(hue, 0.65, 1)
			end
			for _, part in ipairs(CollectionService:GetTagged("Glitch")) do
				part.Color = if math.random() < 0.5 then Color3.fromRGB(255, 40, 200) else Color3.fromRGB(40, 255, 255)
				part.Transparency = if math.random() < 0.15 then 0.8 else 0
			end
			for _, light in ipairs(CollectionService:GetTagged("PartyLight")) do
				light.Color = Color3.fromHSV((hue * 2) % 1, 0.8, 1) -- a smooth colour cycle, not a flash
			end
			task.wait(0.1)
		end
	end)

	return built
end

-- Wipes the mine and starts fresh.
function MineGenerator.Reset()
	blocksFolder:ClearAllChildren()
	table.clear(generated)
	table.clear(liveBlocks)
	generateTopLayer()
end

-- Owner Menu: puts a block of any ore right where you ask. It isn't part of
-- the mine's grid, so breaking it doesn't uncover anything around it.
-- sizeId / mutationId (optional) force what the block turns out to be when mined.
function MineGenerator.PlaceBlock(oreId, position, sizeId, mutationId)
	local ore = Config.OreById[oreId]
	if not ore then
		return nil
	end
	local part = makeBlock(ore, position, ore.minDepth)
	part:SetAttribute("Spawned", true)
	part:SetAttribute("ForceSize", sizeId)
	part:SetAttribute("ForceMutation", mutationId)
	part.Parent = blocksFolder
	return part
end

-- Used by the owner's Luck event (1 = normal)
function MineGenerator.SetLuck(multiplier)
	luck = math.max(1, multiplier or 1)
end

function MineGenerator.IsMineBlock(part)
	return typeof(part) == "Instance" and part:IsA("BasePart") and part.Parent == blocksFolder
end

function MineGenerator.GetSurfacePosition()
	return spawnPoint.Position + Vector3.new(0, 4, 0)
end

-- Hits a block. Returns (wasBroken, oreInfo).
-- TNT: every mine block that exists right now within `radius` studs of `position`.
function MineGenerator.BlocksInRadius(position, radius)
	local found = {}
	local cx = (position.X + HALF_X) / BS + 0.5
	local cy = -position.Y / BS + 0.5
	local cz = (position.Z + HALF_Z) / BS + 0.5
	local r = math.ceil(radius / BS) + 1
	for x = math.floor(cx) - r, math.ceil(cx) + r do
		for y = math.floor(cy) - r, math.ceil(cy) + r do
			for z = math.floor(cz) - r, math.ceil(cz) + r do
				local part = liveBlocks[key(x, y, z)]
				if part and part.Parent and (part.Position - position).Magnitude <= radius then
					table.insert(found, part)
				end
			end
		end
	end
	return found
end

function MineGenerator.Damage(part, amount)
	local ore = Config.OreById[part:GetAttribute("OreId")]
	local health = part:GetAttribute("Health") - amount

	if health > 0 then
		part:SetAttribute("Health", health)
		-- The block fades a little with each hit so you can see progress.
		local base = part:GetAttribute("BaseTransparency") or 0
		part.Transparency = base + (1 - base) * 0.5 * (1 - health / ore.hardness)
		return false, ore
	end

	local x, y, z = part:GetAttribute("GridX"), part:GetAttribute("GridY"), part:GetAttribute("GridZ")
	part:Destroy()
	if not (x and y and z) then
		return true, ore -- a block placed from the Owner Menu
	end
	liveBlocks[key(x, y, z)] = nil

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
