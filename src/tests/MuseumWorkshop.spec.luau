-- Menú del Taller del Museo: lo que enseña sale de MuseumConfig y Museum, y todas sus piezas tienen dibujo.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Shared = game:GetService("ReplicatedStorage").Shared
local MuseumConfig = require(Shared.MuseumConfig)
local Sprites = require(Client.VetaSprites)
local MuseumWorkshop = require(Client.MuseumWorkshop)
local MuseumView = require(Client.MuseumView)

local FULL1 = { Roca = 350, Cobre = 180, Hierro = 50 }

return {
	["sin progreso ni mochila no hay nada que depositar"] = function(t)
		local data = MuseumWorkshop.read({}, {}, 0, 225)
		t.eq(#data.monuments, 10); t.eq(data.count, 0); t.eq(data.used, 0); t.eq(data.capacity, 225)
		for pit, mon in data.monuments do
			t.eq(mon.pit, pit); t.eq(mon.moves, 0); t.eq(mon.ratio, 0); t.eq(mon.done, false); t.eq(#mon.ores, 3)
			t.eq(mon.id, MuseumConfig.Monuments[pit].id)
		end
		t.eq(MuseumView.shown(data, nil).pit, 1)
	end,
	["depositar mueve lo que llevas sin pasar lo que falta"] = function(t)
		local museum = { Mon_P02 = { Cuarzo = 180, Amatista = 40 } }
		local bag = { Cuarzo = 64, Amatista = 30, Roca = 12, Plata = 8 }
		local data = MuseumWorkshop.read(museum, bag, 114, 280)
		local p2 = data.monuments[2]
		t.eq(p2.ores[1].have, 180); t.eq(p2.ores[1].need, 300); t.eq(p2.ores[1].add, 64)
		t.eq(p2.ores[2].add, 30); t.eq(p2.ores[3].add, 0); t.eq(p2.ores[3].carry, 0)
		t.eq(p2.moves, 94)
		t.eq(data.monuments[1].moves, 12) -- la Roca va al Primer Pico
		t.eq(data.monuments[3].moves, 8)
		-- Con más de lo que falta, solo entra lo que falta.
		local lots = MuseumWorkshop.read(museum, { Cuarzo = 500 }, 500, 500)
		t.eq(lots.monuments[2].ores[1].add, 120)
		t.eq(lots.monuments[2].moves, 120)
	end,
	["la ficha empieza en el primero que puede recibir algo"] = function(t)
		local museum = { Mon_P01 = FULL1, Mon_P02 = { Cuarzo = 180 } }
		local data = MuseumWorkshop.read(museum, { Cuarzo = 10, Roca = 5 }, 15, 225)
		t.eq(data.count, 1); t.eq(data.monuments[1].done, true); t.eq(data.monuments[1].moves, 0)
		t.eq(MuseumView.shown(data, nil).pit, 2)
		t.eq(MuseumView.shown(data, 7).pit, 7) -- el elegido manda
		-- Sin nada que llevar: el primero sin terminar.
		t.eq(MuseumView.shown(MuseumWorkshop.read(museum, {}, 0, 225), nil).pit, 2)
	end,
	["el progreso cuenta hasta lo pedido"] = function(t)
		local data = MuseumWorkshop.read({ Mon_P01 = { Roca = 350, Cobre = 90 } }, {}, 0, 225)
		t.near(data.monuments[1].ratio, 440 / 580, 1e-6)
	end,
	["los minerales oscuros se aclaran para su barra"] = function(t)
		local data = MuseumWorkshop.read({}, {}, 0, 225)
		for _, mon in data.monuments do
			for _, ore in mon.ores do
				local c = ore.color
				t.truthy(c.R * 0.3 + c.G * 0.59 + c.B * 0.11 >= 0.3)
			end
		end
	end,
	["todas las piezas del menú tienen dibujo"] = function(t)
		for pit = 1, 10 do
			t.truthy(Sprites[string.format("mon_%02d", pit)])
		end
		local data = MuseumWorkshop.read({}, {}, 0, 225)
		for _, mon in data.monuments do
			for _, ore in mon.ores do
				t.truthy(ore.sprite and Sprites[ore.sprite])
			end
		end
		for _, name in { "Casilla", "CasillaSel", "CasillaHecha", "CasillaAro" } do
			t.truthy(Sprites[name]); t.truthy(Sprites[name .. "M"])
		end
		for _, name in { "PlacaAncha", "MarcaOro", "MarcaTurquesa", "Halo", "VentanaAltaM", "VentanaM", "Ventana", "MochilaM" } do
			t.truthy(Sprites[name])
		end
	end,
}
