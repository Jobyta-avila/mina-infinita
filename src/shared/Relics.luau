--!strict
-- Tirada de reliquias y títulos. Pura: sin servicios ni azar propio (r llega de fuera).
local Config = require(script.Parent.Config)
local RelicConfig = require(script.Parent.RelicConfig)

local Relics = {}

type Owned = { [string]: boolean }

-- Reliquia nueva que sale al romper un bloque en `pit` con r ∈ [0,1), o nil.
-- Franjas acumuladas: mítica [0,m), rara [m,m+ra), comunes [m+ra, m+ra+2c). Nunca repite.
function Relics.roll(owned: Owned, pit: number, r: number, prestiges: number): string?
	if type(pit) ~= "number" or pit % 1 ~= 0 then
		return nil
	end
	local list = RelicConfig.ofPit(pit)
	local k = Config.Relics.pitMult[pit]
	if #list ~= 4 or k == nil then
		return nil
	end
	local m = Config.Relics.mythic * k
	local ra = Config.Relics.rare * k
	local c = Config.Relics.common * k
	if r < m then
		if prestiges < Config.Relics.MythicMinPrestiges or owned[list[4].id] then
			return nil
		end
		return list[4].id
	elseif r < m + ra then
		return if owned[list[3].id] then nil else list[3].id
	elseif r < m + ra + 2 * c then
		local first = list[1].id
		local second = list[2].id
		local preferFirst = r < m + ra + c
		local a, b = if preferFirst then first else second, if preferFirst then second else first
		if not owned[a] then
			return a
		elseif not owned[b] then
			return b
		end
	end
	return nil
end

-- Título del pozo si tiene sus 4 reliquias.
function Relics.titleFor(owned: Owned, pit: number): string?
	local list = RelicConfig.ofPit(pit)
	if #list == 0 then
		return nil
	end
	for _, rel in list do
		if not owned[rel.id] then
			return nil
		end
	end
	return string.format("Title_P%02d", pit)
end

function Relics.legendComplete(owned: Owned): boolean
	for _, rel in RelicConfig.Relics do
		if not owned[rel.id] then
			return false
		end
	end
	return true
end

-- Todos los títulos que dan estas reliquias (fuente de verdad: las reliquias).
function Relics.titlesFrom(owned: Owned): { [string]: boolean }
	local titles = {}
	for pit = 1, 10 do
		local id = Relics.titleFor(owned, pit)
		if id then
			titles[id] = true
		end
	end
	if Relics.legendComplete(owned) then
		titles.Title_Legend = true
	end
	return titles
end

-- Cuántas reliquias conocidas tiene (ignora ids que no existen).
function Relics.count(owned: Owned): number
	local n = 0
	for id, has in owned do
		if has and RelicConfig.byId[id] then
			n += 1
		end
	end
	return n
end

-- ---------- fragmentos ----------
-- El avance de cada pozo se guarda en puntos enteros: 100 por bloque, más lo que sume el Buscador de reliquias.

local BLOCK_POINTS = 100
local FRAGMENT_POINTS = Config.Relics.Fragments.Blocks * BLOCK_POINTS

function Relics.pointsPerBlock(luck: number): number
	return math.floor(BLOCK_POINTS * luck + 0.5)
end

-- Fragmentos enteros que hay en esos puntos.
function Relics.fragments(points: number?): number
	return (points or 0) // FRAGMENT_POINTS
end

function Relics.pointsFor(fragments: number): number
	return fragments * FRAGMENT_POINTS
end

-- Fragmentos que cuesta armar esa reliquia (nil si no existe).
function Relics.cost(id: string): number?
	local relic = RelicConfig.byId[id]
	return if relic then Config.Relics.Fragments.Cost[relic.rarity] else nil
end

-- Puntos que se pueden tener en ese pozo: lo que cuestan las reliquias que aún faltan (0 si están todas).
function Relics.clampPoints(owned: Owned, pit: number, points: number): number
	local need = 0
	for _, relic in RelicConfig.ofPit(pit) do
		if not owned[relic.id] then
			need += (Relics.cost(relic.id) :: number) * FRAGMENT_POINTS
		end
	end
	return math.min(points, need)
end

-- ¿Se puede armar esa reliquia con los puntos de su pozo? La mítica pide un prestigio, igual que al hallarla.
function Relics.canBuild(owned: Owned, id: string, points: number, prestiges: number): boolean
	local relic, cost = RelicConfig.byId[id], Relics.cost(id)
	if not relic or not cost or owned[id] then
		return false
	end
	if relic.rarity == "Mitica" and prestiges < Config.Relics.MythicMinPrestiges then
		return false
	end
	return Relics.fragments(points) >= cost
end

-- Puntos que quedan después de armar esa reliquia.
function Relics.spend(id: string, points: number): number
	return points - (Relics.cost(id) :: number) * FRAGMENT_POINTS
end

-- ¿Al pasar de `before` a `after` puntos se alcanzó el costo de una reliquia que falta y se puede armar?
function Relics.reached(owned: Owned, pit: number, before: number, after: number, prestiges: number): boolean
	for _, relic in RelicConfig.ofPit(pit) do
		if Relics.canBuild(owned, relic.id, after, prestiges) and not Relics.canBuild(owned, relic.id, before, prestiges) then
			return true
		end
	end
	return false
end

return Relics
