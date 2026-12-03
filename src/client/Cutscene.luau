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
-- There are seven levels, each bigger than the last:
--   rare, epic, legendary, mythic, secret, unknown (???) and qurora.
-- Which ore gets which level is set in Config (the "cutscene" part of each ore).
--
-- Qurora gets its own opening: the screen goes black, the ground shakes,
-- a heartbeat "?" pulses, cracks spread across the screen... and then
-- everything EXPLODES into light.
--
-- Tiki Tiki Funk: the screen goes black and asks "what's that sound?", the
-- ground shakes, and you go flying through space past streaking stars and
-- glowing nebulas before the big reveal.
--
-- CROWN T-REX, the rarest thing of all, gets a whole movie:
--   1. a journey from a tiny seed on Earth out to the edge of the universe
--   2. ...then emptiness
--   3. distorted shapes and circling colours, flashing black and white,
--      then rainbow, then red, yellow and orange
--   4. the Crown T-Rex sealed inside a glowing ball: TAP to crack it open
--   5. it SHATTERS, the T-Rex roars, and the biggest reveal in the game
--
-- PARTY GEM, the most overpowered gem, gets a CONCERT: the crowd, a countdown,
-- then the drop: sweeping spotlights, lasers, disco-ball sparkles, confetti.
--
-- FLASHING LIGHTS SAFETY: before the Crown T-Rex and Party Gem cutscenes, a
-- warning screen lets the player pick the flashing version or a calm version
-- (calm is chosen automatically if nobody answers). Even the flashing version
-- never flashes more than 3 times a second.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local GemShapes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GemShapes"))

local Cutscene = {}

local player = Players.LocalPlayer
local playing = false
local queue = {}

local TIERS = {
	rare = { title = "RARE FIND!", color = Color3.fromRGB(255, 205, 60), duration = 2.2, rays = 8, confetti = 20, sparkles = 40 },
	epic = { title = "EPIC FIND!", color = Color3.fromRGB(205, 95, 255), duration = 3, rays = 12, confetti = 35, sparkles = 70 },
	legendary = { title = "LEGENDARY!", color = Color3.fromRGB(120, 230, 255), duration = 3.6, rays = 16, confetti = 55, sparkles = 110 },
	mythic = { title = "✦ MYTHIC ✦", color = Color3.fromRGB(255, 120, 255), duration = 4.5, rays = 20, confetti = 80, sparkles = 160, rainbow = true },
	secret = { title = "SECRET FIND", color = Color3.fromRGB(120, 255, 225), duration = 5, rays = 22, confetti = 80, sparkles = 180,
		dark = true, shake = 0.35, rings = true },
	unknown = { title = "???", color = Color3.fromRGB(255, 40, 200), duration = 5.5, rays = 24, confetti = 90, sparkles = 200,
		dark = true, shake = 0.6, rings = true, glitch = true },
	qurora = { title = "✦ QURORA ✦", color = Color3.fromRGB(255, 150, 255), duration = 10, rays = 36, confetti = 90, sparkles = 400,
		rainbow = true, dark = true, shake = 1, rings = true, intro = "qurora", letters = true, waves = 3, big = true,
		subtitle = "THE RAREST THING EVER FOUND IN GEM BURROW" },
	tiki = { title = "🎵 TIKI TIKI FUNK 🎵", color = Color3.fromRGB(255, 190, 60), duration = 12, rays = 40, confetti = 100, sparkles = 500,
		rainbow = true, dark = true, shake = 1.2, rings = true, intro = "tiki", letters = true, waves = 4, big = true, beat = true,
		subtitle = "THE FUNKIEST, RAREST TREASURE IN THE WHOLE UNIVERSE" },
	funky = { title = "🎵 FUNKY FIND! 🎵", color = Color3.fromRGB(255, 200, 60), duration = 7, rays = 30, confetti = 90, sparkles = 300,
		rainbow = true, dark = true, shake = 0.8, rings = true, beat = true, waves = 2, big = true },
	primordial = { title = "🦖 PRIMORDIAL 🦖", color = Color3.fromRGB(255, 110, 40), duration = 8, rays = 32, confetti = 100, sparkles = 350,
		dark = true, shake = 1.2, rings = true, letters = true, waves = 3, big = true,
		subtitle = "A TREASURE FROM THE AGE OF THE DINOSAURS" },
	trex = { title = "👑 CROWN T-REX 👑", color = Color3.fromRGB(255, 200, 40), duration = 14, rays = 48, confetti = 120, sparkles = 800,
		rainbow = true, dark = true, shake = 1.5, rings = true, intro = "trex", letters = true, waves = 5, big = true, beat = true,
		flashing = true, subtitle = "THE KING OF EVERY TREASURE THAT HAS EVER EXISTED" },
	partyrare = { title = "🎉 PARTY FIND! 🎉", color = Color3.fromRGB(255, 90, 220), duration = 8, rays = 34, confetti = 110, sparkles = 400,
		rainbow = true, dark = true, shake = 0.8, rings = true, beat = true, waves = 3, big = true },
	party = { title = "🪩 PARTY GEM 🪩", color = Color3.fromRGB(255, 90, 220), duration = 15, rays = 48, confetti = 140, sparkles = 900,
		rainbow = true, dark = true, shake = 1, rings = true, intro = "party", letters = true, waves = 6, big = true, beat = true,
		flashing = true, subtitle = "THE MOST OVERPOWERED TREASURE IN THE GAME. LET'S PARTY!" },
}

-- FLASHING LIGHTS WARNING ------------------------------------------------------------
-- Asked once per play session; the answer is remembered until you leave.
local flashChoice = nil -- "flashing" or "calm"

local function askAboutFlashing(gui)
	if flashChoice then
		return flashChoice
	end
	local screen = Instance.new("Frame")
	screen.Size = UDim2.fromScale(1, 1)
	screen.BackgroundColor3 = Color3.new(0, 0, 0)
	screen.ZIndex = 30
	screen.Parent = gui
	local function text(content, y, height, size, color)
		local t = Instance.new("TextLabel")
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.new(0.5, 0, 0.5, y)
		t.Size = UDim2.fromOffset(640, height)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBold
		t.TextSize = size
		t.TextWrapped = true
		t.TextColor3 = color
		t.Text = content
		t.ZIndex = 31
		t.Parent = screen
	end
	text("⚠️ FLASHING LIGHTS WARNING ⚠️", -170, 44, 32, Color3.fromRGB(255, 220, 60))
	text("This celebration has flashing lights and fast colour changes.\n\nIf flashing lights can affect you or make you feel unwell "
		.. "(for example if you have photosensitive epilepsy), please pick the calm version.", -110, 120, 18, Color3.new(1, 1, 1))
	local chosen = nil
	local function choice(label, x, color, value)
		local b = Instance.new("TextButton")
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.5, x, 0.5, 40)
		b.Size = UDim2.fromOffset(280, 56)
		b.BackgroundColor3 = color
		b.Font = Enum.Font.FredokaOne
		b.TextSize = 22
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Text = label
		b.ZIndex = 31
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = b
		b.Parent = screen
		b.Activated:Connect(function()
			chosen = value
		end)
	end
	choice("😌 Calm version (no flashing)", -150, Color3.fromRGB(60, 140, 90), "calm")
	choice("🎉 Show the flashing lights", 150, Color3.fromRGB(200, 60, 160), "flashing")
	text("If you don't choose, the calm version plays in 15 seconds.", 112, 24, 14, Color3.fromRGB(170, 170, 190))
	local start = os.clock()
	while not chosen and os.clock() - start < 15 do
		task.wait(0.05)
	end
	screen:Destroy()
	flashChoice = chosen or "calm"
	return flashChoice
end

local GLITCH_CHARS = { "!", "@", "#", "$", "%", "&", "?", "▓", "▒", "░", "█", "*" }
local function glitchText(length)
	local out = {}
	for i = 1, length do
		out[i] = GLITCH_CHARS[math.random(1, #GLITCH_CHARS)]
	end
	return table.concat(out)
end

local function formatNumber(n)
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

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

	if ore.shape then
		-- Gems with a special shape show off that shape
		local shape, rainbowParts = GemShapes.Build(ore)
		shape:ScaleTo(1.15)
		shape:PivotTo(CFrame.new(0, 1.6, 0))
		for _, part in ipairs(shape:GetChildren()) do
			part.Parent = model
		end
		shape:Destroy()
		return model, rainbowParts
	end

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

local function run(ore, worldPosition, sizeId, mutationId)
	playing = true
	local size = Config.SizeById[sizeId or ""]
	local mutation = Config.MutationById[mutationId or ""]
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
	tween(backdrop, 0.4, { BackgroundTransparency = if tier.dark then 0.15 else 0.4 })

	-- Camera shake (for the very rare tiers)
	local shake = 0
	local shakeName = "GemCutsceneShake"
	RunService:BindToRenderStep(shakeName, Enum.RenderPriority.Camera.Value + 1, function()
		if shake > 0 then
			local a = shake * 0.025
			camera.CFrame *= CFrame.Angles((math.random() - 0.5) * a, (math.random() - 0.5) * a, (math.random() - 0.5) * a)
		end
	end)

	-- QURORA ONLY: the black-out, the heartbeat and the cracks
	-- TIKI TIKI FUNK ONLY: "what's that sound?", shaking, then flying through space
	local warping = false

	-- Safety first: ask before anything flashes
	local flashy = false
	if tier.flashing then
		flashy = askAboutFlashing(gui) == "flashing"
	end

	-- PARTY GEM ONLY: the concert
	local partyConnection = nil
	if tier.intro == "party" then
		local WHITE = Color3.new(1, 1, 1)
		backdrop.BackgroundTransparency = 0
		backdrop.BackgroundColor3 = Color3.new(0, 0, 0)

		-- The crowd: a row of heads and shoulders at the bottom of the screen
		local crowd = {}
		for i = 1, 26 do
			local person = Instance.new("Frame")
			person.AnchorPoint = Vector2.new(0.5, 1)
			person.Size = UDim2.fromOffset(56, 70)
			person.Position = UDim2.new((i - 0.5) / 26, 0, 1, 20)
			person.BackgroundColor3 = Color3.fromRGB(12, 10, 20)
			person.BorderSizePixel = 0
			person.ZIndex = 8
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.45, 0)
			corner.Parent = person
			local head = Instance.new("Frame")
			head.AnchorPoint = Vector2.new(0.5, 1)
			head.Position = UDim2.new(0.5, 0, 0, 6)
			head.Size = UDim2.fromOffset(34, 34)
			head.BackgroundColor3 = person.BackgroundColor3
			head.BorderSizePixel = 0
			head.ZIndex = 8
			local headCorner = Instance.new("UICorner")
			headCorner.CornerRadius = UDim.new(0.5, 0)
			headCorner.Parent = head
			head.Parent = person
			person.Parent = gui
			table.insert(crowd, person)
		end

		local shout, shoutScale = label(gui, {
			Text = "🎤 IS EVERYBODY READY?!", TextColor3 = Color3.fromRGB(255, 220, 255), ZIndex = 9,
			Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(760, 80),
		})
		tween(shoutScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		task.wait(1.6)
		for _, number in ipairs({ "3", "2", "1" }) do
			shout.Text = number
			shoutScale.Scale = 1.6
			tween(shoutScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			shake = 0.8
			task.wait(0.65)
		end
		shout.Text = "🪩 LET'S PARTY!!! 🪩"
		shoutScale.Scale = 1.8
		tween(shoutScale, 0.5, { Scale = 1.1 }, Enum.EasingStyle.Back)
		shake = 2.5

		-- THE DROP: spotlights, lasers and disco sparkles
		local spotlights = {}
		for i = 1, 6 do
			local beam = Instance.new("Frame")
			beam.AnchorPoint = Vector2.new(0.5, 0)
			beam.Position = UDim2.new((i - 0.5) / 6, 0, 0, -20)
			beam.Size = UDim2.fromOffset(130, 1400)
			beam.BackgroundColor3 = Color3.fromHSV(i / 6, 0.6, 1)
			beam.BorderSizePixel = 0
			beam.ZIndex = 2
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90
			fade.Transparency = NumberSequence.new(0.35, 1)
			fade.Parent = beam
			beam.Parent = gui
			table.insert(spotlights, beam)
		end
		local lasers = {}
		for i = 1, 8 do
			local laser = Instance.new("Frame")
			laser.AnchorPoint = Vector2.new(0.5, 1)
			laser.Position = UDim2.new(0.5, 0, 1, 0)
			laser.Size = UDim2.fromOffset(4, 1600)
			laser.BackgroundColor3 = Color3.fromHSV(i / 8, 1, 1)
			laser.BorderSizePixel = 0
			laser.ZIndex = 3
			laser.Parent = gui
			table.insert(lasers, laser)
		end
		local specks = {}
		for i = 1, 40 do
			local speck = Instance.new("Frame")
			speck.AnchorPoint = Vector2.new(0.5, 0.5)
			speck.Size = UDim2.fromOffset(8, 8)
			speck.BackgroundColor3 = WHITE
			speck.BorderSizePixel = 0
			speck.ZIndex = 4
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = speck
			speck.Parent = gui
			table.insert(specks, { frame = speck, radius = math.random(120, 520), angle = math.random() * math.pi * 2, speed = 0.4 + math.random() * 0.4 })
		end

		local partyStart = os.clock()
		partyConnection = RunService.RenderStepped:Connect(function()
			local t = os.clock() - partyStart
			for i, beam in ipairs(spotlights) do
				beam.Rotation = math.sin(t * 1.3 + i) * 35
				beam.BackgroundColor3 = Color3.fromHSV((i / 6 + t * 0.1) % 1, 0.6, 1)
			end
			for i, laser in ipairs(lasers) do
				laser.Rotation = math.sin(t * 0.9 + i * 0.8) * 60
			end
			for _, s in ipairs(specks) do
				s.angle += s.speed * 0.016
				s.frame.Position = UDim2.new(0.5, math.cos(s.angle) * s.radius, 0.45, math.sin(s.angle) * s.radius * 0.6)
			end
			for i, person in ipairs(crowd) do
				-- everyone bounces to the beat (2 bounces a second)
				person.Position = UDim2.new((i - 0.5) / #crowd, 0, 1, 20 - math.abs(math.sin(t * math.pi * 2 + i * 0.4)) * 16)
			end
			if flashy then
				-- party strobe: 2.5 flashes a second (under the 3-per-second safety limit)
				local on = (t * 2.5) % 1 < 0.5
				backdrop.BackgroundColor3 = if on then Color3.fromHSV((math.floor(t * 2.5) * 0.17) % 1, 0.8, 0.55) else Color3.new(0, 0, 0)
			else
				-- calm: the colour drifts slowly, no flashing
				backdrop.BackgroundColor3 = Color3.fromHSV((t * 0.05) % 1, 0.7, 0.18)
			end
		end)

		-- Confetti cannons from both corners
		for k = 1, 40 do
			local piece = Instance.new("Frame")
			local fromLeft = k % 2 == 0
			piece.AnchorPoint = Vector2.new(0.5, 0.5)
			piece.Position = UDim2.new(if fromLeft then 0 else 1, 0, 1, 0)
			piece.Size = UDim2.fromOffset(12, 7)
			piece.BackgroundColor3 = Color3.fromHSV(math.random(), 0.8, 1)
			piece.BorderSizePixel = 0
			piece.ZIndex = 9
			piece.Parent = gui
			tween(piece, 1.4 + math.random() * 0.6, {
				Position = UDim2.new(if fromLeft then math.random(10, 60) / 100 else math.random(40, 90) / 100, 0, math.random(5, 50) / 100, 0),
				Rotation = math.random(-720, 720),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Quint)
			Debris:AddItem(piece, 2.2)
		end
		task.wait(2.2)
		tween(shout, 0.4, { TextTransparency = 1 })
		Debris:AddItem(shout, 0.5)
		backdrop.BackgroundTransparency = 0.05
	end

	-- CROWN T-REX ONLY: the movie
	if tier.intro == "trex" then
		local WHITE = Color3.new(1, 1, 1)
		backdrop.BackgroundTransparency = 0
		backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
		local cap, capScale = label(gui, {
			Text = "", TextColor3 = Color3.fromRGB(230, 230, 240), ZIndex = 9,
			Position = UDim2.new(0.5, 0, 0.8, 0), Size = UDim2.fromOffset(700, 44),
		})
		capScale.Scale = 1

		-- Stars rushing past, like flying through space
		warping = true
		task.spawn(function()
			while warping and gui.Parent do
				for _ = 1, 3 do
					local angle = math.random() * math.pi * 2
					local s = Instance.new("Frame")
					s.AnchorPoint = Vector2.new(0.5, 0.5)
					s.Position = UDim2.new(0.5, math.cos(angle) * 20, 0.45, math.sin(angle) * 20)
					s.Size = UDim2.fromOffset(3, 2)
					s.Rotation = math.deg(angle)
					s.BorderSizePixel = 0
					s.BackgroundColor3 = WHITE
					s.ZIndex = 2
					s.Parent = gui
					local d = math.random(600, 1100)
					tween(s, 0.7, { Position = UDim2.new(0.5, math.cos(angle) * d, 0.45, math.sin(angle) * d), Size = UDim2.fromOffset(60, 2) },
						Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					Debris:AddItem(s, 0.8)
				end
				task.wait(0.03)
			end
		end)

		-- 1. FROM EARTH TO THE UNIVERSE
		local journey = {
			{ "🌱", "a tiny seed...", Color3.fromRGB(15, 35, 15) },
			{ "🌳", "a forest...", Color3.fromRGB(15, 45, 20) },
			{ "🏔️", "the mountains...", Color3.fromRGB(35, 40, 55) },
			{ "🌋", "a volcano...", Color3.fromRGB(70, 20, 10) },
			{ "🌊", "the oceans...", Color3.fromRGB(10, 30, 70) },
			{ "🌍", "the whole Earth...", Color3.fromRGB(10, 25, 55) },
			{ "🌕", "the Moon...", Color3.fromRGB(30, 30, 40) },
			{ "☀️", "the Sun...", Color3.fromRGB(80, 45, 0) },
			{ "🪐", "the planets...", Color3.fromRGB(40, 20, 60) },
			{ "🌌", "the galaxy...", Color3.fromRGB(25, 10, 50) },
			{ "✨", "the whole universe...", Color3.fromRGB(5, 5, 20) },
		}
		for i, step in ipairs(journey) do
			local thing, thingScale = label(gui, { Text = step[1], ZIndex = 7, Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(240, 240) })
			thingScale.Scale = 0.15
			tween(thingScale, 0.8, { Scale = 3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tween(thing, 0.8, { TextTransparency = 1, Rotation = math.random(-40, 40) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(thing, 0.9)
			cap.Text = step[2]
			tween(backdrop, 0.5, { BackgroundColor3 = step[3] })
			shake = 0.15 + i * 0.06
			task.wait(0.65)
		end

		-- 2. EMPTINESS
		warping = false
		shake = 0
		cap.Text = ""
		tween(backdrop, 0.6, { BackgroundColor3 = Color3.new(0, 0, 0) })
		task.wait(1.1)
		cap.Text = "...nothing."
		cap.TextTransparency = 1
		tween(cap, 0.9, { TextTransparency = 0.3 })
		task.wait(1.9)
		cap.Text = "something is waking up..."

		-- 3. DISTORTED SHAPES AND CIRCLING COLOURS
		local orbiters = {}
		for i = 1, 12 do
			local o = Instance.new("Frame")
			o.AnchorPoint = Vector2.new(0.5, 0.5)
			o.Size = UDim2.fromOffset(54, 54)
			o.BorderSizePixel = 0
			o.ZIndex = 5
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = o
			o.Parent = gui
			table.insert(orbiters, o)
		end
		local shapes = {}
		local spinStart = os.clock()
		local spin = RunService.RenderStepped:Connect(function()
			local t = os.clock() - spinStart
			for i, o in ipairs(orbiters) do
				local a = t * (1.5 + t * 0.7) + (i / #orbiters) * math.pi * 2
				local r = 150 + math.sin(t * 3 + i) * 50
				o.Position = UDim2.new(0.5, math.cos(a) * r, 0.45, math.sin(a) * r)
				o.BackgroundColor3 = Color3.fromHSV((i / #orbiters + t * 0.5) % 1, 0.8, 1)
			end
			for _, s in ipairs(shapes) do
				if s.Parent then
					local w = s:GetAttribute("W")
					s.Rotation += 4
					s.Size = UDim2.fromOffset(w * (1 + 0.5 * math.sin(t * 7 + w)), w * (1 + 0.5 * math.cos(t * 5 + w)))
				end
			end
		end)
		local palettes = {
			{ Color3.new(0, 0, 0), WHITE, Color3.new(0, 0, 0), WHITE, Color3.new(0, 0, 0), WHITE },
			{ Color3.fromHSV(0, 0.8, 0.9), Color3.fromHSV(0.12, 0.8, 0.9), Color3.fromHSV(0.3, 0.8, 0.8),
				Color3.fromHSV(0.55, 0.8, 0.9), Color3.fromHSV(0.7, 0.8, 0.9), Color3.fromHSV(0.85, 0.8, 0.9) },
			{ Color3.fromRGB(200, 20, 10), Color3.fromRGB(255, 200, 0), Color3.fromRGB(255, 120, 0),
				Color3.fromRGB(230, 30, 0), Color3.fromRGB(255, 220, 40), Color3.fromRGB(255, 90, 0) },
		}
		if not flashy then
			table.remove(palettes, 1) -- calm version: no black-and-white flashing
		end
		for _, palette in ipairs(palettes) do
			for _, colour in ipairs(palette) do
				if flashy then
					backdrop.BackgroundColor3 = colour
				else
					tween(backdrop, 0.5, { BackgroundColor3 = colour:Lerp(Color3.new(0, 0, 0), 0.5) }) -- gentle fade
				end
				for _ = 1, 3 do
					local s = Instance.new("Frame")
					local w = math.random(40, 170)
					s:SetAttribute("W", w)
					s.AnchorPoint = Vector2.new(0.5, 0.5)
					s.Position = UDim2.fromScale(math.random(5, 95) / 100, math.random(5, 95) / 100)
					s.Size = UDim2.fromOffset(w, w)
					s.Rotation = math.random(0, 360)
					s.BorderSizePixel = 0
					s.BackgroundColor3 = Color3.new(1 - colour.R, 1 - colour.G, 1 - colour.B):Lerp(Color3.fromHSV(math.random(), 0.8, 1), 0.5)
					s.BackgroundTransparency = 0.2
					s.ZIndex = 4
					if math.random() < 0.5 then
						local corner = Instance.new("UICorner")
						corner.CornerRadius = UDim.new(math.random(10, 50) / 100, 0)
						corner.Parent = s
					end
					s.Parent = gui
					table.insert(shapes, s)
					Debris:AddItem(s, 3)
				end
				shake = math.min(shake + 0.07, 1.4)
				task.wait(if flashy then 0.34 else 0.55) -- at most 3 changes a second
			end
		end
		cap.Text = ""

		-- 4. THE T-REX SEALED IN A BALL: TAP TO BREAK IT
		tween(backdrop, 0.5, { BackgroundColor3 = Color3.fromRGB(25, 8, 0) })
		shake = 0.3
		local ballView = Instance.new("ViewportFrame")
		ballView.AnchorPoint = Vector2.new(0.5, 0.5)
		ballView.Position = UDim2.fromScale(0.5, 0.45)
		ballView.Size = UDim2.fromOffset(0, 0)
		ballView.BackgroundTransparency = 1
		ballView.Ambient = Color3.fromRGB(210, 200, 190)
		ballView.LightColor = WHITE
		ballView.LightDirection = Vector3.new(-1, -2, -1)
		ballView.ZIndex = 6
		ballView.Parent = gui
		local trexModel = buildTreasureModel(ore)
		trexModel.Parent = ballView
		local orb = Instance.new("Part")
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.one * 8
		orb.Position = Vector3.new(0, 1, 0)
		orb.Color = Color3.fromRGB(255, 220, 150)
		orb.Material = Enum.Material.SmoothPlastic
		orb.Transparency = 0.55
		orb.Anchored = true
		orb.Parent = ballView
		local ballCamera = Instance.new("Camera")
		ballCamera.FieldOfView = 40
		ballCamera.CFrame = CFrame.lookAt(Vector3.new(0, 2, 13), Vector3.new(0, 1, 0))
		ballCamera.Parent = ballView
		ballView.CurrentCamera = ballCamera
		tween(ballView, 0.7, { Size = UDim2.fromOffset(400, 400) }, Enum.EasingStyle.Back)

		local tapText, tapScale = label(gui, {
			Text = "👆 TAP THE SCREEN TO BREAK IT! 👆", TextColor3 = Color3.fromRGB(255, 220, 120), ZIndex = 9,
			Position = UDim2.new(0.5, 0, 0.84, 0), Size = UDim2.fromOffset(640, 48),
		})
		tween(tapScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)

		local HITS_NEEDED = 6
		local hits = 0
		local cracks = {}
		local tapConnection = backdrop.Activated:Connect(function()
			hits += 1
			shake = 0.8 + hits * 0.35
			orb.Color = orb.Color:Lerp(WHITE, 0.25)
			orb.Transparency = math.max(0.2, orb.Transparency - 0.06)
			for _ = 1, 3 do
				local crack = Instance.new("Frame")
				crack.AnchorPoint = Vector2.new(0, 0.5)
				crack.Position = UDim2.fromScale(0.5, 0.45)
				crack.Size = UDim2.fromOffset(0, 3)
				crack.Rotation = math.random(0, 360)
				crack.BackgroundColor3 = WHITE
				crack.BorderSizePixel = 0
				crack.ZIndex = 8
				crack.Parent = gui
				tween(crack, 0.15, { Size = UDim2.fromOffset(math.random(80, 200) * (0.5 + hits / HITS_NEEDED), 3) })
				table.insert(cracks, crack)
			end
			ballView.Size = UDim2.fromOffset(440, 440)
			tween(ballView, 0.25, { Size = UDim2.fromOffset(400, 400) }, Enum.EasingStyle.Back)
			tapText.Text = ("CRACK! %d more!"):format(math.max(0, HITS_NEEDED - hits))
		end)
		local waitStart = os.clock()
		while hits < HITS_NEEDED and os.clock() - waitStart < 12 do
			local t = os.clock() - waitStart
			trexModel:PivotTo(CFrame.new(0, math.sin(t * 2) * 0.2, 0) * CFrame.Angles(0, t * 0.9, 0))
			orb.Size = Vector3.one * (8 + math.sin(t * 6) * 0.25)
			shake = math.max(0.3, shake - 0.05)
			task.wait()
		end
		tapConnection:Disconnect()

		-- 5. SHATTER!
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = WHITE
		flash.ZIndex = 10
		flash.Parent = gui
		tween(flash, 0.9, { BackgroundTransparency = 1 })
		Debris:AddItem(flash, 1)
		for _ = 1, 90 do
			local shard = Instance.new("Frame")
			local angle = math.random() * math.pi * 2
			shard.AnchorPoint = Vector2.new(0.5, 0.5)
			shard.Position = UDim2.new(0.5, math.cos(angle) * 60, 0.45, math.sin(angle) * 60)
			shard.Size = UDim2.fromOffset(math.random(10, 34), math.random(6, 18))
			shard.Rotation = math.random(0, 360)
			shard.BackgroundColor3 = if math.random() < 0.5 then WHITE else Color3.fromRGB(255, math.random(150, 230), 100)
			shard.BorderSizePixel = 0
			shard.ZIndex = 9
			shard.Parent = gui
			local d = math.random(400, 1100)
			tween(shard, 1 + math.random() * 0.8, {
				Position = UDim2.new(0.5, math.cos(angle) * d, 0.45, math.sin(angle) * d + 150),
				Rotation = shard.Rotation + math.random(-720, 720),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Quint)
			Debris:AddItem(shard, 2)
		end
		spin:Disconnect()
		for _, thing in ipairs(orbiters) do
			thing:Destroy()
		end
		for _, thing in ipairs(cracks) do
			thing:Destroy()
		end
		ballView:Destroy()
		tapText:Destroy()
		cap:Destroy()
		shake = 3
		tween(camera, 0.3, { FieldOfView = startFov + 20 }, Enum.EasingStyle.Back)

		local roar, roarScale = label(gui, {
			Text = "ROOOAAAARRR!!!", TextColor3 = Color3.fromRGB(255, 80, 30), ZIndex = 9,
			Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(900, 150),
		})
		tween(roarScale, 0.35, { Scale = 1.3 }, Enum.EasingStyle.Back)
		task.wait(1.1)
		tween(roar, 0.4, { TextTransparency = 1 })
		Debris:AddItem(roar, 0.5)
		backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
		backdrop.BackgroundTransparency = 0.1
	end

	if tier.intro == "tiki" then
		backdrop.BackgroundTransparency = 0
		local question, questionScale = label(gui, {
			Text = "what's that sound?", TextColor3 = Color3.fromRGB(255, 230, 160), ZIndex = 7,
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 70),
		})
		tween(questionScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)

		-- Music notes drifting up the screen
		for i = 1, 10 do
			task.delay(i * 0.18, function()
				if not gui.Parent then
					return
				end
				local note = label(gui, {
					Text = if i % 2 == 0 then "🎵" else "🎶", ZIndex = 6,
					Position = UDim2.new(math.random(10, 90) / 100, 0, 1, 40), Size = UDim2.fromOffset(50, 50),
				})
				note:FindFirstChildOfClass("UIScale").Scale = 1
				tween(note, 2.2, { Position = UDim2.new(note.Position.X.Scale, math.random(-80, 80), -0.1, 0), Rotation = math.random(-40, 40) })
				Debris:AddItem(note, 2.3)
			end)
		end
		for i = 1, 16 do
			question.Rotation = math.sin(i) * 6
			task.wait(0.1)
		end

		question.Text = "the ground is shaking!!"
		for i = 1, 15 do
			shake = 0.4 + i * 0.1
			question.Rotation = (math.random() - 0.5) * 14
			task.wait(0.1)
		end

		-- Take off: stars streaking past and glowing nebulas
		question.Text = "flying through the universe..."
		question.Rotation = 0
		warping = true
		local function star()
			local angle = math.random() * math.pi * 2
			local s = Instance.new("Frame")
			s.AnchorPoint = Vector2.new(0.5, 0.5)
			s.Position = UDim2.new(0.5, math.cos(angle) * 30, 0.5, math.sin(angle) * 30)
			s.Size = UDim2.fromOffset(4, 2)
			s.Rotation = math.deg(angle)
			s.BorderSizePixel = 0
			s.BackgroundColor3 = Color3.fromHSV(math.random(), 0.25, 1)
			s.ZIndex = 2
			s.Parent = gui
			local distance = math.random(700, 1200)
			tween(s, 0.5 + math.random() * 0.5, {
				Position = UDim2.new(0.5, math.cos(angle) * distance, 0.5, math.sin(angle) * distance),
				Size = UDim2.fromOffset(math.random(40, 90), 3),
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(s, 1.1)
		end
		task.spawn(function()
			while warping and gui.Parent do
				for _ = 1, 4 do
					star()
				end
				task.wait(0.03)
			end
		end)
		for i = 1, 5 do
			local blob = Instance.new("Frame")
			blob.AnchorPoint = Vector2.new(0.5, 0.5)
			blob.Position = UDim2.fromScale(math.random(15, 85) / 100, math.random(15, 85) / 100)
			local size = math.random(400, 800)
			blob.Size = UDim2.fromOffset(size, size)
			blob.BackgroundColor3 = Color3.fromHSV((i / 5 + 0.6) % 1, 0.7, 1)
			blob.BackgroundTransparency = 1
			blob.BorderSizePixel = 0
			blob.ZIndex = 1
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = blob
			blob.Parent = gui
			tween(blob, 1.5, { BackgroundTransparency = 0.8 })
		end
		for _ = 1, 20 do
			shake = 1
			task.wait(0.1)
		end

		-- BOOM
		question:Destroy()
		shake = 2.5
		tween(camera, 0.3, { FieldOfView = startFov + 18 }, Enum.EasingStyle.Back)
		backdrop.BackgroundTransparency = 0.1
	end

	if tier.intro == "qurora" then
		backdrop.BackgroundTransparency = 0
		local whisper, whisperScale = label(gui, {
			Text = "the ground is shaking...", TextColor3 = Color3.fromRGB(200, 200, 220), ZIndex = 7,
			Position = UDim2.new(0.5, 0, 0.5, 130), Size = UDim2.fromOffset(500, 30),
		})
		whisperScale.Scale = 1
		whisper.TextTransparency = 1
		tween(whisper, 0.8, { TextTransparency = 0.2 })

		local heart, heartScale = label(gui, {
			Text = "?", TextColor3 = Color3.new(1, 1, 1), ZIndex = 7,
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(200, 200),
		})
		for beat = 1, 4 do
			shake = 0.25 * beat
			heartScale.Scale = 0.6 + beat * 0.15
			heart.TextColor3 = Color3.fromHSV((beat * 0.2) % 1, 0.4, 1)
			tween(heartScale, 0.45, { Scale = 0.4 + beat * 0.1 })
			task.wait(0.55)
		end
		whisper.Text = "something impossible is coming..."

		-- Cracks of light spreading out from the middle
		local cracks = {}
		for i = 1, 14 do
			local crack = Instance.new("Frame")
			crack.AnchorPoint = Vector2.new(0, 0.5)
			crack.Position = UDim2.fromScale(0.5, 0.5)
			crack.Size = UDim2.fromOffset(0, 4)
			crack.Rotation = (i / 14) * 360 + math.random(-10, 10)
			crack.BackgroundColor3 = Color3.fromHSV(math.random(), 0.25, 1)
			crack.BorderSizePixel = 0
			crack.ZIndex = 7
			crack.Parent = gui
			tween(crack, 0.25, { Size = UDim2.fromOffset(math.random(350, 900), 4) })
			table.insert(cracks, crack)
			shake = 1.2
			task.wait(0.07)
		end
		task.wait(0.35)

		-- BOOM
		for _, crack in ipairs(cracks) do
			crack:Destroy()
		end
		heart:Destroy()
		whisper:Destroy()
		shake = 2
		tween(camera, 0.3, { FieldOfView = startFov + 15 }, Enum.EasingStyle.Back)
		backdrop.BackgroundTransparency = 0.15
	end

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
	local glowSize = if tier.big then 460 else 380
	tween(glow, 0.5, { Size = UDim2.fromOffset(glowSize, glowSize) }, Enum.EasingStyle.Back)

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
	if size and size.scale ~= 1 then
		model:ScaleTo(math.clamp(size.scale, 0.75, 1.35)) -- bigger finds look bigger
	end
	model.Parent = viewport
	local viewCamera = Instance.new("Camera")
	viewCamera.FieldOfView = 35
	viewCamera.CFrame = CFrame.lookAt(Vector3.new(0, 1.8, 8.5), Vector3.new(0, 0.7, 0))
	viewCamera.Parent = viewport
	viewport.CurrentCamera = viewCamera
	local viewSize = if tier.big then 420 else 340
	tween(viewport, 0.55, { Size = UDim2.fromOffset(viewSize, viewSize) }, Enum.EasingStyle.Back)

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
		Text = ("%s%s%s  •  Worth %s coins each!"):format(ore.rarity,
			if size and size.id ~= "Medium" then "  •  " .. string.upper(size.id) else "",
			if mutation then "  •  " .. string.upper(mutation.id) .. " x" .. mutation.multiplier else "",
			formatNumber(ore.value)), ZIndex = 5,
		TextColor3 = Config.RarityById[ore.rarity].color,
		Position = UDim2.new(0.5, 0, 0.5, 250), Size = UDim2.fromOffset(600, 32),
	})
	local extraScales = {}
	local odds = Config.OddsOneIn(ore.id)
	if odds and Config.RarityRank[ore.rarity] >= Config.RarityRank.Legendary then
		local oddsText, oddsScale = label(gui, {
			Text = ("Only about 1 in %s blocks!"):format(formatNumber(odds)), ZIndex = 5,
			TextColor3 = Color3.fromRGB(230, 230, 240),
			Position = UDim2.new(0.5, 0, 0.5, 286), Size = UDim2.fromOffset(500, 26),
		})
		table.insert(extraScales, oddsScale)
		task.delay(0.6, function()
			if oddsText.Parent then
				tween(oddsScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
	end
	if tier.subtitle then
		local subtitle, subtitleScale = label(gui, {
			Text = tier.subtitle, ZIndex = 5,
			Position = UDim2.new(0.5, 0, 0.5, -152), Size = UDim2.fromOffset(700, 30),
		})
		table.insert(extraScales, subtitleScale)
		task.delay(1.2, function()
			if subtitle.Parent then
				tween(subtitleScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
	end
	local hint, hintScale = label(gui, {
		Text = "Click to continue", TextTransparency = 1, ZIndex = 5,
		Position = UDim2.new(0.5, 0, 1, -50), Size = UDim2.fromOffset(400, 26),
	})
	hintScale.Scale = 1
	tween(titleScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	if tier.letters then
		-- Spell the title out one letter at a time
		local letters = {}
		for _, code in utf8.codes(tier.title) do
			table.insert(letters, utf8.char(code))
		end
		title.Text = ""
		task.spawn(function()
			for i = 1, #letters do
				title.Text = table.concat(letters, "", 1, i)
				shake = 1.5
				task.wait(0.12)
			end
		end)
	end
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

	-- Confetti (very rare finds get several waves)
	local function confettiWave()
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
	end
	for wave = 1, tier.waves or 1 do
		task.delay((wave - 1) * 1.6, function()
			if gui.Parent then
				confettiWave()
			end
		end)
	end

	-- A quick white flash on top of everything
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0.1
	flash.ZIndex = 10
	flash.Parent = gui
	tween(flash, 0.5, { BackgroundTransparency = 1 })

	-- Shockwave rings that keep bursting out of the middle
	local function ring()
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.fromOffset(40, 40)
		r.BackgroundTransparency = 1
		r.ZIndex = 3
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = r
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 6
		stroke.Color = tier.color
		stroke.Parent = r
		r.Parent = gui
		tween(r, 1.2, { Size = UDim2.fromOffset(1400, 1400) })
		tween(stroke, 1.2, { Transparency = 1, Thickness = 1 })
		Debris:AddItem(r, 1.3)
		return stroke
	end
	local rings = {}

	-- Animate every frame: spin the treasure, turn the rays, pulse the glow
	local start = os.clock()
	local lastRing = -1
	if tier.shake then
		shake = math.max(shake, tier.shake * 1.5)
	end
	local connection = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - start
		if tier.shake then
			shake = math.max(tier.shake * 0.25, shake - dt * 1.5) -- big jolt, then a gentle rumble
		end
		if tier.rings and t - lastRing > (if tier.big then 0.45 else 0.8) and t < tier.duration - 0.5 then
			lastRing = t
			table.insert(rings, ring())
		end
		if tier.glitch then
			if t < 1.6 then
				title.Text = glitchText(6)
				nameText.Text = glitchText(10)
			else
				title.Text = if math.random() < 0.06 then glitchText(3) else tier.title
				nameText.Text = if math.random() < 0.04 then glitchText(10) else string.upper(ore.name)
			end
		end
		model:PivotTo(CFrame.new(0, math.sin(t * 2) * 0.15, 0) * CFrame.Angles(0, t * 1.6, 0))
		if tier.beat and t > 0.6 then
			-- bounce to the funky beat
			local bounce = 1 + 0.07 * math.abs(math.sin(t * math.pi * 2))
			viewport.Size = UDim2.fromOffset(viewSize * bounce, viewSize * bounce)
		end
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
			for _, stroke in ipairs(rings) do
				if stroke.Parent then
					stroke.Color = Color3.fromHSV((t * 0.4 + 0.5) % 1, 0.65, 1)
				end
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
	shake = 0
	for _, s in ipairs({ titleScale, nameScale, valueScale, hintScale, table.unpack(extraScales) }) do
		tween(s, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end
	tween(blur, 0.35, { Size = 0 })
	tween(camera, 0.35, { FieldOfView = startFov })
	task.wait(0.4)

	warping = false
	if partyConnection then
		partyConnection:Disconnect()
	end
	connection:Disconnect()
	RunService:UnbindFromRenderStep(shakeName)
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
-- sizeId and mutationId are optional (e.g. "Huge", "Golden").
function Cutscene.Play(oreId, worldPosition, sizeId, mutationId)
	local ore = Config.OreById[oreId]
	if not ore then
		return
	end
	if playing then
		table.insert(queue, { ore = ore, size = sizeId, mutation = mutationId })
		return
	end
	task.spawn(function()
		run(ore, worldPosition, sizeId, mutationId)
		while #queue > 0 do
			local nextFind = table.remove(queue, 1)
			run(nextFind.ore, nil, nextFind.size, nextFind.mutation)
		end
	end)
end

function Cutscene.IsPlaying()
	return playing
end

return Cutscene
