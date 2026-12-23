-- Menú del stand de skins: lo que decide SkinStand.read con los atributos del jugador (Cosmetics y Equipped…), y que
-- cada pieza tenga su dibujo en las láminas.
local HttpService = game:GetService("HttpService")
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Shared = game:GetService("ReplicatedStorage").Shared
local CosmeticConfig = require(Shared.CosmeticConfig)
local Sprites = require(Client.VetaSprites)
local SkinStand = require(Client.SkinStand)

local function read(owned: { string }, worn: { [string]: any }?, tab: string?, selected: { [string]: string }?, prices: { [string]: number }?)
	return SkinStand.read({
		cosmetics = HttpService:JSONEncode(owned), worn = worn or {}, tab = tab or "Hat",
		selected = selected or {}, prices = prices or {},
	})
end

return {
	["tres secciones con cuántas tiene en cada una"] = function(t)
		local data = read({ "Acc_Hat_ClassicMiner", "Pet_Mole", "Pet_QuartzBat" })
		t.eq(#data.tabs, 3); t.eq(data.count, 3); t.eq(data.total, 13)
		t.eq(data.tabs[1].found, 1); t.eq(data.tabs[1].total, 3)
		t.eq(data.tabs[2].found, 0); t.eq(data.tabs[2].total, 4)
		t.eq(data.tabs[3].found, 2); t.eq(data.tabs[3].total, 6)
		t.eq(#data.cards, 3); t.eq(#read({}, nil, "Back").cards, 4); t.eq(#read({}, nil, "Pet").cards, 6)
	end,
	["cada vitrina dice cómo está la pieza"] = function(t)
		local hats = read({ "Acc_Hat_ClassicMiner" }, { Hat = "Acc_Hat_ClassicMiner" })
		t.eq(hats.cards[1].state, "on"); t.eq(hats.cards[1].tag, "Puesto")
		t.eq(hats.cards[2].state, "pass"); t.eq(hats.cards[2].tag, "R$ 99")
		t.eq(hats.cards[3].state, "lock"); t.eq(hats.cards[3].tag, "Llega al Pozo 10")
		local packs = read({ "Acc_Backpack_Explorer" }, {}, "Back")
		t.eq(packs.cards[1].state, "own"); t.eq(packs.cards[1].tag, "Tuya")
		local pets = read({}, {}, "Pet")
		t.eq(pets.cards[1].tag, "Rescátalo en la mina"); t.eq(pets.cards[6].tag, "Vence a Brumito")
	end,
	["un pase sin publicar dice Próximamente"] = function(t)
		local item = CosmeticConfig.byId.Acc_Hat_Explorer
		local before = item.gamePassId
		item.gamePassId = 0
		local data = read({}, {}, "Hat", { Hat = item.id })
		item.gamePassId = before
		t.eq(data.cards[2].state, "soon"); t.eq(data.selected.action, "Próximamente")
	end,
	["el botón: equipar, quitar, comprar o qué falta"] = function(t)
		t.eq(read({ "Pet_Mole" }, {}, "Pet").selected.action, "Equipar")
		local on = read({ "Pet_Mole" }, { Pet = "Pet_Mole" }, "Pet").selected
		t.eq(on.action, "Equipado"); t.eq(on.detail, "Pulsa para quitarlo"); t.eq(on.badge, "Lo llevas puesto")
		local buy = read({}, {}, "Pet", { Pet = "Pet_IceFox" }, { Pet_IceFox = 180 }).selected
		t.eq(buy.action, "Comprar por R$ 180")
		local lock = read({}, {}, "Pet", { Pet = "Pet_MiniBrumito" }).selected
		t.eq(lock.state, "lock"); t.eq(lock.detail, "Vence a Brumito en el Pozo 5")
	end,
	["la elegida: la última, si no la puesta y si no la primera"] = function(t)
		t.eq(read({}).selected.id, "Acc_Hat_ClassicMiner")
		t.eq(read({ "Pet_QuartzBat" }, { Pet = "Pet_QuartzBat" }, "Pet").selected.id, "Pet_QuartzBat")
		t.eq(read({ "Pet_QuartzBat" }, { Pet = "Pet_QuartzBat" }, "Pet", { Pet = "Pet_IceFox" }).selected.id, "Pet_IceFox")
		t.eq(read({}, {}, "Hat", { Hat = "Pet_IceFox" }).selected.id, "Acc_Hat_ClassicMiner")
	end,
	["el probador muestra lo puesto con la elegida en su ranura"] = function(t)
		local worn = { Hat = "Acc_Hat_ClassicMiner", Back = "Acc_Backpack_MagmaTank", Pet = "Pet_Mole" }
		local data = read({ "Acc_Hat_ClassicMiner", "Pet_Mole" }, worn, "Pet", { Pet = "Pet_IceFox" })
		t.eq(data.look.Hat, "Acc_Hat_ClassicMiner"); t.eq(data.look.Pet, "Pet_IceFox")
		t.eq(data.look.Back, "") -- lo que no es suyo no cuenta como puesto
	end,
	["datos raros no rompen el menú"] = function(t)
		for _, raw in { 7, "x", "[1,2]", '["Nada"]', "{}" } do
			local data = SkinStand.read({ cosmetics = raw, worn = { Hat = 5 }, tab = "Nada", selected = {}, prices = {} })
			t.eq(data.count, 0); t.eq(data.tab, "Hat"); t.eq(#data.cards, 3)
		end
	end,
	["cada pieza tiene su dibujo y las vitrinas sus caras"] = function(t)
		for _, item in CosmeticConfig.items do
			t.truthy(Sprites["pz_" .. string.gsub(item.id, "^Acc_", "")] ~= nil, item.id)
		end
		for _, state in { "Puesta", "Tuya", "Venta", "Falta" } do
			for _, q in { "", "M" } do
				t.truthy(Sprites["Skin" .. state .. q] ~= nil, state .. q); t.truthy(Sprites["Franja" .. state .. q] ~= nil, state .. q)
			end
		end
	end,
}
