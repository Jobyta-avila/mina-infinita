--!strict
-- Efecto al abrir el cofre del fondo, solo en este cliente: chispas doradas que suben y un sonido corto.

local Debris = game:GetService("Debris")

local ChestEffects = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
-- "Ching" de la biblioteca de Roblox, el mismo que usa el Hud al vender.
local SOUND_ID = "rbxassetid://8807960350"
local GOLD = Color3.fromRGB(255, 210, 80)

function ChestEffects.play(chest: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.CFrame = CFrame.new(0, chest.Size.Y / 2, 0)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SPARK
	emitter.Color = ColorSequence.new(GOLD, Color3.fromRGB(255, 240, 170))
	emitter.LightEmission = 0.8
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(0.7, 1)
	emitter.Speed = NumberRange.new(6, 12)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, 4, 0)
	emitter.Rate = 0
	emitter.Parent = attachment

	local sound = Instance.new("Sound")
	sound.SoundId = SOUND_ID
	sound.Volume = 0.8
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = 80
	sound.Parent = attachment

	attachment.Parent = chest
	emitter:Emit(30)
	sound:Play()
	Debris:AddItem(attachment, 2)
end

return ChestEffects
