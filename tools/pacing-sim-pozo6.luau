-- Prueba de ritmo del Pozo 6 (Ruinas Preciosas). No la sincroniza Rojo. Para correrla se copia temporalmente a
-- src/tests/SimPozo6.luau, se llama require(game.ServerStorage.Tests.SimPozo6:Clone()).sweep(mults, prices) en el
-- datamodel Edit, y se borra la copia (con rm, no con git).
-- Parte de tools/pacing-sim-pozo5.luau, con los mismos supuestos: BLOCKS_PER_LAYER bloques por capa (1, 4, 8), UPTIME,
-- LAYER_MOVE_SECONDS y TRIP_OVERHEAD por viaje; las mejoras se compran de la más barata, y al ahorrar para un portal
-- solo las que cuestan ≤ SAVE_FRACTION del precio.
-- Una ronda encadena los pozos: en el primer bloque de la capa 30 del pozo p el cofre da el tier p + 1, se ahorra para
-- el portal al pozo p + 1, se paga y se baja a ese pozo. Los tiers 4 y 5 y los portales a los Pozos 4 y 5 salen de
-- Config; el tier 6 (mult6) y el portal al Pozo 6 (price6) son las perillas.
-- Rondas de preparación: con los Cristales acumulados, la ronda usa la combinación de mejoras permanentes y el portal
-- (al Pozo 2–6, si ya puede) que dan más Cristales por minuto, y prestigia al pagarlo. Los portales respetan
-- Config.Pits[k].minPrestiges.
-- Límite duro (sin tolerancia): después de 11 prestigios, el portal al Pozo 6 se paga en ≤ 120 min desde el inicio de
-- la ronda. Metas: ese pago en 90–110; el fondo del Pozo 6 (capa 30), con tier 6, en 20–40.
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
local NEED6 = Config.Pits[6].minPrestiges or 0
local ROUNDS = NEED6 + 1 -- la última ronda es la de "después de NEED6 prestigios"
local HARD_MINUTES = 120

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
		tier = 1, mult6 = 1,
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
	local mult = if st.tier == 6 then st.mult6 else Formulas.tierPowerMult(st.tier)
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

-- Minutos desde que entra al Pozo 6 hasta el primer bloque de su capa 30.
local function bottom6(st)
	local start = st.t
	for layer = 1, BOTTOM do
		st.t += LAYER_MOVE_SECONDS
		mine(st, 6, layer)
		if layer == BOTTOM then break end
		for _ = 2, st.bpl do mine(st, 6, layer) end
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

-- Estado al pagar el portal al Pozo 5 (o al agotar el tiempo), por variante, combinación y qué portales puede pagar:
-- no depende del tier 6.
local to5Cache = {}
local function stateAt5(bpl, combo, can4, can5)
	local key = bpl .. ":" .. combo.Fuerza .. ":" .. combo.Tasador .. ":" .. combo.Capital .. ":" .. tostring(can4)
		.. ":" .. tostring(can5)
	if to5Cache[key] then return to5Cache[key] end
	local st = newState(bpl, combo)
	runPit(st, 1, Config.Pits[2].portalPrice)
	if st.paid[2] then runPit(st, 2, Config.Pits[3].portalPrice) end
	if st.paid[3] then runPit(st, 3, if can4 then Config.Pits[4].portalPrice else math.huge) end
	if st.paid[4] and can5 then runPit(st, 4, Config.Pits[5].portalPrice) end
	to5Cache[key] = st
	return st
end

local function finish(bpl, combo, mult6, price6, can4, can5, can6, withBottom)
	local st = copy(stateAt5(bpl, combo, can4, can5))
	st.mult6 = mult6
	-- Sin poder pagar el portal al Pozo 6 no hace falta picar el Pozo 5 hasta el límite.
	if st.paid[5] and can6 then runPit(st, 5, price6) end
	local b6 = if withBottom and st.paid[6] then bottom6(st) else nil
	return st, b6
end

-- Una variante: encadena las rondas y devuelve lo que mide el límite.
function M.cell(bpl, mult6, price6)
	local crystals = 0
	local out = { picks = {}, portal6 = nil, bottom6 = nil }
	for round = 1, ROUNDS do
		local prestiges = round - 1
		local can4 = prestiges >= (Config.Pits[4].minPrestiges or 0)
		local can5 = prestiges >= (Config.Pits[5].minPrestiges or 0)
		local can6 = prestiges >= NEED6
		local bestRate, bestGain, bestK = -1, 0, nil
		local fastest6, fastestCombo = math.huge, nil
		for _, combo in combos(crystals) do
			local st = finish(bpl, combo, mult6, price6, can4, can5, can6, false)
			for k = 2, 6 do
				local at = st.paid[k]
				if at then
					local gain = Formulas.crystalsFor(st.earnedAt[k], k)
					local rate = gain / at
					if rate > bestRate then
						bestRate, bestGain, bestK = rate, gain, k
					end
				end
			end
			if st.paid[6] and st.paid[6] < fastest6 then
				fastest6, fastestCombo = st.paid[6], combo
			end
			task.wait()
		end
		out.picks[round] = bestK or 0
		if round == ROUNDS then
			out.portal6 = if fastestCombo then fastest6 / 60 else nil
			if fastestCombo then
				local _, b6 = finish(bpl, fastestCombo, mult6, price6, can4, can5, can6, true)
				out.bottom6 = b6
			end
		end
		if not bestK then break end
		crystals += bestGain
	end
	out.hard = out.portal6 ~= nil and out.portal6 <= HARD_MINUTES
	return out
end

local function fmt(x) return if x and x < math.huge then string.format("%.1f", x) else ">240" end

function M.sweep(mults, prices)
	local lines, passAll = {}, {}
	for _, mult6 in mults do
		for _, price6 in prices do
			local ok = true
			local row = {}
			for _, bpl in M.VARIANTS do
				local c = M.cell(bpl, mult6, price6)
				ok = ok and c.hard
				table.insert(row, string.format("b%d P%d %s f6 %s [%s]%s", bpl, NEED6,
					fmt(c.portal6), fmt(c.bottom6), table.concat(c.picks, ","), c.hard and "" or " !"))
			end
			local key = mult6 .. "x/$" .. Formulas.formatMoney(price6):sub(2)
			table.insert(lines, (ok and "OK " or "-- ") .. key .. " | " .. table.concat(row, " | "))
			if ok then table.insert(passAll, key) end
		end
	end
	table.insert(lines, "Cumplen el límite en las 3 variantes: " .. (#passAll > 0 and table.concat(passAll, ", ") or "ninguna"))
	return table.concat(lines, "\n")
end

return M

--[[ Resultados (2026-12-05, minutos; P11 = ronda después de 11 prestigios hasta pagar el portal al Pozo 6, f6 = fondo
del Pozo 6 en esa ronda; [..] = portal donde prestigia cada ronda de preparación). Tier 5 ×400 y portal al Pozo 5 $75B
(Config). Barridos: M.sweep({800,1200,1600,2000,3000,4000,6000}, {5e11,1e12,2.5e12,5e12,1e13,2.5e13,5e13,1e14}),
M.sweep({3000,6000,10000,20000}, {2e10,5e10,1e11,2e11}), M.sweep({8000}, {2e11,2.5e11,3e11,4e11}).
El primer barrido (el del plan) no tuvo ningún OK: con 8 bloques por capa el fondo del Pozo 5 ya se alcanza a los
~115 min, así que el portal al Pozo 6 solo cabe en 120 si casi no frena. Desde $500B, 8 bloques por capa pasa de 120
con cualquier tier 6 probado (×6000: 130.8). Por debajo de ~$250B el precio no frena nada.
Elegido: tier 6 ×8000, portal al Pozo 6 $400,000,000,000 (el precio más alto que cumple).
  b1 P11  72.3 f6  4.8
  b4 P11  98.4 f6 16.1
  b8 P11 115.7 f6 37.7
Límite (≤ 120) cumple en las 3 variantes. Pago en 90–110 con 4 bloques por capa (con 1, 72.3; con 8, 115.7); fondo en
20–40 con 8 (con 4, 16.1; con 1, 4.8: el mismo patrón que en los Pozos 3–5, porque ×8000 contra 110M de vida es la
misma proporción que ×400 contra 5.5M en el Pozo 5).
]]
