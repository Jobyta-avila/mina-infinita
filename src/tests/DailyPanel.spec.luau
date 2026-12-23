-- Menú Recompensa diaria: los estados de los 7 días salen de DailyReward con DailyLast/DailyStreak, como en la
-- ventana anterior, y todas sus piezas tienen dibujo.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Shared = game:GetService("ReplicatedStorage").Shared
local DailyReward = require(Shared.DailyReward)
local Sprites = require(Client.VetaSprites)
local DailyPanel = require(Client.DailyPanel)

local TODAY = 20000
local NOW = TODAY * DailyReward.DaySeconds + 3600 * 17 + 60 * 48 -- 17:48 UTC: faltan 6 h 12 min

local function states(data)
	local out = {}
	for _, d in data.days do
		table.insert(out, d.state)
	end
	return table.concat(out, ",")
end

return {
	["siete días con los premios de siempre"] = function(t)
		local data = DailyPanel.read({ last = TODAY - 1, streak = 3, now = NOW, crystals = 26 })
		t.eq(#data.days, 7)
		for i, d in data.days do
			t.eq(d.day, i); t.eq(d.amount, DailyReward.Rewards[i])
		end
		t.eq(data.days[7].icon, "dia_geoda"); t.eq(data.crystals, 26)
	end,
	["premio de hoy: lo cobrado, hoy y lo que falta"] = function(t)
		local data = DailyPanel.read({ last = TODAY - 1, streak = 3, now = NOW, crystals = 0 })
		t.eq(data.next, 4); t.eq(data.ready, true); t.eq(data.lost, false)
		t.eq(states(data), "done,done,done,today,future,future,future")
		t.eq(data.days[4].isToday, true)
	end,
	["ya cobraste hoy: cuánto falta y qué toca mañana"] = function(t)
		local data = DailyPanel.read({ last = TODAY, streak = 4, now = NOW, crystals = 0 })
		t.eq(data.next, nil); t.eq(data.tomorrow, 5); t.eq(data.left, "6 h 12 min")
		t.eq(states(data), "done,done,done,done,future,future,future")
		t.eq(data.days[4].isToday, true); t.eq(data.days[5].isTomorrow, true)
	end,
	["después del día 7 empieza otra racha"] = function(t)
		local done = DailyPanel.read({ last = TODAY, streak = 7, now = NOW, crystals = 0 })
		t.eq(done.tomorrow, 1); t.eq(states(done), "done,done,done,done,done,done,done"); t.eq(done.days[1].isTomorrow, false)
		local again = DailyPanel.read({ last = TODAY - 1, streak = 7, now = NOW, crystals = 0 })
		t.eq(again.next, 1); t.eq(again.lost, false)
	end,
	["faltaste un día: vuelve al día 1 y lo dice"] = function(t)
		local data = DailyPanel.read({ last = TODAY - 3, streak = 5, now = NOW, crystals = 0 })
		t.eq(data.next, 1); t.eq(data.lost, true)
		t.eq(states(data), "today,future,future,future,future,future,future")
		local first = DailyPanel.read({ last = 0, streak = 0, now = NOW, crystals = 0 })
		t.eq(first.next, 1); t.eq(first.lost, false)
	end,
	["sin perfil no hay premio ni racha"] = function(t)
		local data = DailyPanel.read({ last = nil, streak = nil, now = NOW, crystals = 0 })
		t.eq(data.ready, false); t.eq(data.next, nil)
		t.eq(states(data), "future,future,future,future,future,future,future")
	end,
	["la ventana no se abre sola a un jugador nuevo antes de su primera venta"] = function(t)
		local new = { prestiges = 0, unlockedPit = 1, roundEarned = 0, inPit = false, used = 0 }
		t.eq(DailyPanel.autoOpens(new), false, "recién llegado")
		new.inPit, new.used = true, 5
		t.eq(DailyPanel.autoOpens(new), false, "minando")
		new.roundEarned = 15
		t.eq(DailyPanel.autoOpens(new), false, "cobró una misión rápida en el pozo")
		new.inPit = false
		t.eq(DailyPanel.autoOpens(new), false, "volvió con mineral y falta venderlo")
		new.used, new.roundEarned = 0, 40
		t.eq(DailyPanel.autoOpens(new), true, "ya vendió")
	end,
	["a quien ya avanzó se le abre sola como siempre"] = function(t)
		t.eq(DailyPanel.autoOpens({ prestiges = 1, unlockedPit = 1, roundEarned = 0, inPit = false, used = 0 }), true, "con prestigio")
		t.eq(DailyPanel.autoOpens({ prestiges = 0, unlockedPit = 2, roundEarned = 0, inPit = true, used = 9 }), true, "con el Pozo 2")
	end,
	["el tiempo que falta se escribe corto"] = function(t)
		t.eq(DailyPanel.timeLeft(30), "menos de 1 min")
		t.eq(DailyPanel.timeLeft(12 * 60 + 5), "12 min")
		t.eq(DailyPanel.timeLeft(3600 + 60), "1 h 1 min")
	end,
	["todas las piezas del menú tienen dibujo"] = function(t)
		for _, n in { "dia_poco", "dia_medio", "dia_mucho", "dia_geoda", "CasillaCobrada", "CasillaCobradaM", "CasillaHoy", "CasillaHoyM", "CasillaFutura", "CasillaFuturaM", "CasillaAro", "CasillaAroM", "MarcaCobrado", "Rayos", "PlacaAncha", "ico_daily", "ico_crystal", "VentanaAltaM", "VentanaM", "Ventana" } do
			t.truthy(Sprites[n] ~= nil, n)
		end
	end,
}
