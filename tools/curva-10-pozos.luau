-- Curva de los 10 pozos: simula a un jugador nuevo desde cero hasta abrir el Pozo 10, con los desbloqueos
-- "Empieza en el Pozo N" (Config.Pits[n].crystals, unlockCrystals, startMoney). No la sincroniza Rojo. Para correrla
-- se copia temporalmente a src/tests/SimCurva.luau, se llama require(game.ServerStorage.Tests.SimCurva:Clone()).report()
-- en el datamodel Edit, y se borra la copia (con rm, no con git).
-- Supuestos de tools/pacing-sim-pozo10.luau: BLOCKS_PER_LAYER bloques por capa (1, 4, 8), UPTIME, LAYER_MOVE_SECONDS y
-- TRIP_OVERHEAD por viaje; las mejoras de la tienda se compran de la más barata, y al ahorrar para un portal solo las
-- que cuestan ≤ SAVE_FRACTION del precio.
-- Una ronda empieza en startPit con el pico que pide ese pozo y Capital + startMoney. Baja al fondo; en el primer
-- bloque de la capa 30 del pozo p el cofre da el tier p + 1. Si ya tiene los prestigios del portal siguiente, ahorra,
-- lo paga, entra y prestigia en el acto (los Cristales solo dependen del pozo abierto). Si no, prestigia en el fondo.
-- Entre rondas compra primero el desbloqueo siguiente (si ya llegó a ese pozo) y luego la mejora permanente más barata.
-- El primer viaje se mide como romper una mochila base (20 bloques) de la capa 1: con más dinero también sube la
-- capacidad, y medir "llenar la mochila" haría que más dinero pareciera peor.
-- Metas (diseño "Curva de los 10 pozos", a la mitad desde el 12 de diciembre de 2026 con Config.MiningSpeed): rondas con
-- los desbloqueos al día de 12–18 min (límite duro 23); el Pozo 10
-- se abre en 4.5–5.5 h; ningún desbloqueo pide más de 3 rondas; con startMoney el primer viaje de venta tarda ≤ 3 min.
-- Se requiere una copia de Shared: en Edit, require guarda la versión vieja de Config entre corridas.
local Shared = game.ReplicatedStorage.Shared:Clone()
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)

local UPTIME = 0.8
local LAYER_MOVE_SECONDS = 1
local WALK_TO_SELL_SECONDS = 10
local TRIP_OVERHEAD = Config.TeleportCooldown + WALK_TO_SELL_SECONDS + Config.TeleportCooldown
local SAVE_FRACTION = 0.1
local ROUND_LIMIT = 180 * 60 -- una ronda que llega aquí no cumple
local FIRST_TRIP_LIMIT = 3 * 60
local FIRST_TRIP_BLOCKS = Config.Upgrades.Capacity.base -- una mochila sin mejoras
local STATS = { "Power", "Speed", "Value", "Capacity" }
local BOTTOM = Config.Pit.Layers
local LAST = 10
local PERKS = { "Fuerza", "Tasador", "Capital", "Mochila", "Reliquias", "Auto" }

local M = {}
M.VARIANTS = { 1, 4, 8 }
-- Las metas se exigen con 4 bloques por capa (el caso medio); 1 y 8 se muestran como rango. Con 8, las rondas que
-- ahorran para un portal (Pozos 4–6) pasan de 45 min, y el dinero de arranque no puede arreglar eso sin dejar las
-- rondas de 4 bloques en menos de 20 min.
M.REFERENCE = 4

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

local function newRound(bpl, perks, startPit)
	local def = Config.Pits[startPit]
	return {
		bpl = bpl,
		levels = { Power = 0, Speed = 0, Value = 0, Capacity = 0 },
		powerPerk = Formulas.perkEffect("Fuerza", perks.Fuerza),
		sellPerk = Formulas.perkEffect("Tasador", perks.Tasador),
		capPerk = Formulas.perkEffect("Mochila", perks.Mochila or 0),
		tier = def.minTier,
		money = Formulas.perkEffect("Capital", perks.Capital) + (def.startMoney or 0),
		t = 0, used = 0, haul = 0,
		goalPrice = nil, saving = false, paid = false,
	}
end

local function power(st)
	return Formulas.statValue("Power", st.levels.Power) * Formulas.tierPowerMult(st.tier) * st.powerPerk * Config.MiningSpeed
end

local function spend(st)
	while true do
		local s, c = cheapest(st.levels)
		if not s or c > st.money or (st.saving and c > SAVE_FRACTION * st.goalPrice) then return end
		st.money -= c
		st.levels[s] += 1
	end
end

local function sell(st)
	st.t += TRIP_OVERHEAD
	st.money += math.floor(st.haul * Formulas.statValue("Value", st.levels.Value) * st.sellPerk)
	st.used, st.haul = 0, 0
	if st.saving and st.money >= st.goalPrice then
		st.money -= st.goalPrice
		st.saving, st.paid = false, true
		return
	end
	spend(st)
end

local function mine(st, pit, layer)
	local ore = Formulas.oreForLayer(pit, layer)
	if st.used >= math.floor(Formulas.statValue("Capacity", st.levels.Capacity) * st.capPerk + 1e-9) then sell(st) end
	st.t += math.ceil(ore.hp / power(st)) / Formulas.statValue("Speed", st.levels.Speed) / UPTIME
	st.used += 1
	st.haul += ore.reward
end

-- Segundos para romper FIRST_TRIP_BLOCKS bloques de la capa 1 de `pit` (una mochila base), empezando con `money`
-- más Capital y con las mejoras permanentes `perks` (las que tiene el jugador al comprar ese desbloqueo).
function M.firstTrip(pit, money, bpl, perks)
	perks = perks or { Fuerza = 0, Tasador = 0, Capital = 0, Mochila = 0, Reliquias = 0, Auto = 0 }
	local st = newRound(bpl, perks, pit)
	st.money = Formulas.perkEffect("Capital", perks.Capital) + money
	spend(st)
	while st.used < FIRST_TRIP_BLOCKS do
		mine(st, pit, 1)
		if st.t > FIRST_TRIP_LIMIT * 20 then break end
	end
	return st.t
end

-- Dinero de arranque mínimo (1, 2 o 5 × 10^k) con el que el primer viaje tarda ≤ 3 min.
function M.startMoney(pit, bpl, perks)
	for k = 0, 22 do
		for _, m in { 1, 2, 5 } do
			local money = m * 10 ^ k
			if M.firstTrip(pit, money, bpl, perks) <= FIRST_TRIP_LIMIT then return money end
		end
	end
	return nil
end

-- Una ronda desde startPit. Devuelve minutos, pozo abierto al prestigiar y si llegó al tope.
function M.round(bpl, perks, startPit, prestiges)
	local st = newRound(bpl, perks, startPit)
	spend(st) -- con el dinero de arranque compra mejoras antes de picar
	local pit = startPit
	while true do
		for layer = 1, BOTTOM do
			st.t += LAYER_MOVE_SECONDS
			for _ = 1, bpl do
				mine(st, pit, layer)
				if layer == BOTTOM then break end
			end
			if st.t > ROUND_LIMIT then return st.t / 60, pit, true end
		end
		-- Fondo del pozo: el cofre da el tier siguiente.
		local nextPit = pit + 1
		st.tier = math.max(st.tier, nextPit)
		local def = Config.Pits[nextPit]
		local open = pit >= 1 and Formulas.pitAvailable(nextPit) and prestiges >= (def.minPrestiges or 0)
		if not open then
			return st.t / 60, pit, false -- prestigia en el fondo
		end
		st.goalPrice, st.saving, st.paid = def.portalPrice, true, false
		sell(st)
		while not st.paid do
			mine(st, pit, BOTTOM)
			if st.t > ROUND_LIMIT then return st.t / 60, pit, true end
		end
		st.t += Config.TeleportCooldown
		pit = nextPit
		-- En el Pozo 1 no se puede prestigiar: sigue bajando. Desde el Pozo 2, prestigia al abrir uno nuevo
		-- salvo que el siguiente portal no pida prestigios (Pozos 2 y 3): entonces sigue.
		local after = Config.Pits[pit + 1]
		local keepGoing = pit < Config.Prestige.MinPit
			or (Formulas.pitAvailable(pit + 1) and (after.minPrestiges or 0) <= prestiges)
		if not keepGoing then
			return st.t / 60, pit, false
		end
	end
end

-- Un jugador nuevo hasta abrir el Pozo 10.
function M.career(bpl)
	local perks = { Fuerza = 0, Tasador = 0, Capital = 0, Mochila = 0, Reliquias = 0, Auto = 0 }
	local startPit, bestPit, prestiges, crystals = 1, 1, 0, 0
	local minutes = 0
	local rows = {}
	local reachedAt, roundsSinceReach = {}, {}
	local unlockRounds, perksAt = {}, {}
	while bestPit < LAST and #rows < 200 do
		local m, opened, capped = M.round(bpl, perks, startPit, prestiges)
		minutes += m
		local gained = Formulas.crystalsFor(opened)
		crystals += gained
		prestiges += 1
		if opened > bestPit then
			for p = bestPit + 1, opened do
				reachedAt[p] = minutes
				roundsSinceReach[p] = 0
			end
			bestPit = opened
		end
		for p, n in roundsSinceReach do
			roundsSinceReach[p] = n + 1
		end
		table.insert(rows, { start = startPit, opened = opened, min = m, capped = capped })
		-- Compras: primero el desbloqueo siguiente, luego mejoras permanentes.
		while startPit < bestPit do
			local cost = Formulas.unlockCost(startPit + 1)
			if not cost or crystals < cost then break end
			crystals -= cost
			startPit += 1
			unlockRounds[startPit] = roundsSinceReach[startPit]
			perksAt[startPit] = table.clone(perks)
			roundsSinceReach[startPit] = nil
		end
		-- Si hay un desbloqueo pendiente (ya llegó a un pozo más hondo), guarda los Cristales para él.
		while startPit >= bestPit do
			local best, cost = nil, math.huge
			for _, id in PERKS do
				local def = Config.Prestige.Perks[id]
				local c = Formulas.perkCost(id, perks[id])
				if perks[id] < def.max and c < cost then best, cost = id, c end
			end
			if not best or cost > crystals then break end
			crystals -= cost
			perks[best] += 1
		end
	end
	return { hours = minutes / 60, rows = rows, reachedAt = reachedAt, unlockRounds = unlockRounds, perksAt = perksAt, prestiges = prestiges, perks = perks }
end

-- Cambia valores de la copia de Config para probar: M.set("startMoney", { [3] = 1e7, ... }).
function M.set(field, values)
	for p, v in values do
		Config.Pits[p][field] = v
	end
end

function M.report()
	local out = {}
	local function line(s) table.insert(out, s) end
	for _, bpl in M.VARIANTS do
		local c = M.career(bpl)
		local ref = bpl == M.REFERENCE
		local flag = if not ref then "  (solo referencia)" elseif c.hours < 4.5 or c.hours > 5.5 then "  FALLA (meta 4.5–5.5 h)" else ""
		line(string.format("== %d bloques/capa: Pozo 10 en %.1f h, %d prestigios, mejoras F%d T%d C%d M%d R%d A%d%s", bpl, c.hours,
			c.prestiges, c.perks.Fuerza, c.perks.Tasador, c.perks.Capital, c.perks.Mochila, c.perks.Reliquias, c.perks.Auto, flag))
		local byStart = {}
		for _, r in c.rows do
			local b = byStart[r.start] or { n = 0, lo = math.huge, hi = 0 }
			b.n += 1
			b.lo, b.hi = math.min(b.lo, r.min), math.max(b.hi, r.min)
			if r.capped then b.capped = true end
			byStart[r.start] = b
		end
		for p = 1, LAST do
			local b = byStart[p]
			local rec = M.startMoney(p, bpl, c.perksAt[p])
			local trip = M.firstTrip(p, Config.Pits[p].startMoney or 0, bpl, c.perksAt[p])
			local flags = {}
			local function flag(cond, text)
				if ref and cond then table.insert(flags, text) end
			end
			flag(b and p >= 2 and (b.hi > 23 or b.capped), "FALLA ronda > 23")
			flag(b and p >= 2 and (b.lo < 12 or b.hi > 18), "fuera de 12–18")
			flag((c.unlockRounds[p] or 0) > 3, "FALLA desbloqueo > 3 rondas")
			flag(p >= 2 and trip > FIRST_TRIP_LIMIT, "FALLA primer viaje > 3 min")
			line(string.format("Pozo %2d | rondas desde aquí %2d: %5.1f–%5.1f min | llega %5.1f h | desbloqueo tras %s rondas | Cristales %d | startMoney %.3g (recomendado %.3g, viaje %.0f s) %s",
				p, b and b.n or 0, b and b.lo or 0, b and b.hi or 0, (c.reachedAt[p] or 0) / 60,
				tostring(c.unlockRounds[p] or "-"), Formulas.crystalsFor(p), Config.Pits[p].startMoney or 0, rec or -1,
				trip, table.concat(flags, ", ")))
		end
	end
	return table.concat(out, "\n")
end

return M
