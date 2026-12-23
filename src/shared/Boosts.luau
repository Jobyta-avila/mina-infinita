--!strict
-- Potenciadores: al llegar a un mineral nuevo dentro de un pozo se elige 1 de 3 ayudas. Aquí van las reglas puras;
-- el servidor (BoostService) ofrece y guarda, y el cliente usa las mismas cuentas para su ritmo de golpes.
-- `chosen` es la lista de ids elegidos en un pozo (0 a 2); un id repetido es nivel II.

local Config = require(script.Parent.Config)
local cfg = Config.Boosts

local Boosts = {}

export type Boost = { id: string, name: string }

-- Siempre las mismas y en este orden.
Boosts.List = {
	{ id = "Pico", name = "Pico afilado" },
	{ id = "Ojo", name = "Buen ojo" },
	{ id = "Racha", name = "Racha fiera" },
} :: { Boost }

Boosts.byId = {} :: { [string]: Boost }
for _, boost in Boosts.List do
	Boosts.byId[boost.id] = boost
end

function Boosts.level(chosen: { string }?, id: string): number
	local n = 0
	for _, taken in chosen or {} do
		if taken == id then
			n += 1
		end
	end
	return n
end

-- Número de la elección que toca en el pozo (1 o 2); 0 si no toca ninguna.
function Boosts.due(pit: number?, deepest: number, chosen: { string }?): number
	if not pit or pit < cfg.FromPit then
		return 0
	end
	local index = #(chosen or {}) + 1
	local layer = cfg.Layers[index]
	return if layer and deepest >= layer then index else 0
end

function Boosts.damage(chosen: { string }?): number
	return 1 + (cfg.Power[Boosts.level(chosen, "Pico")] or 0)
end

function Boosts.veinChance(chosen: { string }?): number
	return cfg.Vein[Boosts.level(chosen, "Ojo")] or Config.Vein.Chance
end

function Boosts.comboBonus(chosen: { string }?): number
	return cfg.Speed[Boosts.level(chosen, "Racha")] or 0
end

-- Segundos que dura el frenesí.
function Boosts.frenzy(chosen: { string }?): number
	return cfg.Frenzy[Boosts.level(chosen, "Racha")] or Config.Fever.Duration
end

-- Lo que dice la tarjeta: el efecto y dos líneas que lo explican. Los números salen de Config.
function Boosts.describe(id: string, level: number): { string }
	local more = level > 1
	if id == "Pico" then
		return { string.format("+%d %% de daño", math.round(cfg.Power[level] * 100)), "Cada golpe", if more then "pega mucho más fuerte" else "pega más fuerte" }
	elseif id == "Ojo" then
		if more then
			return { "Aún más vetas", "Salen en más", "de la mitad de las capas" }
		end
		return { "Más vetas doradas", "Rómpelas a tiempo y", "debilitan a sus vecinos" }
	end
	return {
		if more then "Combo aún más veloz" else "Combo más veloz",
		string.format("+%d %% de velocidad extra", math.round(cfg.Speed[level] * 100)),
		string.format("y frenesí de %d s", cfg.Frenzy[level]),
	}
end

-- El atributo Boosts del jugador ("Pico,Racha") como lista.
function Boosts.parse(text: any): { string }
	if typeof(text) ~= "string" or text == "" then
		return {}
	end
	return string.split(text, ",")
end

return Boosts
