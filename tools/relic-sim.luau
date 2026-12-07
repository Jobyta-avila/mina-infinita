-- Probabilidades de reliquias. No la sincroniza Rojo. Para correrla se copia temporalmente a src/tests/SimRelic.luau,
-- se llama require(game.ServerStorage.Tests.SimRelic:Clone()).blocks() en Edit y se borra la copia (con rm).
-- Parte de tools/pacing-sim-pozo10.luau (mismo modelo; mine() cuenta st.broken[pozo]). Abajo, lo original:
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
		paid = {}, earnedAt = {}, reached = {}, broken = {},
	}
end

local function copy(st)
	local c = table.clone(st)
	c.levels = table.clone(st.levels)
	c.paid = table.clone(st.paid)
	c.earnedAt = table.clone(st.earnedAt)
	c.reached = table.clone(st.reached)
	c.broken = table.clone(st.broken)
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
	st.broken[pit] = (st.broken[pit] or 0) + 1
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
	local crystals, picks, combosUsed = 0, {}, {}
	for round = 1, ROUNDS - 1 do
		local can = allowed(round - 1)
		local bestRate, bestGain, bestK, bestCombo = -1, 0, nil, nil
		for _, combo in combos(crystals) do
			local st = finish(bpl, combo, 1, math.huge, can, false)
			for k = 2, 9 do
				local at = st.paid[k]
				if at then
					local gain = Formulas.crystalsFor(st.earnedAt[k], k)
					local rate = gain / at
					if rate > bestRate then
						bestRate, bestGain, bestK, bestCombo = rate, gain, k, combo
					end
				end
			end
			task.wait()
		end
		picks[round] = bestK or 0
		combosUsed[round] = bestCombo
		if not bestK then break end
		crystals += bestGain
	end
	prepCache[bpl] = { crystals = crystals, picks = picks, combos = combosUsed }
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

-- Bloques rotos por pozo en cada ronda de la progresión (23 rondas de preparación + la final con ×640000000 y $8Qi).
-- Una ronda de preparación que prestigia al pagar el portal k solo cuenta los pozos < k.
local MULT10, PRICE10 = 640000000, 8e18
function M.rounds(bpl)
	local p = prep(bpl)
	local out = {}
	for round = 1, ROUNDS - 1 do
		local combo, k = p.combos[round], p.picks[round]
		if not combo or k == 0 then break end
		local st = finish(bpl, combo, 1, math.huge, allowed(round - 1), false)
		local b = {}
		for pit = 1, k - 1 do b[pit] = st.broken[pit] or 0 end
		table.insert(out, { prestiges = round - 1, broken = b })
		task.wait()
	end
	local can = allowed(NEED)
	local fastest, best = math.huge, nil
	for _, combo in combos(p.crystals) do
		local st = finish(bpl, combo, MULT10, PRICE10, can, false)
		if st.paid[10] and st.paid[10] < fastest then fastest, best = st.paid[10], combo end
	end
	if best then
		local st = finish(bpl, best, MULT10, PRICE10, can, true)
		local b = {}
		for pit = 1, 10 do b[pit] = st.broken[pit] or 0 end
		table.insert(out, { prestiges = NEED, broken = b })
	end
	return out
end

-- B[p] = promedio de bloques rotos por ronda en las rondas que visitan p; n[p] = cuántas rondas lo visitan.
function M.average(bpl)
	local sum, n = {}, {}
	for _, r in M.rounds(bpl) do
		for pit, c in r.broken do
			if c > 0 then sum[pit] = (sum[pit] or 0) + c; n[pit] = (n[pit] or 0) + 1 end
		end
	end
	local B = {}
	for pit = 1, 10 do B[pit] = if n[pit] then sum[pit] / n[pit] else 0 end
	return B, n
end

function M.blocks()
	local lines = {}
	local ref
	for _, bpl in M.VARIANTS do
		local B, n = M.average(bpl)
		local row = {}
		for pit = 1, 10 do table.insert(row, string.format("P%d %.0f(%d)", pit, B[pit], n[pit] or 0)) end
		table.insert(lines, "b" .. bpl .. ": " .. table.concat(row, " "))
		if bpl == 4 then ref = { B = B, n = n } end
	end
	local B, n = ref.B, ref.n
	local common = 1 - 0.2 ^ (1 / B[1])
	local rare = 1 / (2.5 * B[1])
	local mythic = 1 / (4.5 * B[1])
	table.insert(lines, string.format("common %.5f rare %.5f mythic %.5f", common, rare, mythic))
	local mults = {}
	for pit = 1, 10 do
		local k = math.floor(B[1] / B[pit] * 100 + 0.5) / 100
		local cap = 0.5 / (mythic + rare + 2 * common)
		local capped = k > cap
		if capped then k = math.floor(cap * 100) / 100 end
		mults[pit] = k
		local pc = 1 - (1 - common * k) ^ B[pit]
		local pr = 1 - (1 - rare * k) ^ B[pit]
		local pm = 1 - (1 - mythic * k) ^ B[pit]
		table.insert(lines, string.format("P%d mult %.2f%s común1ª %.0f%% rara %.1f rondas mítica %.1f rondas (visitas %d)",
			pit, k, capped and " TOPE" or "", pc * 100, 1 / pr, 1 / pm, n[pit] or 0))
	end
	local ms = {}
	for _, k in mults do table.insert(ms, string.format("%.2f", k)) end
	table.insert(lines, "pitMult = { " .. table.concat(ms, ", ") .. " }")
	return table.concat(lines, "\n")
end

return M

--[[ Resultados (2026-12-06). B[p] = bloques rotos por ronda en el pozo p (promedio de las rondas que lo visitan; entre
paréntesis, cuántas de las 24 rondas lo visitan):
  b1: P1 33(24) P2 398(24) P3 1041(19) P4 1361(16) P5 781(13) P6 911(10) P7 1046(7) P8 1176(4) P9 1296(1) P10 30(1)
  b4: P1 120(24) P2 499(24) P3 608(19) P4 1468(16) P5 893(13) P6 1023(10) P7 120(7) P8 1263(4) P9 1413(1) P10 117(1)
  b8: P1 240(24) P2 664(24) P3 749(19) P4 889(16) P5 240(13) P6 240(10) P7 240(7) P8 1394(4) P9 1544(1) P10 233(1)
Con b4: common 0.01332, rare 0.00333, mythic 0.00185 (por bloque, en el Pozo 1).
  P1 ×1.00  común en la 1ª ronda 80%  rara 3.0 rondas  mítica 5.0 rondas
  P2 ×0.24  80% 3.0 5.0 · P3 ×0.20 80% 3.0 5.0 · P4 ×0.08 79% 3.1 5.1 · P5 ×0.13 79% 3.1 5.2 · P6 ×0.12 81% 3.0 4.9
  P7 ×1.00  80% 3.0 5.0 · P8 ×0.10 81% 2.9 4.8 · P9 ×0.08 78% 3.2 5.3 · P10 ×1.03 80% 3.0 5.0
Ningún pozo choca con el tope (m + ra + 2c)·mult ≤ 0.5. Los pozos donde se ahorra (2–6, 8, 9) tienen B alto y
multiplicador bajo; en el 1, 7 y 10 solo se baja. Los Pozos 9 y 10 se visitan 1 vez en las 24 rondas de la progresión:
su mítica (≈5 rondas en ese pozo) llega en las rondas siguientes a la 24.
]]
