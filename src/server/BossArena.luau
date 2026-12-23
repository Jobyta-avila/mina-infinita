--!strict
-- Arena de un jefe, hecha con figuras simples (versión de prueba): suelo redondo, repisa de llegada (−Z), balcón (+Z)
-- tapado con hielo, el cuerpo invisible que choca, el núcleo y las plataformas para trepar.
-- El jefe que se ve lo dibuja el cliente (client/BossView).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossClimb = require(Shared.BossClimb)
local BossConfig = require(Shared.BossConfig)

export type Arena = {
	spec: BossConfig.Spec,
	folder: Folder,
	center: Vector3,
	ledge: Vector3, -- donde aparece el jugador
	edge: Vector3, -- borde de la arena: donde repite la fase
	core: BasePart,
	steps: Folder,
	climb: number, -- cambia al mostrar o quitar plataformas: para los bucles viejos
}

local BossArena = {}

local ICE = Color3.fromRGB(150, 195, 225)
local ICE_DARK = Color3.fromRGB(80, 120, 160)
local SNOW = Color3.fromRGB(225, 238, 248)
local WALL_HEIGHT = 40
local LEDGE_HEIGHT = 24
local SIDE = 24 -- ancho de la repisa y del balcón
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- un cilindro tiene el eje en X: así queda de pie

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Ice
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Unbreakable", true)
	p.Parent = parent
	return p
end

local function disc(name: string, radius: number, height: number, top: Vector3, color: Color3, parent: Instance): Part
	local p = part(name, Vector3.new(height, radius * 2, radius * 2), CFrame.new(top - Vector3.new(0, height / 2, 0)) * UPRIGHT, color, parent)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function barrier(size: Vector3, position: Vector3, parent: Instance)
	local p = part("Barrera", size, CFrame.new(position), ICE, parent)
	p.Transparency = 1
	p.CanQuery = false
end

function BossArena.build(spec: BossConfig.Spec, center: Vector3, ownerUserId: number): Arena
	local folder = Instance.new("Folder")
	folder.Name = "Arena_" .. ownerUserId
	local R = spec.arenaRadius
	local mid = R + SIDE / 2 -- centro de la repisa y del balcón

	disc("Suelo", R + 5, 4, center, SNOW, folder)
	-- pared en tramos, con hueco para la repisa y el balcón
	for d = 20, 340, 10 do
		if math.abs(d - 180) >= 20 then
			local a = math.rad(d)
			local at = center + Vector3.new(math.sin(a) * (R + 1), WALL_HEIGHT / 2, math.cos(a) * (R + 1))
			part("Pared", Vector3.new(7.6, WALL_HEIGHT, 2), CFrame.new(at) * CFrame.Angles(0, a, 0), ICE_DARK, folder)
		end
	end
	part("Repisa", Vector3.new(SIDE, LEDGE_HEIGHT, SIDE), CFrame.new(center + Vector3.new(0, LEDGE_HEIGHT / 2, -mid)), ICE, folder)
	part("Balcon", Vector3.new(SIDE, 4, SIDE), CFrame.new(center + Vector3.new(0, -2, mid)), ICE, folder)
	part("Hielo", Vector3.new(SIDE - 2, 16, 2), CFrame.new(center + Vector3.new(0, 8, R + 1)), Color3.fromRGB(190, 235, 255), folder).Transparency = 0.35
	-- nadie se cae por los lados de la repisa ni del balcón
	for _, z in { -mid, mid } do
		local base = center + Vector3.new(0, if z < 0 then LEDGE_HEIGHT + 10 else 10, z)
		barrier(Vector3.new(1, 20, SIDE), base + Vector3.new(-SIDE / 2, 0, 0), folder)
		barrier(Vector3.new(1, 20, SIDE), base + Vector3.new(SIDE / 2, 0, 0), folder)
		barrier(Vector3.new(SIDE, 20, 1), base + Vector3.new(0, 0, if z < 0 then -SIDE / 2 else SIDE / 2), folder)
	end

	local body = disc("Cuerpo", spec.bodyRadius, spec.bodyHeight, center + Vector3.new(0, spec.bodyHeight, 0), ICE, folder)
	body.Transparency = 1
	body.CanQuery = false

	local core = part("Nucleo", Vector3.one * 4, CFrame.new(center + Vector3.new(0, spec.coreHeight, -spec.coreRadius)), Color3.fromRGB(0, 245, 212), folder)
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	core.CanCollide = false
	core.CanQuery = false
	core:SetAttribute("BossCore", true)
	core:SetAttribute("Owner", ownerUserId)

	local steps = Instance.new("Folder")
	steps.Name = "Plataformas"
	steps.Parent = folder

	local arenas = workspace:FindFirstChild("BossArenas")
	if not arenas then
		arenas = Instance.new("Folder")
		arenas.Name = "BossArenas"
		arenas.Parent = workspace
	end
	folder.Parent = arenas
	return {
		spec = spec,
		folder = folder,
		center = center,
		ledge = center + Vector3.new(0, LEDGE_HEIGHT + 3, -mid),
		edge = center + Vector3.new(0, 3, -(R - 6)),
		core = core,
		steps = steps,
		climb = 0,
	}
end

-- La plataforma va y viene hacia afuera, unida a un ancla: así lleva al jugador que está encima.
local function makeMover(step: Part, angle: number, spec: BossConfig.Spec, parent: Instance): PrismaticConstraint
	local axis = CFrame.new(step.Position) * CFrame.Angles(0, angle - math.pi / 2, 0) -- X hacia afuera
	local anchor = part(step.Name .. "_Ancla", Vector3.one, axis, ICE, parent)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	local a0 = Instance.new("Attachment")
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.CFrame = step.CFrame:ToObjectSpace(axis)
	a1.Parent = step
	local slider = Instance.new("PrismaticConstraint")
	slider.Attachment0 = a0
	slider.Attachment1 = a1
	slider.ActuatorType = Enum.ActuatorType.Servo
	slider.ServoMaxForce = 1e7
	slider.Speed = 4 * spec.movingAmp / spec.movingPeriod
	slider.LimitsEnabled = true
	slider.LowerLimit = -spec.movingAmp
	slider.UpperLimit = spec.movingAmp
	slider.TargetPosition = spec.movingAmp
	slider.Parent = step
	local level = Instance.new("AlignOrientation")
	level.Mode = Enum.OrientationAlignmentMode.OneAttachment
	level.Attachment0 = a1
	level.RigidityEnabled = true
	level.CFrame = axis.Rotation
	level.Parent = step
	step.Anchored = false
	step:SetNetworkOwner(nil)
	return slider
end

function BossArena.hideClimb(arena: Arena)
	arena.climb += 1
	arena.steps:ClearAllChildren()
	arena.core.CanQuery = false
end

function BossArena.showClimb(arena: Arena, steps: { BossClimb.Step }, yaw: number)
	BossArena.hideClimb(arena)
	local spec = arena.spec
	local movers: { PrismaticConstraint } = {}
	for i, s in steps do
		local p = disc("P" .. i, s.size / 2, 1.2, arena.center + Vector3.new(s.x, s.y, s.z), if s.moving then Color3.fromRGB(120, 170, 255) else Color3.fromRGB(120, 230, 235), arena.steps)
		if s.moving then
			table.insert(movers, makeMover(p, s.angle, spec, arena.steps))
		end
	end
	arena.core.Position = arena.center + Vector3.new(math.sin(yaw) * spec.coreRadius, spec.coreHeight, math.cos(yaw) * spec.coreRadius)
	arena.core.CanQuery = true
	if #movers == 0 then
		return
	end
	local mine = arena.climb
	task.spawn(function()
		while true do
			task.wait(spec.movingPeriod / 2)
			if arena.climb ~= mine then
				return
			end
			for _, slider in movers do
				slider.TargetPosition = -slider.TargetPosition
			end
		end
	end)
end

-- Avisa que las plataformas se van a hundir.
function BossArena.blink(arena: Arena)
	local mine = arena.climb
	task.spawn(function()
		local dim = false
		while arena.climb == mine do
			dim = not dim
			for _, p in arena.steps:GetChildren() do
				if p:IsA("BasePart") and p.CanCollide then
					p.Transparency = if dim then 0.7 else 0
				end
			end
			task.wait(0.2)
		end
	end)
end

-- Al vencerlo se derrite el hielo del balcón.
function BossArena.openBalcony(arena: Arena)
	local ice = arena.folder:FindFirstChild("Hielo")
	if ice then
		ice:Destroy()
	end
end

function BossArena.destroy(arena: Arena)
	arena.climb += 1
	arena.folder:Destroy()
end

return BossArena
