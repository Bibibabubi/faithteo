-- GemShapes
-- =========
-- Builds the special glowing shape for a gem, so each one looks like its name:
--   star  -> Starfall Shard     flame -> Phoenix Ember    orb   -> Nebula Orb
--   eye   -> Dragon Eye         heart -> Qurora Heart     ring  -> Ouroboros Gem
--   pearl -> Void Pearl         fang  -> Crystal Aura Fang
--   tiki  -> Tiki Tiki Funk     trex  -> Crown T-Rex (a dino skull wearing a crown)
--   disco -> Party Gem (a glittering disco ball)
--   abyss -> Abyss Gem (a jagged black crystal with a red heart and a watching eye)
--   and also: crescent, bolt, snowflake, cube, spiral, diamond, leaf, crown,
--   note, mushroom, rocket
-- Gems without a shape get a cluster of pointed crystals.
--
-- The same shapes are used in the mine, in your hand, on the farm and in the
-- cutscenes. Each shape is about 4 studs tall, centred on (0, 0, 0).
--
-- To look like real gems (not flat glowing plastic), the crystal parts are
-- clear glass with a little shine, and a soft light glows from deep inside.

local GemShapes = {}

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(45, 25, 15)

-- Returns: the Model, and a list of its parts that should shimmer through
-- every colour (rainbow parts).
function GemShapes.Build(ore)
	local model = Instance.new("Model")
	model.Name = ore.id .. "Shape"
	local rainbowParts = {}

	local function p(props)
		local part = Instance.new(props.ClassName or "Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Material = Enum.Material.Glass
		part.Transparency = 0.15
		part.Reflectance = 0.12
		part.Color = ore.color
		for prop, value in pairs(props) do
			if prop ~= "ClassName" and prop ~= "rainbow" then
				(part :: any)[prop] = value
			end
		end
		if props.rainbow or ore.rainbow then
			part:SetAttribute("Rainbow", true)
			table.insert(rainbowParts, part)
		end
		part.Parent = model
		if not model.PrimaryPart then
			model.PrimaryPart = part
		end
		return part
	end
	local function ball(size, pos, props)
		props = props or {}
		props.Shape = Enum.PartType.Ball
		props.Size = Vector3.one * size
		props.CFrame = CFrame.new(pos)
		return p(props)
	end

	local shape = ore.shape
	if shape == "star" then
		ball(1.4, Vector3.zero, { Color = ore.color:Lerp(WHITE, 0.4) })
		for i = 1, 12 do
			-- spread the spikes evenly around a sphere
			local y = 1 - (i - 0.5) / 12 * 2
			local r = math.sqrt(1 - y * y)
			local angle = i * 2.39996
			local dir = Vector3.new(math.cos(angle) * r, y, math.sin(angle) * r)
			p({ Size = Vector3.new(0.35, 0.35, 2.2), CFrame = CFrame.lookAt(Vector3.zero, dir) * CFrame.new(0, 0, -1.1) })
		end
	elseif shape == "flame" then
		ball(2.0, Vector3.new(0, -0.6, 0))
		ball(1.5, Vector3.new(0, 0.4, 0), { Color = ore.color:Lerp(Color3.fromRGB(255, 220, 60), 0.4) })
		ball(1.0, Vector3.new(0, 1.3, 0), { Color = ore.color:Lerp(Color3.fromRGB(255, 240, 120), 0.7) })
		ball(0.5, Vector3.new(0.1, 2.0, 0), { Color = Color3.fromRGB(255, 250, 200) })
		ball(0.7, Vector3.new(0.75, 0.2, 0.2), { Color = ore.color:Lerp(Color3.fromRGB(255, 220, 60), 0.3) })
		ball(0.6, Vector3.new(-0.7, 0.5, -0.1), { Color = ore.color:Lerp(Color3.fromRGB(255, 220, 60), 0.5) })
		ball(0.9, Vector3.new(0, -0.5, 0.6), { Color = Color3.fromRGB(255, 245, 210) })
	elseif shape == "orb" then
		ball(2.6, Vector3.zero, { Material = Enum.Material.ForceField })
		ball(1.3, Vector3.zero, { Color = ore.color:Lerp(WHITE, 0.5) })
		local tilt = CFrame.Angles(math.rad(65), 0, math.rad(20))
		for i = 1, 22 do
			local a = (i / 22) * math.pi * 2
			local pos = tilt:PointToWorldSpace(Vector3.new(math.cos(a) * 1.9, math.sin(a) * 1.9, 0))
			ball(0.32, pos, { Color = Color3.fromHSV((0.7 + i / 60) % 1, 0.5, 1) })
		end
	elseif shape == "eye" then
		ball(2.6, Vector3.zero, { Color = Color3.fromRGB(255, 235, 200) })
		p({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.6, 1.6),
			CFrame = CFrame.new(0, 0, 1.22) * CFrame.Angles(0, math.rad(90), 0) })
		p({ Size = Vector3.new(0.28, 1.2, 0.1), CFrame = CFrame.new(0, 0, 1.36), Color = Color3.new(0, 0, 0),
			Material = Enum.Material.SmoothPlastic })
		for _, side in ipairs({ -1, 1 }) do
			p({ ClassName = "WedgePart", Size = Vector3.new(0.4, 1.4, 0.8), Color = Color3.fromRGB(90, 10, 15),
				CFrame = CFrame.new(side * 0.8, 1.4, 0) * CFrame.Angles(0, 0, math.rad(-side * 20)) })
		end
	elseif shape == "heart" then
		ball(1.7, Vector3.new(-0.55, 0.4, 0))
		ball(1.7, Vector3.new(0.55, 0.4, 0))
		p({ Size = Vector3.new(1.65, 1.65, 1.5), CFrame = CFrame.new(0, -0.35, 0) * CFrame.Angles(0, 0, math.rad(45)) })
		ball(0.6, Vector3.new(-0.6, 0.75, 0.6), { Color = WHITE, rainbow = false })
	elseif shape == "ring" then
		local count = 18
		for i = 1, count do
			local a = (i / count) * math.pi * 2 * 0.94 + 0.3
			local size = 0.95 - (i / count) * 0.5
			ball(size, Vector3.new(math.cos(a) * 1.5, math.sin(a) * 1.5, 0),
				{ Color = ore.color:Lerp(Color3.fromRGB(0, 120, 60), i / count * 0.6) })
		end
		ball(1.1, Vector3.new(math.cos(0.3) * 1.5, math.sin(0.3) * 1.5, 0.1), { Color = ore.color:Lerp(WHITE, 0.3) })
		ball(0.25, Vector3.new(math.cos(0.3) * 1.5 + 0.25, math.sin(0.3) * 1.5 + 0.2, 0.55), { Color = Color3.fromRGB(255, 230, 60) })
	elseif shape == "pearl" then
		ball(2.2, Vector3.zero)
		ball(2.4, Vector3.zero, { Color = WHITE, Material = Enum.Material.Glass, Transparency = 0.6 })
		ball(0.45, Vector3.new(0.45, 0.55, 0.85), { Color = WHITE })
	elseif shape == "fang" then
		for _, side in ipairs({ -1, 1 }) do
			p({ ClassName = "WedgePart", Size = Vector3.new(0.7, 3, 1.3),
				CFrame = CFrame.new(side * 0.55, 0, 0) * CFrame.Angles(0, if side < 0 then 0 else math.pi, math.rad(side * -8)) })
		end
		p({ Size = Vector3.new(2, 0.5, 1.3), CFrame = CFrame.new(0, -1.6, 0), Color = ore.color:Lerp(WHITE, 0.5) })
	elseif shape == "tiki" then
		-- A glowing tiki mask with a rainbow leaf crown
		p({ Size = Vector3.new(1.9, 2.6, 1.4) })
		local function detail(size, pos, color, material)
			return p({ Size = size, CFrame = CFrame.new(pos), Color = color or DARK, Material = material or Enum.Material.SmoothPlastic })
		end
		detail(Vector3.new(2, 0.25, 0.2), Vector3.new(0, 0.7, 0.72))
		for _, side in ipairs({ -1, 1 }) do
			detail(Vector3.new(0.55, 0.45, 0.15), Vector3.new(side * 0.45, 0.35, 0.72), Color3.new(0, 0, 0))
			detail(Vector3.new(0.2, 0.2, 0.08), Vector3.new(side * 0.45, 0.35, 0.82), Color3.fromRGB(80, 255, 255), Enum.Material.Neon)
			ball(0.55, Vector3.new(side * 1.05, 0.9, 0), { Color = Color3.fromRGB(255, 90, 180), rainbow = true })
		end
		detail(Vector3.new(0.4, 0.6, 0.25), Vector3.new(0, -0.05, 0.78), Color3.fromRGB(150, 80, 30))
		detail(Vector3.new(1.4, 0.4, 0.15), Vector3.new(0, -0.7, 0.72), Color3.fromRGB(90, 10, 20))
		detail(Vector3.new(1.2, 0.13, 0.06), Vector3.new(0, -0.62, 0.8), WHITE, Enum.Material.Neon)
		for i = -2, 2 do
			p({ Size = Vector3.new(0.38, 1.5, 0.3), rainbow = true,
				CFrame = CFrame.new(i * 0.38, 1.75, 0) * CFrame.Angles(0, 0, math.rad(-i * 18)) * CFrame.new(0, 0.3, 0),
				Color = Color3.fromHSV((i + 2) / 5, 0.7, 1) })
		end
	elseif shape == "crescent" then
		-- A moon: a ring of balls that only goes two-thirds of the way round
		for i = 0, 14 do
			local a = math.rad(-120 + i * 17)
			local size = 0.55 + math.sin(i / 14 * math.pi) * 0.75
			ball(size, Vector3.new(math.cos(a) * 1.3, math.sin(a) * 1.3, 0))
		end
		ball(0.35, Vector3.new(1.9, 1.3, 0.3), { Color = WHITE })
	elseif shape == "bolt" then
		-- A lightning bolt made of three slanted blocks
		local zigs = {
			{ Vector3.new(0.5, 1.2, 0), -25 },
			{ Vector3.new(-0.1, 0, 0), 30 },
			{ Vector3.new(0.4, -1.2, 0), -25 },
		}
		for _, z in ipairs(zigs) do
			p({ Size = Vector3.new(0.55, 1.6, 0.5), CFrame = CFrame.new(z[1]) * CFrame.Angles(0, 0, math.rad(z[2])) })
		end
		p({ ClassName = "WedgePart", Size = Vector3.new(0.5, 1, 0.55), CFrame = CFrame.new(0.65, -2.1, 0) * CFrame.Angles(math.pi, 0, 0),
			Color = ore.color:Lerp(WHITE, 0.4) })
	elseif shape == "snowflake" then
		ball(0.7, Vector3.zero, { Color = WHITE })
		for i = 0, 5 do
			local spin = CFrame.Angles(0, 0, math.rad(i * 60))
			p({ Size = Vector3.new(0.22, 3.6, 0.22), CFrame = spin })
			for _, side in ipairs({ -1, 1 }) do
				p({ Size = Vector3.new(0.16, 0.8, 0.16), CFrame = spin * CFrame.new(side * 0.25, 1.1, 0) * CFrame.Angles(0, 0, math.rad(side * -45)),
					Color = ore.color:Lerp(WHITE, 0.4) })
			end
		end
	elseif shape == "cube" then
		p({ Size = Vector3.one * 2.2, CFrame = CFrame.Angles(math.rad(35), math.rad(45), 0) })
		p({ Size = Vector3.one * 2.4, CFrame = CFrame.Angles(math.rad(35), math.rad(45), 0), Material = Enum.Material.Glass,
			Transparency = 0.6, Color = WHITE, rainbow = false })
	elseif shape == "spiral" then
		-- A twisting spiral, like a tiny galaxy
		for i = 0, 40 do
			local a = i * 0.45
			local r = 0.2 + i * 0.045
			ball(0.45 - i * 0.006, Vector3.new(math.cos(a) * r, (i - 20) * 0.02, math.sin(a) * r),
				{ Color = ore.color:Lerp(WHITE, (40 - i) / 60) })
		end
	elseif shape == "diamond" then
		-- A cut diamond: two pyramids made of wedges
		for i = 0, 3 do
			local spin = CFrame.Angles(0, math.rad(i * 90), 0)
			p({ ClassName = "WedgePart", Size = Vector3.new(1.6, 1.1, 0.8), CFrame = spin * CFrame.new(0, 0.55, 0.4) })
			p({ ClassName = "WedgePart", Size = Vector3.new(1.6, 2, 0.8), CFrame = spin * CFrame.new(0, -1, 0.4) * CFrame.Angles(math.pi, math.pi, 0),
				Color = ore.color:Lerp(WHITE, 0.3) })
		end
	elseif shape == "leaf" then
		for i = -3, 3 do
			local w = 1.6 - math.abs(i) * 0.4
			p({ Size = Vector3.new(w, 0.5, 0.25), CFrame = CFrame.new(0, i * 0.45, 0) })
		end
		p({ Size = Vector3.new(0.15, 3.6, 0.3), CFrame = CFrame.new(0, -0.3, 0.05), Color = ore.color:Lerp(Color3.fromRGB(30, 80, 20), 0.6) })
	elseif shape == "disco" then
		-- A disco ball: a dark ball covered in glowing mirror tiles, hanging on a chain
		ball(2.4, Vector3.zero, { Color = Color3.fromRGB(60, 60, 75), Material = Enum.Material.SmoothPlastic })
		local tile = 0
		for ring = -3, 3 do
			local lat = math.rad(ring * 22.5)
			local count = math.max(5, math.floor(16 * math.cos(lat) + 0.5))
			for j = 1, count do
				tile += 1
				local lon = (j / count) * math.pi * 2 + ring * 0.3
				local dir = Vector3.new(math.cos(lat) * math.cos(lon), math.sin(lat), math.cos(lat) * math.sin(lon))
				local colourful = tile % 4 == 0
				p({ Size = Vector3.new(0.42, 0.42, 0.1), CFrame = CFrame.lookAt(dir * 1.22, dir * 2),
					Color = if colourful then Color3.fromHSV((tile * 0.13) % 1, 0.7, 1) else Color3.fromRGB(235, 240, 255),
					rainbow = colourful })
			end
		end
		p({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 0.12, 0.12), CFrame = CFrame.new(0, 1.9, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(200, 200, 210), Material = Enum.Material.Metal })
	elseif shape == "note" then
		-- A music note
		ball(1.3, Vector3.new(-0.35, -1.1, 0))
		p({ Size = Vector3.new(0.28, 2.8, 0.28), CFrame = CFrame.new(0.25, 0.25, 0) })
		p({ Size = Vector3.new(1, 0.3, 0.28), CFrame = CFrame.new(0.65, 1.35, 0) * CFrame.Angles(0, 0, math.rad(-30)) })
		p({ Size = Vector3.new(0.9, 0.3, 0.28), CFrame = CFrame.new(0.65, 0.9, 0) * CFrame.Angles(0, 0, math.rad(-30)),
			Color = ore.color:Lerp(WHITE, 0.4) })
	elseif shape == "mushroom" then
		p({ Size = Vector3.new(0.8, 1.6, 0.8), CFrame = CFrame.new(0, -0.9, 0), Color = ore.color:Lerp(WHITE, 0.65) })
		p({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2.8, 2.8), CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90)) })
		ball(2.2, Vector3.new(0, 0.35, 0))
		for i = 1, 6 do
			local a = i * 1.05
			ball(0.38, Vector3.new(math.cos(a) * 0.85, 0.75 + (i % 2) * 0.25, math.sin(a) * 0.85), { Color = WHITE, rainbow = false })
		end
	elseif shape == "rocket" then
		p({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 1.1, 1.1), CFrame = CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)) })
		ball(1.1, Vector3.new(0, 1.35, 0), { Color = ore.color:Lerp(Color3.fromRGB(255, 60, 60), 0.5) })
		p({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 0.5, 0.5), CFrame = CFrame.new(0, 0.5, 0.55) * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(90, 200, 255) })
		for i = 0, 2 do
			local spin = CFrame.Angles(0, math.rad(i * 120), 0)
			p({ ClassName = "WedgePart", Size = Vector3.new(0.15, 0.9, 0.7), CFrame = spin * CFrame.new(0, -0.9, 0.75),
				Color = ore.color:Lerp(Color3.fromRGB(255, 60, 60), 0.5) })
		end
		ball(0.9, Vector3.new(0, -1.45, 0), { Color = Color3.fromRGB(255, 160, 40) })
		ball(0.5, Vector3.new(0, -1.95, 0), { Color = Color3.fromRGB(255, 240, 120) })
	elseif shape == "crown" or shape == "trex" then
		local gold = if shape == "trex" then Color3.fromRGB(255, 200, 40) else ore.color
		local crownY = 1.5
		if shape == "trex" then
			-- The skull of a mighty T-Rex, facing forward
			local bone = Color3.fromRGB(240, 230, 205)
			local function bonePart(size, cf, color, material, class)
				return p({ ClassName = class, Size = size, CFrame = cf, Color = color or bone, Material = material or Enum.Material.SmoothPlastic })
			end
			bonePart(Vector3.new(2.3, 1.7, 2.0), CFrame.new(0, 0.4, -0.3)) -- back of the skull
			bonePart(Vector3.new(1.7, 1.2, 1.9), CFrame.new(0, 0.15, 1.4)) -- snout
			bonePart(Vector3.new(1.7, 0.7, 0.9), CFrame.new(0, 0.6, 2.6) * CFrame.Angles(0, math.pi, 0), nil, nil, "WedgePart") -- nose tip
			bonePart(Vector3.new(1.5, 0.5, 2.4), CFrame.new(0, -0.75, 1.1) * CFrame.Angles(math.rad(12), 0, 0)) -- lower jaw
			for _, side in ipairs({ -1, 1 }) do
				bonePart(Vector3.new(0.12, 0.6, 0.6), CFrame.new(side * 1.16, 0.65, 0.1), Color3.new(0, 0, 0)) -- eye socket
				ball(0.4, Vector3.new(side * 1.2, 0.65, 0.1), { Color = Color3.fromRGB(255, 30, 30) }) -- glowing eye
				bonePart(Vector3.new(0.1, 0.25, 0.35), CFrame.new(side * 0.45, 0.62, 2.62), Color3.new(0, 0, 0)) -- nostril
				for t = 0, 4 do -- a row of sharp teeth
					bonePart(Vector3.new(0.18, 0.4, 0.18), CFrame.new(side * 0.7, -0.35, 0.6 + t * 0.42) * CFrame.Angles(math.pi, 0, 0),
						WHITE, Enum.Material.Neon, "WedgePart")
				end
			end
			crownY = 1.55
		end
		-- A crown with jewelled points
		p({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.9, 1.9),
			CFrame = CFrame.new(0, crownY, -0.2) * CFrame.Angles(0, 0, math.rad(90)), Color = gold })
		for i = 0, 5 do
			local a = math.rad(i * 60)
			local pos = Vector3.new(math.cos(a) * 0.85, crownY + 0.55, -0.2 + math.sin(a) * 0.85)
			p({ ClassName = "WedgePart", Size = Vector3.new(0.3, 0.8, 0.45), CFrame = CFrame.new(pos) * CFrame.Angles(0, -a, 0), Color = gold })
			ball(0.28, pos + Vector3.new(0, 0.5, 0), { Color = Color3.fromHSV(i / 6, 0.7, 1), rainbow = true })
		end
	elseif shape == "abyss" then
		-- The Abyss Gem: jagged black crystals around a deep red heart, with an eye
		local obsidian = Color3.fromRGB(16, 10, 18)
		for i = 1, 9 do
			local spin = i * 0.7
			local tilt = CFrame.Angles(math.rad(math.sin(i * 1.7) * 38), spin, math.rad(math.cos(i * 1.3) * 38))
			local length = 1.5 + (i % 3) * 0.55
			p({ Size = Vector3.new(0.45, length, 0.45), CFrame = tilt * CFrame.new(0, length / 2 - 0.1, 0) * CFrame.Angles(0, math.rad(45), 0),
				Color = obsidian, Transparency = 0.05, Reflectance = 0.4 })
			local tip = 0.32
			p({ Size = Vector3.new(tip, tip, tip), CFrame = tilt * CFrame.new(0, length - 0.1, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
				Color = obsidian, Transparency = 0.05, Reflectance = 0.4 })
		end
		ball(1.7, Vector3.zero, { Color = Color3.fromRGB(150, 0, 20), Material = Enum.Material.Neon, Transparency = 0.15 })
		-- the eye that watches you
		ball(0.95, Vector3.new(0, 0.15, -0.75), { Color = Color3.fromRGB(225, 220, 205), Material = Enum.Material.SmoothPlastic, Transparency = 0 })
		ball(0.5, Vector3.new(0, 0.15, -1.1), { Color = Color3.fromRGB(255, 25, 25), Material = Enum.Material.Neon, Transparency = 0 })
		ball(0.22, Vector3.new(0, 0.15, -1.3), { Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic, Transparency = 0 })
	else
		-- A cluster of pointed crystals
		local crystals = {
			{ Vector3.new(0.9, 2.8, 0.9), CFrame.new(0, 0.2, 0) * CFrame.Angles(0, math.rad(45), math.rad(4)) },
			{ Vector3.new(0.7, 2.0, 0.7), CFrame.new(0.85, -0.3, 0.3) * CFrame.Angles(math.rad(-10), math.rad(30), math.rad(-28)) },
			{ Vector3.new(0.6, 1.7, 0.6), CFrame.new(-0.85, -0.4, -0.2) * CFrame.Angles(math.rad(12), math.rad(10), math.rad(30)) },
			{ Vector3.new(0.55, 1.4, 0.55), CFrame.new(0.1, -0.5, 0.95) * CFrame.Angles(math.rad(32), 0, math.rad(8)) },
		}
		for _, c in ipairs(crystals) do
			local size, cf = c[1], c[2]
			p({ Size = size, CFrame = cf })
			local w = size.X * 0.72
			p({ Size = Vector3.new(w, w, w), CFrame = cf * CFrame.new(0, size.Y / 2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
				Color = ore.color:Lerp(WHITE, 0.3) })
		end
	end

	-- A soft light deep inside, so the crystal glows from within like a real gem
	local core = Instance.new("Part")
	core.Name = "InnerGlow"
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.one * 1.1
	core.CFrame = CFrame.new()
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.CastShadow = false
	core.Material = Enum.Material.Neon
	core.Transparency = 0.35
	core.Color = ore.color:Lerp(WHITE, 0.35)
	core.Parent = model
	if ore.rainbow then
		core:SetAttribute("Rainbow", true)
		table.insert(rainbowParts, core)
	end

	return model, rainbowParts
end

return GemShapes
