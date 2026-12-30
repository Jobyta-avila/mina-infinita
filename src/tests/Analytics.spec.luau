local Server = game:GetService("ServerScriptService").Server
local Analytics = require(Server.Analytics)
local PlayerState = require(Server.PlayerState)

local F1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local F2 = Enum.AnalyticsCustomFieldKeys.CustomField02.Name
local F3 = Enum.AnalyticsCustomFieldKeys.CustomField03.Name

-- Junta lo que se enviaría a Roblox mientras corre `body`. El jugador es una tabla: el módulo solo lo usa como llave.
local function capture(body: (player: any, state: PlayerState.State) -> (), state: PlayerState.State?): { { kind: string, args: { any } } }
	local calls = {}
	local player = {}
	local s = state or PlayerState.new(7)
	Analytics.sink = function(kind, args)
		table.insert(calls, { kind = kind, args = args })
	end
	local ok, err = pcall(body, player, s)
	Analytics.sink = nil
	Analytics.forget(player :: any)
	if not ok then
		error(err, 0)
	end
	return calls
end

local function ofKind(calls, kind: string)
	local out = {}
	for _, c in calls do
		if c.kind == kind then
			table.insert(out, c)
		end
	end
	return out
end

-- Los eventos de un solo embudo.
local function ofFunnel(calls, name: string)
	local out = {}
	for _, c in ofKind(calls, "Funnel") do
		if c.args[2] == name then
			table.insert(out, c)
		end
	end
	return out
end

local function arrivalSteps(calls): string
	local out = {}
	for _, c in ofFunnel(calls, "Llegada") do
		table.insert(out, c.args[4])
	end
	return table.concat(out, ",")
end

local function joined(): PlayerState.State
	local s = PlayerState.new(7)
	s.saveEnabled = true
	return s
end

return {
	["vender manda monedas que entran con el saldo de después"] = function(t)
		local calls = capture(function(player, s)
			s.money = 50
			Analytics.sold(player, s, 30)
		end)
		local eco = ofKind(calls, "Economy")
		t.eq(#eco, 1)
		local a = eco[1].args
		t.eq(a[2], Enum.AnalyticsEconomyFlowType.Source)
		t.eq(a[3], "Monedas")
		t.eq(a[4], 30)
		t.eq(a[5], 50, "saldo")
		t.eq(a[6], "Shop")
		t.eq(a[7], "Venta")
		t.eq(a[8][F1], "Pozo - 1")
		t.eq(a[8][F2], "Ronda - 1")
	end,
	["vender nada no manda nada"] = function(t)
		local calls = capture(function(player, s)
			Analytics.sold(player, s, 0)
		end)
		t.eq(#calls, 0)
	end,
	["en modo prueba no se manda nada"] = function(t)
		local s = joined()
		s.testMode = true
		local calls = capture(function(player, st)
			Analytics.join(player, st)
			Analytics.sold(player, st, 10)
			Analytics.relicFound(player, st, "Relic_P01_1")
		end, s)
		t.eq(#calls, 0)
	end,
	["al entrar sin prestigios abre el embudo de inicio y anota el pozo de la ronda"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
		end, joined())
		local onb = ofKind(calls, "Onboarding")
		t.eq(#onb, 1)
		t.eq(onb[1].args[2], 1)
		t.eq(onb[1].args[3], "Entró al juego")
		local fun = ofFunnel(calls, "Ronda")
		t.eq(#fun, 1)
		t.eq(fun[1].args[2], "Ronda")
		t.eq(fun[1].args[3], "7:0")
		t.eq(fun[1].args[4], 1)
	end,
	["con prestigios no cuenta como jugador nuevo"] = function(t)
		local s = joined()
		s.prestiges = 2
		local calls = capture(function(player, st)
			Analytics.join(player, st)
			Analytics.sold(player, st, 5)
		end, s)
		t.eq(#ofKind(calls, "Onboarding"), 0)
		t.eq(ofFunnel(calls, "Ronda")[1].args[3], "7:2")
	end,
	["si la carga falló no abre el embudo de inicio"] = function(t)
		local s = PlayerState.new(7)
		s.loadFailed = true
		local calls = capture(function(player, st)
			Analytics.join(player, st)
		end, s)
		t.eq(#ofKind(calls, "Onboarding"), 0)
	end,
	["un paso del inicio se manda una sola vez"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			Analytics.sold(player, s, 5)
			Analytics.sold(player, s, 5)
		end, joined())
		local onb = ofKind(calls, "Onboarding")
		t.eq(#onb, 2)
		t.eq(onb[2].args[2], Analytics.Step.FirstSale)
		t.eq(#ofKind(calls, "Economy"), 2, "cada venta sí cuenta")
	end,
	["abrir el Pozo 2 no gasta dinero y avanza la ronda y el inicio"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			s.unlockedPit = 2
			Analytics.portalUnlocked(player, s, 2)
		end, joined())
		t.eq(#ofKind(calls, "Economy"), 0)
		local fun = ofFunnel(calls, "Ronda")
		t.eq(fun[#fun].args[4], 2)
		t.eq(fun[#fun].args[5], "Pozo 2")
		local onb = ofKind(calls, "Onboarding")
		t.eq(onb[#onb].args[2], Analytics.Step.Pit2)
	end,
	["el prestigio cierra la ronda y abre la siguiente"] = function(t)
		local s = joined()
		local calls = capture(function(player, st)
			Analytics.join(player, st)
			-- Como lo deja PrestigeService: ronda nueva, un prestigio más y los cristales sumados.
			st.prestiges = 1
			st.crystals = 12
			st.money = 100
			st.unlockedPit = 1
			Analytics.prestiged(player, st, 5000, 4, 12)
		end, s)
		local eco = ofKind(calls, "Economy")
		t.eq(#eco, 3)
		t.eq(eco[1].args[3], "Monedas")
		t.eq(eco[1].args[2], Enum.AnalyticsEconomyFlowType.Sink)
		t.eq(eco[1].args[4], 5000)
		t.eq(eco[1].args[5], 0)
		t.eq(eco[1].args[8][F1], "Pozo - 4", "pozo de la ronda que terminó")
		t.eq(eco[1].args[8][F2], "Ronda - 1")
		t.eq(eco[2].args[3], "Cristales")
		t.eq(eco[2].args[4], 12)
		t.eq(eco[2].args[5], 12)
		t.eq(eco[3].args[7], "InicioRonda")
		t.eq(eco[3].args[5], 100)
		t.eq(eco[3].args[8][F2], "Ronda - 2")
		local fun = ofFunnel(calls, "Ronda")
		t.eq(fun[2].args[3], "7:0")
		t.eq(fun[2].args[4], Analytics.RoundPrestigeStep)
		t.eq(fun[3].args[3], "7:1")
		t.eq(fun[3].args[4], 1)
		local onb = ofKind(calls, "Onboarding")
		t.eq(onb[#onb].args[2], Analytics.Step.FirstPrestige)
	end,
	["después del primer prestigio ya no manda pasos del inicio"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			s.prestiges = 1
			Analytics.prestiged(player, s, 0, 2, 3)
			Analytics.onboard(player, s, Analytics.Step.FirstUpgrade)
		end, joined())
		local onb = ofKind(calls, "Onboarding")
		t.eq(onb[#onb].args[2], Analytics.Step.FirstPrestige)
	end,
	["cristales que salen llevan el saldo de después"] = function(t)
		local calls = capture(function(player, s)
			s.crystals = 4
			Analytics.crystalsOut(player, s, 6, Enum.AnalyticsEconomyTransactionType.Shop, "Perk_Fuerza")
		end)
		local a = calls[1].args
		t.eq(a[3], "Cristales")
		t.eq(a[4], 6)
		t.eq(a[5], 4)
		t.eq(a[7], "Perk_Fuerza")
	end,
	["el museo marca primer depósito, terminado y los minerales"] = function(t)
		local calls = capture(function(player, s)
			Analytics.museumDeposit(player, s, "Mon_P01", 5, false)
			Analytics.museumDeposit(player, s, "Mon_P01", 3, true)
		end)
		local fun = ofKind(calls, "Funnel")
		t.eq(#fun, 2)
		t.eq(fun[1].args[2], "Museo")
		t.eq(fun[1].args[3], "7:Mon_P01")
		t.eq(fun[1].args[4], 1)
		t.eq(fun[2].args[4], 2)
		local cus = ofKind(calls, "Custom")
		t.eq(#cus, 2)
		t.eq(cus[1].args[2], "MineralesAlMuseo")
		t.eq(cus[1].args[3], 5)
		t.eq(cus[2].args[3], 3)
		t.eq(cus[1].args[4][F1], "Monumento - Mon_P01")
	end,
	["evento de la mina: cuál, dónde y si participó"] = function(t)
		local calls = capture(function(player, s)
			for _, broken in { 0, 5, 12 } do
				Analytics.mineEvent(player, s, { kind = "Temblor", pit = 3, broken = broken, total = 12 })
			end
		end)
		t.eq(#calls, 3)
		t.eq(calls[2].args[2], "EventoMina")
		t.eq(calls[2].args[3], 5)
		t.eq(calls[2].args[4][F1], "Evento - Temblor")
		t.eq(calls[2].args[4][F2], "Pozo - 3")
		t.eq(calls[1].args[4][F3], "Resultado - Nada")
		t.eq(calls[2].args[4][F3], "Resultado - Parte")
		t.eq(calls[3].args[4][F3], "Resultado - Completo")
	end,
	["eventos propios con sus campos"] = function(t)
		local calls = capture(function(player, s)
			s.pit = 1
			Analytics.relicFound(player, s, "Relic_P01_4")
			Analytics.vein(player, s, "Rota")
			Analytics.chestOpened(player, s, 1, 2)
			Analytics.cosmeticEquipped(player, s, "Hat", "")
			Analytics.cosmeticEquipped(player, s, "Hat", "Hat_X")
			s.pit = nil
			Analytics.relicFound(player, s, "Relic_P03_1", true)
		end)
		t.eq(#calls, 5, "quitarse una pieza no cuenta")
		t.eq(calls[1].args[4][F3], "Origen - Suerte")
		t.eq(calls[5].args[4][F1], "Pozo - 3", "armada desde el spawn: el pozo de la reliquia")
		t.eq(calls[5].args[4][F3], "Origen - Armada")
		t.eq(calls[1].args[2], "ReliquiaEncontrada")
		t.eq(calls[1].args[4][F2], "Rareza - Mitica")
		t.eq(calls[2].args[4][F1], "Resultado - Rota")
		t.eq(calls[3].args[4][F2], "Pico - 2")
		t.eq(calls[4].args[4][F2], "Pieza - Hat_X")
	end,
	["los hitos de Fiebre Minera son eventos propios, una vez por sesión, y no tocan el embudo de inicio"] = function(t)
		local Mole = require(game:GetService("ReplicatedStorage").Shared.MoleProgress)
		local goal = require(game:GetService("ReplicatedStorage").Shared.Config).Fever.Goal
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			-- un bloque normal sin combo: nada nuevo
			Analytics.afterBreak(player, s, false, s.moleProgress)
			-- especial + frenesí en el mismo golpe
			s.fever = { pit = 1, count = goal, deadline = 0 }
			Analytics.afterBreak(player, s, true, s.moleProgress)
			Analytics.afterBreak(player, s, true, s.moleProgress)
			-- se descubre la jaula y luego se libera al topo
			s.moleProgress = Mole.Start - 1
			local before = s.moleProgress
			s.moleProgress = Mole.Start
			Analytics.afterBreak(player, s, false, before)
			before = s.moleProgress
			s.moleProgress = Mole.Done
			Analytics.afterBreak(player, s, false, before)
		end, joined())
		-- Un paso 8 o más daría por hechos la venta, la mejora, el Pozo 2 y el prestigio.
		t.eq(#ofKind(calls, "Onboarding"), 1, "solo Entró al juego")
		local seen = {}
		for _, c in ofKind(calls, "Custom") do
			t.eq(c.args[2], "HitoInicio")
			t.eq(c.args[3], 1)
			table.insert(seen, c.args[4][F1])
		end
		t.eq(table.concat(seen, ","), "Hito - Primer bloque especial,Hito - Primer frenesí,Hito - Encontró al topo,Hito - Rescató al topo")
	end,
	["los hitos no cuentan para quien ya hizo prestigio"] = function(t)
		local s = joined()
		s.prestiges = 1
		local calls = capture(function(player, st)
			Analytics.join(player, st)
			Analytics.afterBreak(player, st, true, st.moleProgress)
		end, s)
		t.eq(#ofKind(calls, "Custom"), 0)
	end,
	["el embudo Llegada empieza al cargar la partida de un jugador nuevo"] = function(t)
		local arrival = ofFunnel(capture(function(player, s)
			Analytics.join(player, s)
		end, joined()), "Llegada")
		t.eq(#arrival, 1)
		t.eq(arrival[1].args[3], "7", "el mismo id siempre: es un embudo de una sola vez")
		t.eq(arrival[1].args[4], 1)
		t.eq(arrival[1].args[5], "Cargó la partida")
	end,
	["el embudo Llegada no cuenta a quien ya avanzó, no cargó o está en modo prueba"] = function(t)
		local changes: { [string]: (any) -> () } = {
			prestigio = function(s)
				s.prestiges = 1
			end,
			pozo2 = function(s)
				s.unlockedPit = 2
			end,
			mejora = function(s)
				s.levels.Power = 1
			end,
			sinGuardado = function(s)
				s.saveEnabled = false
			end,
			prueba = function(s)
				s.testMode = true
			end,
		}
		for label, change in changes do
			local s = joined()
			change(s)
			local calls = capture(function(player, st)
				Analytics.join(player, st)
				Analytics.enteredMine(player, st)
			end, s)
			t.eq(arrivalSteps(calls), "", label)
		end
	end,
	["caer al suelo o un paso corto no es moverse"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			Analytics.sampleArrival(player, s, Vector3.new(0, 10, 0), nil, 10)
			Analytics.sampleArrival(player, s, Vector3.new(0, 3, 0), nil, 10)
			Analytics.sampleArrival(player, s, Vector3.new(2, 3, 0), nil, 10)
		end, joined())
		t.eq(arrivalSteps(calls), "1")
	end,
	["caminar desde donde apareció cuenta como moverse"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			Analytics.sampleArrival(player, s, Vector3.new(0, 3, 0), nil, 10)
			Analytics.sampleArrival(player, s, Vector3.new(6, 3, 0), nil, 10)
		end, joined())
		t.eq(arrivalSteps(calls), "1,2")
	end,
	["llegar a la entrada es estar donde sale el botón de entrar"] = function(t)
		local entrance = Vector3.new(0, 3, -45)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			Analytics.sampleArrival(player, s, Vector3.new(0, 3, 0), entrance, 10)
			Analytics.sampleArrival(player, s, Vector3.new(0, 3, -34), entrance, 10)
			t.eq(Analytics.arrivalPending(player), true, "a 11 todavía falta")
			Analytics.sampleArrival(player, s, Vector3.new(0, 3, -36), entrance, 10)
		end, joined())
		t.eq(arrivalSteps(calls), "1,2,3")
	end,
	["en el pozo no se mide la llegada al spawn"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			s.pit = 1
			s.backpack.used = 4
			Analytics.sampleArrival(player, s, Vector3.new(0, 3, 0), nil, 10)
			Analytics.sampleArrival(player, s, Vector3.new(500, 3, 0), nil, 10)
		end, joined())
		t.eq(arrivalSteps(calls), "1")
	end,
	["durante un viaje no se mide nada"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			Analytics.sampleArrival(player, s, Vector3.new(0, 3, 0), nil, 10)
			s.travelling = true
			Analytics.sampleArrival(player, s, Vector3.new(500, 3, 0), nil, 10)
		end, joined())
		t.eq(arrivalSteps(calls), "1")
	end,
	["estar en el spawn con mineral es haber vuelto"] = function(t)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			s.backpack.used = 4
			Analytics.sampleArrival(player, s, Vector3.new(0, 3, 0), nil, 10)
		end, joined())
		t.eq(arrivalSteps(calls), "1,7")
	end,
	["el embudo Llegada completo manda cada paso una sola vez"] = function(t)
		local entrance = Vector3.new(0, 3, -45)
		local calls = capture(function(player, s)
			Analytics.join(player, s)
			for _ = 1, 2 do
				Analytics.sampleArrival(player, s, Vector3.new(0, 3, 0), entrance, 10)
				Analytics.sampleArrival(player, s, Vector3.new(0, 3, -40), entrance, 10)
				Analytics.enteredMine(player, s)
				s.pit = 1
				Analytics.hitBlock(player, s, false)
				Analytics.hitBlock(player, s, true)
				s.backpack.used = 3
				s.pit = nil
				Analytics.sampleArrival(player, s, Vector3.new(0, 3, 0), entrance, 10)
				Analytics.sold(player, s, 5)
				s.backpack.used = 0
			end
			t.eq(Analytics.arrivalPending(player), false, "después de vender ya no se mide")
		end, joined())
		local names = {}
		for _, c in ofFunnel(calls, "Llegada") do
			table.insert(names, c.args[4] .. " " .. c.args[5])
		end
		t.eq(
			table.concat(names, ", "),
			"1 Cargó la partida, 2 Se movió, 3 Llegó a la entrada, 4 Entró a la mina, 5 Golpeó un bloque, 6 Primer mineral, 7 Volvió con mineral, 8 Primera venta"
		)
		local steps = {}
		for _, c in ofKind(calls, "Onboarding") do
			table.insert(steps, c.args[2])
		end
		t.eq(table.concat(steps, ","), "1,2,3,4", "el embudo de inicio sigue con sus pasos")
	end,
	["la ronda 10 en adelante se junta"] = function(t)
		t.eq(Analytics.roundLabel(0), "Ronda - 1")
		t.eq(Analytics.roundLabel(8), "Ronda - 9")
		t.eq(Analytics.roundLabel(9), "Ronda - 10+")
		t.eq(Analytics.roundLabel(40), "Ronda - 10+")
	end,
	["parkourDone manda el tiempo y el tipo"] = function(t)
		local calls = capture(function(player, s)
			Analytics.parkourDone(player, s, 2, 41236, true)
			Analytics.parkourDone(player, s, 2, 39000, false)
		end, joined())
		local custom = ofKind(calls, "Custom")
		t.eq(#custom, 2)
		t.eq(custom[1].args[2], "ParkourTerminado")
		t.near(custom[1].args[3], 41.24, 1e-6)
		t.eq(custom[1].args[4][F1], "Pozo - 2")
		t.eq(custom[1].args[4][F2], "Tipo - Primera vez")
		t.eq(custom[2].args[4][F2], "Tipo - Repetición")
	end,
	bossEvents = function(t)
		local calls = capture(function(player, s)
			Analytics.bossStart(player, s, 5)
			Analytics.bossRetry(player, s, 5, 2)
			Analytics.bossDone(player, s, 5, 85113, true)
		end, joined())
		local custom = ofKind(calls, "Custom")
		t.eq(#custom, 3)
		t.eq(custom[1].args[2], "JefeIntento")
		t.eq(custom[1].args[4][F1], "Pozo - 5")
		t.eq(custom[2].args[2], "JefeFaseRepetida")
		t.eq(custom[2].args[4][F2], "Fase - 2")
		t.eq(custom[3].args[2], "JefeVencido")
		t.near(custom[3].args[3], 85.11, 1e-6)
		t.eq(custom[3].args[4][F2], "Tipo - Primera vez")
	end,
	["las caídas se juntan y se mandan al vaciar"] = function(t)
		local calls = capture(function(player, s)
			Analytics.parkourFall(player, s, 3)
			Analytics.parkourFall(player, s, 3)
			Analytics.parkourFall(player, s, 3)
			Analytics.flushFalls()
		end, joined())
		local custom = ofKind(calls, "Custom")
		t.eq(#custom, 1)
		t.eq(custom[1].args[2], "ParkourCaida")
		t.eq(custom[1].args[3], 3)
		t.eq(custom[1].args[4][F1], "Pozo - 3")
	end,
	["en modo prueba el parkour no manda nada"] = function(t)
		local s = joined()
		s.testMode = true
		local calls = capture(function(player, st)
			Analytics.parkourDone(player, st, 1, 30000, true)
			Analytics.parkourFall(player, st, 1)
			Analytics.flushFalls()
		end, s)
		t.eq(#calls, 0)
	end,
	["olvidar al jugador manda sus caídas"] = function(t)
		local calls = {}
		local player = {}
		Analytics.sink = function(kind, args)
			table.insert(calls, { kind = kind, args = args })
		end
		Analytics.parkourFall(player :: any, joined(), 4)
		Analytics.forget(player :: any)
		Analytics.sink = nil
		t.eq(#calls, 1)
		t.eq(calls[1].args[3], 1)
	end,
	["cada paso de pedir opinión manda su evento"] = function(t)
		for action, label in { shown = "Vista", open = "Opinar", later = "Ahora no", menu = "Menu" } do
			local custom = ofKind(capture(function(player, s)
				Analytics.feedback(player, s, action)
			end, joined()), "Custom")
			t.eq(#custom, 1, action)
			t.eq(custom[1].args[2], "Opinion")
			t.eq(custom[1].args[3], 1)
			t.eq(custom[1].args[4][F1], "Accion - " .. label)
		end
	end,
	["pedir opinión no manda nada en modo prueba ni con una acción desconocida"] = function(t)
		local s = joined()
		t.eq(#capture(function(player, st)
			Analytics.feedback(player, st, "otra")
		end, s), 0)
		s.testMode = true
		t.eq(#capture(function(player, st)
			Analytics.feedback(player, st, "shown")
		end, s), 0)
	end,
	["la venta con el pase se distingue de la del puesto y cuenta como primera venta"] = function(t)
		local calls = capture(function(player, st)
			st.money = 30
			Analytics.sold(player, st, 30, true)
		end, joined())
		local eco = ofKind(calls, "Economy")
		t.eq(#eco, 1)
		t.eq(eco[1].args[7], "Venta_Express")
		t.eq(eco[1].args[6], "Shop")
		local plain = capture(function(player, st)
			Analytics.join(player, st)
			Analytics.sold(player, st, 30)
		end, joined())
		local express = capture(function(player, st)
			Analytics.join(player, st)
			Analytics.sold(player, st, 30, true)
		end, joined())
		t.eq(#ofKind(express, "Onboarding"), #ofKind(plain, "Onboarding"))
		t.eq(arrivalSteps(express), arrivalSteps(plain))
	end,
	["el pase registra si se vio, se abrió y se compró"] = function(t)
		for action, label in { shown = "Vista", open = "Abrir", bought = "Comprar" } do
			local custom = ofKind(capture(function(player, st)
				t.eq(Analytics.passOffer(player, st, action), true)
			end, joined()), "Custom")
			t.eq(#custom, 1, action)
			t.eq(custom[1].args[2], "PaseVenta")
			t.eq(custom[1].args[4][F1], "Accion - " .. label)
		end
	end,
	["el pase no registra acciones desconocidas ni en modo prueba"] = function(t)
		local s = joined()
		t.eq(#capture(function(player, st)
			t.eq(Analytics.passOffer(player, st, "otra"), false)
			t.eq(Analytics.passOffer(player, st, 5 :: any), false)
		end, s), 0)
		s.testMode = true
		t.eq(#capture(function(player, st)
			Analytics.passOffer(player, st, "shown")
		end, s), 0)
	end,
	["los bloques especiales registran lo que pagan"] = function(t)
		local Special = require(Server.SpecialBlocks)
		local calls = capture(function(player, s)
			for _, kind in { "Gold", "Crystal", "Rainbow" } do
				local report = { hits = {} }
				Special.reward(s, "Roca", kind, 100, report)
				Analytics.specialPaid(player, s, report)
			end
			t.eq(s.money, 4)
			t.eq(s.crystals, 1)
		end)
		local eco = ofKind(calls, "Economy")
		t.eq(#eco, 2, "el arcoíris no paga")
		t.eq(eco[1].args[2], Enum.AnalyticsEconomyFlowType.Source)
		t.eq(eco[1].args[3], "Monedas")
		t.eq(eco[1].args[4], 4)
		t.eq(eco[1].args[5], 4, "saldo")
		t.eq(eco[1].args[6], "Gameplay")
		t.eq(eco[1].args[7], "Bloque_Dorado")
		t.eq(eco[2].args[3], "Cristales")
		t.eq(eco[2].args[4], 1)
		t.eq(eco[2].args[5], 1)
		t.eq(eco[2].args[7], "Bloque_Cristal")
	end,
	["el cofre enterrado y la misión se registran por separado con su saldo"] = function(t)
		local calls = capture(function(player, s)
			s.money = 125
			s.crystals = 7
			Analytics.quickPaid(player, s, { completed = 2, coins = 25, crystals = 1, chest = 60, gem = true })
		end)
		local eco = ofKind(calls, "Economy")
		t.eq(#eco, 4)
		local seen = {}
		for _, c in eco do
			t.eq(c.args[2], Enum.AnalyticsEconomyFlowType.Source)
			t.eq(c.args[6], "Gameplay")
			table.insert(seen, table.concat({ c.args[3], c.args[7], c.args[4], c.args[5] }, " "))
		end
		t.eq(
			table.concat(seen, ", "),
			"Monedas Cofre_Enterrado 60 100, Monedas Mision_Rapida 25 125, Cristales Cofre_Enterrado 1 6, Cristales Mision_Rapida 1 7"
		)
	end,
	["sin premio no se registra nada"] = function(t)
		t.eq(#capture(function(player, s)
			Analytics.quickPaid(player, s, nil)
			Analytics.quickPaid(player, s, { completed = 0, coins = 0, crystals = 0 })
			Analytics.specialPaid(player, s, { hits = {} })
		end), 0)
	end,
	["los premios de excavar en modo prueba no se registran"] = function(t)
		local s = joined()
		s.testMode = true
		t.eq(#capture(function(player, st)
			Analytics.quickPaid(player, st, { completed = 1, coins = 15, crystals = 1 })
			Analytics.specialPaid(player, st, { hits = {}, reward = "Gold", bonus = 4 })
		end, s), 0)
	end,
	["lo registrado al excavar suma lo mismo que recibe el jugador"] = function(t)
		local Dig = require(Server.Excavation)
		local s = joined()
		s.pit = 1
		local calls = capture(function(player, st)
			for _ = 1, 4 do -- el cuarto cofre trae cristal
				Analytics.quickPaid(player, st, Dig.mined(st, Vector3.zero, "Roca", false, st.quests.need, true))
				Analytics.quickPaid(player, st, Dig.mined(st, Vector3.zero, "Roca", true, 1, true))
				Analytics.quickPaid(player, st, Dig.action(st, "sold"))
				Analytics.quickPaid(player, st, Dig.action(st, "upgrade"))
			end
		end, s)
		local sum = { Monedas = 0, Cristales = 0 }
		for _, c in ofKind(calls, "Economy") do
			sum[c.args[3]] += c.args[4]
		end
		t.truthy(s.money > 0 and s.crystals > 0)
		t.eq(sum.Monedas, s.money)
		t.eq(sum.Cristales, s.crystals)
	end,
	["ganar un emblema manda su evento y no toca los embudos"] = function(t)
		local s = joined()
		local calls = capture(function(player, st)
			Analytics.achievement(player, st, "Inicio_Mina", false)
			Analytics.achievement(player, st, "Inicio_Venta", true)
		end, s)
		t.eq(#calls, 2)
		t.eq(calls[1].kind, "Custom")
		t.eq(calls[1].args[2], "EmblemaGanado")
		t.eq(calls[1].args[4][F1], "Emblema - Inicio_Mina")
		t.eq(calls[1].args[4][F2], "Tipo - Al momento")
		t.eq(calls[2].args[4][F2], "Tipo - Partida anterior")
	end,
}
