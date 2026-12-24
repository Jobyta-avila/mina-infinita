-- Menú Álbum de Reliquias: lo que decide RelicAlbum.read con los atributos del jugador (Relics, RelicCount, Title),
-- y que cada reliquia tenga su dibujo en las láminas.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Shared = game:GetService("ReplicatedStorage").Shared
local RelicConfig = require(Shared.RelicConfig)
local Sprites = require(Client.VetaSprites)
local RelicAlbum = require(Client.RelicAlbum)

local function ids(pit: number, n: number): { string }
	local out = {}
	for i = 1, n do
		table.insert(out, string.format("Relic_P%02d_%d", pit, i))
	end
	return out
end

local function status(list: { string }, title: string?, tab: number, unseen: { [number]: boolean }?)
	return { relics = table.concat(list, ","), count = #list, title = title, tab = tab, unseen = unseen or {} }
end

return {
	["diez pozos y la Leyenda, con lo hallado en cada uno"] = function(t)
		local list = ids(1, 4)
		table.move(ids(2, 2), 1, 2, #list + 1, list)
		local data = RelicAlbum.read(status(list, nil, 2))
		t.eq(#data.tabs, 11); t.eq(data.count, 6); t.eq(data.total, 40)
		t.eq(data.tabs[1].found, 4); t.eq(data.tabs[1].complete, true)
		t.eq(data.tabs[2].found, 2); t.eq(data.tabs[2].complete, false)
		t.eq(data.tabs[11].locked, true); t.eq(data.tabs[11].found, 6)
		t.eq(data.pitName, "Pozo 2 · Caverna Cristalina")
	end,
	["cuatro vitrinas del pozo abierto: halladas y por descubrir"] = function(t)
		local data = RelicAlbum.read(status({ "Relic_P03_1", "Relic_P03_4" }, nil, 3))
		t.eq(#data.cards, 4)
		t.eq(data.cards[1].found, true); t.eq(data.cards[2].found, false); t.eq(data.cards[4].found, true)
		t.eq(data.cards[1].name, RelicConfig.byId["Relic_P03_1"].name)
		t.eq(data.cards[4].rarity, RelicConfig.byId["Relic_P03_4"].rarity)
	end,
	["título del pozo: falta, se puede equipar o ya está puesto"] = function(t)
		local half = RelicAlbum.read(status(ids(4, 3), nil, 4))
		t.eq(half.title.id, "Title_P04"); t.eq(half.title.earned, false); t.eq(half.title.equipped, false)
		local full = RelicAlbum.read(status(ids(4, 4), nil, 4))
		t.eq(full.title.earned, true); t.eq(full.title.equipped, false)
		local worn = RelicAlbum.read(status(ids(4, 4), "Title_P04", 4))
		t.eq(worn.title.equipped, true)
		t.eq(worn.title.style, RelicConfig.titleById["Title_P04"].style)
	end,
	["Leyenda: sin vitrinas, con los 10 títulos de pozo y el legendario con las 40"] = function(t)
		local data = RelicAlbum.read(status(ids(1, 4), "Title_P01", 11))
		t.eq(#data.cards, 0); t.eq(data.title.id, "Title_Legend"); t.eq(data.title.earned, false)
		t.eq(#data.pitTitles, 10); t.eq(data.pitTitles[1].earned, true); t.eq(data.pitTitles[1].equipped, true)
		t.eq(data.pitTitles[2].earned, false)
		local all = {}
		for pit = 1, 10 do
			table.move(ids(pit, 4), 1, 4, #all + 1, all)
		end
		local done = RelicAlbum.read(status(all, nil, 11))
		t.eq(done.tabs[11].locked, false); t.eq(done.tabs[11].complete, true); t.eq(done.title.earned, true)
	end,
	["aviso de hallazgo nuevo por pestaña y datos raros"] = function(t)
		local data = RelicAlbum.read(status({}, nil, 1, { [5] = true }))
		t.eq(data.tabs[5].unseen, true); t.eq(data.tabs[1].unseen, false)
		local odd = RelicAlbum.read({ relics = 7, count = "x", title = nil, tab = 99, unseen = {} })
		t.eq(odd.count, 0); t.eq(odd.tab, 11)
		local junk = RelicAlbum.read(status({ "Relic_P99_1", "Relic_P01_1" }, nil, 1))
		t.eq(junk.tabs[1].found, 1)
	end,
	["cada reliquia tiene su dibujo y las vitrinas sus caras"] = function(t)
		for _, relic in RelicConfig.Relics do
			t.truthy(Sprites["rel_" .. string.sub(relic.id, 7)] ~= nil, relic.id)
		end
		for _, name in { "VitrinaComun", "VitrinaRara", "VitrinaMitica", "VitrinaOculta", "GemaPozo", "Rombo", "Peana", "Segmento" } do
			t.truthy(Sprites[name] ~= nil, name)
		end
		for _, name in { "VitrinaComunM", "VitrinaRaraM", "VitrinaMiticaM", "VitrinaOcultaM" } do
			t.truthy(Sprites[name] ~= nil, name)
		end
	end,
	["fragmentos: cada vitrina que falta dice si se arma, cuánto lleva o si pide prestigio"] = function(t)
		local s: any = status({ "Relic_P02_1" }, nil, 2)
		s.fragments, s.prestiges = "1:3,2:14,99:7", 0
		local data = RelicAlbum.read(s)
		t.eq(data.fragments, 14)
		t.eq(data.cards[1].state, "Hallada"); t.eq(data.cards[2].state, "Armar"); t.eq(data.cards[2].cost, 5)
		t.eq(data.cards[3].state, "Armar"); t.eq(data.cards[3].cost, 12); t.eq(data.cards[4].state, "Prestigio")
		s.prestiges = 1
		data = RelicAlbum.read(s)
		t.eq(data.cards[4].state, "Falta"); t.eq(data.cards[4].cost, 20); t.eq(data.cards[4].have, 14)
		s.fragments = "2:20"
		t.eq(RelicAlbum.read(s).cards[4].state, "Armar")
	end,
	["fragmentos: sin contador en la Leyenda ni con el pozo completo, y datos raros valen cero"] = function(t)
		t.eq(RelicAlbum.read(status({}, nil, 11)).fragments, nil)
		t.eq(RelicAlbum.read(status(ids(1, 4), nil, 1)).fragments, nil)
		for _, odd in { 7, "", "x", "1", "1:x", "1:-4", ":" } :: { any } do
			local s: any = status({}, nil, 1)
			s.fragments, s.prestiges = odd, "x"
			local data = RelicAlbum.read(s)
			t.eq(data.fragments, 0, tostring(odd)); t.eq(data.cards[1].state, "Falta"); t.eq(data.cards[4].state, "Prestigio")
		end
	end,
	["el dibujo del fragmento está en las láminas"] = function(t)
		t.truthy(Sprites.ico_fragmento ~= nil)
	end,
}
