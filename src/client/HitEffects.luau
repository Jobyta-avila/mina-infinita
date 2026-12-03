--!strict
-- Efectos de picar, solo visuales y solo en este cliente: el golpe del brazo, el polvo,
-- las esquirlas y el temblor del bloque. El daño real lo sigue decidiendo el servidor.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local HitEffects = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

-- Copia que tiembla en lugar de cada bloque golpeado (el bloque real nunca se mueve).
local ghosts: { [BasePart]: BasePart } = setmetatable({}, { __mode = "k" }) :: any

local function lighter(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function dust(position: Vector3, normal: Vector3, color: Color3, amount: number, size: number)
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
		local copy = Instance.new("Part")
		copy.Name = "Temblor"
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanQuery = false
		copy.CanTouch = false
		copy.Size = block.Size
		copy.Color = block.Color
		copy.Material = block.Material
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
function HitEffects.hit(block: BasePart, position: Vector3, normal: Vector3)
	dust(position, normal, block.Color, 8, 1)
	chips(position, normal, block.Color, block.Material, 2, 0.35)
	shake(block)
end

-- Al romperse: una nube más grande y más trozos, desde donde estaba el bloque.
function HitEffects.broken(color: Color3, material: Enum.Material, center: Vector3, blockSize: number)
	dust(center, Vector3.yAxis, color, 22, blockSize * 0.6)
	chips(center, Vector3.yAxis, color, material, 7, blockSize * 0.22)
end

return HitEffects
