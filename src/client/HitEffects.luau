--!strict
-- Efectos de picar, solo en este cliente: el golpe del brazo, las partículas del mineral,
-- el empuje del bloque y el sonido. El daño real lo sigue decidiendo el servidor.
-- El golpe y la rotura reutilizan sus emisores y sonidos: en frenesí hay 17 golpes por segundo.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FxQuality = require(Shared.FxQuality)
local MineralFx = require(Shared.MineralFx)

local HitEffects = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- Los golpes y roturas de cada mineral están en MineralFx.Sounds; estos son los comunes.
-- De la biblioteca de Roblox (Pro Sound Effects, gratis para cualquier juego).
local SOUNDS = {
	broken = { id = "rbxassetid://9119037874", volume = 0.9 }, -- Shale Break 15: rotura sin premio y bomba
	-- El campanazo del cofre, más agudo, para el mineral valioso del pozo.
	shine = { id = "rbxassetid://8807960350", volume = 0.6, speed = 1.35 },
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

-- Se cargan al empezar para que el primer golpe no salga mudo ni sin partículas.
task.spawn(function()
	local preload: { any } = {}
	local function add(id: string)
		local instance = Instance.new("Sound")
		instance.SoundId = id
		table.insert(preload, instance)
	end
	for _, sound in SOUNDS do
		add(sound.id)
	end
	for _, family in MineralFx.Sounds do
		for _, clip in family.hits do
			add(clip.id)
		end
		add(family.broken.id)
	end
	for _, family in MineralFx.Families do
		if family.texture then
			table.insert(preload, family.texture)
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(preload)
	end)
end)

-- Sonido en 3D desde el punto del golpe, con un tono un poco distinto cada vez para que no canse.
local function playAt(attachment: Attachment, sound: { id: string, volume: number, speed: number? })
	local instance = Instance.new("Sound")
	instance.SoundId = sound.id
	instance.Volume = sound.volume
	instance.PlaybackSpeed = (sound.speed or 1) * (0.9 + math.random() * 0.2)
	instance.RollOffMinDistance = 10
	instance.RollOffMaxDistance = 80
	instance.Parent = attachment
	instance:Play()
end

local function lighter(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function dust(position: Vector3, normal: Vector3, color: Color3, amount: number, size: number): Attachment
	local attachment = Instance.new("Attachment")
	attachment.CFrame = CFrame.lookAt(position, position + normal)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SMOKE
	emitter.Color = ColorSequence.new(lighter(color, 0.35), lighter(color, 0.6))
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.5),
		NumberSequenceKeypoint.new(1, size * 1.6),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(0.35, 0.7)
	emitter.Speed = NumberRange.new(3, 8)
	emitter.SpreadAngle = Vector2.new(55, 55)
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.Drag = 5
	emitter.Acceleration = Vector3.new(0, -6, 0)
	emitter.RotSpeed = NumberRange.new(-90, 90)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Rate = 0
	emitter.Parent = attachment
	attachment.Parent = workspace.Terrain
	emitter:Emit(amount)
	Debris:AddItem(attachment, 1.2)
	return attachment
end

-- Trocitos del mismo material que saltan y caen.
local function chips(position: Vector3, normal: Vector3, color: Color3, material: Enum.Material, count: number, size: number)
	for _ = 1, count do
		local chip = Instance.new("Part")
		chip.Name = "Esquirla"
		chip.Size = Vector3.one * size * (0.6 + math.random() * 0.6)
		chip.Color = color
		chip.Material = material
		chip.CanCollide = false
		chip.CanQuery = false
		chip.CanTouch = false
		chip.CastShadow = false
		chip.CFrame = CFrame.new(position) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		local spread = Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5) * 2
		chip.AssemblyLinearVelocity = (normal + spread).Unit * (10 + math.random() * 8) + Vector3.new(0, 6, 0)
		chip.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
		chip.Parent = workspace
		TweenService:Create(chip, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		Debris:AddItem(chip, 0.6)
	end
end

-- Modo ligero: menos partículas y sin luces cuando el dispositivo no llega.
local quality = FxQuality.new()
function HitEffects.frame(dt: number)
	FxQuality.step(quality, dt)
end

-- Voces fijas: cada sonido nuevo usa la más antigua, así nunca se acumulan.
type SoundDef = { id: string, volume: number, speed: number?, start: number? }
local function voices(count: number): (Vector3, SoundDef) -> ()
	local pool: { { at: Attachment, sound: Sound } } = {}
	local turn = 0
	return function(position: Vector3, sound: SoundDef)
		turn = turn % count + 1
		local voice = pool[turn]
		if not voice or not voice.at.Parent then
			local at = Instance.new("Attachment")
			at.Name = "VozPicar"
			local instance = Instance.new("Sound")
			instance.RollOffMinDistance = 10
			instance.RollOffMaxDistance = 80
			instance.Parent = at
			at.Parent = workspace.Terrain
			voice = { at = at, sound = instance }
			pool[turn] = voice
		end
		local instance = voice.sound
		voice.at.WorldPosition = position
		if instance.SoundId ~= sound.id then
			instance.SoundId = sound.id
		end
		instance.Volume = sound.volume
		instance.PlaybackSpeed = (sound.speed or 1) * (0.95 + math.random() * 0.1)
		instance:Play()
		instance.TimePosition = sound.start or 0
	end
end
local playHit = voices(6)
local playBreak = voices(4)
local HIT_SOUND_GAP = 1 / 8 -- como mucho 8 sonidos de golpe por segundo
local lastHitSound = 0
local lastHitClip = 0

-- Un equipo de emisores que se reutiliza. "carrier" es un Attachment (golpe) o una pieza invisible del
-- tamaño del bloque (rotura: los trozos salen de todo su volumen).
type Rig = {
	carrier: Instance,
	chips: ParticleEmitter,
	dust: ParticleEmitter,
	shine: ParticleEmitter,
	light: PointLight?,
	key: string,
}

local function emitterOf(parent: Instance, texture: string): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Texture = texture
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.Parent = parent
	return emitter
end

local function shrink(size: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(0.6, size * 0.85),
		NumberSequenceKeypoint.new(1, 0),
	})
end

local function newRig(carrier: Instance): Rig
	local chips = emitterOf(carrier, SPARKLE)
	chips.SpreadAngle = Vector2.new(50, 50)
	local cloud = emitterOf(carrier, SMOKE)
	cloud.SpreadAngle = Vector2.new(55, 55)
	cloud.Lifetime = NumberRange.new(0.3, 0.55)
	cloud.Drag = 5
	cloud.Acceleration = Vector3.new(0, -6, 0)
	cloud.RotSpeed = NumberRange.new(-90, 90)
	cloud.Transparency = NumberSequence.new(0.35, 1)
	local shine = emitterOf(carrier, SPARKLE)
	shine.LightEmission = 1
	shine.Lifetime = NumberRange.new(0.5, 0.9)
	shine.Speed = NumberRange.new(6, 12)
	shine.SpreadAngle = Vector2.new(180, 180)
	shine.Drag = 4
	return { carrier = carrier, chips = chips, dust = cloud, shine = shine, light = nil, key = "" }
end

local DRY = Color3.fromRGB(150, 150, 150) -- rotura sin premio

-- Solo toca las propiedades cuando cambia el mineral.
local function dress(rig: Rig, look: MineralFx.Look, dry: boolean, hot: boolean, scale: number)
	local key = look.family .. look.main:ToHex() .. tostring(dry) .. tostring(hot)
	if rig.key == key then
		return
	end
	rig.key = key
	local family = MineralFx.Families[look.family]
	local chips = rig.chips
	local texture = family.texture
	chips.Texture = texture or SPARKLE
	chips.FlipbookLayout = if texture then Enum.ParticleFlipbookLayout.Grid2x2 else Enum.ParticleFlipbookLayout.None
	chips.FlipbookFramerate = NumberRange.new(0)
	chips.FlipbookStartRandom = true
	chips.Color = if dry then ColorSequence.new(DRY) else ColorSequence.new(look.main, look.accent)
	chips.LightEmission = if dry then 0 else family.glow
	chips.LightInfluence = if family.glow >= 0.5 then 0 else 0.6
	chips.Acceleration = Vector3.new(0, family.gravity, 0)
	chips.Lifetime = NumberRange.new(family.life * 0.75, family.life * 1.2)
	chips.Speed = NumberRange.new(family.speed * 0.6, family.speed)
	chips.RotSpeed = NumberRange.new(-family.spin, family.spin)
	chips.Size = shrink(family.size * scale)
	local cloud = if dry then DRY elseif hot then Color3.fromRGB(255, 162, 37) else look.main
	rig.dust.Color = ColorSequence.new(lighter(cloud, 0.35), lighter(cloud, 0.6))
	rig.dust.Speed = NumberRange.new(3 * scale, 7 * scale)
	rig.dust.Size = NumberSequence.new(0.5 * scale, 1.5 * scale)
	rig.shine.Color = ColorSequence.new(lighter(look.accent, 0.4), look.main)
	rig.shine.Size = NumberSequence.new(1.1, 0)
end

local hitRigs: { Rig } = {}
local hitTurn = 0
local function hitRig(position: Vector3, normal: Vector3): Rig
	hitTurn = hitTurn % 6 + 1
	local rig = hitRigs[hitTurn]
	if not rig or not rig.carrier.Parent then
		local at = Instance.new("Attachment")
		at.Name = "GolpePicar"
		at.Parent = workspace.Terrain
		rig = newRig(at)
		hitRigs[hitTurn] = rig
	end
	local at = rig.carrier :: Attachment
	at.WorldCFrame = CFrame.lookAt(position, position + normal)
	return rig
end

local breakRigs: { Rig } = {}
local breakTurn = 0
local function breakRig(center: Vector3, size: number): Rig
	breakTurn = breakTurn % 3 + 1
	local rig = breakRigs[breakTurn]
	if not rig or not rig.carrier.Parent then
		local part = Instance.new("Part")
		part.Name = "RoturaPicar"
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		part.Transparency = 1
		part.Size = Vector3.one * size * 0.8
		part.Parent = workspace
		rig = newRig(part)
		for _, emitter in { rig.chips, rig.dust, rig.shine } do
			emitter.Shape = Enum.ParticleEmitterShape.Sphere
			emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		end
		local light = Instance.new("PointLight")
		light.Brightness = 0
		light.Range = size * 4
		light.Enabled = false
		light.Parent = part
		rig.light = light
		breakRigs[breakTurn] = rig
	end
	local part = rig.carrier :: BasePart
	part.Position = center
	return rig
end

-- El empuje es solo visual: una copia sin colisión se hunde y rebota mientras el bloque real se oculta
-- (solo en esta pantalla). Mover el bloque real empujaría al personaje que está parado encima.
-- La copia sirve para todos los golpes seguidos al mismo bloque.
type Ghost = { block: BasePart, copy: BasePart, tween: Tween?, stamp: number }
local ghost: Ghost? = nil
local REBOUND = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function dropGhost()
	local old = ghost
	if not old then
		return
	end
	ghost = nil
	if old.tween then
		old.tween:Cancel()
	end
	old.copy:Destroy()
	old.block.LocalTransparencyModifier = 0
end

local function newGhost(block: BasePart): Ghost
	-- Copia del bloque tal cual (pieza simple o modelo de Blender), sin sus atributos, etiquetas ni señales.
	local copy = block:Clone()
	for _, child in copy:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	for name in copy:GetAttributes() do
		copy:SetAttribute(name, nil)
	end
	for _, tag in copy:GetTags() do
		copy:RemoveTag(tag)
	end
	copy.Name = "Temblor"
	copy.Anchored = true
	copy.CanCollide, copy.CanQuery, copy.CanTouch = false, false, false
	copy.Parent = workspace
	return { block = block, copy = copy, tween = nil, stamp = 0 }
end

local function push(block: BasePart, normal: Vector3, progress: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	if ghost and ghost.block ~= block then
		dropGhost()
	end
	local state: Ghost = ghost or newGhost(block)
	ghost = state
	if state.tween then
		state.tween:Cancel()
	end
	state.stamp += 1
	local stamp = state.stamp
	local rest = block.CFrame
	block.LocalTransparencyModifier = 1
	state.copy.LocalTransparencyModifier = 0
	state.copy.CFrame = rest - normal * (0.14 + 0.16 * progress)
	local tween = TweenService:Create(state.copy, REBOUND, { CFrame = rest })
	state.tween = tween
	tween.Completed:Once(function(playback)
		if playback == Enum.PlaybackState.Completed and ghost == state and state.stamp == stamp then
			if not block.Parent then
				dropGhost()
				return
			end
			state.copy.LocalTransparencyModifier = 1
			block.LocalTransparencyModifier = 0
		end
	end)
	tween:Play()
	task.delay(1, function()
		if ghost == state and state.stamp == stamp then
			dropGhost()
		end
	end)
end

-- El brazo hace el golpe: el script Animate de Roblox reproduce el "Slash" del arma equipada.
function HitEffects.swing(tool: Tool)
	local anim = Instance.new("StringValue")
	anim.Name = "toolanim"
	anim.Value = "Slash"
	anim.Parent = tool
end

-- Cada golpe: trozos del mineral desde el punto donde pega el pico, y el bloque se hunde y rebota.
-- progress (0 a 1) dice cuánto falta para romperlo: cerca del final salen más trozos y sube el tono.
function HitEffects.hit(block: BasePart, position: Vector3, normal: Vector3, hot: boolean?, progress: number?)
	local near = progress or 0
	local rig = hitRig(position, normal)
	local look = MineralFx.look(block:GetAttribute("Ore"), block.Color)
	dress(rig, look, false, hot == true, 1)
	local pieces, puffs = MineralFx.hitCount(near, quality.lite)
	rig.chips:Emit(pieces)
	rig.dust:Emit(puffs)
	local now = os.clock()
	if now - lastHitSound >= HIT_SOUND_GAP then
		lastHitSound = now
		local speed = (if hot then 1.33 else 1) * (1 + 0.15 * near)
		local clips = MineralFx.Sounds[look.family].hits
		lastHitClip = MineralFx.nextHit(lastHitClip, #clips, math.random())
		local clip = clips[lastHitClip]
		playHit(position, { id = clip.id, volume = clip.volume, speed = speed, start = clip.start })
	end
	push(block, normal, near)
end

-- Destellos del color del mineral que salen en todas direcciones.
local function sparkles(attachment: Attachment, color: Color3, amount: number, size: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SPARKLE
	emitter.Color = ColorSequence.new(lighter(color, 0.5), color)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Speed = NumberRange.new(6, 12)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 4
	emitter.Rate = 0
	emitter.Parent = attachment
	emitter:Emit(amount)
end

-- Al romperse: trozos del mineral desde todo el bloque.
-- rank es el puesto del mineral en su pozo: el 2.º suma destellos; el 3.º, además, un flash y un campanazo.
-- dry: el pico no alcanza y no se obtuvo mineral, así que no se celebra (polvo gris y sonido hueco).
function HitEffects.broken(oreId: any, blockColor: Color3, center: Vector3, blockSize: number, rank: number?, dry: boolean?)
	if ghost and not ghost.block.Parent then
		dropGhost()
	end
	local look = MineralFx.look(oreId, blockColor)
	local rig = breakRig(center, blockSize)
	dress(rig, look, dry == true, false, 1.6)
	local lite = quality.lite
	rig.dust:Emit(if lite then 3 else 6)
	if dry then
		playBreak(center, { id = SOUNDS.broken.id, volume = 0.45, speed = 0.7 })
		return
	end
	rig.chips.ShapeInOut = if MineralFx.Families[look.family].inward
		then Enum.ParticleEmitterShapeInOut.Inward
		else Enum.ParticleEmitterShapeInOut.Outward
	rig.chips:Emit(if lite then 5 else 10)
	playBreak(center, MineralFx.Sounds[look.family].broken)
	if rank == 2 then
		rig.shine:Emit(if lite then 4 else 8)
	elseif rank == 3 then
		rig.shine:Emit(if lite then 6 else 14)
		playBreak(center, SOUNDS.shine)
		local light = rig.light
		if light and not lite then
			light.Color = look.main
			light.Brightness = 4
			light.Enabled = true
			local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			local fade = TweenService:Create(light, info, { Brightness = 0 })
			fade.Completed:Once(function(playback)
				if playback == Enum.PlaybackState.Completed then
					light.Enabled = false
				end
			end)
			fade:Play()
		end
	end
end

-- Polvo que sube de una cara de arriba (temblor de la mina).
function HitEffects.puff(position: Vector3, color: Color3, amount: number, size: number)
	dust(position, Vector3.yAxis, color, if quality.lite then math.ceil(amount / 2) else amount, size)
end

-- Algo pesado que cae: polvo y golpe seco.
function HitEffects.thud(position: Vector3, color: Color3)
	playAt(dust(position, Vector3.yAxis, color, if quality.lite then 6 else 12, 1.6), { id = SOUNDS.broken.id, volume = 0.6, speed = 0.8 })
end

function HitEffects.wave(position: Vector3)
	local origin = dust(position, Vector3.yAxis, Color3.fromRGB(255, 199, 70), 14, 1)
	playAt(origin, SOUNDS.shine)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide, ring.CanTouch, ring.CanQuery, ring.CastShadow = false, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 176, 47)
	ring.Transparency = 0.38
	ring.Size = Vector3.new(0.1, 1, 1)
	ring.CFrame = CFrame.new(position + Vector3.yAxis * 2.08) * CFrame.Angles(0, 0, math.pi/2)
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.38), {Size = Vector3.new(0.1, 12, 12), Transparency = 1}):Play()
	Debris:AddItem(ring, 0.45)
end

function HitEffects.special(pos: Vector3, kind: string, color: Color3, hits: {Vector3})
	local bomb = kind == "Bomb"
	local origin = dust(pos,Vector3.yAxis,color,if bomb then 36 else 9,if bomb then 3 else 1)
	sparkles(origin,color,24,1.1)
	playAt(origin,if bomb then {id=SOUNDS.broken.id,volume=1,speed=.62} else SOUNDS.shine)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, 14, 4
	light.Parent = origin
	TweenService:Create(light,TweenInfo.new(.4),{Brightness=0}):Play()
	local prev = pos
	for i,center in hits do
		local start = prev
		task.delay(if bomb then 0 else (i-1)*.065,function()
			local puff = dust(center,Vector3.yAxis,color,6,1.55)
			if bomb then
				chips(center,Vector3.yAxis,color,Enum.Material.Rock,3,.56)
			else
				local a = Instance.new("Attachment")
				a.Position = start
				a.Parent = workspace.Terrain
				local bolt = Instance.new("Beam")
				bolt.Attachment0, bolt.Attachment1 = a,puff
				bolt.FaceCamera = true
				bolt.Width0, bolt.Width1 = .45,.19
				bolt.LightEmission = 1
				bolt.Color = ColorSequence.new(Color3.new(1,1,1),color)
				bolt.Parent = a
				Debris:AddItem(a,.28)
				sparkles(puff,color,8,.8)
			end
		end)
		prev = center
	end
end

return HitEffects
