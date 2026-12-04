-- Prueba de ritmo de la Fase 2B (prestigio), parte de la 2A. No lo sincroniza Rojo: se pasa su contenido a execute_luau (datamodel Edit).
-- Supuestos (los mismos de la 2A):
--   - Pica capa por capa; BLOCKS_PER_LAYER bloques por capa (1 = túnel, 4 = como la Fase 1, 8). Todo bloque roto va a la mochila.
--   - Pozo 1: compra la mejora más barata al vender. Al llegar al fondo ahorra: portal, luego Tier 2;
--     mientras ahorra solo compra la mejora más barata si cuesta menos del SAVE_FRACTION de la meta.
--   - Realismo: UPTIME, LAYER_MOVE_SECONDS y TRIP_OVERHEAD por viaje de venta.
-- Fase 2B: la ronda termina al abrir el portal al Pozo 2 (= ya se puede prestigiar).
--   roundEarned = solo dinero por ventas (sin dinero inicial). Ronda 1 sin mejoras permanentes;
--   ronda 2 con la mejor combinación de mejoras que alcanza con los Cristales de la ronda 1.
local Config = require(game.ReplicatedStorage.Shared.Config)
local Formulas = require(game.ReplicatedStorage.Shared.Formulas)

local UPTIME = 0.8
local LAYER_MOVE_SECONDS = 1
local WALK_TO_SELL_SECONDS = 10
local TRIP_OVERHEAD = Config.TeleportCooldown + WALK_TO_SELL_SECONDS + Config.TeleportCooldown
local SAVE_FRACTION = 0.1
local VARIANTS = { 1, 4, 8 }
local STATS = { "Power", "Speed", "Value", "Capacity" }
local FIRST_TIER = 1
local TIER2 = 2
local NO_SLOWDOWN = 1
local BOTTOM = Config.Pit.Layers
local PIT1, PIT2 = 1, 2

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

-- perks = { Fuerza = n, Tasador = n, Capital = n } (niveles)
local function simulate(bpl, perks)
	local levels = { Power = 0, Speed = 0, Value = 0, Capacity = 0 }
	local powerPerk = Formulas.perkEffect("Fuerza", perks.Fuerza)
	local sellPerk = Formulas.perkEffect("Tasador", perks.Tasador)
	local tier, money, t = FIRST_TIER, Formulas.perkEffect("Capital", perks.Capital), 0
	local used, haul, earned = 0, 0, 0
	local portalAt, tier2At, bottomAt, earnedAtPortal
	local hasPortal = false
	local portalPrice = Config.Pits[PIT2].portalPrice
	local tier2Price = Config.Tiers[TIER2].price
	local function power() return Formulas.statValue("Power", levels.Power) * Formulas.tierPowerMult(tier) * powerPerk end
	local function goal() return if hasPortal then tier2Price else portalPrice end
	local function sell()
		t += TRIP_OVERHEAD
		local gain = math.floor(haul * Formulas.statValue("Value", levels.Value) * sellPerk)
		money += gain
		earned += gain
		used, haul = 0, 0
		while true do
			if bottomAt then
				if not hasPortal and money >= portalPrice then
					money -= portalPrice
					hasPortal, portalAt, earnedAtPortal = true, t, earned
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
	sell()
	local hierro = Formulas.oreForLayer(PIT1, BOTTOM)
	while not tier2At and t < 3600 do
		mine(hierro)
	end
	return {
		portal = portalAt and portalAt / 60,
		tier2 = tier2At and tier2At / 60,
		earned = earnedAtPortal or 0,
		crystals = Formulas.crystalsFor(earnedAtPortal or 0, PIT2),
	}
end

local NONE = { Fuerza = 0, Tasador = 0, Capital = 0 }

local function costTo(perk, lv)
	local c = 0
	for l = 0, lv - 1 do c += Formulas.perkCost(perk, l) end
	return c
end

-- prueba todas las combinaciones que alcanzan con `crystals`; devuelve la de ronda 2 más corta
local function bestPerks(bpl, crystals)
	local best, bestTime, bestSpent = NONE, math.huge, 0
	local P = Config.Prestige.Perks
	for f = 0, P.Fuerza.max do
		for ta = 0, P.Tasador.max do
			for ca = 0, P.Capital.max do
				local spent = costTo("Fuerza", f) + costTo("Tasador", ta) + costTo("Capital", ca)
				if spent <= crystals then
					local combo = { Fuerza = f, Tasador = ta, Capital = ca }
					local r = simulate(bpl, combo)
					if r.portal and r.portal < bestTime - 1e-9 then
						best, bestTime, bestSpent = combo, r.portal, spent
					end
				end
			end
		end
	end
	return best, bestTime, bestSpent
end

local out = {}
for _, bpl in VARIANTS do
	local r1 = simulate(bpl, NONE)
	local perks, t2, spent = bestPerks(bpl, r1.crystals)
	local r2 = simulate(bpl, perks)
	table.insert(out, string.format(
		"BPL=%d | R1: Pozo 2 a %.1f min (Tier 2 a %s), roundEarned %d, Cristales %d | perks F%d T%d C%d (gasta %d) | R2: Pozo 2 a %.1f min (Tier 2 a %.1f)",
		bpl, r1.portal or -1, r1.tier2 and string.format("%.1f", r1.tier2) or "NO", r1.earned, r1.crystals,
		perks.Fuerza, perks.Tasador, perks.Capital, spent, t2, r2.tier2 or -1))
end
return table.concat(out, "\n")
