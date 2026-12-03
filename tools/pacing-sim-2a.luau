-- Prueba de ritmo de la Fase 2A. No lo sincroniza Rojo: se pasa su contenido a execute_luau (datamodel Edit).
-- Supuestos (constantes de abajo):
--   - Pica capa por capa; BLOCKS_PER_LAYER bloques por capa (1 = túnel, 4 = como la Fase 1, 8). Todo bloque roto va a la mochila.
--   - Pozo 1: compra la mejora más barata al vender. Al llegar al fondo ahorra: portal, luego Tier 2;
--     mientras ahorra solo compra la mejora más barata si cuesta menos del SAVE_FRACTION de la meta.
--   - En el fondo sigue picando el mineral de la última capa (Hierro).
--   - Realismo: el jugador no pica el 100% del tiempo (UPTIME), baja y apunta en cada capa (LAYER_MOVE_SECONDS),
--     y cada viaje de venta cuesta TRIP_OVERHEAD (espera al salir + caminar a vender + espera al volver).
local Config = require(game.ReplicatedStorage.Shared.Config)
local Formulas = require(game.ReplicatedStorage.Shared.Formulas)

local UPTIME = 0.8 -- fracción del tiempo picando de verdad (el resto: apuntar, moverse, mirar el menú)
local LAYER_MOVE_SECONDS = 1 -- bajar un nivel y apuntar al siguiente bloque
local WALK_TO_SELL_SECONDS = 10
local TRIP_OVERHEAD = Config.TeleportCooldown + WALK_TO_SELL_SECONDS + Config.TeleportCooldown
local SAVE_FRACTION = 0.1
local VARIANTS = { 1, 4, 8 } -- bloques picados por capa
local STATS = { "Power", "Speed", "Value", "Capacity" }
local FIRST_TIER = 1
local TIER2 = 2
local NO_SLOWDOWN = 1
local BOTTOM = Config.Pit.Layers
local PIT1, PIT2 = 1, 2

-- segundos por bloque (slow = factor de lentitud)
local function blockTime(ore, power, speed, slow)
	return math.ceil(ore.hp / power) * slow / speed / UPTIME
end

local function cheapest(levels)
	local best, cost = nil, math.huge
	for _, s in STATS do
		local def = Config.Upgrades[s]
		local capped = def.max ~= nil and Formulas.statValue(s, levels[s]) >= def.max
		local c = Formulas.upgradeCost(levels[s])
		if not capped and c < cost then
			best, cost = s, c
		end
	end
	return best, cost
end

local function simulate(bpl)
	local levels = { Power = 0, Speed = 0, Value = 0, Capacity = 0 }
	local tier, money, t = FIRST_TIER, 0, 0
	local used, haul = 0, 0
	local portalAt, tier2At, bottomAt
	local hasPortal = false
	local portalPrice = Config.Pits[PIT2].portalPrice
	local tier2Price = Config.Tiers[TIER2].price
	local function power() return Formulas.statValue("Power", levels.Power) * Formulas.tierPowerMult(tier) end
	local function goal() return if hasPortal then tier2Price else portalPrice end
	local function sell()
		t += TRIP_OVERHEAD
		money += math.floor(haul * Formulas.statValue("Value", levels.Value))
		used, haul = 0, 0
		while true do
			if bottomAt then
				if not hasPortal and money >= portalPrice then
					money -= portalPrice
					hasPortal, portalAt = true, t
					continue
				end
				if hasPortal and money >= tier2Price then
					money -= tier2Price
					tier, tier2At = TIER2, t
					return
				end
			end
			local s, c = cheapest(levels)
			if not s or c > money or (bottomAt and c > SAVE_FRACTION * goal()) then return end
			money -= c
			levels[s] += 1
		end
	end
	local function mine(ore)
		if used >= Formulas.statValue("Capacity", levels.Capacity) then sell() end
		t += blockTime(ore, power(), Formulas.statValue("Speed", levels.Speed), NO_SLOWDOWN)
		used += 1
		haul += ore.reward
	end
	for layer = 1, BOTTOM do
		local ore = Formulas.oreForLayer(PIT1, layer)
		t += LAYER_MOVE_SECONDS
		for _ = 1, bpl do mine(ore) end
	end
	bottomAt = t
	sell() -- en el fondo va a vender enseguida para ver si ya le alcanza el portal
	local hierro = Formulas.oreForLayer(PIT1, BOTTOM)
	while not tier2At and t < 3600 do
		mine(hierro)
	end
	return { bottom = bottomAt / 60, portal = portalAt and portalAt / 60, tier2 = tier2At and tier2At / 60, levels = levels }
end

-- Dinero por minuto de un ciclo de mochila llena (picar + viaje) con las mejoras dadas
local function rate(ore, levels, tier, slow)
	local power = Formulas.statValue("Power", levels.Power) * Formulas.tierPowerMult(tier)
	local speed = Formulas.statValue("Speed", levels.Speed)
	local cap = Formulas.statValue("Capacity", levels.Capacity)
	local secs = cap * blockTime(ore, power, speed, slow) + TRIP_OVERHEAD
	local gain = math.floor(cap * ore.reward * Formulas.statValue("Value", levels.Value))
	return gain / (secs / 60)
end

local out = {}
for _, bpl in VARIANTS do
	local r = simulate(bpl)
	local lv = r.levels
	table.insert(out, string.format("BPL=%d: fondo Pozo 1 %.1f min, portal %.1f min, portal+Tier 2 %s min | niveles P%d S%d Val%d C%d",
		bpl, r.bottom, r.portal or -1, r.tier2 and string.format("%.1f", r.tier2) or "NO", lv.Power, lv.Speed, lv.Value, lv.Capacity))
	local h = rate(Formulas.oreForLayer(PIT1, BOTTOM), lv, TIER2, NO_SLOWDOWN)
	local line = string.format("   $/min con Tier 2: Hierro (Pozo 1) %.0f", h)
	for _, ore in Config.Pits[PIT2].ores do
		local v = rate(ore, lv, TIER2, NO_SLOWDOWN)
		line ..= string.format(" | %s %.0f (%+.0f%%)", ore.id, v, (v / h - 1) * 100)
	end
	table.insert(out, line)
end
return table.concat(out, "\n")
