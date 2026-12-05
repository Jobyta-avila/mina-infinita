-- Prueba de ritmo del Pozo 5 (Glaciar Abisal). No lo sincroniza Rojo: se monta como ModuleScript temporal
-- (ServerStorage.SimPozo5Temp) en el datamodel Edit, se llama M.sweep(mults, prices) y se borra al final.
-- Parte de tools/pacing-sim-pozo4.luau, con los mismos supuestos: BLOCKS_PER_LAYER bloques por capa (1, 4, 8), UPTIME,
-- LAYER_MOVE_SECONDS y TRIP_OVERHEAD por viaje; las mejoras se compran de la más barata, y al ahorrar para un portal
-- solo las que cuestan ≤ SAVE_FRACTION del precio.
-- Una ronda encadena los pozos: en el primer bloque de la capa 30 del pozo p el cofre da el tier p + 1, se ahorra para
-- el portal al pozo p + 1, se paga y se baja a ese pozo. El tier 4 y el portal al Pozo 4 salen de Config; el tier 5
-- (mult5) y el portal al Pozo 5 (price5) son las perillas.
-- Rondas de preparación: con los Cristales acumulados, la ronda usa la combinación de mejoras permanentes y el portal
-- (al Pozo 2, 3, 4 o 5, si ya puede) que dan más Cristales por minuto, y prestigia al pagarlo. Los portales respetan
-- Config.Pits[k].minPrestiges.
-- Límite duro (sin tolerancia): después de 8 prestigios, el portal al Pozo 5 se paga en ≤ 90 min desde el inicio de la
-- ronda. Metas: ese pago en 60–80; el fondo del Pozo 5 (capa 30), con tier 5, en 20–40.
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
local NEED5 = Config.Pits[5].minPrestiges or 0
local ROUNDS = NEED5 + 1 -- la última ronda es la de "después de NEED5 prestigios"
local HARD_MINUTES = 90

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
		tier = 1, mult5 = 1,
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
	local mult = if st.tier == 5 then st.mult5 else Formulas.tierPowerMult(st.tier)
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

-- Minutos desde que entra al Pozo 5 hasta el primer bloque de su capa 30.
local function bottom5(st)
	local start = st.t
	for layer = 1, BOTTOM do
		st.t += LAYER_MOVE_SECONDS
		mine(st, 5, layer)
		if layer == BOTTOM then break end
		for _ = 2, st.bpl do mine(st, 5, layer) end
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

-- Estado al pagar el portal al Pozo 4 (o al agotar el tiempo), por variante, combinación y si puede pagarlo:
-- no depende del tier 5.
local to4Cache = {}
local function stateAt4(bpl, combo, can4)
	local key = bpl .. ":" .. combo.Fuerza .. ":" .. combo.Tasador .. ":" .. combo.Capital .. ":" .. tostring(can4)
	if to4Cache[key] then return to4Cache[key] end
	local st = newState(bpl, combo)
	runPit(st, 1, Config.Pits[2].portalPrice)
	if st.paid[2] then runPit(st, 2, Config.Pits[3].portalPrice) end
	if st.paid[3] then runPit(st, 3, if can4 then Config.Pits[4].portalPrice else math.huge) end
	to4Cache[key] = st
	return st
end

local function finish(bpl, combo, mult5, price5, can4, can5, withBottom)
	local st = copy(stateAt4(bpl, combo, can4))
	st.mult5 = mult5
	if st.paid[4] then runPit(st, 4, if can5 then price5 else math.huge) end
	local b5 = if withBottom and st.paid[5] then bottom5(st) else nil
	return st, b5
end

-- Una variante: encadena las rondas y devuelve lo que mide el límite.
function M.cell(bpl, mult5, price5)
	local crystals = 0
	local out = { picks = {}, portal5 = nil, bottom5 = nil }
	for round = 1, ROUNDS do
		local prestiges = round - 1
		local can4 = prestiges >= (Config.Pits[4].minPrestiges or 0)
		local can5 = prestiges >= NEED5
		local bestRate, bestGain, bestK = -1, 0, nil
		local fastest5, fastestCombo = math.huge, nil
		for _, combo in combos(crystals) do
			-- En las rondas que no pueden pagar el portal al Pozo 4 no hace falta seguir más allá del Pozo 3.
			local st = finish(bpl, combo, mult5, price5, can4, can5, false)
			for k = 2, 5 do
				local at = st.paid[k]
				if at then
					local gain = Formulas.crystalsFor(st.earnedAt[k], k)
					local rate = gain / at
					if rate > bestRate then
						bestRate, bestGain, bestK = rate, gain, k
					end
				end
			end
			if st.paid[5] and st.paid[5] < fastest5 then
				fastest5, fastestCombo = st.paid[5], combo
			end
			task.wait()
		end
		out.picks[round] = bestK or 0
		if round == ROUNDS then
			out.portal5 = if fastestCombo then fastest5 / 60 else nil
			if fastestCombo then
				local _, b5 = finish(bpl, fastestCombo, mult5, price5, can4, can5, true)
				out.bottom5 = b5
			end
		end
		if not bestK then break end
		crystals += bestGain
	end
	out.hard = out.portal5 ~= nil and out.portal5 <= HARD_MINUTES
	return out
end

local function fmt(x) return if x and x < math.huge then string.format("%.1f", x) else ">240" end

function M.sweep(mults, prices)
	local lines, passAll = {}, {}
	for _, mult5 in mults do
		for _, price5 in prices do
			local ok = true
			local row = {}
			for _, bpl in M.VARIANTS do
				local c = M.cell(bpl, mult5, price5)
				ok = ok and c.hard
				table.insert(row, string.format("b%d P%d %s f5 %s [%s]%s", bpl, NEED5,
					fmt(c.portal5), fmt(c.bottom5), table.concat(c.picks, ","), c.hard and "" or " !"))
			end
			local key = mult5 .. "x/$" .. Formulas.formatMoney(price5):sub(2)
			table.insert(lines, (ok and "OK " or "-- ") .. key .. " | " .. table.concat(row, " | "))
			if ok then table.insert(passAll, key) end
		end
	end
	table.insert(lines, "Cumplen el límite en las 3 variantes: " .. (#passAll > 0 and table.concat(passAll, ", ") or "ninguna"))
	return table.concat(lines, "\n")
end

return M

--[[ Resultados (2026-12-05, minutos; P8 = ronda después de 8 prestigios hasta pagar el portal al Pozo 5, f5 = fondo
del Pozo 5 en esa ronda; [..] = portal donde prestigia cada ronda de preparación). Tier 4 ×25 y portal al Pozo 4 $1B
(Config). Barridos: M.sweep({80,150,300}, {1e9,5e9,2.5e10}), M.sweep({400,500}, {2.5e10,5e10,1e11}),
M.sweep({400}, {6e10,7.5e10}).
Por debajo de ~$60B el precio no frena: el portal se paga apenas se llega al fondo del Pozo 4 (con 8 bloques por capa,
siempre ~66–78 min). Con $100B, 8 bloques por capa pasa de 90 (límite).
Elegido: tier 5 ×400, portal al Pozo 5 $75,000,000,000.
  b1 P8 55.7 f5  4.9
  b4 P8 69.1 f5 17.4
  b8 P8 77.7 f5 37.7
Límite (≤ 90) cumple en las 3 variantes. Pago en 60–80 con 4 y 8 bloques por capa (con 1, 55.7); fondo en 20–40 con 8
(con 4, 17.4; con 1, 4.9: igual que en los Pozos 3 y 4, con 1 bloque por capa el fondo sale rápido). Alternativa:
×400/$60B da P8 44.9/58.2/77.7 y f5 5.7/20.0/37.7 (mejor fondo, peor pago); empate en metas, se toma el precio más alto.
Otras que cumplen: ×150–300 a $1B–$5B (fondo con 8 bloques > 60), ×500 a $25B–$50B (pago < 60 con 1 y 4).
]]
