-- Prueba de ritmo del Pozo 8 (Abismo del Vacío). No la sincroniza Rojo. Para correrla se copia temporalmente a
-- src/tests/SimPozo8.luau, se llama require(game.ServerStorage.Tests.SimPozo8:Clone()).fixed() o .sweep(mults, prices)
-- en el datamodel Edit, y se borra la copia (con rm, no con git).
-- Parte de tools/pacing-sim-pozo7.luau, con los mismos supuestos: BLOCKS_PER_LAYER bloques por capa (1, 4, 8), UPTIME,
-- LAYER_MOVE_SECONDS y TRIP_OVERHEAD por viaje; las mejoras se compran de la más barata, y al ahorrar para un portal
-- solo las que cuestan ≤ SAVE_FRACTION del precio.
-- Una ronda encadena los pozos: en el primer bloque de la capa 30 del pozo p el cofre da el tier p + 1, se ahorra para
-- el portal al pozo p + 1, se paga y se baja a ese pozo. Los tiers 2–7 y los portales a los Pozos 2–7 salen de
-- Config; el tier 8 (mult8) y el portal al Pozo 8 (price8) son las perillas.
-- Rondas de preparación: con los Cristales acumulados, la ronda usa la combinación de mejoras permanentes y el portal
-- (al Pozo 2–8, si ya puede) que dan más Cristales por minuto, y prestigia al pagarlo. Los portales respetan
-- Config.Pits[k].minPrestiges (Pozos 4–8).
-- Límite duro (sin tolerancia): después de 17 prestigios, el portal al Pozo 8 se paga en ≤ 210 min desde el inicio de
-- la ronda. Metas: ese pago en 170–200; el fondo del Pozo 8 (capa 30), con tier 8, en 20–40.
-- Se requiere una copia de Shared: en Edit, require guarda la versión vieja de Config entre corridas.
local Shared = game.ReplicatedStorage.Shared:Clone()
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)

local UPTIME = 0.8
local LAYER_MOVE_SECONDS = 1
local WALK_TO_SELL_SECONDS = 10
local TRIP_OVERHEAD = Config.TeleportCooldown + WALK_TO_SELL_SECONDS + Config.TeleportCooldown
local SAVE_FRACTION = 0.1
local LIMIT = 300 * 60
local STATS = { "Power", "Speed", "Value", "Capacity" }
local BOTTOM = Config.Pit.Layers
local LAST = 8 -- pozo al que lleva el portal que se mide
local NEED = Config.Pits[LAST].minPrestiges or 0
local ROUNDS = NEED + 1 -- la última ronda es la de "después de NEED prestigios"
local HARD_MINUTES = 210

local M = {}
M.VARIANTS = { 1, 4, 8 }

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

local function newState(bpl, perks)
	return {
		bpl = bpl,
		levels = { Power = 0, Speed = 0, Value = 0, Capacity = 0 },
		powerPerk = Formulas.perkEffect("Fuerza", perks.Fuerza),
		sellPerk = Formulas.perkEffect("Tasador", perks.Tasador),
		tier = 1, mult8 = 1,
		money = Formulas.perkEffect("Capital", perks.Capital),
		t = 0, used = 0, haul = 0, earned = 0,
		goal = nil, goalPrice = nil, saving = false,
		paid = {}, earnedAt = {}, reached = {},
	}
end

local function copy(st)
	local c = table.clone(st)
	c.levels = table.clone(st.levels)
	c.paid = table.clone(st.paid)
	c.earnedAt = table.clone(st.earnedAt)
	c.reached = table.clone(st.reached)
	return c
end

local function power(st)
	local mult = if st.tier == LAST then st.mult8 else Formulas.tierPowerMult(st.tier)
	return Formulas.statValue("Power", st.levels.Power) * mult * st.powerPerk
end

local function sell(st)
	st.t += TRIP_OVERHEAD
	local gain = math.floor(st.haul * Formulas.statValue("Value", st.levels.Value) * st.sellPerk)
	st.money += gain
	st.earned += gain
	st.used, st.haul = 0, 0
	while true do
		if st.saving and st.money >= st.goalPrice then
			st.money -= st.goalPrice
			st.paid[st.goal] = st.t
			st.earnedAt[st.goal] = st.earned
			st.saving = false
			return
		end
		local s, c = cheapest(st.levels)
		if not s or c > st.money or (st.saving and c > SAVE_FRACTION * st.goalPrice) then return end
		st.money -= c
		st.levels[s] += 1
	end
end

local function mine(st, pit, layer)
	local ore = Formulas.oreForLayer(pit, layer)
	if st.used >= Formulas.statValue("Capacity", st.levels.Capacity) then sell(st) end
	st.t += math.ceil(ore.hp / power(st)) / Formulas.statValue("Speed", st.levels.Speed) / UPTIME
	st.used += 1
	st.haul += ore.reward
end

-- Pica el pozo `pit` entero; en el fondo el cofre da el tier pit + 1 y se ahorra hasta pagar el portal (o LIMIT).
-- Con price = math.huge solo llega al fondo (anota reached) y no se queda picando.
local function runPit(st, pit, price)
	for layer = 1, BOTTOM do
		st.t += LAYER_MOVE_SECONDS
		for i = 1, st.bpl do
			mine(st, pit, layer)
			if layer == BOTTOM and i == 1 then
				st.reached[pit] = st.t
				st.tier = math.max(st.tier, pit + 1)
				st.goal, st.goalPrice, st.saving = pit + 1, price, true
				sell(st)
				if price == math.huge then return end
			end
		end
		if st.t > LIMIT then return end
	end
	while not st.paid[pit + 1] and st.t < LIMIT do mine(st, pit, BOTTOM) end
end

-- Minutos desde que entra al Pozo 8 hasta el primer bloque de su capa 30.
local function bottomOf(st, pit)
	local start = st.t
	for layer = 1, BOTTOM do
		st.t += LAYER_MOVE_SECONDS
		mine(st, pit, layer)
		if layer == BOTTOM then break end
		for _ = 2, st.bpl do mine(st, pit, layer) end
		if st.t - start > LIMIT then return nil end
	end
	return (st.t - start) / 60
end

local function costTo(perk, lv)
	local c = 0
	for l = 0, lv - 1 do c += Formulas.perkCost(perk, l) end
	return c
end

-- Combinaciones de mejoras permanentes que alcanzan con `crystals` y a las que no se les puede sumar ningún nivel.
local comboCache = {}
local function combos(crystals)
	if comboCache[crystals] then return comboCache[crystals] end
	local list = {}
	local P = Config.Prestige.Perks
	for f = 0, P.Fuerza.max do
		for ta = 0, P.Tasador.max do
			for ca = 0, P.Capital.max do
				local cost = costTo("Fuerza", f) + costTo("Tasador", ta) + costTo("Capital", ca)
				if cost <= crystals then
					local maximal = (f == P.Fuerza.max or cost + Formulas.perkCost("Fuerza", f) > crystals)
						and (ta == P.Tasador.max or cost + Formulas.perkCost("Tasador", ta) > crystals)
						and (ca == P.Capital.max or cost + Formulas.perkCost("Capital", ca) > crystals)
					if maximal then
						table.insert(list, { Fuerza = f, Tasador = ta, Capital = ca })
					end
				end
			end
		end
	end
	comboCache[crystals] = list
	return list
end

-- Qué portales puede pagar con `prestiges` prestigios.
local function allowed(prestiges)
	local can = {}
	for k = 2, LAST do can[k] = prestiges >= (Config.Pits[k].minPrestiges or 0) end
	return can
end

-- Estado al pagar el portal al Pozo 7 (o al agotar el tiempo): no depende de las perillas.
local to7Cache = {}
local function stateAt7(bpl, combo, can)
	local key = bpl .. ":" .. combo.Fuerza .. ":" .. combo.Tasador .. ":" .. combo.Capital
	for k = 4, 7 do key ..= ":" .. tostring(can[k]) end
	if to7Cache[key] then return to7Cache[key] end
	local st = newState(bpl, combo)
	for pit = 1, 6 do
		if pit > 1 and not st.paid[pit] then break end
		runPit(st, pit, if can[pit + 1] then Config.Pits[pit + 1].portalPrice else math.huge)
	end
	to7Cache[key] = st
	return st
end

local function finish(bpl, combo, mult8, price8, can, withBottom)
	local st = copy(stateAt7(bpl, combo, can))
	st.mult8 = mult8
	if st.paid[7] then runPit(st, 7, if can[8] then price8 else math.huge) end
	local b8 = if withBottom and st.paid[8] then bottomOf(st, 8) else nil
	return st, b8
end

-- Picks de las rondas de preparación (no dependen de las perillas: el Pozo 8 solo se puede pagar en la última).
local prepCache = {}
local function prep(bpl)
	if prepCache[bpl] then return prepCache[bpl] end
	local crystals, picks = 0, {}
	for round = 1, ROUNDS - 1 do
		local can = allowed(round - 1)
		local bestRate, bestGain, bestK = -1, 0, nil
		for _, combo in combos(crystals) do
			local st = finish(bpl, combo, 1, math.huge, can, false)
			for k = 2, 7 do
				local at = st.paid[k]
				if at then
					local gain = Formulas.crystalsFor(st.earnedAt[k], k)
					local rate = gain / at
					if rate > bestRate then
						bestRate, bestGain, bestK = rate, gain, k
					end
				end
			end
			task.wait()
		end
		picks[round] = bestK or 0
		if not bestK then break end
		crystals += bestGain
	end
	prepCache[bpl] = { crystals = crystals, picks = picks }
	return prepCache[bpl]
end

-- Una variante: la ronda después de NEED prestigios.
function M.cell(bpl, mult8, price8)
	local p = prep(bpl)
	local can = allowed(NEED)
	local out = { picks = p.picks, fixed7 = math.huge, portal8 = nil, earned8 = nil, bottom8 = nil }
	local fastest, fastestCombo = math.huge, nil
	for _, combo in combos(p.crystals) do
		local st = finish(bpl, combo, mult8, price8, can, false)
		if st.reached[7] then out.fixed7 = math.min(out.fixed7, st.reached[7] / 60) end
		if st.paid[8] and st.paid[8] < fastest then
			fastest, fastestCombo = st.paid[8], combo
			out.earned8 = st.earnedAt[8]
		end
	end
	if fastestCombo then
		out.portal8 = fastest / 60
		local _, b8 = finish(bpl, fastestCombo, mult8, price8, can, true)
		out.bottom8 = b8
	end
	out.hard = out.portal8 ~= nil and out.portal8 <= HARD_MINUTES
	return out
end

local function fmt(x) return if x and x < math.huge then string.format("%.1f", x) else ">300" end

-- Tramo fijo: minuto en que se llega al fondo del Pozo 7 (cofre del tier 8), en la ronda después de NEED prestigios.
function M.fixed()
	local row = {}
	for _, bpl in M.VARIANTS do
		local c = M.cell(bpl, 1, math.huge)
		table.insert(row, string.format("b%d fixed7 %s [%s]", bpl, fmt(c.fixed7), table.concat(c.picks, ",")))
	end
	return table.concat(row, " | ")
end

function M.sweep(mults, prices)
	local lines, passAll = {}, {}
	for _, mult8 in mults do
		for _, price8 in prices do
			local ok = true
			local row = {}
			for _, bpl in M.VARIANTS do
				local c = M.cell(bpl, mult8, price8)
				ok = ok and c.hard
				table.insert(row, string.format("b%d %s f8 %s%s", bpl, fmt(c.portal8), fmt(c.bottom8), c.hard and "" or " !"))
			end
			local key = mult8 .. "x/$" .. Formulas.formatMoney(price8):sub(2)
			table.insert(lines, (ok and "OK " or "-- ") .. key .. " | " .. table.concat(row, " | "))
			if ok then table.insert(passAll, key) end
		end
	end
	table.insert(lines, "Cumplen el límite en las 3 variantes: " .. (#passAll > 0 and table.concat(passAll, ", ") or "ninguna"))
	return table.concat(lines, "\n")
end

return M

--[[ Resultados (2026-12-05, minutos; P17 = ronda después de 17 prestigios hasta pagar el portal al Pozo 8, f8 = fondo
del Pozo 8 con tier 8 en esa ronda). En las 3 variantes las rondas de preparación prestigian en
[3,3,3,3,3,4,4,4,5,5,5,6,6,6,7,7,7].
Tramo fijo (M.fixed(): llegar al fondo del Pozo 7, donde el cofre da el tier 8): b1 92.9 · b4 140.5 · b8 191.7 (≤ 210).
Barrido del plan: M.sweep({400000,800000,1600000,3200000,6400000,12800000,25600000,40000000},
  {1e13,2e13,5e13,1e14,2e14,5e14,1e15,2e15,5e15,1e16}). Pago P17 b1 / b4 / b8 y f8 b1 / b4 / b8
  (los precios del mismo grupo dan lo mismo; "!" = pasa de 210):
  mult8      $10T–$200T                      $500T                            $1Qa–$5Qa                          $10Qa
  400000     93.3/140.9/192.1 f8 29.5/107.1/295.4  178.2/140.9/192.1 f8 25.6/107.1/295.4  178.2/225.7!/276.9! f8 25.6/93.2/184.2  >300 todas !
  800000     93.3/140.9/192.1 f8 15.0/53.9/148.1   135.9/140.9/192.1 f8 13.1/53.9/148.1   135.9/184.5/235.7! f8 13.1/46.9/92.5    222.8!/271.6!/>300!
  1600000    93.3/140.9/192.1 f8 7.8/27.3/74.5     114.7/140.9/192.1 f8 6.8/27.3/74.5     114.7/162.9/214.1! f8 6.8/23.8/46.7     158.5/206.7/258.0! f8 6.0/21.3/41.6
  3200000    93.3/140.9/192.1 f8 4.1/14.0/37.7     104.2/140.9/192.1 f8 3.7/14.0/37.7     104.2/152.0/203.2 f8 3.7/12.2/23.8      128.8/176.7/227.9! f8 3.2/11.0/21.2
  6400000    93.3/140.9/192.1 f8 2.3/7.2/19.2      99.9/140.9/192.1 f8 2.1/7.2/19.2       99.9/147.7/198.9 f8 2.1/6.4/12.3        115.0/162.8/214.0! f8 1.9/5.8/11.0
  12800000   93.3/140.9/192.1 f8 1.4/3.9/9.9       97.8/140.9/192.1 f8 1.3/3.9/9.9        97.8/145.5/196.7 f8 1.3/3.6/6.6         108.1/155.8/207.0 f8 1.2/3.2/5.8
  25600000   93.3/140.9/192.1 f8 1.0/2.2/5.4       95.7/140.9/192.1 f8 0.9/2.2/5.4        95.7/143.4/194.6 f8 0.9/2.1/3.6         101.2/148.8/200.0 f8 0.9/1.9/3.3
  40000000   93.3/140.9/192.1 f8 0.8/1.7/3.6       95.7/140.9/192.1 f8 0.8/1.7/3.6        95.7/143.4/194.6 f8 0.8/1.5/2.5         101.2/148.8/200.0 f8 0.7/1.4/2.2
Barrido fino: M.sweep({3200000}, {6e14,7e14,8e14,9e14}): las 4 dan 104.2/152.0/203.2 f8 3.7/12.2/23.8 (como $1Qa).
Elegido: tier 8 ×3200000, portal al Pozo 8 $500,000,000,000,000.
  b1 P17 104.2 f8  3.7
  b4 P17 140.9 f8 14.0
  b8 P17 192.1 f8 37.7
Por qué: es el único mult8 con el que, con 8 bloques por capa (la variante que fija el límite), el pago cae en la meta
170–200 y el fondo del Pozo 8 en la meta 20–40 (×1600000 da 74.5; ×6400000, 19.2). Con ×3200000 todos los precios
de $10T a $500T dan esas metas y se elige el más alto; desde $600T el pago con 8 pasa a 203.2 (fuera de la meta).
Con 4 bloques el pago queda en 140.9: llegar a 170 con 4 obligaría a pasar de 210 con 8 (el tramo fijo manda).
Es el mismo patrón que el Pozo 7 (×160000 → ×3200000 es ×20, igual que la vida de 2.2B → 44B).
]]
