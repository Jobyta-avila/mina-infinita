--!strict
-- Efectos de los eventos en la mina, solo en este cliente: grietas del temblor y su sacudida, brillo del apagón y
-- geodas que caen. El servidor marca los bloques (etiqueta EventoMina) y paga; aquí solo se dibuja.
-- La luz del apagón va en DayNightCycle y el letrero en EventSign.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local MineEvents = require(Shared.MineEvents)
local Remotes = require(Shared.Remotes)
local EventState = require(script.Parent.EventState)
local FloatingText = require(script.Parent.FloatingText)
local HitEffects = require(script.Parent.HitEffects)
local HudView = require(script.Parent.HudView)
local VetaArt = require(script.Parent.VetaArt)

local player = Players.LocalPlayer
local EventView = {}

-- De la biblioteca de Roblox (Pro Sound Effects, gratis para cualquier juego).
local SOUNDS: { [string]: { id: string, volume: number, speed: number, seconds: number } } = {
	Temblor = { id = "rbxassetid://9113222322", volume = 0.8, speed = 0.9, seconds = 2.2 }, -- Avalanche Rumble 8
	Apagon = { id = "rbxassetid://9114344093", volume = 0.7, speed = 0.8, seconds = 3 }, -- Energy Presence 8
	Geodas = { id = "rbxassetid://9114369623", volume = 0.7, speed = 1, seconds = 2.5 }, -- Fairy Dust 1
}
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local OUTLINE = Color3.fromRGB(235, 205, 255)
local GEODE = EventState.Color.Geodas
local GEODE_LIFT = Vector3.new(0, 1.5, 0)
local SHAKE_SECONDS, SHAKE_SIZE = 0.7, 0.22 -- lo que dura y cuánto se mueve la cámara (studs)
local FALL_HEIGHT, FALL_SECONDS = 26, 0.85
local FACES = { Enum.NormalId.Top, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Front, Enum.NormalId.Back }

local folder: Folder
local shown: { [Instance]: () -> () } = {} -- bloque -> limpieza
local landed: { [string]: boolean } = {} -- geodas que ya cayeron (el bloque puede volver a armarse)
local landedId = -1

-- ---------- sonido ----------

local sounds: { [string]: Sound } = {}
local function play(kind: string, loudness: number)
	local def = SOUNDS[kind]
	local sound = sounds[kind]
	sound.Volume = def.volume * loudness
	sound.TimePosition = 0
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(def.seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
end

-- ---------- temblor ----------

local function crack(block: BasePart): () -> ()
	local turn = ((block:GetAttribute("X") or 0) :: number + ((block:GetAttribute("Z") or 0) :: number)) % 4
	local guis: { Instance } = {}
	for i, face in FACES do
		local surface = Instance.new("SurfaceGui")
		surface.Name = "Grieta" .. face.Name
		surface.Face = face
		surface.LightInfluence = 0
		surface.MaxDistance = 60
		surface.ZOffset = 0.11
		surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surface.CanvasSize = Vector2.new(160, 160)
		surface.ClipsDescendants = true
		local image = VetaArt.icon(surface, "ev_grieta", 0, 0, 160)
		image.Rotation = 90 * ((turn + i) % 4)
		surface.Parent = block
		table.insert(guis, surface)
	end
	return function()
		for _, gui in guis do
			gui:Destroy()
		end
	end
end

local shakeLeft = 0
local function shake()
	play("Temblor", 1)
	for block in shown do
		if block:IsA("BasePart") and block:GetAttribute(MineEvents.MARK) == "Temblor" then
			HitEffects.puff(block.Position + Vector3.yAxis * block.Size.Y / 2, Color3.fromRGB(190, 175, 215), 5, 1.4)
		end
	end
	if not VetaArt.reducedMotion() then
		shakeLeft = SHAKE_SECONDS
	end
end

local function moveCamera(dt: number)
	if shakeLeft <= 0 then
		return
	end
	shakeLeft -= dt
	local camera = workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local power = math.max(shakeLeft, 0) / SHAKE_SECONDS * SHAKE_SIZE
	local t = os.clock() * 38
	camera.CFrame *= CFrame.new(math.sin(t) * power, math.sin(t * 1.31 + 1) * power, 0)
end

-- ---------- apagón ----------

local function glow(block: BasePart): () -> ()
	local ore = Formulas.oreById(block:GetAttribute("Ore") :: string)
	local color = (if ore then ore.color else block.Color):Lerp(EventState.Color.Apagon, 0.35)
	local aura = Instance.new("Highlight")
	aura.Name = "BrilloEvento"
	aura.DepthMode = Enum.HighlightDepthMode.Occluded
	aura.FillColor = color
	aura.OutlineColor = OUTLINE
	aura.FillTransparency = 1
	aura.OutlineTransparency = 1
	aura.Parent = block
	local at = Instance.new("Attachment")
	at.Name = "ChispasEvento"
	at.Position = Vector3.new(0, block.Size.Y / 2 + 0.6, 0)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 7
	light.Brightness = 0
	light.Parent = at
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = SPARKLE
	sparks.Color = ColorSequence.new(OUTLINE, color)
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.9, 1.6)
	sparks.Speed = NumberRange.new(0.8, 2)
	sparks.SpreadAngle = Vector2.new(60, 60)
	sparks.Rate = 4
	sparks.Parent = at
	at.Parent = block
	local info = TweenInfo.new(0.8)
	VetaArt.tween(aura, "glow", info, { FillTransparency = 0.45, OutlineTransparency = 0 })
	VetaArt.tween(light, "glow", info, { Brightness = 0.35 })
	return function()
		aura:Destroy()
		at:Destroy()
	end
end

-- ---------- geodas ----------

local function geode(block: BasePart): () -> ()
	local kit = ReplicatedStorage:FindFirstChild("KitEventos")
	local template = kit and kit:FindFirstChild("Geoda")
	local rest = CFrame.new(block.Position + Vector3.yAxis * (block.Size.Y / 2 - 0.1)) * CFrame.Angles(0, math.random() * 6, 0)
	local model = if template and template:IsA("Model") then template:Clone() else Instance.new("Model")
	model:ScaleTo(1.3)
	local alive = true
	local parts: { Instance } = { model }

	local at = Instance.new("Attachment")
	at.Name = "ChispasGeoda"
	at.Position = Vector3.new(0, block.Size.Y / 2 + 1.2, 0)
	local function settle()
		if not alive then
			return
		end
		model:PivotTo(rest)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = GEODE, 6, 0.5
		light.Parent = at
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = SPARKLE
		sparks.Color = ColorSequence.new(Color3.new(1, 1, 1), GEODE)
		sparks.LightEmission = 1
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) })
		sparks.Lifetime = NumberRange.new(0.8, 1.4)
		sparks.Speed = NumberRange.new(1, 2.5)
		sparks.SpreadAngle = Vector2.new(70, 70)
		sparks.Rate = 5
		sparks.Parent = at
		at.Parent = block
		table.insert(parts, at)
	end

	local event = EventState.event()
	if event and event.id ~= landedId then
		landedId = event.id
		table.clear(landed)
	end
	local key = block:GetAttribute("Layer") .. ":" .. block:GetAttribute("X") .. ":" .. block:GetAttribute("Z")
	if landed[key] or VetaArt.reducedMotion() then
		landed[key] = true
		model.Parent = folder
		settle()
	else
		landed[key] = true
		-- Sombra que crece donde va a caer.
		local shadow = Instance.new("Part")
		shadow.Name = "SombraGeoda"
		shadow.Shape = Enum.PartType.Cylinder
		shadow.Anchored = true
		shadow.CanCollide, shadow.CanQuery, shadow.CanTouch, shadow.CastShadow = false, false, false, false
		shadow.Material = Enum.Material.SmoothPlastic
		shadow.Color = Color3.fromHex("1A1326")
		shadow.Transparency = 0.45
		shadow.Size = Vector3.new(0.06, 0.4, 0.4)
		shadow.CFrame = CFrame.new(block.Position + Vector3.yAxis * (block.Size.Y / 2 + 0.12)) * CFrame.Angles(0, 0, math.pi / 2)
		shadow.Parent = folder
		table.insert(parts, shadow)
		local seconds = FALL_SECONDS + math.random() * 0.35 -- las dos no caen a la vez
		TweenService:Create(shadow, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(0.06, 3, 3) }):Play()
		model:PivotTo(rest + Vector3.yAxis * FALL_HEIGHT)
		model.Parent = folder
		task.spawn(function()
			local passed = 0
			while alive and passed < seconds do
				passed += RunService.Heartbeat:Wait()
				local k = math.min(passed / seconds, 1)
				model:PivotTo((rest + Vector3.yAxis * FALL_HEIGHT * (1 - k * k)) * CFrame.Angles(0, (1 - k) * 5, 0))
			end
			shadow:Destroy()
			if alive then
				settle()
				HitEffects.thud(rest.Position, Color3.fromRGB(200, 185, 220))
			end
		end)
	end
	return function()
		alive = false
		for _, part in parts do
			part:Destroy()
		end
	end
end

-- ---------- marcas ----------

local DRAW: { [string]: (BasePart) -> () -> () } = { Temblor = crack, Apagon = glow, Geodas = geode }

local function show(block: Instance)
	if shown[block] or not block:IsA("BasePart") or block:GetAttribute("Owner") ~= player.UserId then
		return
	end
	local draw = DRAW[block:GetAttribute(MineEvents.MARK) :: any]
	if draw then
		shown[block] = draw(block)
	end
end

local function hide(block: Instance)
	local cleanup = shown[block]
	if cleanup then
		shown[block] = nil
		cleanup()
	end
end

-- Al romper una geoda: destellos y, si ya no hacía falta su fragmento, el dinero que pagó.
local function opened(money: any, position: any)
	if typeof(position) ~= "Vector3" then
		return
	end
	HitEffects.special(position + GEODE_LIFT, "Geode", GEODE, {})
	if typeof(money) == "number" and money > 0 then
		FloatingText.world(position + GEODE_LIFT, Formulas.formatGain(money), VetaArt.Color.Money, true)
	end
end

function EventView.start()
	folder = Instance.new("Folder")
	folder.Name = "EventosMina"
	folder.Parent = workspace
	for kind, def in SOUNDS do
		local sound = Instance.new("Sound")
		sound.Name = "Evento" .. kind
		sound.SoundId = def.id
		sound.PlaybackSpeed = def.speed
		sound.Parent = SoundService
		sounds[kind] = sound
	end
	CollectionService:GetInstanceAddedSignal(MineEvents.TAG):Connect(show)
	CollectionService:GetInstanceRemovedSignal(MineEvents.TAG):Connect(hide)
	for _, block in CollectionService:GetTagged(MineEvents.TAG) do
		show(block)
	end
	Remotes.get("Notify").OnClientEvent:Connect(function(code: any, money: any, position: any)
		if code == "Geode" then
			opened(money, position)
		end
	end)
	RunService:BindToRenderStep("EventosMina", Enum.RenderPriority.Camera.Value + 1, moveCamera)

	-- Empieza el evento para este jugador, o toca otra sacudida.
	local startedId, shakes, warnedId = -1, 0, -1
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		local event = EventState.event()
		if not event then
			return
		end
		local view = EventState.view()
		if event.phase == "Before" then
			if warnedId ~= event.id and HudView.covered() == nil and MineEvents.sign(event, view) then
				warnedId = event.id
				play(event.kind, 0.35) -- el mismo sonido, bajito, avisa cuál viene
			end
			return
		end
		local progress = view.progress
		if not progress or progress.id ~= event.id or progress.pit ~= view.pit or view.hold then
			return
		end
		if startedId ~= event.id then
			startedId, shakes = event.id, 0
			if event.kind ~= "Temblor" then
				play(event.kind, 1)
			end
		end
		if progress.shakes > shakes then
			shakes = progress.shakes
			shake()
		end
	end)
end

return EventView
