-- Prueba de ritmo del Pozo 7 (Fosa Radiactiva). No la sincroniza Rojo. Para correrla se copia temporalmente a
-- src/tests/SimPozo7.luau, se llama require(game.ServerStorage.Tests.SimPozo7:Clone()).sweep(mults, prices) en el
-- datamodel Edit, y se borra la copia (con rm, no con git).
-- Parte de tools/pacing-sim-pozo6.luau, con los mismos supuestos: BLOCKS_PER_LAYER bloques por capa (1, 4, 8), UPTIME,
-- LAYER_MOVE_SECONDS y TRIP_OVERHEAD por viaje; las mejoras se compran de la más barata, y al ahorrar para un portal
-- solo las que cuestan ≤ SAVE_FRACTION del precio.
-- Una ronda encadena los pozos: en el primer bloque de la capa 30 del pozo p el cofre da el tier p + 1, se ahorra para
-- el portal al pozo p + 1, se paga y se baja a ese pozo. Los tiers 4–6 y los portales a los Pozos 4–6 salen de
-- Config; el tier 7 (mult7) y el portal al Pozo 7 (price7) son las perillas.
-- Rondas de preparación: con los Cristales acumulados, la ronda usa la combinación de mejoras permanentes y el portal
-- (al Pozo 2–7, si ya puede) que dan más Cristales por minuto, y prestigia al pagarlo. Los portales respetan
-- Config.Pits[k].minPrestiges (Pozos 4–7).
-- Límite duro (sin tolerancia): después de 14 prestigios, el portal al Pozo 7 se paga en ≤ 160 min desde el inicio de
-- la ronda. Metas: ese pago en 115–140; el fondo del Pozo 7 (capa 30), con tier 7, en 20–40.
local Config = require(game.ReplicatedStorage.Shared.Config)
local Formulas = require(game.ReplicatedStorage.Shared.Formulas)

local UPTIME = 0.8
local LAYER_MOVE_SECONDS = 1
local WALK_TO_SELL_SECONDS = 10
local TRIP_OVERHEAD = Config.TeleportCooldown + WALK_TO_SELL_SECONDS + Config.TeleportCooldown
local SAVE_FRACTION = 0.1
local LIMIT = 240 * 60
local STATS = { "Power", "Speed", "Value", "Capacity" }
local BOTTOM = Config.Pit.Layers
local NEED7 = Config.Pits[7].minPrestiges or 0
local ROUNDS = NEED7 + 1 -- la última ronda es la de "después de NEED7 prestigios"
local HARD_MINUTES = 160 -- era 150; subido por decisión de la usuaria (2026-12-05)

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
		tier = 1, mult7 = 1,
		money = Formulas.perkEffect("Capital", perks.Capital),
		t = 0, used = 0, haul = 0, earned = 0,
		goal = nil, goalPrice = nil, saving = false,
		paid = {}, earnedAt = {},
	}
end

local function copy(st)
	local c = table.clone(st)
	c.levels = table.clone(st.levels)
	c.paid = table.clone(st.paid)
	c.earnedAt = table.clone(st.earnedAt)
	return c
end

local function power(st)
	local mult = if st.tier == 7 then st.mult7 else Formulas.tierPowerMult(st.tier)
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
local function runPit(st, pit, price)
	for layer = 1, BOTTOM do
		st.t += LAYER_MOVE_SECONDS
		for i = 1, st.bpl do
			mine(st, pit, layer)
			if layer == BOTTOM and i == 1 then
				st.tier = math.max(st.tier, pit + 1)
				st.goal, st.goalPrice, st.saving = pit + 1, price, true
				sell(st)
			end
		end
		if st.t > LIMIT then return end
	end
	while not st.paid[pit + 1] and st.t < LIMIT do mine(st, pit, BOTTOM) end
end

-- Minutos desde que entra al Pozo 7 hasta el primer bloque de su capa 30.
local function bottom7(st)
	local start = st.t
	for layer = 1, BOTTOM do
		st.t += LAYER_MOVE_SECONDS
		mine(st, 7, layer)
		if layer == BOTTOM then break end
		for _ = 2, st.bpl do mine(st, 7, layer) end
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

-- Estado al pagar el portal al Pozo 6 (o al agotar el tiempo), por variante, combinación y qué portales puede pagar:
-- no depende del tier 7.
local to6Cache = {}
local function stateAt6(bpl, combo, can4, can5, can6)
	local key = bpl .. ":" .. combo.Fuerza .. ":" .. combo.Tasador .. ":" .. combo.Capital .. ":" .. tostring(can4)
		.. ":" .. tostring(can5) .. ":" .. tostring(can6)
	if to6Cache[key] then return to6Cache[key] end
	local st = newState(bpl, combo)
	runPit(st, 1, Config.Pits[2].portalPrice)
	if st.paid[2] then runPit(st, 2, Config.Pits[3].portalPrice) end
	if st.paid[3] then runPit(st, 3, if can4 then Config.Pits[4].portalPrice else math.huge) end
	if st.paid[4] and can5 then runPit(st, 4, Config.Pits[5].portalPrice) end
	if st.paid[5] and can6 then runPit(st, 5, Config.Pits[6].portalPrice) end
	to6Cache[key] = st
	return st
end

local function finish(bpl, combo, mult7, price7, can4, can5, can6, can7, withBottom)
	local st = copy(stateAt6(bpl, combo, can4, can5, can6))
	st.mult7 = mult7
	-- Sin poder pagar el portal al Pozo 7 no hace falta picar el Pozo 6 hasta el límite.
	if st.paid[6] and can7 then runPit(st, 6, price7) end
	local b7 = if withBottom and st.paid[7] then bottom7(st) else nil
	return st, b7
end

-- Una variante: encadena las rondas y devuelve lo que mide el límite.
function M.cell(bpl, mult7, price7)
	local crystals = 0
	local out = { picks = {}, portal7 = nil, bottom7 = nil }
	for round = 1, ROUNDS do
		local prestiges = round - 1
		local can4 = prestiges >= (Config.Pits[4].minPrestiges or 0)
		local can5 = prestiges >= (Config.Pits[5].minPrestiges or 0)
		local can6 = prestiges >= (Config.Pits[6].minPrestiges or 0)
		local can7 = prestiges >= NEED7
		local bestRate, bestGain, bestK = -1, 0, nil
		local fastest7, fastestCombo = math.huge, nil
		for _, combo in combos(crystals) do
			local st = finish(bpl, combo, mult7, price7, can4, can5, can6, can7, false)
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
			if st.paid[7] and st.paid[7] < fastest7 then
				fastest7, fastestCombo = st.paid[7], combo
			end
			task.wait()
		end
		out.picks[round] = bestK or 0
		if round == ROUNDS then
			out.portal7 = if fastestCombo then fastest7 / 60 else nil
			if fastestCombo then
				local _, b7 = finish(bpl, fastestCombo, mult7, price7, can4, can5, can6, can7, true)
				out.bottom7 = b7
			end
		end
		if not bestK then break end
		crystals += bestGain
	end
	out.hard = out.portal7 ~= nil and out.portal7 <= HARD_MINUTES
	return out
end

local function fmt(x) return if x and x < math.huge then string.format("%.1f", x) else ">240" end

function M.sweep(mults, prices)
	local lines, passAll = {}, {}
	for _, mult7 in mults do
		for _, price7 in prices do
			local ok = true
			local row = {}
			for _, bpl in M.VARIANTS do
				local c = M.cell(bpl, mult7, price7)
				ok = ok and c.hard
				table.insert(row, string.format("b%d P%d %s f7 %s [%s]%s", bpl, NEED7,
					fmt(c.portal7), fmt(c.bottom7), table.concat(c.picks, ","), c.hard and "" or " !"))
			end
			local key = mult7 .. "x/$" .. Formulas.formatMoney(price7):sub(2)
			table.insert(lines, (ok and "OK " or "-- ") .. key .. " | " .. table.concat(row, " | "))
			if ok then table.insert(passAll, key) end
		end
	end
	table.insert(lines, "Cumplen el límite en las 3 variantes: " .. (#passAll > 0 and table.concat(passAll, ", ") or "ninguna"))
	return table.concat(lines, "\n")
end

return M

--[[ Resultados (2026-12-05, minutos; P14 = ronda después de 14 prestigios hasta pagar el portal al Pozo 7, f7 = fondo
del Pozo 7 con tier 7 en esa ronda). Tier 6 ×8000 y portal al Pozo 6 $400B (Config). En todas las filas las rondas de
preparación prestigian en [3,3,3,3,3,4,4,4,5,5,5,6,6,6,7].
Barrido del plan: M.sweep({60000,100000,160000,250000,400000,600000,1000000},
  {2e11,5e11,1e12,2e12,5e12,1e13,2e13,5e13,1e14,2e14}). Ninguno cumple el límite (≤ 150) en las 3 variantes.
Pago del portal al Pozo 7, b1 / b4 / b8 (los precios del mismo grupo dan lo mismo):
  mult7      $200B–$5T          $10T                $20T–$100T           $200T
  60000      77.4/114.9/153.9   107.1/114.9/153.9   107.1/143.5/182.8    136.6/173.2/212.5
  100000     77.4/114.9/153.9    96.1/114.9/153.9    96.1/132.2/171.4    115.2/149.3/188.5
  160000     77.4/114.9/153.9    88.8/114.9/153.9    88.8/126.5/165.7    101.6/137.3/176.5
  250000     77.4/114.9/153.9    85.1/114.9/153.9    85.1/122.8/161.9     93.8/131.5/170.6
  400000     77.4/114.9/153.9    83.3/114.9/153.9    83.3/120.9/160.0     89.9/125.4/164.5
  600000     77.4/114.9/153.9    81.4/114.9/153.9    81.4/119.0/158.1     85.9/123.5/162.6
  1000000    77.4/114.9/153.9    79.6/114.9/153.9    79.6/117.1/156.1     82.0/119.5/158.6
Fondo del Pozo 7 (f7), b1 / b4 / b8, con precios ≤ $5T (con precios mayores baja un poco):
  60000 11.9/42.1/99.0 · 100000 7.4/25.4/59.9 · 160000 4.8/16.1/37.7 · 250000 3.2/10.6/24.4 · 400000 2.2/6.8/15.6 ·
  600000 1.7/4.7/10.6 · 1000000 1.2/3.0/6.6
Por qué no cabe: con 8 bloques por capa, llegar al fondo del Pozo 6 (donde el cofre da el tier 7 y se puede pagar)
ya toma 153.9 min con los números de los Pozos 1–6. Ni el tier 7 ni el precio cambian ese tramo.

Decisión de la usuaria (2026-12-05): el límite sube de 150 a 160 min. Las filas de arriba marcan "!" contra 150.
Barrido fino: M.sweep({160000}, {1e13,1.2e13,1.4e13,1.5e13,1.6e13,1.8e13}), b1 / b4 / b8 y f7:
  $10T, $12T     88.8/114.9/153.9   f7 4.1/16.1/37.7
  $14T, $15T     88.8/126.5/153.9   f7 4.1/14.0/37.7
  $16T, $18T     88.8/126.5/165.7   f7 4.1/14.0/27.0   (b8 pasa de 160)
Elegido: tier 7 ×160000, portal al Pozo 7 $15,000,000,000,000 (el precio más alto que cumple ≤ 160 en las 3).
  b1 P14  88.8 f7  4.1
  b4 P14 126.5 f7 14.0
  b8 P14 153.9 f7 37.7
Pago en 115–140 con 4 bloques por capa (con 1, 88.8; con 8, 153.9); fondo en 20–40 con 8 (con 4, 14.0; con 1, 4.1):
el mismo patrón que en los Pozos 3–6 (×160000 contra 2.2B de vida es la proporción de ×8000 contra 110M).
]]
