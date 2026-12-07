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

return Relics
