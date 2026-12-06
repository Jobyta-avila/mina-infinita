-- Prueba de ritmo del Pozo 10 (Dimensión Cósmica). No la sincroniza Rojo. Para correrla se copia temporalmente a
-- src/tests/SimPozo10.luau, se llama require(game.ServerStorage.Tests.SimPozo10:Clone()).fixed() o .sweep(mults, prices)
-- en el datamodel Edit, y se borra la copia (con rm, no con git).
-- Parte de tools/pacing-sim-pozo9.luau, con los mismos supuestos: BLOCKS_PER_LAYER bloques por capa (1, 4, 8), UPTIME,
-- LAYER_MOVE_SECONDS y TRIP_OVERHEAD por viaje; las mejoras se compran de la más barata, y al ahorrar para un portal
-- solo las que cuestan ≤ SAVE_FRACTION del precio.
-- Una ronda encadena los pozos: en el primer bloque de la capa 30 del pozo p el cofre da el tier p + 1, se ahorra para
-- el portal al pozo p + 1, se paga y se baja a ese pozo. Los tiers 2–9 y los portales a los Pozos 2–9 salen de
-- Config; el tier 10 (mult10) y el portal al Pozo 10 (price10) son las perillas.
-- Rondas de preparación: con los Cristales acumulados, la ronda usa la combinación de mejoras permanentes y el portal
-- (al Pozo 2–9, si ya puede) que dan más Cristales por minuto, y prestigia al pagarlo. Los portales respetan
-- Config.Pits[k].minPrestiges (Pozos 4–10).
-- Límite duro (sin tolerancia): después de 23 prestigios, el portal al Pozo 10 se paga en ≤ 300 min desde el inicio de
-- la ronda. Metas (con 8 bloques por capa): ese pago en 280–295; el fondo del Pozo 10 (capa 30), con tier 10, en 20–40,
-- medido desde el pago (incluye el teletransporte). Tope interno LIMIT = 420 min: una corrida que llega al tope no cumple.
-- Se requiere una copia de Shared: en Edit, require guarda la versión vieja de Config entre corridas.
local Shared = game.ReplicatedStorage.Shared:Clone()
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)

local UPTIME = 0.8
local LAYER_MOVE_SECONDS = 1
local WALK_TO_SELL_SECONDS = 10
local TRIP_OVERHEAD = Config.TeleportCooldown + WALK_TO_SELL_SECONDS + Config.TeleportCooldown
local SAVE_FRACTION = 0.1
local LIMIT = 420 * 60
local STATS = { "Power", "Speed", "Value", "Capacity" }
local BOTTOM = Config.Pit.Layers
local LAST = 10 -- pozo al que lleva el portal que se mide
local NEED = Config.Pits[LAST].minPrestiges or 0
local ROUNDS = NEED + 1 -- la última ronda es la de "después de NEED prestigios"
local HARD_MINUTES = 300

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
		tier = 1, mult10 = 1,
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
	local mult = if st.tier == LAST then st.mult10 else Formulas.tierPowerMult(st.tier)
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

-- Minutos desde el pago del portal al Pozo 10 hasta el primer bloque de su capa 30 (con el teletransporte).
local function bottomOf(st, pit)
	local start = st.t
	st.t += Config.TeleportCooldown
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

-- Estado al pagar el portal al Pozo 9 (o al agotar el tiempo): no depende de las perillas.
local to9Cache = {}
local function stateAt9(bpl, combo, can)
	local key = bpl .. ":" .. combo.Fuerza .. ":" .. combo.Tasador .. ":" .. combo.Capital
	for k = 4, 9 do key ..= ":" .. tostring(can[k]) end
	if to9Cache[key] then return to9Cache[key] end
	local st = newState(bpl, combo)
	for pit = 1, 8 do
		if pit > 1 and not st.paid[pit] then break end
		runPit(st, pit, if can[pit + 1] then Config.Pits[pit + 1].portalPrice else math.huge)
	end
	to9Cache[key] = st
	return st
end

local function finish(bpl, combo, mult10, price10, can, withBottom)
	local st = copy(stateAt9(bpl, combo, can))
	st.mult10 = mult10
	if st.paid[9] then runPit(st, 9, if can[10] then price10 else math.huge) end
	local b10 = if withBottom and st.paid[10] then bottomOf(st, 10) else nil
	return st, b10
end

-- Picks de las rondas de preparación (no dependen de las perillas: el Pozo 10 solo se puede pagar en la última).
local prepCache = {}
local function prep(bpl)
	if prepCache[bpl] then return prepCache[bpl] end
	local crystals, picks = 0, {}
	for round = 1, ROUNDS - 1 do
		local can = allowed(round - 1)
		local bestRate, bestGain, bestK = -1, 0, nil
		for _, combo in combos(crystals) do
			local st = finish(bpl, combo, 1, math.huge, can, false)
			for k = 2, 9 do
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
function M.cell(bpl, mult10, price10)
	local p = prep(bpl)
	local can = allowed(NEED)
	local out = { picks = p.picks, fixed9 = math.huge, portal10 = nil, bottom10 = nil }
	local fastest, fastestCombo = math.huge, nil
	for _, combo in combos(p.crystals) do
		local st = finish(bpl, combo, mult10, price10, can, false)
		if st.reached[9] then out.fixed9 = math.min(out.fixed9, st.reached[9] / 60) end
		if st.paid[10] and st.paid[10] < fastest then
			fastest, fastestCombo = st.paid[10], combo
		end
	end
	if fastestCombo then
		out.portal10 = fastest / 60
		local _, b10 = finish(bpl, fastestCombo, mult10, price10, can, true)
		out.bottom10 = b10
	end
	out.hard = out.portal10 ~= nil and out.portal10 <= HARD_MINUTES
	return out
end

local function fmt(x) return if x and x < math.huge then string.format("%.1f", x) else ">420" end

-- Tramo fijo: minuto en que se llega al fondo del Pozo 9 (cofre del tier 10), en la ronda después de NEED prestigios.
function M.fixed()
	local row = {}
	for _, bpl in M.VARIANTS do
		local c = M.cell(bpl, 1, math.huge)
		table.insert(row, string.format("b%d fixed9 %s [%s]", bpl, fmt(c.fixed9), table.concat(c.picks, ",")))
	end
	return table.concat(row, " | ")
end

function M.sweep(mults, prices)
	local lines, passAll = {}, {}
	for _, mult10 in mults do
		for _, price10 in prices do
			local ok = true
			local row = {}
			for _, bpl in M.VARIANTS do
				local c = M.cell(bpl, mult10, price10)
				ok = ok and c.hard
				table.insert(row, string.format("b%d %s f10 %s%s", bpl, fmt(c.portal10), fmt(c.bottom10), c.hard and "" or " !"))
			end
			local key = mult10 .. "x/$" .. Formulas.formatMoney(price10):sub(2)
			table.insert(lines, (ok and "OK " or "-- ") .. key .. " | " .. table.concat(row, " | "))
			if ok then table.insert(passAll, key) end
		end
	end
	table.insert(lines, "Cumplen el límite en las 3 variantes: " .. (#passAll > 0 and table.concat(passAll, ", ") or "ninguna"))
	return table.concat(lines, "\n")
end

return M

--[[ Resultados (2026-12-06, minutos; P23 = ronda después de 23 prestigios hasta pagar el portal al Pozo 10, f10 = fondo
del Pozo 10 con tier 10, desde el pago e incluyendo el teletransporte). En las 3 variantes las rondas de preparación
prestigian en [3,3,3,3,3,4,4,4,5,5,5,6,6,6,7,7,7,8,8,8,9,9,9].
Tramo fijo (M.fixed(): llegar al fondo del Pozo 9, donde el cofre da el tier 10): b1 123.7 · b4 178.6 · b8 263.9 (≤ 300).
Barrido del plan: M.sweep({160e6,320e6,640e6,1280e6,2560e6,5120e6,10240e6,16000e6}, {1e15·2^k, k = 0..16, y 1e20}).
Pago P23 b1 / b4 / b8 y f10 b1 / b4 / b8 ("!" = pasa de 300; ">420" = tope). Los precios de un mismo grupo dan lo mismo:
  mult10        $1Qa–$256Qa                    $512Qa                         $1.02Qi–$8.19Qi                 $16.38Qi                        $32.76Qi                        $65.53Qi                        $100Qi
  160000000     124.1/178.9/264.2 f10 22.7/84.8/165.3  208.7/178.9/264.2 f10 20.6/84.8/165.3  208.7/265.6/349.2! f10 20.6/75.3/146.5  >420 todas!                     >420!                           >420!                           >420!
  320000000     124.1/178.9/264.2 f10 11.7/42.7/83.0   166.6/178.9/264.2 f10 10.6/42.7/83.0   166.6/222.4/308.2! f10 10.6/38.0/73.6   297.7/353.7!/>420!              >420!                           >420!                           >420!
  640000000     124.1/178.9/264.2 f10 6.1/21.7/41.9    145.5/178.9/264.2 f10 5.6/21.7/41.9    145.5/200.8/286.4 f10 5.6/19.4/37.3     214.5/269.9/355.5! f10 5.0/17.5/34.0  301.0!/356.5!/>420!       >420!                           >420!
  1280000000    124.1/178.9/264.2 f10 3.4/11.2/21.3    134.9/178.9/264.2 f10 3.1/11.2/21.3    134.9/190.0/275.5 f10 3.1/10.0/19.0     171.4/226.6/312.0! f10 2.8/9.1/17.4   221.4/276.6/362.1! f10 2.8/8.9/17.1  310.7!/365.9!/>420!  400.9!/>420!/>420!
  2560000000    124.1/178.9/264.2 f10 2.0/6.0/11.1     129.7/178.9/264.2 f10 1.9/6.0/11.1     129.7/184.6/270.0 f10 1.9/5.3/10.0      148.4/203.4/288.8 f10 1.7/4.9/9.1     174.1/229.1/314.5! f10 1.7/4.8/8.9   219.9/274.9/360.3! f10 1.7/4.7/8.8  266.2/321.2!/406.6!
  5120000000    124.1/178.9/264.2 f10 1.3/3.4/5.9      127.0/178.9/264.2 f10 1.2/3.4/5.9      127.0/181.9/267.3 f10 1.2/3.0/5.5       136.9/191.8/277.2 f10 1.2/2.8/5.0     150.4/205.3/290.7 f10 1.2/2.8/5.0    174.5/229.4/314.8! f10 1.1/2.7/4.8  198.8/253.7/339.1!
  10240000000   124.1/178.9/264.2 f10 1.0/2.0/3.4      127.0/178.9/264.2 f10 0.9/2.0/3.4      127.0/181.9/267.3 f10 0.9/1.9/3.1       136.9/191.8/277.2 f10 0.9/1.8/3.0     150.4/205.3/290.7 f10 0.9/1.8/3.0    174.5/229.4/314.8! f10 0.9/1.8/3.0  198.8/253.7/339.1!
  16000000000   124.1/178.9/264.2 f10 0.8/1.5/2.3      127.0/178.9/264.2 f10 0.8/1.5/2.3      127.0/181.9/267.3 f10 0.8/1.5/2.3       136.9/191.8/277.2 f10 0.8/1.4/2.2     150.4/205.3/290.7 f10 0.8/1.4/2.2    174.5/229.4/314.8! f10 0.8/1.4/2.2  198.8/253.7/339.1!
Sonda con ×640000000: $8Qi y $10Qi dan lo mismo que el grupo $1.02Qi–$8.19Qi (145.5/200.8/286.4 f10 5.6/19.4/37.3).
Elegido: tier 10 ×640000000, portal al Pozo 10 $8,000,000,000,000,000,000 ($8Qi).
  b1 P23 145.5 f10  5.6
  b4 P23 200.8 f10 19.4
  b8 P23 286.4 f10 37.3
Por qué: con 8 bloques por capa es el único par con 0 minutos fuera de las metas (pago 286.4 en 280–295; fondo 37.3 en
20–40). ×320000000 deja el fondo en 73.6–83.0 y ×1280000000 en 17.4–21.3 con el pago fuera de 280–295. Dentro del grupo
ganador el desempate pide el precio más alto ($8.19Qi = 8.192e18); se usa $8Qi, que la sonda confirma idéntico, por ser
redondo y quedar bajo 2^63 (9.22e18). ×640000000 es ×10 del tier 9 (antes era ×20): la simulación lo pide.
]]
