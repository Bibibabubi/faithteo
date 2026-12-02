-- Cutscene
-- ========
-- The big celebration when you find something special.
--
-- What happens:
--   1. A white flash, the world blurs and the camera zooms in a little
--   2. A burst of sparkles and light where the block was
--   3. Light rays spin, confetti flies, and a 3D model of your find pops up
--      and spins, with a title like "EPIC FIND!"
--   4. Click (or wait) and everything fades back to normal
--
-- There are four levels, each bigger than the last: rare, epic, legendary, mythic.
-- Which ore gets which level is set in Config (the "cutscene" part of each ore).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Cutscene = {}

local player = Players.LocalPlayer
local playing = false
local queue = {}

local TIERS = {
	rare = { title = "RARE FIND!", color = Color3.fromRGB(255, 205, 60), duration = 2.2, rays = 8, confetti = 20, sparkles = 40 },
	epic = { title = "EPIC FIND!", color = Color3.fromRGB(205, 95, 255), duration = 3, rays = 12, confetti = 35, sparkles = 70 },
	legendary = { title = "LEGENDARY!", color = Color3.fromRGB(120, 230, 255), duration = 3.6, rays = 16, confetti = 55, sparkles = 110 },
	mythic = { title = "✦ MYTHIC ✦", color = Color3.fromRGB(255, 120, 255), duration = 4.5, rays = 20, confetti = 80, sparkles = 160, rainbow = true },
}

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 215, 60), Color3.fromRGB(120, 230, 255),
	Color3.fromRGB(150, 255, 140), Color3.fromRGB(205, 120, 255), Color3.new(1, 1, 1),
}

local function tween(object, seconds, goals, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goals)
	t:Play()
	return t
end

local function newPart(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for prop, value in pairs(props) do
		(p :: any)[prop] = value
	end
	p.Parent = parent
	return p
end

-- Builds the 3D model of the find that spins in the middle of the screen.
-- Returns the model and a list of its shiny parts (so rainbow ones can change colour).
local function buildTreasureModel(ore)
	local model = Instance.new("Model")
	local shiny = {}

	-- A chunk of rock for it to sit on
	newPart(model, { Size = Vector3.new(3, 1.2, 3), CFrame = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, math.rad(20), 0),
		Color = Color3.fromRGB(80, 74, 90), Material = Enum.Material.Slate })
	newPart(model, { Size = Vector3.new(2, 0.9, 2.2), CFrame = CFrame.new(0.6, -0.2, 0.4) * CFrame.Angles(0.2, math.rad(50), 0.1),
		Color = Color3.fromRGB(95, 88, 105), Material = Enum.Material.Slate })

	if ore.style == "gem" then
		-- A cluster of pointed crystals
		local crystals = {
			{ Vector3.new(0.9, 2.8, 0.9), CFrame.new(0, 1.2, 0) * CFrame.Angles(0, math.rad(45), math.rad(4)) },
			{ Vector3.new(0.7, 2.0, 0.7), CFrame.new(0.85, 0.7, 0.3) * CFrame.Angles(math.rad(-10), math.rad(30), math.rad(-28)) },
			{ Vector3.new(0.6, 1.7, 0.6), CFrame.new(-0.85, 0.6, -0.2) * CFrame.Angles(math.rad(12), math.rad(10), math.rad(30)) },
			{ Vector3.new(0.55, 1.4, 0.55), CFrame.new(0.1, 0.5, 0.95) * CFrame.Angles(math.rad(32), 0, math.rad(8)) },
			{ Vector3.new(0.5, 1.2, 0.5), CFrame.new(-0.2, 0.45, -0.95) * CFrame.Angles(math.rad(-30), 0, math.rad(-6)) },
		}
		for _, c in ipairs(crystals) do
			local size, cf = c[1], c[2]
			table.insert(shiny, newPart(model, { Size = size, CFrame = cf, Color = ore.color,
				Material = Enum.Material.SmoothPlastic, Reflectance = 0.25 }))
			-- a pointed tip on top of each crystal
			local w = size.X * 0.72
			table.insert(shiny, newPart(model, { Size = Vector3.new(w, w, w),
				CFrame = cf * CFrame.new(0, size.Y / 2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
				Color = ore.color:Lerp(Color3.new(1, 1, 1), 0.3), Material = Enum.Material.SmoothPlastic, Reflectance = 0.25 }))
		end
	else
		-- A pile of shiny nuggets
		for i = 1, 7 do
			local s = 0.7 + (i % 3) * 0.3
			local angle = i * 0.9
			table.insert(shiny, newPart(model, { Size = Vector3.new(s, s * 0.8, s),
				CFrame = CFrame.new(math.cos(angle) * 0.8, 0.3 + (i % 2) * 0.5, math.sin(angle) * 0.8) * CFrame.Angles(i, i * 2, i * 3),
				Color = ore.color, Material = Enum.Material.SmoothPlastic, Reflectance = 0.35 }))
		end
		table.insert(shiny, newPart(model, { Size = Vector3.new(1.3, 1.1, 1.3), CFrame = CFrame.new(0, 1.1, 0) * CFrame.Angles(0.4, 0.8, 0.2),
			Color = ore.color, Material = Enum.Material.SmoothPlastic, Reflectance = 0.35 }))
	end

	return model, shiny
end

-- Sparkles and a flash of light in the world, where the block was.
local function worldBurst(position, color, amount)
	local anchor = newPart(workspace, { Size = Vector3.one, Position = position, Transparency = 1, CanQuery = false, CanTouch = false })
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new(1.2, 0)
	emitter.Speed = NumberRange.new(12, 26)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Lifetime = NumberRange.new(0.6, 1.3)
	emitter.Rate = 0
	emitter.Parent = anchor
	emitter:Emit(amount)

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 30
	light.Brightness = 6
	light.Parent = anchor
	tween(light, 1.3, { Brightness = 0 })
	Debris:AddItem(anchor, 2.5)
end

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	for prop, value in pairs(props) do
		(l :: any)[prop] = value
	end
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = l
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = l
	l.Parent = parent
	return l, scale, stroke
end

local function run(ore, worldPosition)
	playing = true
	local tier = TIERS[ore.cutscene] or TIERS.rare
	local camera = workspace.CurrentCamera

	-- Freeze the player in place while it plays
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local saved
	if humanoid then
		saved = { humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight }
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
	end

	-- World effects: blur, zoom, sparkle burst
	local blur = Instance.new("BlurEffect")
	blur.Size = 0
	blur.Parent = camera
	tween(blur, 0.4, { Size = 18 })
	local startFov = camera.FieldOfView
	tween(camera, 0.45, { FieldOfView = startFov - 12 }, Enum.EasingStyle.Back)
	if worldPosition then
		worldBurst(worldPosition, ore.color, tier.sparkles)
	end

	-- The screen overlay
	local gui = Instance.new("ScreenGui")
	gui.Name = "RareFindCutscene"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	local backdrop = Instance.new("TextButton") -- a button, so a click can skip ahead
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = 1
	backdrop.ZIndex = 1
	backdrop.Parent = gui
	tween(backdrop, 0.4, { BackgroundTransparency = 0.4 })

	-- Spinning light rays
	local rays = {}
	for i = 1, tier.rays do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(30, 0)
		ray.BackgroundColor3 = tier.color
		ray.BorderSizePixel = 0
		ray.BackgroundTransparency = 1
		ray.Rotation = (i - 1) * 180 / tier.rays
		ray.ZIndex = 2
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = ray
		ray.Parent = gui
		tween(ray, 0.6, { Size = UDim2.fromOffset(30, 1500), BackgroundTransparency = 0.35 })
		table.insert(rays, ray)
	end

	-- A soft glowing circle behind the treasure
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromOffset(0, 0)
	glow.BackgroundColor3 = tier.color
	glow.BackgroundTransparency = 0.55
	glow.ZIndex = 3
	local glowCorner = Instance.new("UICorner")
	glowCorner.CornerRadius = UDim.new(0.5, 0)
	glowCorner.Parent = glow
	glow.Parent = gui
	tween(glow, 0.5, { Size = UDim2.fromOffset(380, 380) }, Enum.EasingStyle.Back)

	-- The spinning 3D treasure, shown in a "viewport" (a mini 3D window on the screen)
	local viewport = Instance.new("ViewportFrame")
	viewport.AnchorPoint = Vector2.new(0.5, 0.5)
	viewport.Position = UDim2.fromScale(0.5, 0.5)
	viewport.Size = UDim2.fromOffset(0, 0)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(200, 200, 210)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-1, -2, -1)
	viewport.ZIndex = 4
	viewport.Parent = gui
	local model, shiny = buildTreasureModel(ore)
	model.Parent = viewport
	local viewCamera = Instance.new("Camera")
	viewCamera.FieldOfView = 35
	viewCamera.CFrame = CFrame.lookAt(Vector3.new(0, 1.8, 8.5), Vector3.new(0, 0.7, 0))
	viewCamera.Parent = viewport
	viewport.CurrentCamera = viewCamera
	tween(viewport, 0.55, { Size = UDim2.fromOffset(340, 340) }, Enum.EasingStyle.Back)

	-- Words
	local title, titleScale = label(gui, {
		Text = tier.title, TextColor3 = tier.color, ZIndex = 5,
		Position = UDim2.new(0.5, 0, 0.5, -205), Size = UDim2.fromOffset(700, 80),
	})
	local nameText, nameScale = label(gui, {
		Text = string.upper(ore.name), TextColor3 = ore.color, ZIndex = 5,
		Position = UDim2.new(0.5, 0, 0.5, 200), Size = UDim2.fromOffset(600, 58),
	})
	local valueText, valueScale = label(gui, {
		Text = ("Worth %d coins each!"):format(ore.value), ZIndex = 5,
		Position = UDim2.new(0.5, 0, 0.5, 250), Size = UDim2.fromOffset(600, 32),
	})
	local hint, hintScale = label(gui, {
		Text = "Click to continue", TextTransparency = 1, ZIndex = 5,
		Position = UDim2.new(0.5, 0, 1, -50), Size = UDim2.fromOffset(400, 26),
	})
	hintScale.Scale = 1
	tween(titleScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.25, function()
		tween(nameScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	task.delay(0.45, function()
		tween(valueScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	task.delay(1.2, function()
		if hint.Parent then
			tween(hint, 0.4, { TextTransparency = 0.2 })
		end
	end)

	-- Confetti
	for _ = 1, tier.confetti do
		local piece = Instance.new("Frame")
		local size = math.random(8, 16)
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromScale(0.5, 0.5)
		piece.Size = UDim2.fromOffset(size, size * 0.6)
		piece.BackgroundColor3 = CONFETTI_COLORS[math.random(1, #CONFETTI_COLORS)]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 6
		piece.Parent = gui
		local angle = math.random() * math.pi * 2
		local distance = math.random(200, 560)
		tween(piece, 0.9 + math.random() * 0.8, {
			Position = UDim2.new(0.5, math.cos(angle) * distance, 0.5, math.sin(angle) * distance + 90),
			Rotation = piece.Rotation + math.random(-360, 360),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quint)
	end

	-- A quick white flash on top of everything
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0.1
	flash.ZIndex = 10
	flash.Parent = gui
	tween(flash, 0.5, { BackgroundTransparency = 1 })

	-- Animate every frame: spin the treasure, turn the rays, pulse the glow
	local start = os.clock()
	local connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		model:PivotTo(CFrame.new(0, math.sin(t * 2) * 0.15, 0) * CFrame.Angles(0, t * 1.6, 0))
		for i, ray in ipairs(rays) do
			ray.Rotation = (i - 1) * 180 / tier.rays + t * 25
		end
		if t > 0.5 then
			local pulse = 380 + math.sin(t * 4) * 20
			glow.Size = UDim2.fromOffset(pulse, pulse)
		end
		if tier.rainbow then
			local colour = Color3.fromHSV((t * 0.4) % 1, 0.65, 1)
			title.TextColor3 = colour
			nameText.TextColor3 = colour
			glow.BackgroundColor3 = colour
			for _, p in ipairs(shiny) do
				p.Color = colour
			end
			for _, ray in ipairs(rays) do
				ray.BackgroundColor3 = colour
			end
		end
	end)

	-- Wait until time runs out, or the player clicks (after a short moment)
	local finished = false
	backdrop.Activated:Connect(function()
		if os.clock() - start > 0.8 then
			finished = true
		end
	end)
	while not finished and os.clock() - start < tier.duration do
		task.wait()
	end

	-- Fade everything away
	tween(backdrop, 0.35, { BackgroundTransparency = 1 })
	tween(glow, 0.35, { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0) })
	tween(viewport, 0.3, { Size = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	for _, ray in ipairs(rays) do
		tween(ray, 0.35, { BackgroundTransparency = 1 })
	end
	for _, s in ipairs({ titleScale, nameScale, valueScale, hintScale }) do
		tween(s, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end
	tween(blur, 0.35, { Size = 0 })
	tween(camera, 0.35, { FieldOfView = startFov })
	task.wait(0.4)

	connection:Disconnect()
	gui:Destroy()
	blur:Destroy()
	camera.FieldOfView = startFov
	if humanoid and saved and humanoid.Parent then
		humanoid.WalkSpeed = saved[1]
		humanoid.JumpPower = saved[2]
		humanoid.JumpHeight = saved[3]
	end
	playing = false
end

-- Call this to celebrate a find. If one is already playing, the next waits its turn.
function Cutscene.Play(oreId, worldPosition)
	local ore = Config.OreById[oreId]
	if not ore then
		return
	end
	if playing then
		table.insert(queue, ore)
		return
	end
	task.spawn(function()
		run(ore, worldPosition)
		while #queue > 0 do
			run(table.remove(queue, 1), nil)
		end
	end)
end

function Cutscene.IsPlaying()
	return playing
end

return Cutscene
