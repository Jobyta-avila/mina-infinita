--!strict
-- Efectos de picar, solo en este cliente: el golpe del brazo, el polvo, las esquirlas,
-- el temblor del bloque y el sonido. El daño real lo sigue decidiendo el servidor.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local HitEffects = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- Sonidos de la biblioteca de Roblox (Pro Sound Effects, gratis para cualquier juego).
local SOUNDS = {
	hit = { id = "rbxassetid://9118630399", volume = 0.6 }, -- Rock Impacts 5
	broken = { id = "rbxassetid://9119037874", volume = 0.9 }, -- Shale Break 15
	-- El campanazo del cofre, más agudo, para el mineral valioso del pozo.
	shine = { id = "rbxassetid://8807960350", volume = 0.6, speed = 1.35 },
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

-- Se cargan al empezar para que el primer golpe no salga mudo.
task.spawn(function()
	local preload = {}
	for _, sound in SOUNDS do
		local instance = Instance.new("Sound")
		instance.SoundId = sound.id
		table.insert(preload, instance)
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

-- Copia que tiembla en lugar de cada bloque golpeado (el bloque real nunca se mueve).
local ghosts: { [BasePart]: BasePart } = setmetatable({}, { __mode = "k" }) :: any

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

-- El temblor es solo visual: una copia sin colisión tiembla y el bloque real se oculta un instante
-- (solo en esta pantalla). Mover el bloque real empujaría al personaje que está parado encima.
local function shake(block: BasePart)
	local ghost = ghosts[block]
	if not ghost then
		-- Copia del bloque tal cual (pieza simple o modelo de Blender), sin sus atributos ni hijos.
		local copy = block:Clone()
		copy:ClearAllChildren()
		for name in copy:GetAttributes() do
			copy:SetAttribute(name, nil)
		end
		copy.Name = "Temblor"
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.LocalTransparencyModifier = 0
		copy.Parent = workspace
		ghost = copy
		ghosts[block] = copy
	end
	local shown = ghost :: BasePart
	local rest = block.CFrame
	local jolt = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.35
	block.LocalTransparencyModifier = 1
	shown.CFrame = rest + jolt
	local tween = TweenService:Create(shown, TweenInfo.new(0.12, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
		CFrame = rest,
	})
	tween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and ghosts[block] == shown then
			ghosts[block] = nil
			shown:Destroy()
			block.LocalTransparencyModifier = 0
		end
	end)
	tween:Play()
end

-- El brazo hace el golpe: el script Animate de Roblox reproduce el "Slash" del arma equipada.
function HitEffects.swing(tool: Tool)
	local anim = Instance.new("StringValue")
	anim.Name = "toolanim"
	anim.Value = "Slash"
	anim.Parent = tool
end

-- Cada golpe: polvo y esquirlas desde el punto donde pega el pico, y el bloque tiembla.
function HitEffects.hit(block: BasePart, position: Vector3, normal: Vector3, hot: boolean?)
	local color = if hot then Color3.fromRGB(255, 162, 37) else block.Color
	local puff = dust(position, normal, color, if hot then 16 else 8, 1)
	playAt(puff, if hot then { id = SOUNDS.hit.id, volume = 0.6, speed = 1.33 } else SOUNDS.hit)
	chips(position, normal, block.Color, block.Material, 2, 0.35)
	shake(block)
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

-- Al romperse: una nube más grande y más trozos, desde donde estaba el bloque.
-- rank es el puesto del mineral en su pozo: el 2.º suma destellos; el 3.º, además, un flash y un campanazo.
function HitEffects.broken(color: Color3, material: Enum.Material, center: Vector3, blockSize: number, rank: number?)
	local attachment = dust(center, Vector3.yAxis, color, 22, blockSize * 0.6)
	playAt(attachment, SOUNDS.broken)
	chips(center, Vector3.yAxis, color, material, 7, blockSize * 0.22)
	if rank == 2 then
		sparkles(attachment, color, 12, blockSize * 0.25)
	elseif rank == 3 then
		sparkles(attachment, color, 28, blockSize * 0.35)
		playAt(attachment, SOUNDS.shine)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = blockSize * 4
		light.Brightness = 4
		light.Parent = attachment
		TweenService:Create(light, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	end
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
