--!strict
-- Posiciones del pozo en el mundo. La cara superior de la capa 1 está a Origin.Y.

local BossConfig = require(script.Parent.BossConfig)
local Config = require(script.Parent.Config)
local ParkourCourses = require(script.Parent.ParkourCourses)
local ParkourGen = require(script.Parent.ParkourGen)

local Pit = Config.Pit

local PitLayout = {}

function PitLayout.slotOrigin(slot: number): Vector3
	return Pit.Origin + Vector3.new((slot - 1) * Pit.SlotSpacing, 0, 0)
end

-- Centro del bloque (x, z entre 1 y Width) de una capa.
function PitLayout.blockPosition(slot: number, layer: number, x: number, z: number): Vector3
	local origin = PitLayout.slotOrigin(slot)
	local half = Pit.Width / 2
	return origin
		+ Vector3.new(
			(x - 0.5 - half) * Pit.BlockSize,
			-(layer - 0.5) * Pit.BlockSize,
			(z - 0.5 - half) * Pit.BlockSize
		)
end

-- Punto 3 studs encima de la cara superior de la capa, en el centro del pozo.
function PitLayout.standPosition(slot: number, layer: number): Vector3
	local origin = PitLayout.slotOrigin(slot)
	return origin + Vector3.new(0, -(layer - 1) * Pit.BlockSize + 3, 0)
end

-- Punto 3 studs encima de la cara superior de la capa, en el centro de la columna (x, z).
function PitLayout.standPositionAt(slot: number, layer: number, x: number, z: number): Vector3
	local block = PitLayout.blockPosition(slot, layer, x, z)
	return Vector3.new(block.X, PitLayout.standPosition(slot, layer).Y, block.Z)
end

-- Punto 3 studs encima del piso de la plataforma, sobre el marco sur (fuera de la abertura).
function PitLayout.platformPosition(slot: number): Vector3
	local origin = PitLayout.slotOrigin(slot)
	local inner = Pit.Width * Pit.BlockSize
	return origin + Vector3.new(0, Pit.PlatformHeight + 0.5 + 3, inner / 2 + Pit.PlatformWidth / 2)
end

-- Centro de la boca del pozo más cercano, al nivel del piso de la plataforma.
function PitLayout.mouthNear(position: Vector3): Vector3
	local slot = math.max(1, math.round((position.X - Pit.Origin.X) / Pit.SlotSpacing) + 1)
	return PitLayout.slotOrigin(slot) + Vector3.new(0, Pit.PlatformHeight, 0)
end

-- ¿Un personaje a esta altura está en la plataforma (y no sobre los bloques)?
function PitLayout.onPlatform(y: number): boolean
	return y > Pit.Origin.Y + Pit.PlatformHeight / 2
end

local function course(pit: number): ParkourGen.Course?
	return ParkourCourses[pit]
end

-- Origen del parkour: centro del pozo en la cara inferior de la capa 30 (las coordenadas de ParkourCourses son relativas a él).
function PitLayout.courseOrigin(slot: number): Vector3
	return PitLayout.slotOrigin(slot) - Vector3.new(0, Pit.Layers * Pit.BlockSize, 0)
end

-- Punto 3 studs encima de la plataforma de inicio (bajo la boca del pozo).
function PitLayout.startStand(slot: number): Vector3
	return PitLayout.courseOrigin(slot) + Vector3.new(0, -Config.Parkour.StartDrop + 3, 0)
end

-- Centro del suelo de la arena de un jefe: su repisa queda bajo la boca del pozo, donde iría el inicio del parkour.
function PitLayout.bossCenter(slot: number, spec: BossConfig.Spec): Vector3
	local down = Config.Parkour.StartDrop + spec.ledgeHeight
	return PitLayout.courseOrigin(slot) + Vector3.new(0, -down, spec.arenaRadius + spec.sideSize / 2)
end

-- Cómo se llega al inicio: de pie en su centro y, si hay jefe, mirándolo (está hacia +Z).
function PitLayout.startFacing(slot: number, pit: number): CFrame
	local turn = if BossConfig.forPit(pit) then math.pi else 0
	return CFrame.new(PitLayout.startStand(slot)) * CFrame.Angles(0, turn, 0)
end

-- Centro de la cara superior de la meta del pozo (con jefe, el balcón detrás de él). Sin recorrido, el inicio.
function PitLayout.finishCenter(slot: number, pit: number): Vector3
	local boss = BossConfig.forPit(pit)
	if boss then
		return PitLayout.bossCenter(slot, boss) + Vector3.new(0, 0, boss.arenaRadius + boss.sideSize / 2)
	end
	local c = course(pit)
	if not c then
		return PitLayout.startStand(slot) - Vector3.new(0, 3, 0)
	end
	return PitLayout.courseOrigin(slot) + Vector3.new(c.finish.x, c.finish.y, c.finish.z)
end

-- Punto 3 studs encima de la meta, en su centro.
function PitLayout.finishStand(slot: number, pit: number): Vector3
	return PitLayout.finishCenter(slot, pit) + Vector3.new(0, 3, 0)
end

-- Donde queda el jugador en "la sala del fondo": ahora es la meta del parkour.
function PitLayout.roomStandPosition(slot: number, pit: number): Vector3
	return PitLayout.finishStand(slot, pit)
end

-- Centro del portal sobre la meta, al fondo (borde +Z, lejos de donde se llega; el portal mide 8 de diámetro).
-- Así el jugador pasa primero junto al cofre y no cae sobre el portal al llegar.
function PitLayout.portalSpot(slot: number, pit: number): Vector3
	local inner = Pit.Width * Pit.BlockSize
	return PitLayout.finishCenter(slot, pit) + Vector3.new(0, 0, inner / 2 - Config.Room.PortalWallGap - 4)
end

-- Centro de la base del cofre sobre la meta, a la derecha de quien llega (borde -X), mirando al centro (el cofre
-- mide 2.4 de fondo).
-- Con `raised` (salas con decoración) queda arriba del pedestal.
function PitLayout.chestSpot(slot: number, pit: number, raised: boolean?): Vector3
	local inner = Pit.Width * Pit.BlockSize
	local y = if raised then Config.Room.ChestPedestalHeight else 0
	return PitLayout.finishCenter(slot, pit) + Vector3.new(-inner / 2 + Config.Room.ChestWallGap + 1.2, y, 0)
end

-- Capa que contiene esa altura. Por encima del pozo devuelve 0 o menos.
function PitLayout.layerAtY(y: number): number
	return math.floor((Pit.Origin.Y - y) / Pit.BlockSize) + 1
end

return PitLayout
