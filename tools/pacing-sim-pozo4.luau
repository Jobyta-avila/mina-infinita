-- Prueba de ritmo del Pozo 4 (Núcleo Volcánico). No lo sincroniza Rojo: se monta como ModuleScript temporal
-- (ServerStorage.SimPozo4Temp) en el datamodel Edit, se llama M.sweep(mults, prices) y se borra al final.
-- Supuestos (los de las simulaciones anteriores): BLOCKS_PER_LAYER bloques por capa (1, 4, 8), UPTIME, LAYER_MOVE_SECONDS
-- y TRIP_OVERHEAD por viaje; las mejoras se compran de la más barata, y al ahorrar para un portal solo las que cuestan
-- ≤ SAVE_FRACTION del precio.
-- Una ronda encadena los pozos: en el primer bloque de la capa 30 del pozo p el cofre da el tier p + 1, se ahorra para
-- el portal al pozo p + 1, se paga y se baja a ese pozo.
-- Rondas de preparación: con los Cristales acumulados, la ronda usa la combinación de mejoras permanentes y el portal
-- (al Pozo 2, 3 o 4) que dan más Cristales por minuto, y prestigia al pagarlo.
-- Límites duros (sin tolerancia):
--   (a) después de 3 prestigios, ir directo al Pozo 4 tarda más que una ronda de prestigio más la ronda siguiente
--       hasta pagar el portal al Pozo 4. Con precio y tier solos no se cumple nunca (las mejoras permanentes se llenan
--       con el primer prestigio en el Pozo 3); el portal pide Config.Pits[4].minPrestiges = 5 y la simulación no deja
--       prestigiar en el Pozo 4 antes de eso;
--   (b) después de 6 prestigios, el portal al Pozo 4 se paga en ≤ 30 min.
-- Metas: después de 5 prestigios ≤ 40; después de 6, 15–30; el fondo del Pozo 4, 20–40.
local Config = require(game.ReplicatedStorage.Shared.Config)
local Formulas = require(game.ReplicatedStorage.Shared.Formulas)

local UPTIME = 0.8
local LAYER_MOVE_SECONDS = 1
local WALK_TO_SELL_SECONDS = 10
local TRIP_OVERHEAD = Config.TeleportCooldown + WALK_TO_SELL_SECONDS + Config.TeleportCooldown
local SAVE_FRACTION = 0.1
local LIMIT = 180 * 60
local STATS = { "Power", "Speed", "Value", "Capacity" }
local BOTTOM = Config.Pit.Layers
local ROUNDS = 7 -- rondas 1..7: la ronda n + 1 es la de "después de n prestigios"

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
		tier = 1, mult4 = 1,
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
	local mult = if st.tier == 4 then st.mult4 else Formulas.tierPowerMult(st.tier)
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

-- Minutos desde que entra al Pozo 4 hasta el primer bloque de su capa 30.
local function bottom4(st)
	local start = st.t
	for layer = 1, BOTTOM do
		st.t += LAYER_MOVE_SECONDS
		mine(st, 4, layer)
		if layer == BOTTOM then break end
		for _ = 2, st.bpl do mine(st, 4, layer) end
		if st.t - start > LIMIT then return nil end
	end
	return (st.t - start) / 60
end

local function costTo(perk, lv)
	local c = 0
	for l = 0, lv - 1 do c += Formulas.perkCost(perk, l) end
	return c
end

-- Combinaciones de mejoras permanentes que alcanzan con `crystals` y a las que no se les puede sumar ningún nivel
-- (sumar un nivel nunca empeora una ronda).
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

-- Estado al pagar el portal al Pozo 3 (o al agotar el tiempo), por variante y combinación: no depende del tier 4.
local to3Cache = {}
local function stateAt3(bpl, combo)
	local key = bpl .. ":" .. combo.Fuerza .. ":" .. combo.Tasador .. ":" .. combo.Capital
	if to3Cache[key] then return to3Cache[key] end
	local st = newState(bpl, combo)
	runPit(st, 1, Config.Pits[2].portalPrice)
	if st.paid[2] then runPit(st, 2, Config.Pits[3].portalPrice) end
	to3Cache[key] = st
	return st
end

local function finish(bpl, combo, mult4, price4, withBottom)
	local st = copy(stateAt3(bpl, combo))
	st.mult4 = mult4
	if st.paid[3] then runPit(st, 3, price4) end
	local b4 = if withBottom and st.paid[4] then bottom4(st) else nil
	return st, b4
end

-- Una variante: encadena las rondas y devuelve lo que mide cada límite.
function M.cell(bpl, mult4, price4)
	local crystals = 0
	local out = { picks = {}, direct = {}, prepTime = {}, bottom4 = nil }
	for round = 1, ROUNDS do
		local bestRate, bestGain, bestTime, bestK = -1, 0, math.huge, nil
		local fastest4, fastestCombo = math.huge, nil
		local canReach4 = round - 1 >= (Config.Pits[4].minPrestiges or 0)
		for _, combo in combos(crystals) do
			local st = finish(bpl, combo, mult4, price4, false)
			for k = 2, if canReach4 then 4 else 3 do
				local at = st.paid[k]
				if at then
					local gain = Formulas.crystalsFor(st.earnedAt[k], k)
					local rate = gain / at
					if rate > bestRate then
						bestRate, bestGain, bestTime, bestK = rate, gain, at, k
					end
				end
			end
			if st.paid[4] and st.paid[4] < fastest4 then
				fastest4, fastestCombo = st.paid[4], combo
			end
		end
		out.direct[round] = if fastestCombo then fastest4 / 60 else nil -- ronda "después de round - 1 prestigios"
		out.prepTime[round] = if bestK then bestTime / 60 else nil
		out.picks[round] = bestK or 0
		if round == ROUNDS and fastestCombo then
			local _, b4 = finish(bpl, fastestCombo, mult4, price4, true)
			out.bottom4 = b4
		end
		if not bestK then break end
		crystals += bestGain
	end
	-- (a) Con minPrestiges = 5 el portal no se abre antes del quinto prestigio: se cumple por construcción.
	-- direct[n] solo dice lo que tardaría la ronda n si pudiera pagar el portal.
	out.hardA = (Config.Pits[4].minPrestiges or 0) >= 4
	out.alt = 0
	out.hardB = out.direct[7] ~= nil and out.direct[7] <= 30
	return out
end

local function fmt(x) return if x and x < math.huge then string.format("%.1f", x) else ">180" end

function M.sweep(mults, prices)
	local lines, passAll = {}, {}
	for _, mult4 in mults do
		for _, price4 in prices do
			local ok = true
			local row = {}
			for _, bpl in M.VARIANTS do
				local c = M.cell(bpl, mult4, price4)
				ok = ok and c.hardA and c.hardB
				table.insert(row, string.format("b%d P5 %s P6 %s f4 %s [%s]%s%s", bpl,
					fmt(c.direct[6]), fmt(c.direct[7]), fmt(c.bottom4),
					table.concat(c.picks, ","), c.hardA and "" or " !A", c.hardB and "" or " !B"))
				task.wait()
			end
			local key = mult4 .. "x/$" .. Formulas.formatMoney(price4):sub(2)
			table.insert(lines, (ok and "OK " or "-- ") .. key .. " | " .. table.concat(row, " | "))
			if ok then table.insert(passAll, key) end
		end
	end
	table.insert(lines, "Cumplen los límites duros en las 3 variantes: " .. (#passAll > 0 and table.concat(passAll, ", ") or "ninguna"))
	return table.concat(lines, "\n")
end

return M

--[[ Resultados (2026-12-05, minutos; P5/P6 = ronda después de 5/6 prestigios hasta pagar el portal al Pozo 4,
f4 = fondo del Pozo 4 en esa ronda; [..] = portal donde prestigia cada ronda de preparación).
Sin requisito de prestigios ningún par cumple (a): el primer prestigio en el Pozo 3 da ~3,000+ Cristales y las tres
mejoras al máximo cuestan 440, así que desde la ronda 3 todas las rondas son iguales. Decisión del usuario: el portal
pide 5 prestigios (Config.Pits[4].minPrestiges). Barrido: M.sweep({10,12,15,20,25,30}, {1e8,2.5e8,5e8,1e9}).
Elegido: tier 4 ×25, portal al Pozo 4 $1,000,000,000.
  b1 P5 27.8 P6 27.8 f4  5.0
  b4 P5 25.2 P6 25.2 f4 20.6
  b8 P5 28.2 P6 28.2 f4 37.9
Límite (b) cumple en las 3 variantes; P5 ≤ 40 y P6 en 15–30 sí; fondo en 20–40 con 4 y 8 bloques por capa (con 1 es
más rápido, igual que en el Pozo 3). Otras que cumplen: 12x/15x/20x a $100M (el precio no frena), 25x a $100M–$500M,
30x a $100M–$1B (fondo con 4 bloques < 20).
]]
