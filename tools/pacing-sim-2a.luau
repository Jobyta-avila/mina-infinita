-- Prueba de ritmo de la Fase 2A. No lo sincroniza Rojo: se pasa su contenido a execute_luau (datamodel Edit).
-- Supuestos: un jugador nuevo pica capa por capa; al llenar la mochila va a vender y vuelve a lo más hondo.
--   Cada viaje cuesta TRIP_OVERHEAD s: 5 de espera al salir + 10 caminando a vender + 5 de espera al volver.
--   Pozo 1: compra siempre la mejora más barata que alcance. Al llegar al fondo ahorra: portal, luego Tier 2;
--   mientras ahorra solo compra la mejora más barata si cuesta menos del 10% de la meta actual.
--   En el fondo sigue picando el mineral de la última capa (Hierro). Variantes: BPL bloques picados por capa.
local Config = require(game.ReplicatedStorage.Shared.Config)
local Formulas = require(game.ReplicatedStorage.Shared.Formulas)

local TRIP_OVERHEAD = Config.TeleportCooldown + 10 + Config.TeleportCooldown
local STATS = { "Power", "Speed", "Value", "Capacity" }
local SAVE_FRACTION = 0.1

local function hitsFor(hp, power)
	return math.ceil(hp / power)
end

-- segundos por bloque
local function blockTime(ore, power, speed, slow)
	return hitsFor(ore.hp, power) * slow / speed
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
	local tier, money, t = 1, 0, 0
	local used, haul = 0, 0 -- unidades y recompensa sin multiplicar
	local portalAt, tier2At, bottomAt
	local hasPortal = false
	local function power() return Formulas.statValue("Power", levels.Power) * Formulas.tierPowerMult(tier) end
	local function goal()
		if not hasPortal then return Config.Pits[2].portalPrice end
		return Config.Tiers[2].price
	end
	local function sell()
		t += TRIP_OVERHEAD
		money += math.floor(haul * Formulas.statValue("Value", levels.Value))
		used, haul = 0, 0
		while true do
			if bottomAt then
				if not hasPortal and money >= Config.Pits[2].portalPrice then
					money -= Config.Pits[2].portalPrice
					hasPortal, portalAt = true, t
					continue
				end
				if hasPortal and money >= Config.Tiers[2].price then
					money -= Config.Tiers[2].price
					tier, tier2At = 2, t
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
		t += blockTime(ore, power(), Formulas.statValue("Speed", levels.Speed), 1)
		used += 1
		haul += ore.reward
	end
	for layer = 1, Config.Pit.Layers do
		local ore = Formulas.oreForLayer(1, layer)
		for _ = 1, bpl do mine(ore) end
	end
	bottomAt = t
	local hierro = Formulas.oreForLayer(1, Config.Pit.Layers)
	while not tier2At do
		mine(hierro)
		if t > 3600 then break end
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
for _, bpl in { 1, 4 } do
	local r = simulate(bpl)
	local lv = r.levels
	table.insert(out, string.format("BPL=%d: fondo Pozo 1 %.1f min, portal %.1f min, portal+Tier 2 %s min | niveles P%d V%d Val%d C%d",
		bpl, r.bottom, r.portal or -1, r.tier2 and string.format("%.1f", r.tier2) or "NO", lv.Power, lv.Speed, lv.Value, lv.Capacity))
	local h = rate(Formulas.oreForLayer(1, 30), lv, 2, 1)
	local line = string.format("   $/min con Tier 2: Hierro (Pozo 1) %.0f", h)
	for _, ore in Config.Pits[2].ores do
		local v = rate(ore, lv, 2, 1)
		line ..= string.format(" | %s %.0f (%s)", ore.id, v, if v > h then "mayor" else "MENOR")
	end
	table.insert(out, line)
	table.insert(out, string.format("   $/min con Tier 1 (ref): Hierro %.0f",
		rate(Formulas.oreForLayer(1, 30), lv, 1, 1)))
end
return table.concat(out, "\n")
