--!strict
local Shared = game:GetService("ReplicatedStorage").Shared
local MineEvents = require(Shared.MineEvents)
local cfg = require(Shared.Config).MineEvents

local EVERY = cfg.Every
-- Primer segundo de un evento de ese tipo.
local function startOf(kind: string): number
	return EVERY * (table.find(cfg.Order, kind) :: number - 1)
end
local function view(over: { [string]: any }?): MineEvents.View
	local v: any = { pit = 3, unlocked = 3, hold = false, progress = nil }
	for key, value in over or {} do
		v[key] = value
	end
	return v
end
local function progress(kind: string, broken: number, total: number, pit: number?): MineEvents.Progress
	return { id = startOf(kind) / EVERY, pit = pit or 3, broken = broken, total = total, shakes = 1 }
end

return {
	["los tres eventos se turnan cada 5 minutos y vuelven a los 15"] = function(t)
		for i, kind in { "Temblor", "Apagon", "Geodas", "Temblor" } do
			local event = MineEvents.at((i - 1) * EVERY + 5) :: MineEvents.Event
			t.eq(event.kind, kind)
			t.eq(event.phase, "During")
			t.eq(event.id, i - 1)
			t.near(event.left, 55, 1e-6)
			t.near(event.elapsed, 5, 1e-6)
		end
	end,
	["avisa 15 segundos antes con el número del que viene"] = function(t)
		t.eq(MineEvents.at(EVERY - 15.1), nil)
		local event = MineEvents.at(EVERY - 15) :: MineEvents.Event
		t.eq(event.phase, "Before")
		t.eq(event.kind, "Apagon")
		t.eq(event.id, 1)
		t.near(event.left, 15, 1e-6)
		t.eq((MineEvents.at(EVERY) :: MineEvents.Event).id, 1)
	end,
	["dura 60 segundos exactos y luego no hay nada"] = function(t)
		t.eq((MineEvents.at(59.9) :: MineEvents.Event).phase, "During")
		t.eq(MineEvents.at(60), nil)
		t.eq(MineEvents.at(200), nil)
	end,
	["con la hora real de un servidor también cuadra"] = function(t)
		local start = 5966700 * EVERY -- una hora de 2026
		local event = MineEvents.at(start + 0.5) :: MineEvents.Event
		t.eq(event.kind, cfg.Order[5966700 % 3 + 1])
		t.near(event.left, 59.5, 1e-3)
	end,
	["las sacudidas tocan a los 0, 20 y 40 segundos"] = function(t)
		t.eq(MineEvents.shakesDue(0), 1)
		t.eq(MineEvents.shakesDue(19.9), 1)
		t.eq(MineEvents.shakesDue(20), 2)
		t.eq(MineEvents.shakesDue(59), 3)
	end,
	["el avance va y vuelve por el atributo, y la basura da nil"] = function(t)
		local p = MineEvents.decode(MineEvents.encode({ id = 5966700, pit = 3, broken = 5, total = 12, shakes = 2 })) :: MineEvents.Progress
		t.eq(p.id, 5966700)
		t.eq(p.pit, 3)
		t.eq(p.broken, 5)
		t.eq(p.total, 12)
		t.eq(p.shakes, 2)
		t.eq(MineEvents.encode(nil), "")
		for _, bad in { "", "1:2:3", "a:b:c:d:e", 7 } :: { any } do
			t.eq(MineEvents.decode(bad), nil)
		end
		t.eq(MineEvents.decode(nil), nil)
	end,
	["el aviso dice otra cosa en el pozo que en la superficie"] = function(t)
		local event = MineEvents.at(EVERY - 12)
		local inside = MineEvents.sign(event, view()) :: MineEvents.Sign
		t.eq(inside.title, "Apagón")
		t.eq(inside.text, "Ya casi empieza")
		t.eq(inside.right, "12 s")
		t.near(inside.fraction, 0.8, 1e-6)
		t.eq(inside.during, false)
		local v = view()
		v.pit = nil
		t.eq((MineEvents.sign(event, v) :: MineEvents.Sign).text, "¡Vuelve a tu pozo!")
	end,
	["durante el evento dice qué hacer y cuántos van"] = function(t)
		local s = MineEvents.sign(MineEvents.at(startOf("Temblor") + 26), view({ progress = progress("Temblor", 5, 12) })) :: MineEvents.Sign
		t.eq(s.text, "Rompe lo agrietado")
		t.eq(s.right, "5 / 12")
		t.near(s.fraction, 34 / 60, 1e-6)
		t.eq(s.hurry, false)
		t.eq(s.done, false)
		local last = MineEvents.sign(MineEvents.at(startOf("Geodas") + 52), view({ progress = progress("Geodas", 2, 2) })) :: MineEvents.Sign
		t.eq(last.text, "¡Completo!")
		t.eq(last.hurry, true)
		t.eq(last.done, true)
	end,
	["en la superficie manda al pozo donde empezó"] = function(t)
		local v = view({ progress = progress("Apagon", 3, 8, 4) })
		v.pit = nil
		local s = MineEvents.sign(MineEvents.at(startOf("Apagon") + 30), v) :: MineEvents.Sign
		t.eq(s.text, "¡Vuelve al Pozo 4!")
		t.eq(s.right, "3 / 8")
		v.progress = progress("Apagon", 8, 8, 4)
		t.eq(MineEvents.sign(MineEvents.at(startOf("Apagon") + 30), v), nil, "ya lo terminó")
		v.progress = nil
		t.eq((MineEvents.sign(MineEvents.at(startOf("Apagon") + 49), v) :: MineEvents.Sign).right, "11 s")
		t.eq(MineEvents.sign(MineEvents.at(startOf("Apagon") + 51), v), nil, "ya no da tiempo")
	end,
	["sin letrero: Pozo 1, sin abrir el 2, en la caverna, otro pozo o evento cerrado"] = function(t)
		local before, during = MineEvents.at(EVERY - 5), MineEvents.at(5)
		local mine = progress("Temblor", 1, 12)
		for _, over in { { pit = 1 }, { unlocked = 1 }, { hold = true } } :: { any } do
			over.progress = mine
			t.eq(MineEvents.sign(before, view(over)), nil)
			t.eq(MineEvents.sign(during, view(over)), nil)
		end
		t.eq(MineEvents.sign(nil, view()), nil)
		t.eq(MineEvents.sign(during, view()), nil, "todavía sin evento propio")
		t.eq(MineEvents.sign(during, view({ progress = progress("Temblor", 1, 12, 4) })), nil, "el evento es de otro pozo")
		t.eq(MineEvents.sign(during, view({ progress = progress("Temblor", 1, 12, 0) })), nil, "cerrado")
		local old = progress("Temblor", 1, 12)
		old.id = 99
		t.eq(MineEvents.sign(during, view({ progress = old })), nil, "avance de otro evento")
	end,
	["solo oscurece el pozo donde toca el apagón"] = function(t)
		local at = MineEvents.at(startOf("Apagon") + 5)
		local mine = progress("Apagon", 0, 8)
		t.eq(MineEvents.dark(at, view({ progress = mine })), true)
		t.eq(MineEvents.dark(at, view()), false)
		t.eq(MineEvents.dark(at, view({ progress = mine, pit = 2 })), false)
		t.eq(MineEvents.dark(at, view({ progress = mine, hold = true })), false)
		t.eq(MineEvents.dark(MineEvents.at(startOf("Apagon") - 5), view({ progress = mine })), false)
		t.eq(MineEvents.dark(MineEvents.at(startOf("Temblor") + 5), view({ progress = progress("Temblor", 0, 12) })), false)
		local v = view({ progress = mine })
		v.pit = nil
		t.eq(MineEvents.dark(at, v), false)
	end,
}
