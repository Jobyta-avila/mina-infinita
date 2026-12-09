--!strict
-- Aura dorada de la entrada a la mina (ver "Diseño técnico - Aura de la entrada a la mina"): contorno que
-- pulsa, luz cálida en el arco y chispas que suben. Solo en este cliente; no toca el lugar.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))

local GOLD = Color3.fromRGB(255, 205, 80)
local PERIOD = 2 -- segundos por pulso

local MineGlow = {}

local function decorate(entrance: BasePart, folder: Folder)
	local glow = Instance.new("Highlight")
	glow.Name = "AuraEntrada"
	glow.Adornee = entrance
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.FillColor = GOLD
	glow.OutlineColor = GOLD
	glow.FillTransparency = 0.92
	glow.OutlineTransparency = 0.1
	glow.Parent = folder

	-- Parte invisible al ras del suelo, del ancho del hueco del arco: de ahí salen las chispas y la luz.
	local base = Instance.new("Part")
	base.Name = "ChispasEntrada"
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.CanTouch = false
	base.Transparency = 1
	base.Size = Vector3.new(entrance.Size.X * 0.5, 0.4, 1.5)
	base.CFrame = entrance.CFrame * CFrame.new(0, -entrance.Size.Y / 2 + 0.5, 0)
	base.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 20
	light.Brightness = 1
	light.Parent = base

	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Chispas"
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(GOLD, Color3.fromRGB(255, 240, 170))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) })
	sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1), NumberSequenceKeypoint.new(1, 1) })
	sparks.Lifetime = NumberRange.new(2, 3.5)
	sparks.Rate = 28
	sparks.Speed = NumberRange.new(1.5, 3)
	sparks.SpreadAngle = Vector2.new(15, 15)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	sparks.Shape = Enum.ParticleEmitterShape.Box
	sparks.Parent = base

	RunService.RenderStepped:Connect(function()
		local p = UiStyle.pulse(os.clock(), PERIOD)
		glow.FillTransparency = 0.85 - 0.25 * p
		glow.OutlineTransparency = 0.25 - 0.25 * p
		light.Brightness = 1 + 2 * p
	end)
end

function MineGlow.start()
	local folder = Instance.new("Folder")
	folder.Name = "AuraMina"
	folder.Parent = workspace
	local done: { [Instance]: boolean } = {}
	local function add(inst: Instance)
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) and not done[inst] then
			done[inst] = true
			decorate(inst, folder)
		end
	end
	for _, inst in CollectionService:GetTagged("MineEntrance") do
		add(inst)
	end
	CollectionService:GetInstanceAddedSignal("MineEntrance"):Connect(add)
end

return MineGlow
