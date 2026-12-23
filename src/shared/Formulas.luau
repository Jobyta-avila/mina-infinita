--!strict
-- Fórmulas de economía. Lógica pura: solo lee Config.

local Config = require(script.Parent.Config)

local Formulas = {}

-- Costo del siguiente nivel de una mejora: Costo base × 1.15^nivel, redondeado hacia abajo.
function Formulas.upgradeCost(level: number): number
	return math.floor(Config.UpgradeBaseCost * Config.UpgradeCostGrowth ^ level)
end

-- Cuántos niveles de una mejora se pueden comprar desde `level` con `money`, y su costo total.
-- Se detiene cuando falta dinero o cuando el siguiente nivel ya no sube la estadística (tope).
function Formulas.maxAffordable(stat: string, level: number, money: number): (number, number)
	if money ~= money or money == math.huge then
		return 0, 0 -- NaN o infinito: el bucle no terminaría nunca (los costos también llegan a infinito)
	end
	local n, total = 0, 0
	while Formulas.statValue(stat, level + n + 1) ~= Formulas.statValue(stat, level + n) do
		local cost = Formulas.upgradeCost(level + n)
		if total + cost > money then
			break
		end
		total += cost
		n += 1
	end
	return n, total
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
function Formulas.oreForLayer(pit: number, layer: number): Config.Ore?
	local def = Config.Pits[pit]
	if not def then
		return nil
	end
	for _, ore in def.ores do
		if layer >= ore.firstLayer and layer <= ore.lastLayer then
			return ore
		end
	end
	return nil
end

-- Puesto del mineral en su pozo: 1, 2 o 3 (el 3.º es el más valioso). Decide cuánto luce al romperse.
function Formulas.oreRank(id: string): number?
	for _, pit in Config.Pits do
		for i, ore in pit.ores do
			if ore.id == id then
				return i
			end
		end
	end
	return nil
end

-- Mineral por id (los ids son únicos entre pozos).
function Formulas.oreById(id: string): Config.Ore?
	for _, pit in Config.Pits do
		for _, ore in pit.ores do
			if ore.id == id then
				return ore
			end
		end
	end
	return nil
end

-- Dinero que se cobra por una mochila: suma de unidades × recompensa, por el multiplicador, hacia abajo.
function Formulas.sellValue(counts: { [string]: number }, valueMult: number): number
	local total = 0
	for _, pit in Config.Pits do
		for _, ore in pit.ores do
			total += (counts[ore.id] or 0) * ore.reward
		end
	end
	return math.floor(total * valueMult)
end

-- ¿Es un número de pozo válido (entero, existe y tiene minerales)? Acepta cualquier valor.
function Formulas.pitAvailable(pit: any): boolean
	if type(pit) ~= "number" or pit % 1 ~= 0 then -- también rechaza NaN e infinito
		return false
	end
	local def = Config.Pits[pit]
	return def ~= nil and #def.ores > 0
end

-- Precio de regenerar un pozo: una fracción del valor base de todos sus bloques (sin las mejoras de valor).
-- nil si el pozo no existe. Acepta cualquier valor.
function Formulas.regenCost(pit: any): number?
	if not Formulas.pitAvailable(pit) then
		return nil
	end
	local total = 0
	for _, ore in Config.Pits[pit].ores do
		total += ore.reward * (ore.lastLayer - ore.firstLayer + 1)
	end
	return math.floor(Config.Regen.CostFraction * Config.Pit.Width ^ 2 * total + 1e-9)
end

-- ¿El tier del pico alcanza para extraer en ese pozo?
-- Se puede picar la capa `layer` si está a menos de MaxShaft capas de la primera capa sin terminar (`topOpen`).
function Formulas.canDigLayer(layer: number, topOpen: number): boolean
	return layer - topOpen < Config.Pit.MaxShaft
end

function Formulas.canExtract(tier: number, pit: number): boolean
	local def = Config.Pits[pit]
	return def ~= nil and tier >= def.minTier
end

-- Índice del primer pozo cuyo cofre da ese tier, o nil.
function Formulas.chestPitFor(tier: number): number?
	for index, def in Config.Pits do
		if def.chestTier == tier then
			return index
		end
	end
	return nil
end

-- Nombre del pozo con su artículo: "la Caverna Cristalina", "el Núcleo Volcánico".
function Formulas.pitWithArticle(pit: number): string
	local def = Config.Pits[pit]
	return (def.article or "la") .. " " .. def.name
end

-- "a la Cámara Áurea", "al Núcleo Volcánico" (a + el = al), "a las Ruinas Preciosas".
function Formulas.toPit(pit: number): string
	local def = Config.Pits[pit]
	return (if def.article == "el" then "al " else "a " .. (def.article or "la") .. " ") .. def.name
end

-- Factor de lentitud al picar: 1, o LowTierSlowdown si el tier no alcanza.
function Formulas.slowdown(tier: number, pit: number): number
	return if Formulas.canExtract(tier, pit) then 1 else Config.LowTierSlowdown
end

function Formulas.tierPowerMult(tier: number): number
	local def = Config.Tiers[tier]
	return if def then def.powerMult else 1
end

-- Entero con separador de miles: 2500 -> "2,500". %d nunca escribe notación "e".
local function commas(n: number): string
	local digits = string.format("%d", math.floor(n))
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return formatted
end

-- De mayor a menor; por debajo del último, el dinero va con comas.
local MONEY_SUFFIXES = {
	{ unit = 1e18, suffix = "Qi" },
	{ unit = 1e15, suffix = "Qa" },
	{ unit = 1e12, suffix = "T" },
	{ unit = 1e9, suffix = "B" },
	{ unit = 1e6, suffix = "M" },
}

-- Dinero para la interfaz: "$2,500" por debajo de un millón; desde ahí "$1.25M", "$10M", "$3.5B"…
-- Los decimales se cortan (nunca se redondea hacia arriba): la pantalla no muestra más de lo que hay.
function Formulas.formatMoney(amount: number): string
	for _, s in MONEY_SUFFIXES do
		if amount >= s.unit then
			local hundredths = math.floor(amount / (s.unit / 100)) -- con enteros: 1,150,000 da 115, no 114
			local text = commas(hundredths // 100)
			local rest = hundredths % 100
			if rest > 0 then
				text ..= (string.format(".%02d", rest):gsub("0$", ""))
			end
			return "$" .. text .. s.suffix
		end
	end
	return "$" .. commas(amount)
end

-- Lo que se gana, para letreros y avisos: "+$15" (formatMoney ya trae el signo de dinero).
function Formulas.formatGain(amount: number): string
	return "+" .. Formulas.formatMoney(amount)
end

-- Tiempo mínimo que el servidor exige entre dos golpes, con margen para el lag.
function Formulas.minHitInterval(speed: number): number
	return Config.HitTolerance / speed
end


-- Cristales que da prestigiar: un valor fijo según el pozo más hondo abierto en la ronda (Config.Pits[n].crystals).
function Formulas.crystalsFor(unlockedPit: number): number
	local def = Config.Pits[unlockedPit]
	return if def then def.crystals or 0 else 0
end

-- Contadores para la interfaz (leaderboards): como formatMoney pero sin "$" y desde mil: "999", "1.23K", "4.5M".
function Formulas.formatCount(n: number): string
	if n >= 1e6 then
		return (string.sub(Formulas.formatMoney(n), 2))
	end
	if n >= 1e3 then
		local hundredths = math.floor(n / 10)
		local text = tostring(hundredths // 100)
		local rest = hundredths % 100
		if rest > 0 then
			text ..= (string.format(".%02d", rest):gsub("0$", ""))
		end
		return text .. "K"
	end
	return tostring(math.floor(n))
end

-- Número de estadística: hasta 2 decimales sin ceros sobrantes ("3", "3.75") y, desde mil, abreviado ("1.92B").
local function statNumber(value: number): string
	if value >= 1e3 then
		return Formulas.formatCount(value)
	end
	local rounded = math.round(value * 100) / 100
	if rounded == math.floor(rounded) then
		return string.format("%d", rounded)
	end
	return (string.format("%.2f", rounded):gsub("0+$", ""))
end

-- Estadísticas del menú de mejoras: "2.4/s" (Velocidad), "x1.1" (Valor), "1.92B" (Poder, Capacidad).
function Formulas.formatStat(stat: string, value: number): string
	if stat == "Speed" then
		return string.format("%.1f/s", value)
	elseif stat == "Value" then
		return "x" .. statNumber(value)
	end
	return statNumber(value)
end

-- Multiplicador de pico para la interfaz: "×8", "×640M".
function Formulas.formatMult(value: number): string
	return "×" .. statNumber(value)
end

-- Puntuación de profundidad para el leaderboard: (pozo − 1) × capas por pozo + capa (1 a 300).
function Formulas.depthScore(pit: number, layer: number): number
	return (pit - 1) * Config.Pit.Layers + layer
end

-- Se puede prestigiar con el Pozo MinPit abierto y, además, habiendo abierto un pozo nuevo en la ronda
-- (unlockedPit > startPit) o llegado al fondo del pozo más hondo abierto (deepestLayer = capa más honda en él).
function Formulas.canPrestige(unlockedPit: number, startPit: number, deepestLayer: number): boolean
	if unlockedPit < Config.Prestige.MinPit then
		return false
	end
	return unlockedPit > startPit or deepestLayer >= Config.Pit.Layers
end

-- Precio en Cristales de "Empieza en el Pozo pit"; nil si el pozo no existe o no se puede desbloquear.
function Formulas.unlockCost(pit: number): number?
	if not Formulas.pitAvailable(pit) then
		return nil
	end
	return Config.Pits[pit].unlockCrystals
end

-- Costo en Cristales del nivel siguiente (level + 1) de una mejora permanente.
function Formulas.perkCost(perk: string, level: number): number
	local def = Config.Prestige.Perks[perk]
	assert(def, "mejora permanente desconocida: " .. tostring(perk))
	return def.costPerLevel * (level + 1)
end

-- Efecto de una mejora permanente: Capital son dólares; Auto es 1 si está comprada (0 si no); las demás son multiplicadores.
function Formulas.perkEffect(perk: string, level: number): number
	local def = Config.Prestige.Perks[perk]
	assert(def, "mejora permanente desconocida: " .. tostring(perk))
	if perk == "Capital" or perk == "Auto" then
		return def.perLevel * level
	end
	return 1 + def.perLevel * level
end

return Formulas
