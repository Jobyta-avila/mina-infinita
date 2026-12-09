--!strict
-- Lógica pura del museo: depositar de la mochila en una receta, progreso y limpieza del guardado.

local Backpack = require(script.Parent.Backpack)
local MuseumConfig = require(script.Parent.MuseumConfig)

export type Progress = { [string]: number }

local Museum = {}

-- Mueve de la mochila a la receta min(en mochila, faltante) por mineral. Devuelve lo movido.
function Museum.deposit(progress: Progress, mon: MuseumConfig.Monument, bp: Backpack.Backpack): { [string]: number }
	local moved = {}
	for _, ing in mon.recipe do
		local missing = ing.amount - (progress[ing.ore] or 0)
		local have = bp.counts[ing.ore] or 0
		local n = math.min(have, missing)
		if n > 0 then
			progress[ing.ore] = (progress[ing.ore] or 0) + n
			bp.counts[ing.ore] = if have - n > 0 then have - n else nil
			bp.used -= n
			moved[ing.ore] = n
		end
	end
	return moved
end

function Museum.isDone(progress: Progress, mon: MuseumConfig.Monument): boolean
	for _, ing in mon.recipe do
		if (progress[ing.ore] or 0) < ing.amount then
			return false
		end
	end
	return true
end

function Museum.percent(progress: Progress, mon: MuseumConfig.Monument): number
	local have, total = 0, 0
	for _, ing in mon.recipe do
		have += math.min(progress[ing.ore] or 0, ing.amount)
		total += ing.amount
	end
	return have / total
end

-- Deja solo monumentos y minerales del catálogo, enteros y sin pasar la receta.
function Museum.sanitize(raw: any): { [string]: Progress }
	local out: { [string]: Progress } = {}
	if typeof(raw) ~= "table" then
		return out
	end
	for _, mon in MuseumConfig.Monuments do
		local src = raw[mon.id]
		if typeof(src) == "table" then
			local p: Progress = {}
			for _, ing in mon.recipe do
				local v = src[ing.ore]
				if typeof(v) == "number" and v == v then
					local n = math.clamp(math.floor(v), 0, ing.amount)
					if n > 0 then
						p[ing.ore] = n
					end
				end
			end
			if next(p) then
				out[mon.id] = p
			end
		end
	end
	return out
end

local SPIN_PERIOD = 8 -- segundos por vuelta
local BOB_PERIOD = 3 -- segundos por subida y bajada
local BOB_HEIGHT = 0.3 -- studs sobre la posición de siempre (nunca se hunde en el pedestal)

-- Movimiento del objeto de un pedestal en el instante t: gira sobre su eje vertical y flota un poco.
-- Cada pedestal (index) arranca desfasado para que no giren todos a la vez.
function Museum.displayOffset(t: number, index: number): CFrame
	local phase = index * 0.7
	local angle = (t / SPIN_PERIOD) * 2 * math.pi + phase
	local bob = BOB_HEIGHT * (1 + math.sin((t / BOB_PERIOD) * 2 * math.pi + phase)) / 2
	return CFrame.new(0, bob, 0) * CFrame.Angles(0, angle, 0)
end

return Museum
