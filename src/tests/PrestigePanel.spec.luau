-- Menú de Prestigio: lo que enseña sale de Config y Formulas, y todas sus piezas tienen dibujo.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Sprites = require(Client.VetaSprites)
local PrestigePanel = require(Client.PrestigePanel)
local PrestigeView = require(Client.PrestigeView)

local function read(attributes)
	return PrestigePanel.read(function(name)
		return attributes[name]
	end)
end
local function start(data, pit)
	for _, entry in data.starts do
		if entry.pit == pit then
			return entry
		end
	end
	return nil
end

return {
	["sin atributos todavía no deja prestigiar"] = function(t)
		local data = read({})
		t.eq(data.can, false); t.eq(data.crystals, 0); t.eq(data.gain, 0); t.eq(data.bag, false)
		t.eq(data.why, "Llega a la Caverna Cristalina"); t.eq(data.startMoney, "$0"); t.eq(data.startPick, "pico básico")
	end,
	["anuncia los Cristales del pozo siguiente"] = function(t)
		t.eq(read({ UnlockedPit = 3 }).nextPit.crystals, Formulas.crystalsFor(4))
		t.eq(read({ UnlockedPit = #Config.Pits }).nextPit, nil)
		t.eq(read({ UnlockedPit = 3 }).why, "Llega al fondo del Pozo 3 o abre uno nuevo")
	end,
	["la ronda nueva empieza con lo que da el servidor"] = function(t)
		local data = read({ StartPit = 3, Perk_Capital = 4 })
		local expected = Formulas.perkEffect("Capital", 4) + (Config.Pits[3].startMoney or 0)
		t.eq(data.startMoney, Formulas.formatMoney(expected)); t.eq(data.startPick, "pico de acero")
	end,
	["precio y efecto de las mejoras salen de Formulas"] = function(t)
		local perks = read({ Perk_Fuerza = 4, Perk_Capital = 10 }).perks
		t.eq(perks.Fuerza.cost, Formulas.perkCost("Fuerza", 4)); t.eq(perks.Fuerza.now, "×2.6"); t.eq(perks.Fuerza.next, "×3")
		t.eq(perks.Capital.next, nil); t.eq(perks.Capital.now, "$5,000")
		t.eq(perks.Auto.next, nil); t.eq(perks.Auto.now, "Con el botón Auto")
	end,
	["los pozos de inicio se compran en orden y después de llegar"] = function(t)
		local data = read({ StartPit = 2, BestPit = 3 })
		t.eq(start(data, 2).state, "Tuyo"); t.eq(start(data, 3).state, "Comprar"); t.eq(start(data, 4).state, "Orden")
		t.eq(start(data, 3).cost, Formulas.unlockCost(3)); t.eq(start(read({ StartPit = 3, BestPit = 3 }), 4).state, "Llegar")
	end,
	["cada mejora y cada pozo de inicio tienen dibujo"] = function(t)
		local count = 0
		for _, perk in PrestigeView.Perks do
			t.truthy(Sprites[perk.icon] ~= nil); t.truthy(Config.Prestige.Perks[perk.id] ~= nil)
			count += 1
		end
		for _ in Config.Prestige.Perks do
			count -= 1
		end
		t.eq(count, 0)
		for _, entry in read({}).starts do
			t.truthy(Sprites["pico_" .. entry.pick] ~= nil)
		end
	end,
}
