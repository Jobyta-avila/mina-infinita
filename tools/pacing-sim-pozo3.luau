-- Prueba de ritmo del Pozo 3 (Cámara Áurea). No lo sincroniza Rojo: se pasa su contenido a execute_luau (datamodel Edit).
-- Supuestos (los de la 2A/2B y la sala): BLOCKS_PER_LAYER bloques por capa (1, 4, 8), UPTIME, LAYER_MOVE_SECONDS y TRIP_OVERHEAD por viaje.
-- Rondas de preparación: Pozo 1 → cofre tier 2 → pagar portal al Pozo 2 → prestigio (Cristales con unlockedPit = 2, acumulados).
-- Ronda que sigue (después de N prestigios): tras pagar el portal 1 → 2 pica el Pozo 2 entero; al romper el primer bloque de la
-- capa 30 el cofre da el tier 3; luego pica Esmeralda hasta pagar el portal al Pozo 3. Tiempos desde el inicio de la ronda.
-- Fondo del Pozo 3: minutos desde que entra al Pozo 3 hasta el primer bloque de su capa 30.
-- Barre powerMult del tier 3 × portalPrice del Pozo 3 y marca las combinaciones que cumplen los límites duros:
--   (a) ronda 1: ir al Pozo 3 sin prestigiar tarda más que prestigiar una vez (ronda de prep) y luego ir;
--   (b) después de 3 prestigios: el portal al Pozo 3 se paga en ≤ 30 min.
-- Metas suaves: R1 ≥ 60, tras 1 prestigio ≥ 40, tras 3 prestigios 15–30, fondo del Pozo 3 20–40.
local Config = require(game.ReplicatedStorage.Shared.Config)
local Formulas = require(game.ReplicatedStorage.Shared.Formulas)

local UPTIME = 0.8
local LAYER_MOVE_SECONDS = 1
local WALK_TO_SELL_SECONDS = 10
local TRIP_OVERHEAD = Config.TeleportCooldown + WALK_TO_SELL_SECONDS + Config.TeleportCooldown
local SAVE_FRACTION = 0.1
local LIMIT = 120 * 60
local VARIANTS = { 1, 4, 8 }
local STATS = { "Power", "Speed", "Value", "Capacity" }
local BOTTOM = Config.Pit.Layers
local MULTS = { 3, 4, 5, 6, 7, 8 }
-- Al terminar el Pozo 2 un viaje de venta ya vale millones (las mejoras crecen sin tope): por debajo de ~$1M el precio no frena.
local PRICES = { 1000000, 4000000, 5000000, 6000000, 8000000, 9000000, 10000000, 12000000, 16000000, 64000000 }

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

-- opts = { untilPozo3 = bool, mult3 = n, price3 = n, pozo3Bottom = bool }
local function simulate(bpl, perks, opts)
	local levels = { Power = 0, Speed = 0, Value = 0, Capacity = 0 }
	local powerPerk = Formulas.perkEffect("Fuerza", perks.Fuerza)
	local sellPerk = Formulas.perkEffect("Tasador", perks.Tasador)
	local tier, money, t = 1, Formulas.perkEffect("Capital", perks.Capital), 0
	local used, haul, earned = 0, 0, 0
	local goal, goalPrice, saving = "portal2", Config.Pits[2].portalPrice, false
	local portal2At, earnedAtPortal2, portal3At
	local function tierMult()
		return if tier == 3 then opts.mult3 else Formulas.tierPowerMult(tier)
	end
	local function power() return Formulas.statValue("Power", levels.Power) * tierMult() * powerPerk end
	local function sell()
		t += TRIP_OVERHEAD
		local gain = math.floor(haul * Formulas.statValue("Value", levels.Value) * sellPerk)
		money += gain
		earned += gain
		used, haul = 0, 0
		while true do
			if saving and goalPrice and money >= goalPrice then
				money -= goalPrice
				if goal == "portal2" then
					portal2At, earnedAtPortal2 = t, earned
				else
					portal3At = t
				end
				saving = false
				goalPrice = nil
				return
			end
			local s, c = cheapest(levels)
			if not s or c > money or (saving and goalPrice and c > SAVE_FRACTION * goalPrice) then return end
			money -= c
			levels[s] += 1
		end
	end
	local function mine(pit, layer)
		local ore = Formulas.oreForLayer(pit, layer)
		if used >= Formulas.statValue("Capacity", levels.Capacity) then sell() end
		t += math.ceil(ore.hp / power()) / Formulas.statValue("Speed", levels.Speed) / UPTIME
		used += 1
		haul += ore.reward
	end
	-- Pozo 1
	for layer = 1, BOTTOM do
		t += LAYER_MOVE_SECONDS
		for i = 1, bpl do
			mine(1, layer)
			if layer == BOTTOM and i == 1 then
				tier = 2
				saving = true
				sell()
			end
		end
	end
	while not portal2At and t < LIMIT do mine(1, BOTTOM) end
	local result = { portal2 = portal2At and portal2At / 60, earned = earnedAtPortal2 or 0 }
	if not opts.untilPozo3 or not portal2At then return result end
	-- Pozo 2 entero, cofre tier 3 y ahorro para el portal al Pozo 3
	goal = "portal3"
	for layer = 1, BOTTOM do
		t += LAYER_MOVE_SECONDS
		for i = 1, bpl do
			mine(2, layer)
			if layer == BOTTOM and i == 1 then
				tier = 3
				goalPrice = opts.price3
				saving = true
				sell()
			end
		end
		if t > LIMIT then break end
	end
	while not portal3At and t < LIMIT do mine(2, BOTTOM) end
	result.portal3 = portal3At and portal3At / 60
	if not opts.pozo3Bottom or not portal3At then return result end
	local start = t
	for layer = 1, BOTTOM do
		t += LAYER_MOVE_SECONDS
		mine(3, layer)
		if layer == BOTTOM then break end
		for _ = 2, bpl do mine(3, layer) end
		if t - start > LIMIT then break end
	end
	result.bottom3 = (t - start) / 60
	return result
end

local NONE = { Fuerza = 0, Tasador = 0, Capital = 0 }

local function costTo(perk, lv)
	local c = 0
	for l = 0, lv - 1 do c += Formulas.perkCost(perk, l) end
	return c
end

-- Todas las combinaciones de mejoras que alcanzan con `crystals`.
local function combos(crystals)
	local list = {}
	local P = Config.Prestige.Perks
	for f = 0, P.Fuerza.max do
		for ta = 0, P.Tasador.max do
			for ca = 0, P.Capital.max do
				if costTo("Fuerza", f) + costTo("Tasador", ta) + costTo("Capital", ca) <= crystals then
					table.insert(list, { Fuerza = f, Tasador = ta, Capital = ca })
				end
			end
		end
	end
	return list
end

-- Mejor combinación según `score(result)` (más bajo es mejor).
local function best(bpl, crystals, opts, score)
	local bestCombo, bestScore, bestResult = NONE, math.huge, nil
	for _, c in combos(crystals) do
		local r = simulate(bpl, c, opts)
		local s = score(r)
		if bestResult == nil or s < bestScore - 1e-9 then
			bestCombo, bestScore, bestResult = c, s, r
		end
	end
	return bestCombo, bestResult
end

-- Cristales acumulados tras n rondas de preparación (cada una con la mejor combinación para el portal 1 → 2).
local prepCache = {}
local function crystalsAfter(bpl, n)
	prepCache[bpl] = prepCache[bpl] or { [0] = { crystals = 0, prepTime = nil } }
	local cache = prepCache[bpl]
	for k = 1, n do
		if not cache[k] then
			local prev = cache[k - 1].crystals
			local _, r = best(bpl, prev, { untilPozo3 = false }, function(r) return r.portal2 or math.huge end)
			cache[k] = { crystals = prev + Formulas.crystalsFor(r.earned, 2), prepTime = r.portal2 }
		end
	end
	return cache[n].crystals, cache[1] and cache[1].prepTime
end

local function finalRound(bpl, n, mult3, price3, withBottom)
	local crystals = crystalsAfter(bpl, n)
	local opts = { untilPozo3 = true, mult3 = mult3, price3 = price3, pozo3Bottom = withBottom }
	local combo, r = best(bpl, crystals, opts, function(r) return r.portal3 or math.huge end)
	return r, combo, crystals
end

local function fmt(x) return if x then string.format("%.1f", x) else ">120" end

local lines = {}
local passAll = {}
for _, mult3 in MULTS do
	for _, price3 in PRICES do
		local key = mult3 .. "x/$" .. price3
		local ok = true
		local row = {}
		for _, bpl in VARIANTS do
			local r1 = finalRound(bpl, 0, mult3, price3, false)
			local rp1 = finalRound(bpl, 1, mult3, price3, false)
			local rp3, combo3, cr3 = finalRound(bpl, 3, mult3, price3, true)
			local _, prepTime = crystalsAfter(bpl, 1)
			local altViaPrestige = (prepTime or math.huge) + (rp1.portal3 or math.huge)
			local hardA = (r1.portal3 or math.huge) > altViaPrestige
			local hardB = rp3.portal3 ~= nil and rp3.portal3 <= 30
			ok = ok and hardA and hardB
			table.insert(row, string.format("b%d R1 %s (alt %s) P1 %s P3 %s fondo3 %s [Cr%d F%d T%d C%d]%s%s",
				bpl, fmt(r1.portal3), fmt(altViaPrestige), fmt(rp1.portal3), fmt(rp3.portal3), fmt(rp3.bottom3),
				cr3, combo3.Fuerza, combo3.Tasador, combo3.Capital, hardA and "" or " !A", hardB and "" or " !B"))
			task.wait()
		end
		table.insert(lines, (ok and "OK " or "-- ") .. key .. " | " .. table.concat(row, " | "))
		if ok then table.insert(passAll, key) end
	end
end
table.insert(lines, "Cumplen los límites duros en las 3 variantes: " .. (#passAll > 0 and table.concat(passAll, ", ") or "ninguna"))
return table.concat(lines, "\n")

--[[ Resultados (2026-12-04, minutos; R1 = sin prestigiar, alt = prestigiar una vez y luego ir, P1/P3 = tras 1/3 prestigios,
f3 = fondo del Pozo 3 tras 3 prestigios). Elegido: tier 3 ×7, portal al Pozo 3 $10,000,000.
  b1 R1 69.6 (alt 50.5) P1 36.9 P3 20.6 f3 3.9
  b4 R1 70.5 (alt 58.9) P1 46.6 P3 28.2 f3 13.1
  b8 R1 68.8 (alt 50.4) P1 36.8 P3 25.6 f3 20.5
Límites duros: cumplen en las 3 variantes. Metas suaves: R1 ≥ 60 sí; tras 1 prestigio ~40 (37–47); P3 en 15–30 sí;
fondo del Pozo 3 solo llega a 20–40 con 8 bloques por capa (con 1 y 4 es más rápido: las mejoras de dinero ya son muy altas).
Otras que cumplen: 6x/$9M–$10M, 7x/$9M, 4–6x/$5M–$6M (R1 < 60). Con $12M o más, P3 pasa de 30 en alguna variante.
]]
