--!strict
-- Posiciones del pozo en el mundo. La cara superior de la capa 1 está a Origin.Y.

local Config = require(script.Parent.Config)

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

-- Altura del suelo de la sala del fondo (bajo la capa 30).
function PitLayout.roomFloorY(slot: number): number
	return PitLayout.slotOrigin(slot).Y - (Pit.Layers + Pit.RoomLayers) * Pit.BlockSize
end

-- Punto 3 studs encima del suelo de la sala del fondo, en el centro del pozo.
function PitLayout.roomStandPosition(slot: number): Vector3
	local center = PitLayout.standPosition(slot, 1)
	return Vector3.new(center.X, PitLayout.roomFloorY(slot) + 3, center.Z)
end

-- Centro del portal sobre el suelo de la sala, junto a la pared norte (el portal mide 8 de diámetro).
function PitLayout.portalSpot(slot: number): Vector3
	local origin = PitLayout.slotOrigin(slot)
	local inner = Pit.Width * Pit.BlockSize
	return Vector3.new(origin.X, PitLayout.roomFloorY(slot), origin.Z - inner / 2 + Config.Room.PortalWallGap + 4)
end

-- Centro de la base del cofre en el suelo, contra la pared sur (el cofre mide 2.4 de fondo).
-- Con `raised` (salas con decoración) queda arriba del pedestal.
function PitLayout.chestSpot(slot: number, raised: boolean?): Vector3
	local origin = PitLayout.slotOrigin(slot)
	local inner = Pit.Width * Pit.BlockSize
	local y = PitLayout.roomFloorY(slot) + (if raised then Config.Room.ChestPedestalHeight else 0)
	return Vector3.new(origin.X, y, origin.Z + inner / 2 - Config.Room.ChestWallGap - 1.2)
end

-- Capa que contiene esa altura. Por encima del pozo devuelve 0 o menos.
function PitLayout.layerAtY(y: number): number
	return math.floor((Pit.Origin.Y - y) / Pit.BlockSize) + 1
end

return PitLayout
