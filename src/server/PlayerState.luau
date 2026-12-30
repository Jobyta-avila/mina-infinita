--!strict
-- Estado de cada jugador en el servidor. La lógica trabaja sobre State; publish() lo copia a atributos del Player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Backpack = require(Shared.Backpack)
local Config = require(Shared.Config)
local Cosmetics = require(Shared.Cosmetics)
local Formulas = require(Shared.Formulas)
local Fever = require(Shared.Fever)
local Goals = require(Shared.QuickGoals)
local Mole = require(Shared.MoleProgress)
local Relics = require(Shared.Relics)
local PitMemory = require(script.Parent.PitMemory)

export type State = {
	userId: number,
	money: number,
	levels: { [string]: number },
	backpack: Backpack.Backpack,
	pit: number?, -- pozo en el que está (nil = en el spawn)
	unlockedPit: number,
	tier: number,
	deepest: { [number]: number }, -- capa más honda por pozo
	chestsClaimed: { [number]: boolean }, -- pozo → cofre reclamado en esta ronda
	hasLamp: boolean, -- compró la lámpara de minero en esta ronda
	lampOn: boolean, -- la lámpara está en la mano (true) o guardada con su casilla (false)
	slot: number?,
	lastHit: number,
	fever: Fever.Chain?,
	rainbowUntil: number?,
	lastTravel: number,
	travelling: boolean, -- hay un viaje en curso (evita que dos se pisen)
	memory: { [number]: PitMemory.Memory }, -- bloques rotos/dañados por pozo
	boosts: { [number]: { string } }, -- pozo → ayudas elegidas en esta ronda (0 a 2 ids de Boosts.List)
	boostOffer: { [number]: number }, -- de la sesión: pozo → número de la elección pendiente (1 o 2)
	boostLater: { [number]: number }, -- de la sesión: pozo → última elección cerrada con "Después"
	boostPauseUntil: number?, -- hasta esta hora los golpes no reanudan el combo (la ventana acaba de salir)
	crystals: number, -- permanente
	perks: { [string]: number }, -- permanente: nivel de cada mejora de cristal
	prestiges: number, -- permanente
	startPit: number, -- permanente: desbloqueo "Empieza en el Pozo N" más alto comprado (1 = ninguno)
	bestPit: number, -- permanente: pozo más hondo abierto jugando
	equippedHat: string, -- permanente: casco del stand de skins ("" = ninguno)
	equippedBack: string, -- permanente: mochila del stand de skins ("" = ninguna)
	equippedPet: string, -- permanente: mascota del stand de skins ("" = ninguna); la dibuja cada cliente
	passes: { [string]: boolean }, -- de la sesión: piezas (y pases de PassConfig) con su pase de juego confirmado
	passesChecked: boolean, -- de la sesión: Roblox ya respondió por los pases de PassConfig
	lastExpress: number, -- de la sesión: última venta desde el pozo (ExpressService)
	relics: { [string]: boolean }, -- permanente: reliquias halladas
	fragments: { [number]: number }, -- permanente: pozo → puntos de fragmentos (Relics.fragments los pasa a enteros)
	titles: { [string]: boolean }, -- permanente: títulos ganados (se recalculan de las reliquias al cargar)
	equippedTitle: string, -- permanente: "" si no lleva título
	museum: { [string]: { [string]: number } }, -- permanente: minerales depositados por monumento
	parkour: { [number]: number }, -- permanente: pozo → mejor tiempo del parkour en ms (si no está, no lo venció)
	boss: { [number]: number }, -- permanente: pozo → mejor tiempo contra su jefe en ms (si no está, no lo venció)
	maxDepth: number, -- permanente: récord de Formulas.depthScore (leaderboard)
	blocksMined: number, -- permanente: bloques destruidos en toda la historia (leaderboard)
	quests: Goals.Progress,
	moleProgress: number,
	musicMuted: boolean, -- permanente: el jugador apagó música y ambiente
	feedbackAsked: boolean, -- permanente: ya vio la tarjeta que pide su opinión
	achievements: { [string]: number }, -- permanente: emblemas (1 = ganado, 2 = entregado a Roblox)
	dailyLast: number, -- permanente: día (desde 1970, UTC) del último reclamo de la recompensa diaria; 0 = nunca
	dailyStreak: number, -- permanente: día de la racha reclamado ese día (0 a 7)
	roundEarned: number, -- dinero cobrado en esta ronda (se reinicia al prestigiar)
	permDirty: boolean, -- hay cambios permanentes sin guardar
	saveEnabled: boolean, -- true solo si la carga salió bien
	loadFailed: boolean,
	saving: boolean, -- hay un guardado en curso (no se lanzan dos a la vez)
	saveAgain: boolean, -- llegó otro pedido de guardado mientras corría uno
	lockHeld: boolean, -- este servidor tiene la marca de sesión del perfil
	releaseLock: boolean, -- al guardar, soltar la marca (el jugador se va)
	sessionLost: boolean, -- otro servidor tomó el perfil: aquí ya no se guarda
	testMode: boolean, -- modo prueba del menú de admin (solo Studio): no se guarda nada
	testSnapshot: any?, -- copia del estado tomada al prender el modo prueba
	lastSaved: string?, -- JSON de lo último guardado o cargado (para saber si hay cambios)
}

local PlayerState = {}

local states: { [Player]: State } = {}

function PlayerState.new(userId: number): State
	local levels = {}
	for stat in Config.Upgrades do
		levels[stat] = 0
	end
	local perks = {}
	for id in Config.Prestige.Perks do
		perks[id] = 0
	end
	return {
		userId = userId,
		money = 0,
		levels = levels,
		backpack = Backpack.new(Formulas.statValue("Capacity", 0)),
		pit = nil,
		unlockedPit = 1,
		tier = 1,
		deepest = {},
		chestsClaimed = {},
		hasLamp = false,
		lampOn = true,
		slot = nil,
		lastHit = 0,
		lastTravel = -math.huge,
		travelling = false,
		memory = {},
		boosts = {},
		boostOffer = {},
		boostLater = {},
		crystals = 0,
		perks = perks,
		prestiges = 0,
		startPit = 1,
		bestPit = 1,
		equippedHat = "",
		equippedBack = "",
		equippedPet = "",
		passes = {},
		passesChecked = false,
		lastExpress = -math.huge,
		relics = {},
		fragments = {},
		titles = {},
		equippedTitle = "",
		museum = {},
		parkour = {},
		boss = {},
		maxDepth = 0,
		blocksMined = 0,
		quests = Goals.clean(nil),
		moleProgress = Mole.Done,
		musicMuted = false,
		feedbackAsked = false,
		achievements = {},
		dailyLast = 0,
		dailyStreak = 0,
		roundEarned = 0,
		permDirty = false,
		saveEnabled = false,
		loadFailed = false,
		saving = false,
		saveAgain = false,
		lockHeld = false,
		releaseLock = false,
		sessionLost = false,
		testMode = false,
		testSnapshot = nil,
		lastSaved = nil,
	}
end

function PlayerState.stat(state: State, name: string): number
	return Formulas.statValue(name, state.levels[name] or 0)
end

-- Capa más honda a la que llegó en un pozo (0 si nunca picó ahí).
function PlayerState.deepestIn(state: State, pit: number): number
	return state.deepest[pit] or 0
end

-- ¿Ya superó el fondo de ese pozo? Con jefe vale haberlo vencido o el parkour que había antes (nadie pierde su acceso).
function PlayerState.passed(state: State, pit: number): boolean
	return state.boss[pit] ~= nil or state.parkour[pit] ~= nil
end

-- Poder efectivo: el de las mejoras por el multiplicador del pico, por Fuerza de cristal y por el ritmo del juego.
function PlayerState.power(state: State): number
	return PlayerState.stat(state, "Power") * Formulas.tierPowerMult(state.tier) * Formulas.perkEffect("Fuerza", state.perks.Fuerza or 0)
		* Config.MiningSpeed
end

-- Multiplicador de venta: mejoras de Valor por Ojo de tasador.
function PlayerState.valueMult(state: State): number
	return PlayerState.stat(state, "Value") * Formulas.perkEffect("Tasador", state.perks.Tasador or 0)
end

-- Espacio de la mochila: el de las mejoras de la tienda por la Mochila de cristal, redondeado hacia abajo.
function PlayerState.capacity(state: State): number
	return math.floor(PlayerState.stat(state, "Capacity") * Formulas.perkEffect("Mochila", state.perks.Mochila or 0) + 1e-9)
end

-- Ajusta la capacidad de la mochila a su nivel actual, sin tocar lo que lleva.
function PlayerState.refreshCapacity(state: State)
	state.backpack.capacity = PlayerState.capacity(state)
end

-- Deja la ronda lista en el pozo de inicio: lo abre, da el pico que pide y suma su dinero de arranque.
-- El Capital no se suma aquí: lo suma quien llama (carga o prestigio).
function PlayerState.applyStart(state: State)
	local def = Config.Pits[state.startPit]
	state.unlockedPit = math.max(state.unlockedPit, state.startPit)
	state.tier = math.max(state.tier, def.minTier)
	state.money += def.startMoney or 0
end

function PlayerState.register(player: Player, state: State)
	states[player] = state
end

function PlayerState.remove(player: Player)
	states[player] = nil
end

function PlayerState.get(player: Player): State?
	return states[player]
end

-- Fragmentos enteros por pozo, para el Álbum: "1:14,3:2" (los pozos sin ninguno no salen).
function PlayerState.publishFragments(player: Player, state: State)
	local parts = {}
	for pit = 1, #Config.Pits do
		local n = Relics.fragments(state.fragments[pit])
		if n > 0 then
			table.insert(parts, pit .. ":" .. n)
		end
	end
	player:SetAttribute("Fragments", table.concat(parts, ","))
end

-- Copia el estado a atributos del Player para que el cliente lo muestre.
function PlayerState.publish(player: Player, state: State)
	PlayerState.publishFragments(player, state)
	local now = os.clock()
	local chain = state.fever
	local boost = state.rainbowUntil
	if not state.pit or (boost and now >= boost) then state.rainbowUntil = nil end
	player:SetAttribute("RainbowEnds", if state.rainbowUntil then workspace:GetServerTimeNow()+state.rainbowUntil-now else 0)
	if chain and not (chain.paused and not state.pit) then
		chain = Fever.active(chain, state.pit, now)
		state.fever = chain
	end
	player:SetAttribute("ComboCount", if chain then chain.count else 0)
	player:SetAttribute("ComboPaused", if chain then chain.paused else nil)
	player:SetAttribute("ComboEnds", if chain and not chain.paused then workspace:GetServerTimeNow() + chain.deadline - now else 0)
	local here = state.pit
	player:SetAttribute("Boosts", table.concat(here and state.boosts[here] or {}, ","))
	player:SetAttribute("BoostOffer", here and state.boostOffer[here] or 0)
	player:SetAttribute("Money", state.money)
	player:SetAttribute("BackpackUsed", state.backpack.used)
	player:SetAttribute("BackpackCapacity", state.backpack.capacity)
	player:SetAttribute("Bag", game:GetService("HttpService"):JSONEncode(state.backpack.counts)) -- para el Taller del Museo
	player:SetAttribute("Pit", state.pit or 0)
	player:SetAttribute("InPit", state.pit ~= nil)
	player:SetAttribute("UnlockedPit", state.unlockedPit)
	player:SetAttribute("Tier", state.tier)
	player:SetAttribute("HasLamp", state.hasLamp)
	player:SetAttribute("LampOn", state.lampOn)
	for index in Config.Pits do
		player:SetAttribute("Deepest_" .. index, PlayerState.deepestIn(state, index))
	end
	for stat, level in state.levels do
		player:SetAttribute("Level_" .. stat, level)
		local value = if stat == "Power" then PlayerState.power(state) elseif stat == "Value" then PlayerState.valueMult(state) else PlayerState.stat(state, stat)
		player:SetAttribute("Stat_" .. stat, value)
	end
	player:SetAttribute("Crystals", state.crystals)
	player:SetAttribute("Prestiges", state.prestiges)
	player:SetAttribute("RoundEarned", state.roundEarned)
	player:SetAttribute("CrystalsOnPrestige", Formulas.crystalsFor(state.unlockedPit))
	player:SetAttribute("CanPrestige", Formulas.canPrestige(state.unlockedPit, state.startPit, PlayerState.deepestIn(state, state.unlockedPit)))
	player:SetAttribute("StartPit", state.startPit)
	player:SetAttribute("BestPit", state.bestPit)
	player:SetAttribute("EquippedHat", state.equippedHat)
	player:SetAttribute("EquippedBack", state.equippedBack)
	player:SetAttribute("EquippedPet", state.equippedPet)
	player:SetAttribute("MoleProgress", state.moleProgress)
	player:SetAttribute("MusicMuted", state.musicMuted)
	player:SetAttribute("FeedbackAsked", state.feedbackAsked)
	player:SetAttribute("DailyLast", state.dailyLast)
	player:SetAttribute("DailyStreak", state.dailyStreak)
	local q = state.quests
	local goal = Goals.List[q.step]
	player:SetAttribute("QuickStep",q.step)
	player:SetAttribute("QuickProgress",q[goal.key])
	player:SetAttribute("BuriedLeft",q.need-q.charge)
	local parkour = {}
	for pit, ms in state.parkour do
		parkour[tostring(pit)] = ms
	end
	player:SetAttribute("Parkour", game:GetService("HttpService"):JSONEncode(parkour)) -- pozo → mejor ms
	local boss = {}
	for pit, ms in state.boss do
		boss[tostring(pit)] = ms
	end
	player:SetAttribute("Boss", game:GetService("HttpService"):JSONEncode(boss))
	local owned = {}
	for id in Cosmetics.owned(state.prestiges, state.bestPit, state.passes, state.moleProgress, state.boss) do
		table.insert(owned, id)
	end
	table.sort(owned)
	player:SetAttribute("VentaExpress", state.passes.VentaExpress == true)
	player:SetAttribute("PassesChecked", state.passesChecked)
	player:SetAttribute("HasSold", state.achievements.Inicio_Venta ~= nil)
	player:SetAttribute("Cosmetics", game:GetService("HttpService"):JSONEncode(owned))
	for id in Config.Prestige.Perks do
		player:SetAttribute("Perk_" .. id, state.perks[id] or 0)
	end
	player:SetAttribute("SaveDisabled", state.loadFailed)
	player:SetAttribute("TestMode", state.testMode)
end

return PlayerState
