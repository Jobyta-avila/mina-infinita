--!strict
-- Portal en espiral (ver "Diseño técnico - Portal en espiral"): el disco gira, tres puntos que orbitan
-- sueltan chispas del color del destino (forman hélices que suben), un zumbido cerca y un whoosh al viajar.
-- Solo en este cliente; el servidor no cambia.

local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PortalFx = require(Shared:WaitForChild("PortalFx"))
local Remotes = require(Shared:WaitForChild("Remotes"))

-- "Energy Field Constant Rotating Swooshes 1 (SFX)", Pro Sound Effects.
local HUM_ID = "rbxassetid://9114330786"
-- "Crystal_Chime_Teleport_Whoosh_V1", Creator Store (gratis).
local WHOOSH_ID = "rbxassetid://76843646912123"

local EMITTERS = 3
local ORBIT_RADIUS = 3
local ACTIVE_DISTANCE = 120 -- más lejos no se anima (los pozos de otros jugadores)

type Fx = {
	portal: BasePart,
	visual: PVInstance,
	base: CFrame,
	center: Vector3,
	anchor: Part,
	points: { Attachment },
}

local active: { [BasePart]: Fx } = {}

local PortalEffects = {}

local function sparkles(color: Color3): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "ChispasPortal"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.4, 2.2)
	e.Rate = 16
	e.Speed = NumberRange.new(2.5, 3.5)
	e.SpreadAngle = Vector2.new(6, 6)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.LockedToPart = false
	return e
end

local function decorate(portal: Instance)
	if not portal:IsA("BasePart") or active[portal] then
		return
	end
	-- El modelo de Blender va como hijo del portal; si no está, gira la parte de neón.
	local visual: PVInstance = portal
	for _, child in portal:GetChildren() do
		if child:IsA("Model") or child:IsA("BasePart") then
			visual = child
			break
		end
	end
	local base = visual:GetPivot()
	local center = Vector3.new(base.Position.X, portal.Position.Y, base.Position.Z)

	local anchor = Instance.new("Part")
	anchor.Name = "EspiralPortal"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(center)
	anchor.Parent = portal

	local points = {}
	for i = 1, EMITTERS do
		local a = Instance.new("Attachment")
		a.Name = "Punto" .. i
		a.Parent = anchor
		sparkles(portal.Color).Parent = a
		table.insert(points, a)
	end

	local hum = Instance.new("Sound")
	hum.Name = "ZumbidoPortal"
	hum.SoundId = HUM_ID
	hum.Looped = true
	hum.Volume = 0.45
	hum.RollOffMode = Enum.RollOffMode.InverseTapered
	hum.RollOffMinDistance = 6
	hum.RollOffMaxDistance = 25
	hum.Parent = anchor
	hum:Play()

	active[portal] = { portal = portal, visual = visual, base = base, center = center, anchor = anchor, points = points }
end

local function step()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local t = os.clock()
	local spin = CFrame.Angles(0, PortalFx.spinAngle(t), 0)
	for portal, fx in active do
		if not portal.Parent then
			active[portal] = nil
			continue
		end
		local near = (camera.CFrame.Position - fx.center).Magnitude <= ACTIVE_DISTANCE
		for i, point in fx.points do
			local emitter = point:FindFirstChildOfClass("ParticleEmitter")
			if emitter then
				emitter.Enabled = near
			end
			if near then
				point.Position = PortalFx.orbit(t, i, EMITTERS, ORBIT_RADIUS) + Vector3.new(0, 0.4, 0)
			end
		end
		if near then
			fx.visual:PivotTo(CFrame.new(fx.base.Position) * spin * fx.base.Rotation)
		end
	end
end

function PortalEffects.start()
	for _, portal in CollectionService:GetTagged("Portal") do
		decorate(portal)
	end
	CollectionService:GetInstanceAddedSignal("Portal"):Connect(decorate)
	RunService.RenderStepped:Connect(step)

	-- Whoosh: al usar el portal y llegar el aviso del viaje poco después.
	local whoosh = Instance.new("Sound")
	whoosh.Name = "WhooshPortal"
	whoosh.SoundId = WHOOSH_ID
	whoosh.Volume = 0.8
	whoosh.Parent = SoundService
	local usedAt: number? = nil
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local parent = prompt.Parent
		if parent and CollectionService:HasTag(parent, "Portal") then
			usedAt = os.clock()
		end
	end)
	Remotes.get("Notify").OnClientEvent:Connect(function(code: string)
		if code == "Teleported" and PortalFx.wasPortalTrip(usedAt, os.clock()) then
			usedAt = nil
			whoosh:Play()
		end
	end)
end

return PortalEffects
