--!strict
-- Guardado de lo permanente (Cristales, mejoras de cristal y prestigios) en un almacén tipo DataStore.
-- El almacén siempre se recibe por parámetro: este módulo no toca DataStoreService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Goals = require(Shared.QuickGoals)
local Mole = require(Shared.MoleProgress)
local RelicConfig = require(Shared.RelicConfig)
local Relics = require(Shared.Relics)
local Museum = require(Shared.Museum)
local Cosmetics = require(Shared.Cosmetics)
local PlayerState = require(script.Parent.PlayerState)

export type Store = {
	GetAsync: (self: any, key: string) -> any,
	UpdateAsync: (self: any, key: string, fn: (any) -> any) -> any,
}

export type PermData = {
	version: number,
	crystals: number,
	perks: { [string]: number },
	prestiges: number,
	startPit: number,
	bestPit: number,
	equippedHat: string,
	equippedBack: string,
	equippedPet: string,
	moleProgress: number,
	relics: { [string]: boolean },
	fragments: { [string]: number },
	titles: { [string]: boolean },
	equippedTitle: string,
	museum: { [string]: { [string]: number } },
	maxDepth: number,
	blocksMined: number,
	quests: Goals.Progress,
	musicMuted: boolean,
	feedbackAsked: boolean,
	achievements: { [string]: number },
	dailyLast: number,
	dailyStreak: number,
	parkour: { [string]: number }, -- pozo ("2") → mejor tiempo del parkour en ms; solo los vencidos
	boss: { [string]: number }, -- lo mismo contra el jefe del pozo
	round: RoundData?, -- nil: partida sin ronda guardada (se empieza una nueva)
}

-- La ronda en curso. Las claves de pozo van como texto ("3"): el DataStore no acepta tablas con huecos.
export type RoundData = {
	money: number,
	roundEarned: number,
	levels: { [string]: number },
	tier: number,
	unlockedPit: number,
	deepest: { [string]: number },
	chests: { [string]: boolean },
	hasLamp: boolean,
	lampOn: boolean,
	bag: { [string]: number },
	memory: { [string]: { lo: number, blocks: { [string]: number } } },
	boosts: { [string]: { string } },
}

local HttpService = game:GetService("HttpService")
local Backpack = require(Shared.Backpack)
local Boosts = require(Shared.Boosts)
local DailyReward = require(Shared.DailyReward)
local AchievementConfig = require(Shared.AchievementConfig)

local SaveService = {}

function SaveService.key(userId: number): string
	return "u_" .. userId
end

-- Entero >= 0; cualquier otra cosa pasa a 0 y los decimales se redondean hacia abajo.
local function count(value: any): number
	if typeof(value) ~= "number" or value ~= value or value < 0 then
		return 0
	end
	if value == math.huge then
		return 0
	end
	return math.floor(value)
end

-- Último pozo jugable (el Pozo 11 "???" no cuenta).
local LAST_PIT = 1
while Formulas.pitAvailable(LAST_PIT + 1) do
	LAST_PIT += 1
end

-- Pozo guardado: entero entre 1 y `max`; cualquier otra cosa pasa a 1.
local function pit(value: any, max: number): number
	if typeof(value) ~= "number" or value ~= value or value < 1 then
		return 1
	end
	return math.min(math.floor(value), max)
end

-- Número finito >= 0, sin redondear (el dinero pasa de 2^63); cualquier otra cosa pasa a 0.
local function amount(value: any): number
	if typeof(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return 0
	end
	return value
end

-- Número de pozo jugable a partir de una clave guardada ("3" o 3), o nil.
local function pitKey(key: any): number?
	local n = tonumber(key)
	if n and n == math.floor(n) and n >= 1 and n <= LAST_PIT then
		return n
	end
	return nil
end

local function tableOr(value: any): { [any]: any }
	return if typeof(value) == "table" then value else {}
end

-- Emblemas: solo los que existen y con valor 1 (ganado) o 2 (entregado a Roblox).
local function achievements(value: any): { [string]: number }
	local known: { [string]: number } = {}
	for id, mark in tableOr(value) do
		if typeof(id) == "string" and AchievementConfig.byId[id] and (mark == 1 or mark == 2) then
			known[id] = mark
		end
	end
	return known
end

-- Mejores tiempos del parkour o de los jefes: solo pozos jugables y enteros > 0 (ms, redondeados hacia abajo).
local function bestTimes(value: any): { [string]: number }
	local times: { [string]: number } = {}
	for key, ms in tableOr(value) do
		local p = pitKey(key)
		local n = count(ms)
		if p and n > 0 then
			times[tostring(p)] = n
		end
	end
	return times
end

-- Puntos de fragmentos por pozo: enteros y nunca más de lo que cuestan las reliquias que faltan.
local function fragments(value: any, relics: { [string]: boolean }): { [string]: number }
	local points: { [string]: number } = {}
	for key, n in tableOr(value) do
		local p = pitKey(key)
		local kept = if p then Relics.clampPoints(relics, p, count(n)) else 0
		if kept > 0 then
			points[tostring(p)] = kept
		end
	end
	return points
end

-- Minerales que existen en algún pozo.
local ORE_IDS: { [string]: boolean } = {}
for _, def in Config.Pits do
	for _, ore in def.ores do
		ORE_IDS[ore.id] = true
	end
end

function SaveService.cleanRound(raw: any, startPit: number, bestPit: number): RoundData?
	if typeof(raw) ~= "table" then
		return nil
	end
	local levels: { [string]: number } = {}
	local rawLevels = tableOr(raw.levels)
	for stat, def in Config.Upgrades do
		local level = count(rawLevels[stat])
		levels[stat] = if def.max then math.min(level, def.max) else level
	end
	local deepest: { [string]: number } = {}
	for key, layer in tableOr(raw.deepest) do
		local p = pitKey(key)
		if p then
			deepest[tostring(p)] = math.min(count(layer), Config.Pit.Layers)
		end
	end
	local chests: { [string]: boolean } = {}
	for key, claimed in tableOr(raw.chests) do
		local p = pitKey(key)
		if p and claimed == true then
			chests[tostring(p)] = true
		end
	end
	local bag: { [string]: number } = {}
	for id, n in tableOr(raw.bag) do
		if typeof(id) == "string" and ORE_IDS[id] and count(n) > 0 then
			bag[id] = count(n)
		end
	end
	local memory: { [string]: { lo: number, blocks: { [string]: number } } } = {}
	for key, entry in tableOr(raw.memory) do
		local p = pitKey(key)
		if p and typeof(entry) == "table" then
			local blocks: { [string]: number } = {}
			for blockKey, hp in tableOr(entry.blocks) do
				if typeof(blockKey) == "string" and string.match(blockKey, "^%d+:%-?%d+:%-?%d+$") then
					blocks[blockKey] = amount(hp)
				end
			end
			memory[tostring(p)] = { lo = math.max(1, count(entry.lo)), blocks = blocks }
		end
	end
	-- Ayudas: solo pozos que las tienen, ids conocidos y dos como mucho.
	local boosts: { [string]: { string } } = {}
	for key, list in tableOr(raw.boosts) do
		local p = pitKey(key)
		if p and p >= Config.Boosts.FromPit and typeof(list) == "table" then
			local chosen: { string } = {}
			for _, id in ipairs(list) do
				if typeof(id) == "string" and Boosts.byId[id] and #chosen < #Config.Boosts.Layers then
					table.insert(chosen, id)
				end
			end
			if #chosen > 0 then
				boosts[tostring(p)] = chosen
			end
		end
	end
	return {
		money = amount(raw.money),
		roundEarned = amount(raw.roundEarned),
		levels = levels,
		tier = math.clamp(count(raw.tier), Config.Pits[startPit].minTier, #Config.Tiers),
		unlockedPit = math.max(pit(raw.unlockedPit, bestPit), startPit),
		deepest = deepest,
		chests = chests,
		hasLamp = raw.hasLamp == true,
		lampOn = raw.lampOn ~= false,
		bag = bag,
		memory = memory,
		boosts = boosts,
	}
end

-- La ronda del estado, con claves de texto (sin limpiar: la limpia clean).
local function roundOf(state: PlayerState.State): { [string]: any }
	local deepest, chests, memory, boosts = {}, {}, {}, {}
	for p, chosen in state.boosts do
		boosts[tostring(p)] = chosen
	end
	for p, layer in state.deepest do
		deepest[tostring(p)] = layer
	end
	for p, claimed in state.chestsClaimed do
		chests[tostring(p)] = claimed
	end
	for p, mem in state.memory do
		memory[tostring(p)] = { lo = mem.lo, blocks = mem.blocks }
	end
	return {
		money = state.money,
		roundEarned = state.roundEarned,
		levels = state.levels,
		tier = state.tier,
		unlockedPit = state.unlockedPit,
		deepest = deepest,
		chests = chests,
		hasLamp = state.hasLamp,
		lampOn = state.lampOn,
		bag = state.backpack.counts,
		memory = memory,
		boosts = boosts,
	}
end

-- Copia una ronda limpia al estado (claves de pozo de vuelta a número).
local function applyRound(state: PlayerState.State, round: RoundData)
	state.money = round.money
	state.roundEarned = round.roundEarned
	for stat, level in round.levels do
		state.levels[stat] = level
	end
	state.tier = round.tier
	state.unlockedPit = round.unlockedPit
	state.deepest = {}
	for key, layer in round.deepest do
		state.deepest[tonumber(key) :: number] = layer
	end
	state.chestsClaimed = {}
	for key in round.chests do
		state.chestsClaimed[tonumber(key) :: number] = true
	end
	state.hasLamp = round.hasLamp
	state.lampOn = round.lampOn
	local bp = Backpack.new(PlayerState.capacity(state))
	for id, n in round.bag do
		bp.counts[id] = n
		bp.used += n
	end
	state.backpack = bp
	state.memory = {}
	for key, mem in round.memory do
		state.memory[tonumber(key) :: number] = { lo = mem.lo, blocks = mem.blocks }
	end
	state.boosts = {}
	for key, chosen in round.boosts do
		state.boosts[tonumber(key) :: number] = table.clone(chosen)
	end
	state.boostOffer = {}
	state.boostLater = {}
end

function SaveService.clean(raw: any): PermData
	local source: { [any]: any } = if typeof(raw) == "table" then raw else {}
	local rawPerks: { [any]: any } = if typeof(source.perks) == "table" then source.perks else {}
	local perks: { [string]: number } = {}
	for id, def in Config.Prestige.Perks do
		perks[id] = math.min(count(rawPerks[id]), def.max)
	end
	-- Solo reliquias que existen y con valor true; los títulos salen de ellas, nunca de lo guardado.
	local rawRelics: { [any]: any } = if typeof(source.relics) == "table" then source.relics else {}
	local relics: { [string]: boolean } = {}
	for id, has in rawRelics do
		if has == true and typeof(id) == "string" and RelicConfig.byId[id] then
			relics[id] = true
		end
	end
	local titles = Relics.titlesFrom(relics)
	local equipped = source.equippedTitle
	local bestPit = pit(source.bestPit, LAST_PIT)
	local startPit = pit(source.startPit, bestPit)
	return {
		version = Config.Save.Version,
		crystals = count(source.crystals),
		perks = perks,
		prestiges = count(source.prestiges),
		startPit = startPit,
		bestPit = bestPit,
		-- Lo puesto del stand: solo un id de esa ranura. No se comprueba si lo tiene (un pase puede no estar
		-- confirmado todavía): eso lo decide CosmeticService.worn al ponerlo.
		equippedHat = if source.equippedHat ~= "" and Cosmetics.validEquip("Hat", source.equippedHat)
			then source.equippedHat
			else "",
		equippedBack = if source.equippedBack ~= "" and Cosmetics.validEquip("Back", source.equippedBack)
			then source.equippedBack
			else "",
		moleProgress = Mole.read(source),
		equippedPet = if source.equippedPet ~= "" and Cosmetics.validEquip("Pet", source.equippedPet)
			then source.equippedPet
			else "",
		relics = relics,
		fragments = fragments(source.fragments, relics),
		titles = titles,
		equippedTitle = if typeof(equipped) == "string" and titles[equipped] then equipped else "",
		museum = Museum.sanitize(source.museum),
		maxDepth = math.min(count(source.maxDepth), Formulas.depthScore(LAST_PIT, Config.Pit.Layers)),
		blocksMined = count(source.blocksMined),
		quests = Goals.clean(source.quests),
		musicMuted = source.musicMuted == true,
		feedbackAsked = source.feedbackAsked == true,
		achievements = achievements(source.achievements),
		dailyLast = count(source.dailyLast),
		dailyStreak = math.min(count(source.dailyStreak), #DailyReward.Rewards),
		parkour = bestTimes(source.parkour),
		boss = bestTimes(source.boss),
		round = SaveService.cleanRound(source.round, startPit, bestPit),
	}
end

function SaveService.snapshot(state: PlayerState.State): PermData
	return SaveService.clean({
		crystals = state.crystals,
		perks = state.perks,
		prestiges = state.prestiges,
		startPit = state.startPit,
		bestPit = state.bestPit,
		equippedHat = state.equippedHat,
		equippedBack = state.equippedBack,
		equippedPet = state.equippedPet,
		moleProgress = state.moleProgress,
		relics = state.relics,
		fragments = state.fragments, -- clean lo pasa a claves de texto
		equippedTitle = state.equippedTitle,
		museum = state.museum,
		maxDepth = state.maxDepth,
		blocksMined = state.blocksMined,
		quests = table.clone(state.quests),
		musicMuted = state.musicMuted,
		feedbackAsked = state.feedbackAsked,
		achievements = state.achievements,
		dailyLast = state.dailyLast,
		dailyStreak = state.dailyStreak,
		parkour = state.parkour, -- clean lo pasa a claves de texto
		boss = state.boss,
		round = roundOf(state),
	})
end

-- Reintenta fn hasta Retries veces, esperando RetryBaseSeconds × 2^(n−1) entre intentos.
local function attempt(fn: () -> (), wait: ((number) -> ())?): boolean
	local pause = wait or task.wait
	for n = 1, Config.Save.Retries do
		if pcall(fn) then
			return true
		end
		if n < Config.Save.Retries then
			pause(Config.Save.RetryBaseSeconds * 2 ^ (n - 1))
		end
	end
	return false
end

-- Bloqueo de sesión: el perfil lleva lock = { id, at } del servidor que lo usa. id identifica a este
-- servidor; now da la hora en segundos. Las pruebas pueden reemplazar now.
SaveService.session = {
	id = HttpService:GenerateGUID(false),
	now = function(): number
		return os.time()
	end,
}

local function lockOf(raw: any): { id: string, at: number }?
	if typeof(raw) == "table" and typeof(raw.lock) == "table" and typeof(raw.lock.id) == "string" and typeof(raw.lock.at) == "number" then
		return raw.lock
	end
	return nil
end

-- Otro servidor tiene el perfil y su marca sigue viva.
local function heldByOther(raw: any, now: number): boolean
	local lock = lockOf(raw)
	return lock ~= nil and lock.id ~= SaveService.session.id and now - lock.at < Config.Save.LockStaleSeconds
end

-- Lee el perfil y lo marca como de este servidor, en una sola escritura. Si otro servidor lo tiene
-- (por ejemplo, el que el jugador acaba de dejar y aún guarda), espera a que lo suelte; pasado
-- LockWaitSeconds lo toma igual: desde ahí el otro ya no puede escribir.
function SaveService.loadInto(store: Store, state: PlayerState.State, wait: ((seconds: number) -> ())?): boolean
	local pause = wait or task.wait
	local key = SaveService.key(state.userId)
	local polls = math.ceil(Config.Save.LockWaitSeconds / Config.Save.LockPollSeconds)
	local raw: any = nil
	local ok = false
	for n = 0, polls do
		local blocked = false
		ok = attempt(function()
			blocked = false
			store:UpdateAsync(key, function(old: any): any
				raw = old
				local now = SaveService.session.now()
				if n < polls and heldByOther(old, now) then
					blocked = true
					return nil -- nil cancela: se vuelve a mirar después
				end
				local profile = if typeof(old) == "table" then old else {}
				if old == nil then
					profile.moleProgress = 0
					raw = profile
				end
				profile.lock = { id = SaveService.session.id, at = now }
				return profile
			end)
		end, wait)
		if not ok or not blocked then
			break
		end
		pause(Config.Save.LockPollSeconds)
	end
	if not ok then
		state.loadFailed = true
		state.saveEnabled = false
		return false
	end
	state.lockHeld = true
	local data = SaveService.clean(raw)
	state.crystals = data.crystals
	state.perks = data.perks
	state.prestiges = data.prestiges
	state.relics = data.relics
	state.fragments = {}
	for key, points in data.fragments do
		state.fragments[tonumber(key) :: number] = points
	end
	state.titles = data.titles
	state.equippedTitle = data.equippedTitle
	state.museum = data.museum
	state.startPit = data.startPit
	state.bestPit = data.bestPit
	state.equippedHat = data.equippedHat
	state.equippedBack = data.equippedBack
	state.equippedPet = data.equippedPet
	state.moleProgress = data.moleProgress
	if data.round then
		applyRound(state, data.round) -- se sigue la ronda guardada: sin dinero de arranque otra vez
	else
		state.money += Formulas.perkEffect("Capital", data.perks.Capital or 0)
		PlayerState.applyStart(state)
	end
	PlayerState.refreshCapacity(state) -- la Mochila de cristal recién cargada
	state.blocksMined = data.blocksMined
	state.quests = Goals.clean(data.quests)
	state.musicMuted = data.musicMuted
	state.feedbackAsked = data.feedbackAsked
	state.achievements = data.achievements
	state.dailyLast = data.dailyLast
	state.dailyStreak = data.dailyStreak
	state.parkour = {}
	for key, ms in data.parkour do
		state.parkour[tonumber(key) :: number] = ms
	end
	state.boss = {}
	for key, ms in data.boss do
		state.boss[tonumber(key) :: number] = ms
	end
	-- Perfiles de antes del leaderboard: llegar al Pozo N es haber terminado el N−1, más lo bajado en él en esta ronda.
	state.maxDepth = math.max(data.maxDepth, Formulas.depthScore(state.bestPit, PlayerState.deepestIn(state, state.bestPit)))
	state.saveEnabled = true
	state.permDirty = false
	state.lastSaved = HttpService:JSONEncode(SaveService.snapshot(state))
	return true
end

-- Hay algo sin guardar: un cambio permanente marcado, o la foto actual distinta de la última guardada o cargada
-- (así cualquier cambio de la ronda cuenta sin marcarlo en cada servicio). Un orden distinto de claves en el
-- JSON solo provoca un guardado de más.
function SaveService.pending(state: PlayerState.State): boolean
	return state.permDirty or HttpService:JSONEncode(SaveService.snapshot(state)) ~= state.lastSaved
end

-- Este servidor sigue siendo el dueño del perfil guardado.
local function ownedHere(raw: any): boolean
	local lock = lockOf(raw)
	return lock ~= nil and lock.id == SaveService.session.id
end

-- Otro servidor tomó el perfil: desde aquí no se vuelve a escribir.
local function loseSession(state: PlayerState.State)
	state.sessionLost = true
	state.saveEnabled = false
	state.lockHeld = false
end

-- Un solo guardado a la vez por jugador. Si llega otro mientras uno corre, no lanza un UpdateAsync en
-- paralelo: lo marca con saveAgain y devuelve true; el guardado en curso vuelve a guardar al terminar
-- si quedaron cambios (o si se pidió soltar la marca). Así quien espera (BindToClose) solo tiene que
-- esperar al guardado en curso. Solo escribe si la marca guardada es de este servidor; con release
-- la suelta (el jugador se va).
function SaveService.save(store: Store, state: PlayerState.State, wait: ((seconds: number) -> ())?, release: boolean?): boolean
	if not state.saveEnabled or state.testMode or not state.lockHeld then
		return false -- en modo prueba nada llega al DataStore; al apagarlo se restaura lo de antes
	end
	if release then
		state.releaseLock = true
	end
	if state.saving then
		state.saveAgain = true
		return true
	end
	state.saving = true
	local key = SaveService.key(state.userId)
	local ok = false
	repeat
		state.saveAgain = false
		local lost = false
		ok = attempt(function()
			-- El modo prueba pudo prenderse mientras este guardado esperaba: entonces ya no se escribe nada.
			if state.testMode then
				return
			end
			-- Se limpia antes de cada intento: un cambio que llegue mientras el guardado espera vuelve a marcarla.
			state.permDirty = false
			local written: string? = nil
			local released = false
			store:UpdateAsync(key, function(old: any): any
				if state.testMode then
					return nil -- nil cancela la escritura
				end
				if not ownedHere(old) then
					lost = true
					return nil
				end
				-- La foto se toma al escribir, en cada intento: un reintento tardío nunca escribe datos viejos.
				local snap = SaveService.snapshot(state)
				written = HttpService:JSONEncode(snap)
				released = state.releaseLock
				local profile = snap :: any
				profile.lock = if released then nil else { id = SaveService.session.id, at = SaveService.session.now() }
				return profile
			end)
			if written then
				state.lastSaved = written
				if released then
					state.lockHeld = false
				end
			end
		end, wait)
		if lost then
			loseSession(state)
			ok = false
		elseif not ok then
			state.permDirty = true
		end
	until state.testMode
		or not state.lockHeld
		or not (state.saveAgain and (SaveService.pending(state) or state.releaseLock))
	state.saveAgain = false
	state.saving = false
	return ok
end

-- Renueva la hora de la marca sin tocar los datos (el autoguardado sin cambios), o la suelta con
-- release (al salir en modo prueba: los datos de prueba nunca se escriben).
function SaveService.touch(store: Store, state: PlayerState.State, release: boolean?, wait: ((seconds: number) -> ())?): boolean
	if not state.lockHeld then
		return false
	end
	local lost = false
	local ok = attempt(function()
		lost = false
		store:UpdateAsync(SaveService.key(state.userId), function(old: any): any
			if not ownedHere(old) then
				lost = true
				return nil
			end
			old.lock = if release then nil else { id = SaveService.session.id, at = SaveService.session.now() }
			return old
		end)
	end, wait)
	if lost then
		loseSession(state)
		return false
	end
	if ok and release then
		state.lockHeld = false
	end
	return ok
end

return SaveService
