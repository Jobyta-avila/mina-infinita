-- Menú Teletransportar: los destinos y sus estados salen de Config.Pits y de UnlockedPit, como en el menú anterior,
-- y todas sus piezas tienen dibujo.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Sprites = require(Client.VetaSprites)
local TravelMenu = require(Client.TravelMenu)

local function status(o)
	local s = { unlocked = 4, prestiges = 6, tier = 4, pit = 0, deepest = { 17, 30, 30, 17 }, wait = 0 }
	for k, v in o or {} do
		s[k] = v
	end
	return s
end

return {
	["spawn, cada pozo y el que aún no existe, en orden"] = function(t)
		local data = TravelMenu.read(status())
		t.eq(#data.dests, #Config.Pits + 1)
		t.eq(data.dests[1].id, "go-spawn"); t.eq(data.dests[1].pit, 0); t.eq(data.dests[1].state, "go")
		for index, def in Config.Pits do
			local d = data.dests[index + 1]
			t.eq(d.id, "go-" .. index); t.eq(d.pit, index); t.eq(d.name, def.name)
		end
		t.eq(data.opened, 4)
	end,
	["abiertos hasta UnlockedPit; el siguiente dice qué falta"] = function(t)
		local data = TravelMenu.read(status())
		for i = 1, 4 do
			t.eq(data.dests[i + 1].state, "go")
		end
		local p5 = data.dests[6]
		t.eq(p5.state, "next"); t.eq(p5.need, Config.Pits[5].minPrestiges or 0)
		t.eq(data.dests[7].state, "locked")
		t.eq(data.dests[#data.dests].state, "soon") -- el Pozo 11 no tiene minerales
		t.eq(data.dests[#data.dests].emblem, nil)
	end,
	["la capa más honda nunca baja de 1 y el aviso de Tier no bloquea"] = function(t)
		local data = TravelMenu.read(status({ deepest = {}, tier = 3 }))
		t.eq(data.dests[2].deepest, 1)
		t.eq(data.dests[5].state, "go"); t.eq(data.dests[5].tier, Config.Pits[4].minTier)
		t.eq(data.dests[4].tier, nil)
	end,
	["dónde estás y la espera"] = function(t)
		local data = TravelMenu.read(status({ pit = 3, wait = 4 }))
		t.eq(data.dests[1].here, false); t.eq(data.dests[4].here, true); t.eq(data.wait, 4)
		t.eq(TravelMenu.read(status()).dests[1].here, true)
	end,
	["todas las piezas del menú tienen dibujo"] = function(t)
		local data = TravelMenu.read(status({ unlocked = 10 }))
		for _, d in data.dests do
			if d.emblem then
				t.truthy(Sprites[d.emblem] ~= nil, d.emblem)
			end
		end
		for _, n in { "Estratos", "EstratosM", "Casilla", "CasillaM", "CasillaSel", "CasillaSelM", "CasillaAro", "CasillaAroM", "CaraOroM", "BaseOroM", "CaraGrisM", "BaseGrisM", "Candado", "PlacaAncha", "MarcaTurquesa", "Halo", "ico_portal" } do
			t.truthy(Sprites[n] ~= nil, n)
		end
	end,
}
