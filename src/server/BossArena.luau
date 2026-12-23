--!strict
-- Arena de un jefe, hecha con figuras simples que BossRoom viste con el kit de Blender: suelo redondo, repisa de llegada bajo la boca del pozo
-- (−Z), balcón con el cofre y el portal (+Z) tapado con hielo, el cuerpo invisible que choca, el núcleo y las plataformas.
-- El jefe que se ve lo dibuja el cliente (client/BossView).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossClimb = require(Shared.BossClimb)
local BossConfig = require(Shared.BossConfig)
local BossRoom = require(script.Parent.BossRoom)

export type Arena = {
	spec: BossConfig.Spec,
	folder: Instance,
	center: Vector3,
	ledge: Vector3, -- donde aparece el jugador
	edge: Vector3, -- borde de la arena: donde repite la fase
	core: BasePart,
	ice: BasePart, -- tapa el balcón
	steps: Folder,
	kit: Instance?, -- arte de la sala
	climb: number, -- cambia al mostrar o quitar plataformas: para los bucles viejos
}

local BossArena = {}

local ICE = Color3.fromRGB(150, 195, 225)
local ICE_DARK = Color3.fromRGB(80, 120, 160)
local SNOW = Color3.fromRGB(225, 238, 248)
local WALL_HEIGHT = 40
local ICE_CLEAR = 0.35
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

-- Arma la arena dentro de "folder". center: centro del suelo. kit: el arte (sin él, el de ServerStorage).
function BossArena.build(spec: BossConfig.Spec, center: Vector3, ownerUserId: number, folder: Instance, kit: Instance?): Arena
	local art = kit or ServerStorage:FindFirstChild(BossRoom.KIT)
	local R, SIDE, LEDGE_HEIGHT = spec.arenaRadius, spec.sideSize, spec.ledgeHeight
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
	part("Inicio", Vector3.new(SIDE, LEDGE_HEIGHT, SIDE), CFrame.new(center + Vector3.new(0, LEDGE_HEIGHT / 2, -mid)), ICE, folder)
	part("Meta", Vector3.new(SIDE, 4, SIDE), CFrame.new(center + Vector3.new(0, -2, mid)), ICE, folder)
	-- hielo del balcón, de piso a techo: nadie lo salta
	local ice = part("Hielo", Vector3.new(SIDE + 4, WALL_HEIGHT, 2), CFrame.new(center + Vector3.new(0, WALL_HEIGHT / 2, R + 1)), Color3.fromRGB(190, 235, 255), folder)
	ice.Transparency = ICE_CLEAR
	-- paredes de la repisa y del balcón, metidas un poco en la arena para no dejar rendijas
	for _, side in { -1, 1 } do
		for _, x in { -1, 1 } do
			part("Pared", Vector3.new(2, WALL_HEIGHT, SIDE + 4), CFrame.new(center + Vector3.new(x * (SIDE / 2 + 1), WALL_HEIGHT / 2, side * (mid - 2))), ICE_DARK, folder)
		end
		part("Pared", Vector3.new(SIDE + 4, WALL_HEIGHT, 2), CFrame.new(center + Vector3.new(0, WALL_HEIGHT / 2, side * (mid + SIDE / 2 + 1))), ICE_DARK, folder)
	end
	-- techo de toda la sala, salvo la boca del pozo sobre la repisa
	local near, far = -R, mid + SIDE / 2 + 2
	part("Techo", Vector3.new(2 * R + 12, 2, far - near), CFrame.new(center + Vector3.new(0, WALL_HEIGHT + 1, (near + far) / 2)), ICE_DARK, folder)
	-- luces frías: la sala está bajo tierra
	for _, at in { Vector3.new(24, 30, 24), Vector3.new(-24, 30, 24), Vector3.new(24, 30, -24), Vector3.new(-24, 30, -24), Vector3.new(0, 14, mid), Vector3.new(0, 36, -mid) } do
		local lamp = part("Luz", Vector3.one, CFrame.new(center + at), SNOW, folder)
		lamp.Transparency = 1
		lamp.CanCollide = false
		lamp.CanQuery = false
		lamp.CanTouch = false
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(205, 232, 255)
		light.Range = 50
		light.Brightness = 0.35 -- se suman sobre el jefe: más, y se ve blanco
		light.Parent = lamp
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
	CollectionService:AddTag(core, "BossCore")

	BossRoom.dress(folder, center, art)

	local steps = Instance.new("Folder")
	steps.Name = "Plataformas"
	steps.Parent = folder

	return {
		spec = spec,
		folder = folder,
		center = center,
		ledge = center + Vector3.new(0, LEDGE_HEIGHT + 3, -mid),
		edge = center + Vector3.new(0, 3, -(R - 6)),
		core = core,
		ice = ice,
		steps = steps,
		kit = art,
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
		BossRoom.skin(p, if i == #steps then "Final" elseif s.moving then "Movil" else "Fija", arena.kit, arena.center.Y)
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
					local shown = p:FindFirstChild("Piel") or p;
					(shown :: BasePart).Transparency = if dim then 0.7 else 0
				end
			end
			task.wait(0.2)
		end
	end)
end

-- El hielo que tapa el balcón: se derrite al vencerlo o al llegar por el atajo.
function BossArena.setIce(arena: Arena, closed: boolean)
	arena.ice.CanCollide = closed
	arena.ice.Transparency = if closed then ICE_CLEAR else 1
end

-- Como recién armada, para otra pelea.
function BossArena.reset(arena: Arena)
	BossArena.hideClimb(arena)
	BossArena.setIce(arena, true)
end

return BossArena
