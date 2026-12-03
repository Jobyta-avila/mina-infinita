--!strict
-- Fórmulas de economía. Lógica pura: solo lee Config.

local Config = require(script.Parent.Config)

local Formulas = {}

-- Costo del siguiente nivel de una mejora: Costo base × 1.15^nivel, redondeado hacia abajo.
function Formulas.upgradeCost(level: number): number
	return math.floor(Config.UpgradeBaseCost * Config.UpgradeCostGrowth ^ level)
end

-- Valor de una estadística en un nivel dado, respetando su máximo si lo tiene.
function Formulas.statValue(stat: string, level: number): number
	local def = Config.Upgrades[stat]
	assert(def, "estadística desconocida: " .. tostring(stat))
	local value = def.base + def.perLevel * level
	if def.max then
		value = math.min(value, def.max)
	end
	return value
end

-- Mineral que corresponde a una capa, o nil si la capa está fuera del pozo.
function Formulas.oreForLayer(layer: number): Config.Ore?
	for _, ore in Config.Ores do
		if layer >= ore.firstLayer and layer <= ore.lastLayer then
			return ore
		end
	end
	return nil
end

-- Dinero que se cobra por una mochila: suma de unidades × recompensa, por el multiplicador, hacia abajo.
function Formulas.sellValue(counts: { [string]: number }, valueMult: number): number
	local total = 0
	for _, ore in Config.Ores do
		total += (counts[ore.id] or 0) * ore.reward
	end
	return math.floor(total * valueMult)
end

-- Tiempo mínimo que el servidor exige entre dos golpes, con margen para el lag.
function Formulas.minHitInterval(speed: number): number
	return Config.HitTolerance / speed
end

return Formulas
