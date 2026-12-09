local Shared = game:GetService("ReplicatedStorage").Shared
local MuseumConfig = require(Shared.MuseumConfig)
local Museum = require(Shared.Museum)
local Backpack = require(Shared.Backpack)

local function bpWith(counts: { [string]: number })
	local bp = Backpack.new(10000)
	for ore, n in counts do
		bp.counts[ore] = n
		bp.used += n
	end
	return bp
end

local Server = game:GetService("ServerScriptService").Server
local MuseumService = require(Server.MuseumService)
local PlayerState = require(Server.PlayerState)

local function loaded(counts: { [string]: number })
	local s = PlayerState.new(1)
	s.saveEnabled = true
	for ore, n in counts do
		s.backpack.counts[ore] = n
		s.backpack.used += n
	end
	return s
end

return {
	["servicio: mientras carga el guardado no deposita"] = function(t)
		local s = loaded({ Roca = 10 })
		s.saveEnabled = false
		t.eq(MuseumService.deposit(s, "Mon_P01"), nil)
		t.eq(s.backpack.counts.Roca, 10)
		t.eq(next(s.museum), nil)
	end,
	["servicio: ids inválidos no hacen nada"] = function(t)
		local s = loaded({ Roca = 10 })
		t.eq(MuseumService.deposit(s, "Nope"), nil)
		t.eq(MuseumService.deposit(s, 5), nil)
		t.eq(s.backpack.counts.Roca, 10)
		t.eq(s.permDirty, false)
	end,
	["servicio: deposita, guarda y avisa al terminar"] = function(t)
		local s = loaded({ Roca = 400, Cobre = 180, Hierro = 49 })
		local moved, done = MuseumService.deposit(s, "Mon_P01")
		t.eq((moved :: any).Roca, 350)
		t.eq(done, false)
		t.eq(s.permDirty, true)
		t.eq(s.museum.Mon_P01.Hierro, 49)
		s.backpack.counts.Hierro = 1
		s.backpack.used += 1
		local _, done2 = MuseumService.deposit(s, "Mon_P01")
		t.eq(done2, true)
		s.permDirty = false
		local again, done3 = MuseumService.deposit(s, "Mon_P01")
		t.eq(next(again :: any), nil)
		t.eq(done3, false)
		t.eq(s.permDirty, false)
		t.eq(s.backpack.counts.Roca, 50)
	end,
	["hay 10 monumentos con 3 minerales y las recetas de la especificación"] = function(t)
		t.eq(#MuseumConfig.Monuments, 10)
		for i, m in MuseumConfig.Monuments do
			t.eq(m.pit, i)
			t.eq(#m.recipe, 3)
			t.eq(MuseumConfig.byId[m.id], m)
		end
		local p1 = MuseumConfig.byId.Mon_P01
		t.eq(p1.name, "El Primer Pico")
		t.eq(p1.model, "Monument_P01")
		t.eq(p1.recipe[1].ore, "Roca"); t.eq(p1.recipe[1].amount, 350)
		t.eq(p1.recipe[2].ore, "Cobre"); t.eq(p1.recipe[2].amount, 180)
		t.eq(p1.recipe[3].ore, "Hierro"); t.eq(p1.recipe[3].amount, 50)
		local p10 = MuseumConfig.byId.Mon_P10
		t.eq(p10.name, "Corona del Cosmos")
		t.eq(p10.recipe[1].ore, "Meteorito"); t.eq(p10.recipe[1].amount, 240)
		t.eq(p10.recipe[2].ore, "CristalAstral"); t.eq(p10.recipe[2].amount, 120)
		t.eq(p10.recipe[3].ore, "Singularidad"); t.eq(p10.recipe[3].amount, 25)
	end,
	["depositar saca solo lo que falta y deja el resto"] = function(t)
		local bp = bpWith({ Roca = 400, Cobre = 10, Oro = 3 })
		local progress = {}
		local moved = Museum.deposit(progress, MuseumConfig.byId.Mon_P01, bp)
		t.eq(moved.Roca, 350)
		t.eq(moved.Cobre, 10)
		t.eq(moved.Hierro, nil)
		t.eq(bp.counts.Roca, 50)
		t.eq(bp.counts.Cobre, nil)
		t.eq(bp.counts.Oro, 3)
		t.eq(bp.used, 53)
		t.eq(progress.Roca, 350)
		t.eq(progress.Cobre, 10)
	end,
	["un monumento terminado no saca nada"] = function(t)
		local mon = MuseumConfig.byId.Mon_P01
		local progress = { Roca = 350, Cobre = 180, Hierro = 50 }
		local bp = bpWith({ Roca = 5 })
		t.eq(Museum.isDone(progress, mon), true)
		t.eq(next(Museum.deposit(progress, mon, bp)), nil)
		t.eq(bp.counts.Roca, 5)
		t.eq(bp.used, 5)
		t.eq(Museum.isDone({ Roca = 350 }, mon), false)
	end,
	["porcentaje sobre el total de la receta"] = function(t)
		local mon = MuseumConfig.byId.Mon_P01
		t.eq(Museum.percent({ Roca = 290 }, mon), 290 / 580)
		t.eq(Museum.percent({}, mon), 0)
	end,
	["sanitize recorta y descarta lo desconocido"] = function(t)
		local s = Museum.sanitize({ Mon_P01 = { Roca = 999, Oro = 5, Cobre = "x", Hierro = 2.7 }, Nope = {} })
		t.eq(s.Mon_P01.Roca, 350)
		t.eq(s.Mon_P01.Oro, nil)
		t.eq(s.Mon_P01.Cobre, nil)
		t.eq(s.Mon_P01.Hierro, 2)
		t.eq(s.Nope, nil)
		t.eq(next(Museum.sanitize("basura")), nil)
	end,
	["el objeto del museo da una vuelta cada 8 s"] = function(t)
		local a = Museum.displayOffset(1.3, 4).LookVector
		local b = Museum.displayOffset(9.3, 4).LookVector
		local c = Museum.displayOffset(5.3, 4).LookVector
		t.near((a - b).Magnitude, 0, 1e-4, "no volvió al mismo giro")
		t.truthy((a - c).Magnitude > 1, "a media vuelta mira igual")
	end,
	["el flotado queda entre 0 y 0.3 studs"] = function(t)
		for i = 0, 100 do
			local y = Museum.displayOffset(i / 10, 3).Position.Y
			t.truthy(y >= -1e-6 and y <= 0.3 + 1e-6, "flotado fuera de rango: " .. y)
		end
	end,
	["cada pedestal arranca desfasado"] = function(t)
		local a = Museum.displayOffset(0, 1).LookVector
		local b = Museum.displayOffset(0, 2).LookVector
		t.truthy((a - b).Magnitude > 0.1, "dos pedestales giran igual")
	end,
}
