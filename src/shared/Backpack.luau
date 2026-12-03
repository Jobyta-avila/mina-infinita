--!strict
-- Mochila: cuántas unidades de cada mineral lleva el jugador. Lógica pura.

export type Backpack = {
	counts: { [string]: number },
	used: number,
	capacity: number,
}

local Backpack = {}

function Backpack.new(capacity: number): Backpack
	return { counts = {}, used = 0, capacity = capacity }
end

-- Añade 1 unidad del mineral. Devuelve false (sin cambiar nada) si la mochila está llena.
function Backpack.add(bp: Backpack, oreId: string): boolean
	if bp.used >= bp.capacity then
		return false
	end
	bp.counts[oreId] = (bp.counts[oreId] or 0) + 1
	bp.used += 1
	return true
end

function Backpack.clear(bp: Backpack)
	table.clear(bp.counts)
	bp.used = 0
end

return Backpack
