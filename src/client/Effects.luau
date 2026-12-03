-- Effects
-- =======
-- Extra eye candy that only needs to happen on your own screen:
--   • clouds drifting across the sky and butterflies fluttering around spawn
--   • a headlamp that switches on when you go underground
--   • each zone of the mine has its own colour tint and floating particles
--     (embers in the magma, snow in the frost, stars in the cosmic zone...)
--     and a banner announces the zone when you enter it
--   • sparks when your pickaxe hits a block, and a puff of dust when it breaks
--   • admin abuse effects: coins raining down your screen, and fireworks

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Effects = {}

local player = Players.LocalPlayer

-- Zones of the mine, from the top down
local ZONES = {
	{ name = "☀️ THE SURFACE", from = -math.huge, tint = Color3.new(1, 1, 1) },
	{ name = "⛏️ THE UPPER MINE", from = 1, tint = Color3.fromRGB(255, 245, 230), particle = { Color3.fromRGB(200, 180, 150), 0, 2 } },
	{ name = "🟣 THE ABYSS", from = 91, tint = Color3.fromRGB(225, 210, 255), particle = { Color3.fromRGB(170, 120, 255), 0.5, 4 } },
	{ name = "🔥 THE MAGMA ZONE", from = 146, tint = Color3.fromRGB(255, 215, 195), particle = { Color3.fromRGB(255, 120, 40), 3, 10 } },
	{ name = "❄️ THE FROST ZONE", from = 246, tint = Color3.fromRGB(215, 235, 255), particle = { Color3.fromRGB(240, 250, 255), -2, 12 } },
	{ name = "🌑 THE VOID", from = 346, tint = Color3.fromRGB(225, 205, 255), particle = { Color3.fromRGB(200, 80, 255), 0.3, 6 } },
	{ name = "🌌 THE COSMIC CORE", from = 446, tint = Color3.fromRGB(205, 215, 255), particle = { Color3.fromRGB(255, 255, 255), 0, 14 } },
}

local function zoneFor(depth)
	local found = ZONES[1]
	for _, zone in ipairs(ZONES) do
		if depth >= zone.from then
			found = zone
		end
	end
	return found
end

-- SPARKS AND DUST ------------------------------------------------------------------
local function burst(position, props, amount, lifetime)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	for prop, value in pairs(props) do
		(emitter :: any)[prop] = value
	end
	emitter.Parent = anchor
	anchor.Parent = workspace
	emitter:Emit(amount)
	Debris:AddItem(anchor, lifetime)
end

-- Bright sparks where the pickaxe hits
function Effects.HitSparks(position, color)
	burst(position, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), color),
		LightEmission = 1,
		Size = NumberSequence.new(0.25, 0),
		Speed = NumberRange.new(10, 22),
		SpreadAngle = Vector2.new(70, 70),
		Lifetime = NumberRange.new(0.2, 0.45),
		Acceleration = Vector3.new(0, -40, 0),
		Drag = 2,
	}, 12, 0.6)
end

-- A soft puff of dust when a block breaks
function Effects.Dust(position, color)
	burst(position, {
		Color = ColorSequence.new(color),
		Transparency = NumberSequence.new(0.3, 1),
		Size = NumberSequence.new(1.2, 3.5),
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.6, 1.1),
		Drag = 3,
	}, 14, 1.3)
end

-- CLOUDS AND BUTTERFLIES ----------------------------------------------------------------
local function startClouds()
	task.spawn(function()
		local world = workspace:WaitForChild("World", 30)
		local folder = world and world:WaitForChild("Clouds", 30)
		if not folder then
			return
		end
		RunService.Heartbeat:Connect(function(dt)
			for _, cloud in ipairs(folder:GetChildren()) do
				if cloud:IsA("Model") then
					local pivot = cloud:GetPivot()
					local x = pivot.Position.X + dt * 3
					if x > 280 then
						x -= 560 -- wrap around to the other side of the sky
					end
					cloud:PivotTo(CFrame.new(x, pivot.Position.Y, pivot.Position.Z))
				end
			end
		end)
	end)
end

local function startButterflies()
	local spawnArea = Vector3.new(0, 3, Config.MINE_LENGTH * Config.BLOCK_SIZE / 2 + 26)
	local colours = { Color3.fromRGB(255, 140, 200), Color3.fromRGB(255, 220, 80), Color3.fromRGB(120, 200, 255), Color3.fromRGB(190, 120, 255) }
	local butterflies = {}
	for i = 1, 10 do
		local model = Instance.new("Model")
		model.Name = "Butterfly"
		local wings = {}
		for side = -1, 1, 2 do
			local wing = Instance.new("Part")
			wing.Size = Vector3.new(0.6, 0.05, 0.5)
			wing.Color = colours[(i % #colours) + 1]
			wing.Material = Enum.Material.Neon
			wing.Anchored = true
			wing.CanCollide = false
			wing.CanQuery = false
			wing.CanTouch = false
			wing.CastShadow = false
			wing.Parent = model
			wings[side] = wing
		end
		model.Parent = workspace
		table.insert(butterflies, {
			model = model,
			wings = wings,
			home = spawnArea + Vector3.new(math.random(-30, 45), math.random(0, 3), math.random(-14, 14)),
			phase = math.random() * 10,
		})
	end
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for _, b in ipairs(butterflies) do
			local tt = t * 0.5 + b.phase
			local pos = b.home + Vector3.new(math.sin(tt) * 6, math.sin(tt * 2.3) * 1.5, math.cos(tt * 0.8) * 6)
			local ahead = b.home + Vector3.new(math.sin(tt + 0.1) * 6, 0, math.cos((tt + 0.1) * 0.8) * 6)
			local base = CFrame.lookAt(pos, Vector3.new(ahead.X, pos.Y, ahead.Z))
			local flap = math.sin(t * 18 + b.phase) * 0.9
			b.wings[-1].CFrame = base * CFrame.Angles(0, 0, flap) * CFrame.new(-0.3, 0, 0)
			b.wings[1].CFrame = base * CFrame.Angles(0, 0, -flap) * CFrame.new(0.3, 0, 0)
		end
	end)
end

-- HEADLAMP, ZONE TINT AND ZONE PARTICLES ---------------------------------------------------
local function startZones(showBanner)
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "ZoneTint"
	tint.Parent = Lighting

	local floater = Instance.new("Part")
	floater.Name = "ZoneParticles"
	floater.Anchored = true
	floater.CanCollide = false
	floater.CanQuery = false
	floater.CanTouch = false
	floater.Transparency = 1
	floater.Size = Vector3.new(50, 30, 50)
	floater.Parent = workspace
	local motes = Instance.new("ParticleEmitter")
	motes.LightEmission = 0.8
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.25), NumberSequenceKeypoint.new(1, 0) })
	motes.Lifetime = NumberRange.new(3, 5)
	motes.Speed = NumberRange.new(0.2, 0.8)
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Rate = 0
	motes.Parent = floater

	local currentZone = nil
	local lamp = nil
	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local depth = math.floor((3 - root.Position.Y) / Config.BLOCK_SIZE + 0.5)
		floater.Position = root.Position

		-- Headlamp underground
		if not lamp or lamp.Parent ~= root then
			lamp = Instance.new("PointLight")
			lamp.Name = "Headlamp"
			lamp.Color = Color3.fromRGB(255, 240, 215)
			lamp.Range = 26
			lamp.Shadows = false
			lamp.Parent = root
		end
		lamp.Brightness = if depth > 2 then math.clamp(depth / 20, 0.6, 1.8) else 0

		local zone = zoneFor(depth)
		if zone ~= currentZone then
			local first = currentZone == nil
			currentZone = zone
			tint.TintColor = zone.tint
			if zone.particle then
				motes.Color = ColorSequence.new(zone.particle[1])
				motes.Acceleration = Vector3.new(0, zone.particle[2], 0)
				motes.Rate = zone.particle[3]
			else
				motes.Rate = 0
			end
			if not first then
				showBanner(zone.name, zone.particle and zone.particle[1] or Color3.fromRGB(255, 230, 140))
			end
		end
	end)
end

-- ADMIN ABUSE EFFECTS ---------------------------------------------------------------------
local function withCommas(n)
	local text = tostring(math.floor(n))
	while true do
		local replaced, count = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		text = replaced
		if count == 0 then
			return text
		end
	end
end

-- 💸 Coins pour down the screen
local function coinRain(amount)
	local screen = Instance.new("ScreenGui")
	screen.Name = "CoinRain"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 5
	screen.Parent = player:WaitForChild("PlayerGui")
	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.3)
	title.Size = UDim2.fromOffset(620, 70)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 220, 80)
	title.TextStrokeTransparency = 0
	title.Text = "💸 COIN RAIN! +" .. withCommas(amount)
	title.ZIndex = 2
	title.Parent = screen
	local pop = Instance.new("UIScale")
	pop.Scale = 0.3
	pop.Parent = title
	TweenService:Create(pop, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	for _ = 1, 70 do
		task.delay(math.random() * 3, function()
			local coin = Instance.new("TextLabel")
			coin.AnchorPoint = Vector2.new(0.5, 0.5)
			coin.Position = UDim2.fromScale(math.random(), -0.08)
			coin.Size = UDim2.fromOffset(44, 44)
			coin.BackgroundTransparency = 1
			coin.TextScaled = true
			coin.Text = if math.random() < 0.7 then "🪙" else "💰"
			coin.Rotation = math.random(-40, 40)
			coin.Parent = screen
			TweenService:Create(coin, TweenInfo.new(1.4 + math.random() * 1.2, Enum.EasingStyle.Linear), {
				Position = UDim2.fromScale(coin.Position.X.Scale + (math.random() - 0.5) * 0.1, 1.08),
				Rotation = coin.Rotation + math.random(-180, 180),
			}):Play()
		end)
	end
	task.delay(4, function()
		TweenService:Create(title, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	Debris:AddItem(screen, 7)
end

-- 🎆 Fireworks in the sky over spawn: about one burst a second for 20 seconds.
-- They burst up in the sky (no screen flashes).
local function firework(origin)
	local colour = Color3.fromHSV(math.random(), 0.8, 1)
	local rocket = Instance.new("Part")
	rocket.Anchored = true
	rocket.CanCollide = false
	rocket.CanQuery = false
	rocket.CanTouch = false
	rocket.Material = Enum.Material.Neon
	rocket.Color = colour
	rocket.Size = Vector3.new(0.6, 1.6, 0.6)
	rocket.Position = origin
	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromRGB(255, 220, 160))
	smoke.LightEmission = 1
	smoke.Size = NumberSequence.new(0.4, 0)
	smoke.Lifetime = NumberRange.new(0.3, 0.6)
	smoke.Rate = 60
	smoke.Speed = NumberRange.new(1, 3)
	smoke.EmissionDirection = Enum.NormalId.Bottom
	smoke.Parent = rocket
	rocket.Parent = workspace
	local top = origin + Vector3.new(math.random(-12, 12), math.random(50, 80), math.random(-12, 12))
	local rise = TweenService:Create(rocket, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = top })
	rise.Completed:Connect(function()
		rocket.Transparency = 1
		smoke.Enabled = false
		local burstEmitter = Instance.new("ParticleEmitter")
		burstEmitter.Rate = 0
		burstEmitter.Color = ColorSequence.new(Color3.new(1, 1, 1), colour)
		burstEmitter.LightEmission = 1
		burstEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
		burstEmitter.Transparency = NumberSequence.new(0, 0.6)
		burstEmitter.Lifetime = NumberRange.new(1.4, 2.2)
		burstEmitter.Speed = NumberRange.new(22, 30)
		burstEmitter.SpreadAngle = Vector2.new(180, 180)
		burstEmitter.Drag = 2.5
		burstEmitter.Acceleration = Vector3.new(0, -8, 0)
		burstEmitter.Parent = rocket
		burstEmitter:Emit(90)
		Debris:AddItem(rocket, 3)
	end)
	rise:Play()
end

local function fireworksShow()
	local spawnArea = Vector3.new(0, 2, Config.MINE_LENGTH * Config.BLOCK_SIZE / 2 + 26)
	for i = 1, 22 do
		task.delay(i * 0.9 + math.random() * 0.3, firework, spawnArea + Vector3.new(math.random(-25, 25), 0, math.random(-20, 20)))
	end
end

local function listenForEventEffects()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EventFx")
	remote.OnClientEvent:Connect(function(kind, value)
		if kind == "coinrain" then
			coinRain(tonumber(value) or 0)
		elseif kind == "fireworks" then
			fireworksShow()
		end
	end)
end

-- ui = { showBanner(text, color) }
function Effects.Init(ui)
	startClouds()
	startButterflies()
	startZones(ui.showBanner)
	task.spawn(listenForEventEffects)
end

return Effects
