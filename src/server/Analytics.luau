--!strict
-- Analítica de Roblox (AnalyticsService): monedas y cristales, embudos y eventos propios. Solo el servidor envía.
-- Roblox guarda los eventos solo en el juego publicado; en Studio las llamadas no cuentan. En modo prueba no se envía nada.
-- Se llama después de que la compra, venta o paso ya salió bien, con el saldo nuevo en el estado.

local AnalyticsService = game:GetService("AnalyticsService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RelicConfig = require(Shared.RelicConfig)
local Mole = require(Shared.MoleProgress)
local FeverGoal = require(Shared.Config).Fever.Goal
local BoostLayers = require(Shared.Config).Boosts.Layers
local PlayerState = require(script.Parent.PlayerState)

type State = PlayerState.State
type Fields = { [string]: string }

local Analytics = {}

-- Nombres que ve el panel de Roblox: no cambiarlos, o las gráficas se cortan.
Analytics.Money = "Monedas"
Analytics.Crystals = "Cristales"
Analytics.RoundFunnel = "Ronda"
Analytics.MuseumFunnel = "Museo"
Analytics.ArrivalFunnel = "Llegada"
Analytics.RoundPrestigeStep = 11 -- los pasos 1 a 10 son los pozos

-- Pasos del embudo de inicio (jugadores sin prestigios). Los números no se reutilizan: el próximo libre es el 12.
-- Roblox da por hechos todos los pasos anteriores al que llega: aquí solo van pasos que ocurren siempre en este orden.
-- Del 2026-12-21 al 2026-12-23 los pasos 8 a 11 fueron los hitos de Fiebre Minera e inflaban del 4 al 7; ahora son
-- el evento "HitoInicio" (Analytics.afterBreak).
Analytics.Step = {
	Joined = 1,
	EnteredMine = 2,
	FirstOre = 3,
	FirstSale = 4,
	FirstUpgrade = 5,
	Pit2 = 6,
	FirstPrestige = 7,
}
local STEP_NAMES = {
	"Entró al juego",
	"Entró a la mina",
	"Primer mineral",
	"Primera venta",
	"Primera mejora",
	"Abrió el Pozo 2",
	"Primer prestigio",
}

-- Pasos del embudo "Llegada": qué hace un jugador nuevo desde que carga hasta su primera venta.
Analytics.Arrival = {
	Loaded = 1,
	Moved = 2,
	AtEntrance = 3,
	EnteredMine = 4,
	FirstHit = 5,
	FirstOre = 6,
	BackWithOre = 7,
	FirstSale = 8,
}
local ARRIVAL_NAMES = {
	"Cargó la partida",
	"Se movió",
	"Llegó a la entrada",
	"Entró a la mina",
	"Golpeó un bloque",
	"Primer mineral",
	"Volvió con mineral",
	"Primera venta",
}
local MOVED_STUDS = 4 -- cuánto se aleja, en el suelo, de donde apareció para contar que se movió

-- Para las pruebas: si está puesto, recibe cada evento en vez de mandarlo a Roblox.
-- kind: "Economy" | "Onboarding" | "Funnel" | "Custom"; args en el orden de la función de AnalyticsService.
Analytics.sink = nil :: ((kind: string, args: { any }) -> ())?

local F1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local F2 = Enum.AnalyticsCustomFieldKeys.CustomField02.Name
local F3 = Enum.AnalyticsCustomFieldKeys.CustomField03.Name

local function fields(a: string?, b: string?, c: string?): Fields
	local out: Fields = {}
	if a then
		out[F1] = a
	end
	if b then
		out[F2] = b
	end
	if c then
		out[F3] = c
	end
	return out
end

local function emit(kind: string, args: { any })
	local sink = Analytics.sink
	if sink then
		sink(kind, args)
		return
	end
	local ok, err = pcall(function()
		if kind == "Economy" then
			AnalyticsService:LogEconomyEvent(args[1], args[2], args[3], args[4], args[5], args[6], args[7], args[8])
		elseif kind == "Onboarding" then
			AnalyticsService:LogOnboardingFunnelStepEvent(args[1], args[2], args[3], args[4])
		elseif kind == "Funnel" then
			AnalyticsService:LogFunnelStepEvent(args[1], args[2], args[3], args[4], args[5], args[6])
		elseif kind == "Custom" then
			AnalyticsService:LogCustomEvent(args[1], args[2], args[3], args[4])
		end
	end)
	if not ok then
		warn("Analytics: " .. tostring(err))
	end
end

-- Ronda en curso para los filtros: "Ronda - 1" es la primera partida; de la 10 en adelante se juntan.
function Analytics.roundLabel(prestiges: number): string
	if prestiges >= 9 then
		return "Ronda - 10+"
	end
	return "Ronda - " .. tostring(prestiges + 1)
end

-- Monedas o cristales que entran (Source) o salen (Sink). amount siempre positivo; balance = saldo DESPUÉS.
-- pit y prestiges: los de la ronda a la que pertenece (por defecto los del estado).
local function economy(player: Player, state: State, source: boolean, currency: string, amount: number, balance: number, tx: Enum.AnalyticsEconomyTransactionType, sku: string, pit: number?, prestiges: number?)
	if state.testMode or amount ~= amount or amount <= 0 or amount == math.huge then
		return
	end
	local flow = if source then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
	emit("Economy", {
		player,
		flow,
		currency,
		amount,
		math.max(balance, 0),
		tx.Name,
		sku,
		fields("Pozo - " .. tostring(pit or state.unlockedPit), Analytics.roundLabel(prestiges or state.prestiges)),
	})
end

function Analytics.moneyIn(player: Player, state: State, amount: number, tx: Enum.AnalyticsEconomyTransactionType, sku: string)
	economy(player, state, true, Analytics.Money, amount, state.money, tx, sku)
end

function Analytics.moneyOut(player: Player, state: State, amount: number, tx: Enum.AnalyticsEconomyTransactionType, sku: string)
	economy(player, state, false, Analytics.Money, amount, state.money, tx, sku)
end

function Analytics.crystalsIn(player: Player, state: State, amount: number, tx: Enum.AnalyticsEconomyTransactionType, sku: string)
	economy(player, state, true, Analytics.Crystals, amount, state.crystals, tx, sku)
end

function Analytics.crystalsOut(player: Player, state: State, amount: number, tx: Enum.AnalyticsEconomyTransactionType, sku: string)
	economy(player, state, false, Analytics.Crystals, amount, state.crystals, tx, sku)
end

-- Embudos: lo ya enviado en esta sesión no se repite (Roblox lo ignoraría, pero gastaría del límite).
type Session = {
	onboarding: boolean,
	arrival: boolean, -- le faltan pasos del embudo "Llegada"
	origin: Vector3?, -- dónde se le vio por primera vez en el spawn
	sent: { [string]: boolean },
}
local sessions: { [Player]: Session } = {}

local function session(player: Player): Session
	local s = sessions[player]
	if not s then
		s = { onboarding = false, arrival = false, origin = nil, sent = {} }
		sessions[player] = s
	end
	return s
end

local function once(player: Player, key: string): boolean
	local s = session(player)
	if s.sent[key] then
		return false
	end
	s.sent[key] = true
	return true
end

-- Paso del embudo de inicio. Solo cuenta para quien entró sin prestigios (ver Analytics.join).
function Analytics.onboard(player: Player, state: State, step: number)
	local s = sessions[player]
	if state.testMode or not s or not s.onboarding or STEP_NAMES[step] == nil then
		return
	end
	if not once(player, "Inicio:" .. step) then
		return
	end
	emit("Onboarding", { player, step, STEP_NAMES[step] })
	if step == Analytics.Step.FirstPrestige then
		s.onboarding = false -- ya no es nuevo
	end
end

-- Paso del embudo "Llegada". El id es siempre el del jugador: es un embudo de una sola vez.
local function arrive(player: Player, state: State, step: number)
	local s = sessions[player]
	if state.testMode or not s or not s.arrival then
		return
	end
	if once(player, "Llegada:" .. step) then
		emit("Funnel", { player, Analytics.ArrivalFunnel, tostring(state.userId), step, ARRIVAL_NAMES[step] })
	end
	if step == Analytics.Arrival.FirstSale then
		s.arrival = false -- embudo completo
	end
end

-- ¿Hay que seguir mirando dónde está? (Main solo busca la posición de estos jugadores.)
function Analytics.arrivalPending(player: Player): boolean
	local s = sessions[player]
	return s ~= nil and s.arrival
end

-- Dónde está un jugador nuevo en el spawn: si se movió, si llegó a la entrada y si volvió con mineral.
-- reach: distancia a la que sale el botón de entrar.
function Analytics.sampleArrival(player: Player, state: State, position: Vector3, entrance: Vector3?, reach: number)
	local s = sessions[player]
	if not s or not s.arrival or state.pit ~= nil or state.travelling then
		return
	end
	local origin = s.origin
	if not origin then
		s.origin = position
	elseif Vector3.new(position.X - origin.X, 0, position.Z - origin.Z).Magnitude >= MOVED_STUDS then
		arrive(player, state, Analytics.Arrival.Moved)
	end
	if entrance and (position - entrance).Magnitude <= reach then
		arrive(player, state, Analytics.Arrival.AtEntrance)
	end
	if state.backpack.used > 0 then
		arrive(player, state, Analytics.Arrival.BackWithOre)
	end
end

-- Entró a la mina, por el marco del spawn o por el menú Teletransportar.
function Analytics.enteredMine(player: Player, state: State)
	Analytics.onboard(player, state, Analytics.Step.EnteredMine)
	arrive(player, state, Analytics.Arrival.EnteredMine)
end

-- Golpe aceptado a un bloque; gotOre: lo rompió y el mineral entró en la mochila.
function Analytics.hitBlock(player: Player, state: State, gotOre: boolean)
	arrive(player, state, Analytics.Arrival.FirstHit)
	if gotOre then
		Analytics.onboard(player, state, Analytics.Step.FirstOre)
		arrive(player, state, Analytics.Arrival.FirstOre)
	end
end

-- Hito de Fiebre Minera antes del primer prestigio: evento propio, una vez por sesión. No tienen un orden fijo, así que
-- no son pasos de un embudo. En el panel se miran por usuarios únicos.
local function milestone(player: Player, state: State, name: string)
	local s = sessions[player]
	if state.testMode or not s or not s.onboarding or not once(player, "Hito:" .. name) then
		return
	end
	emit("Custom", { player, "HitoInicio", 1, fields("Hito - " .. name) })
end

-- Después de un bloque roto: hitos de Fiebre Minera.
-- special: el bloque era especial; moleBefore: state.moleProgress antes del golpe.
function Analytics.afterBreak(player: Player, state: State, special: boolean, moleBefore: number)
	if special then
		milestone(player, state, "Primer bloque especial")
	end
	local chain = state.fever
	if chain and chain.count >= FeverGoal then
		milestone(player, state, "Primer frenesí")
	end
	if moleBefore < Mole.Start and state.moleProgress >= Mole.Start then
		milestone(player, state, "Encontró al topo")
	end
	if moleBefore < Mole.Done and state.moleProgress >= Mole.Done then
		milestone(player, state, "Rescató al topo")
	end
end

local function roundId(state: State, prestiges: number): string
	return tostring(state.userId) .. ":" .. tostring(prestiges)
end

-- Embudo "Ronda": llegó al Pozo N en esta ronda (paso N). Una ronda es lo que va entre dos prestigios.
function Analytics.roundPit(player: Player, state: State, pit: number)
	if state.testMode or pit < 1 or pit >= Analytics.RoundPrestigeStep then
		return
	end
	local id = roundId(state, state.prestiges)
	if not once(player, "Ronda:" .. id .. ":" .. pit) then
		return
	end
	emit("Funnel", {
		player,
		Analytics.RoundFunnel,
		id,
		pit,
		"Pozo " .. tostring(pit),
		fields(Analytics.roundLabel(state.prestiges), "Inicio - Pozo " .. tostring(state.startPit)),
	})
end

-- Todavía está empezando: sin prestigios, sin mejoras compradas y con solo el Pozo 1 (como en shared/Tutorial).
local function justArrived(state: State): boolean
	if state.prestiges > 0 or state.unlockedPit > 1 then
		return false
	end
	for _, level in state.levels do
		if level > 0 then
			return false
		end
	end
	return true
end

-- Al terminar de cargar el guardado: abre los embudos de inicio y de llegada si es nuevo y anota el pozo de la ronda.
function Analytics.join(player: Player, state: State)
	local s = session(player)
	s.onboarding = state.saveEnabled and state.prestiges == 0
	s.arrival = state.saveEnabled and justArrived(state)
	Analytics.onboard(player, state, Analytics.Step.Joined)
	arrive(player, state, Analytics.Arrival.Loaded)
	Analytics.roundPit(player, state, state.unlockedPit)
end

-- Venta en el punto de venta, o desde el pozo con el pase (express). Solo cuenta si earned > 0.
function Analytics.sold(player: Player, state: State, earned: number, express: boolean?)
	if earned <= 0 then
		return
	end
	Analytics.moneyIn(player, state, earned, Enum.AnalyticsEconomyTransactionType.Shop, if express then "Venta_Express" else "Venta")
	Analytics.onboard(player, state, Analytics.Step.FirstSale)
	arrive(player, state, Analytics.Arrival.FirstSale)
end

-- Bloque especial roto: el dorado paga monedas y el verde un cristal en el acto (SpecialBlocks.reward).
function Analytics.specialPaid(player: Player, state: State, report: { reward: string?, bonus: number? })
	local tx = Enum.AnalyticsEconomyTransactionType.Gameplay
	if report.reward == "Gold" then
		Analytics.moneyIn(player, state, report.bonus or 0, tx, "Bloque_Dorado")
	elseif report.reward == "Crystal" then
		Analytics.crystalsIn(player, state, 1, tx, "Bloque_Cristal")
	end
end

-- Cofre enterrado y misiones rápidas (Excavation). Los dos premios llegan juntos: el saldo del cofre descuenta la misión.
function Analytics.quickPaid(player: Player, state: State, pay: { coins: number, crystals: number, chest: number?, gem: boolean? }?)
	if not pay then
		return
	end
	local tx = Enum.AnalyticsEconomyTransactionType.Gameplay
	economy(player, state, true, Analytics.Money, pay.chest or 0, state.money - pay.coins, tx, "Cofre_Enterrado")
	economy(player, state, true, Analytics.Money, pay.coins, state.money, tx, "Mision_Rapida")
	economy(player, state, true, Analytics.Crystals, if pay.gem then 1 else 0, state.crystals - pay.crystals, tx, "Cofre_Enterrado")
	economy(player, state, true, Analytics.Crystals, pay.crystals, state.crystals, tx, "Mision_Rapida")
end

-- Portal abierto: el paso del pozo en la ronda y, si es el 2, el paso del inicio.
function Analytics.portalUnlocked(player: Player, state: State, to: number)
	Analytics.roundPit(player, state, to)
	if to == 2 then
		Analytics.onboard(player, state, Analytics.Step.Pit2)
	end
end

-- Prestigio hecho: el estado ya es la ronda nueva. moneyBefore y pitBefore son los de la ronda que terminó.
function Analytics.prestiged(player: Player, state: State, moneyBefore: number, pitBefore: number, gained: number)
	local tx = Enum.AnalyticsEconomyTransactionType.Gameplay
	economy(player, state, false, Analytics.Money, moneyBefore, 0, tx, "Prestigio", pitBefore, state.prestiges - 1)
	economy(player, state, true, Analytics.Crystals, gained, state.crystals, tx, "Prestigio", pitBefore, state.prestiges - 1)
	if not state.testMode then
		local old = state.prestiges - 1
		local id = roundId(state, old)
		if once(player, "Ronda:" .. id .. ":P") then
			emit("Funnel", {
				player,
				Analytics.RoundFunnel,
				id,
				Analytics.RoundPrestigeStep,
				"Prestigio",
				fields(Analytics.roundLabel(old)),
			})
		end
	end
	Analytics.onboard(player, state, Analytics.Step.FirstPrestige)
	-- La ronda nueva: su dinero de arranque (Capital + el del pozo de inicio) y su primer pozo.
	Analytics.moneyIn(player, state, state.money, tx, "InicioRonda")
	Analytics.roundPit(player, state, state.unlockedPit)
end

-- Depósito en un monumento: embudo "Museo" (primer depósito → terminado) y cuántos minerales dejó.
function Analytics.museumDeposit(player: Player, state: State, monId: string, units: number, done: boolean)
	if state.testMode or units <= 0 then
		return
	end
	local id = tostring(state.userId) .. ":" .. monId
	local monField = "Monumento - " .. monId
	if once(player, "Museo:" .. id .. ":1") then
		emit("Funnel", { player, Analytics.MuseumFunnel, id, 1, "Primer depósito", fields(monField) })
	end
	if done and once(player, "Museo:" .. id .. ":2") then
		emit("Funnel", { player, Analytics.MuseumFunnel, id, 2, "Monumento terminado", fields(monField) })
	end
	emit("Custom", { player, "MineralesAlMuseo", units, fields(monField) })
end

local function custom(player: Player, state: State, name: string, value: number, f: Fields)
	if state.testMode then
		return
	end
	emit("Custom", { player, name, value, f })
end

-- Reliquia nueva, por suerte al picar o armada con fragmentos (`built`) desde cualquier lugar.
function Analytics.relicFound(player: Player, state: State, relicId: string, built: boolean?)
	local relic = RelicConfig.byId[relicId]
	if not relic then
		return
	end
	custom(player, state, "ReliquiaEncontrada", 1, fields("Pozo - " .. relic.pit, "Rareza - " .. relic.rarity, "Origen - " .. if built then "Armada" else "Suerte"))
end

-- Veta Sobrecargada: "Rota" (se rompió a tiempo) o "Agotada" (se acabó el tiempo).
function Analytics.vein(player: Player, state: State, outcome: string)
	custom(player, state, "VetaSobrecargada", 1, fields("Resultado - " .. outcome, "Pozo - " .. tostring(state.pit or 0)))
end

-- Evento de la mina terminado para un jugador al que le tocó: valor = bloques marcados que rompió.
function Analytics.mineEvent(player: Player, state: State, result: { kind: string, pit: number, broken: number, total: number })
	local outcome = if result.broken == 0 then "Nada" elseif result.broken >= result.total then "Completo" else "Parte"
	custom(player, state, "EventoMina", result.broken, fields("Evento - " .. result.kind, "Pozo - " .. tostring(result.pit), "Resultado - " .. outcome))
end

-- Ayuda elegida en la elección `index` (1: capa 11, 2: capa 21).
function Analytics.boost(player: Player, state: State, id: string, pit: number, index: number)
	custom(player, state, "Potenciador", 1, fields("Ayuda - " .. id, "Pozo - " .. tostring(pit), "Capa - " .. tostring(BoostLayers[index])))
end

-- Cerró la ventana de ayudas con "Después".
function Analytics.boostLater(player: Player, state: State, pit: number, index: number)
	custom(player, state, "PotenciadorDespues", 1, fields("Pozo - " .. tostring(pit), "Capa - " .. tostring(BoostLayers[index])))
end

function Analytics.chestOpened(player: Player, state: State, pit: number, tier: number)
	custom(player, state, "CofreAbierto", 1, fields("Pozo - " .. tostring(pit), "Pico - " .. tostring(tier)))
end

-- Pieza del stand puesta (quitarse una no cuenta).
function Analytics.cosmeticEquipped(player: Player, state: State, slot: string, id: string)
	if id == "" then
		return
	end
	custom(player, state, "CosmeticoEquipado", 1, fields("Ranura - " .. slot, "Pieza - " .. id))
end

-- Parkour terminado: valor = segundos con 2 decimales.
function Analytics.parkourDone(player: Player, state: State, pit: number, ms: number, first: boolean)
	local seconds = math.floor(ms / 10 + 0.5) / 100
	custom(player, state, "ParkourTerminado", seconds, fields("Pozo - " .. tostring(pit), if first then "Tipo - Primera vez" else "Tipo - Repetición"))
end

-- Pelea contra el jefe de un pozo: despertó, el jugador perdió los corazones en una fase, o lo venció (segundos).
function Analytics.bossStart(player: Player, state: State, pit: number)
	custom(player, state, "JefeIntento", 1, fields("Pozo - " .. tostring(pit)))
end

function Analytics.bossRetry(player: Player, state: State, pit: number, phase: number)
	custom(player, state, "JefeFaseRepetida", 1, fields("Pozo - " .. tostring(pit), "Fase - " .. tostring(phase)))
end

function Analytics.bossDone(player: Player, state: State, pit: number, ms: number, first: boolean)
	local seconds = math.floor(ms / 10 + 0.5) / 100
	custom(player, state, "JefeVencido", seconds, fields("Pozo - " .. tostring(pit), if first then "Tipo - Primera vez" else "Tipo - Repetición"))
end

-- Pedir opinión: vio la tarjeta, tocó Opinar o Ahora no, o usó el botón fijo del menú lateral.
local FEEDBACK: { [string]: string } = { shown = "Vista", open = "Opinar", later = "Ahora no", menu = "Menu" }
-- before: lo ganó en una partida anterior a los emblemas (o en otra sesión) y se marcó al cargar.
function Analytics.achievement(player: Player, state: State, id: string, before: boolean)
	custom(player, state, "EmblemaGanado", 1, fields("Emblema - " .. id, if before then "Tipo - Partida anterior" else "Tipo - Al momento"))
end

function Analytics.feedback(player: Player, state: State, action: string)
	local label = FEEDBACK[action]
	if label then
		custom(player, state, "Opinion", 1, fields("Accion - " .. label, Analytics.roundLabel(state.prestiges)))
	end
end

-- Pase Venta Express: vio la oferta, abrió la compra o lo compró. Devuelve false si la acción no existe.
local PASS_OFFER: { [string]: string } = { shown = "Vista", open = "Abrir", bought = "Comprar" }
function Analytics.passOffer(player: Player, state: State, action: string): boolean
	local label = PASS_OFFER[action]
	if not label then
		return false
	end
	custom(player, state, "PaseVenta", 1, fields("Accion - " .. label, Analytics.roundLabel(state.prestiges)))
	return true
end

-- Caídas sin mandar: jugador → pozo → cuántas. Se juntan para no gastar el límite de eventos.
local falls: { [Player]: { [number]: number } } = {}

function Analytics.parkourFall(player: Player, state: State, pit: number)
	if state.testMode then
		return
	end
	local byPit = falls[player]
	if not byPit then
		byPit = {}
		falls[player] = byPit
	end
	byPit[pit] = (byPit[pit] or 0) + 1
end

local function flushPlayer(player: Player)
	local byPit = falls[player]
	if not byPit then
		return
	end
	falls[player] = nil
	for pit, n in byPit do
		emit("Custom", { player, "ParkourCaida", n, fields("Pozo - " .. tostring(pit)) })
	end
end

-- Manda las caídas juntadas (Main lo llama cada 30 s).
function Analytics.flushFalls()
	for player in falls do
		flushPlayer(player)
	end
end

function Analytics.forget(player: Player)
	flushPlayer(player)
	sessions[player] = nil
end

return Analytics
