--!strict
-- Celebración de un momento grande, solo en este cliente: ráfaga desde el personaje,
-- brillo en los bordes de la pantalla y un sonido. El estilo lo decide Shared.Celebrations.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Celebrations = require(game:GetService("ReplicatedStorage").Shared.Celebrations)

local CelebrationEffects = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local AMOUNT: { [Celebrations.Size]: number } = { small = 20, medium = 45, big = 80 }
local GLOW_SECONDS = 0.8

local player = Players.LocalPlayer

local function lighter(color: Color3): Color3
	return color:Lerp(Color3.new(1, 1, 1), 0.55)
end

-- Destellos que salen en todas direcciones desde el personaje y caen despacio.
local function burst(style: Celebrations.Style)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "Celebracion"
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SPARKLE
	emitter.Color = ColorSequence.new(lighter(style.color), style.color)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, if style.size == "big" then 1.1 else 0.8),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.8, 1.5)
	emitter.Speed = NumberRange.new(10, if style.size == "big" then 26 else 18)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3
	emitter.Acceleration = Vector3.new(0, -8, 0)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-180, 180)
	emitter.Rate = 0
	emitter.Parent = attachment
	attachment.Parent = root
	local amount = AMOUNT[style.size]
	emitter:Emit(amount)
	if style.size == "big" then
		-- Una segunda oleada para que el prestigio dure un poco más.
		task.delay(0.3, function()
			if emitter.Parent then
				emitter:Emit(amount // 2)
			end
		end)
	end
	Debris:AddItem(attachment, 2.5)
end

-- Brillo del color del momento en los cuatro bordes, que aparece y se apaga.
local function glow(style: Celebrations.Style)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Celebracion"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.ResetOnSpawn = false
	local depth = if style.size == "big" then 0.22 else 0.15
	-- Cada borde: posición, tamaño y hacia dónde se desvanece (rotación del degradado).
	local edges = {
		{ UDim2.fromScale(0, 0), UDim2.fromScale(1, depth), 90 },
		{ UDim2.fromScale(0, 1 - depth), UDim2.fromScale(1, depth), -90 },
		{ UDim2.fromScale(0, 0), UDim2.fromScale(depth * 0.6, 1), 0 },
		{ UDim2.fromScale(1 - depth * 0.6, 0), UDim2.fromScale(depth * 0.6, 1), 180 },
	}
	local frames = {}
	for _, edge in edges do
		local frame = Instance.new("Frame")
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = style.color
		frame.BackgroundTransparency = 1
		frame.Position = edge[1]
		frame.Size = edge[2]
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = edge[3]
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = frame
		frame.Parent = gui
		table.insert(frames, frame)
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	local peak = if style.size == "big" then 0.25 else 0.45
	for _, frame in frames do
		local appear = TweenService:Create(frame, TweenInfo.new(GLOW_SECONDS * 0.25), { BackgroundTransparency = peak })
		appear.Completed:Connect(function()
			TweenService:Create(frame, TweenInfo.new(GLOW_SECONDS * 0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
		end)
		appear:Play()
	end
	Debris:AddItem(gui, GLOW_SECONDS + 0.2)
end

local function sound(style: Celebrations.Style)
	local s = Instance.new("Sound")
	s.Name = "Celebracion"
	s.SoundId = style.sound
	s.Volume = if style.size == "small" then 0.6 else 0.8
	s.PlaybackSpeed = style.speed
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 8)
end

function CelebrationEffects.play(style: Celebrations.Style)
	burst(style)
	if style.glow then
		glow(style)
	end
	sound(style)
end

return CelebrationEffects
