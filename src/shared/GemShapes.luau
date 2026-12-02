-- GemShapes
-- =========
-- Builds the special glowing shape for a gem, so each one looks like its name:
--   star  -> Starfall Shard     flame -> Phoenix Ember    orb   -> Nebula Orb
--   eye   -> Dragon Eye         heart -> Qurora Heart     ring  -> Ouroboros Gem
--   pearl -> Void Pearl         fang  -> Crystal Aura Fang
--   tiki  -> Tiki Tiki Funk
-- Gems without a shape get a cluster of pointed crystals.
--
-- The same shapes are used in the mine, in your hand, on the farm and in the
-- cutscenes. Each shape is about 4 studs tall, centred on (0, 0, 0).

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
		part.Material = Enum.Material.Neon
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

	return model, rainbowParts
end

return GemShapes
