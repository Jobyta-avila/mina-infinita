-- Menú de Mejoras: los números que enseña son los de Formulas y todas sus piezas tienen dibujo.
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local Shared = game:GetService("ReplicatedStorage").Shared
local Formulas = require(Shared.Formulas)
local Config = require(Shared.Config)
local Sprites = require(Client.VetaSprites)
local UpgradeMenu = require(Client.UpgradeMenu)
local UpgradeView = require(Client.UpgradeView)

local function read(attributes, pit)
	return UpgradeMenu.read(function(name)
		return attributes[name]
	end, pit or 1)
end

return {
	["sin atributos todavía enseña una ronda nueva"] = function(t)
		local data = read({})
		t.eq(data.money, 0); t.eq(data.tier, 1); t.eq(data.lampOwned, false)
		t.eq(data.stats.Power.level, 0); t.eq(data.stats.Power.maxCount, 0)
		t.eq(data.stats.Power.cost, Formulas.upgradeCost(0))
	end,
	["precio y compra Max salen de Formulas"] = function(t)
		local data = read({ Money = 12480, Level_Speed = 31 })
		local n, total = Formulas.maxAffordable("Speed", 31, 12480)
		t.eq(data.stats.Speed.cost, Formulas.upgradeCost(31))
		t.eq(data.stats.Speed.maxCount, n); t.eq(data.stats.Speed.maxTotal, total)
		t.eq(data.stats.Speed.now, "8.2/s"); t.eq(data.stats.Speed.next, "8.4/s")
	end,
	["el Poder incluye el pico y el ritmo"] = function(t)
		t.eq(read({ Level_Power = 38, Tier = 2 }).stats.Power.now, Formulas.formatStat("Power", 40 * 2 * Config.MiningSpeed))
	end,
	["Velocidad en su tope no tiene siguiente"] = function(t)
		t.eq(read({ Level_Speed = 40, Money = 1e15 }).stats.Speed.next, nil)
	end,
	["el último pico no promete otro"] = function(t)
		t.eq(read({ Tier = #Config.Tiers }).nextPick, nil)
		t.eq(read({ Tier = 1 }).nextPick.pit, 1)
	end,
	["regenerar cuesta lo del pozo elegido"] = function(t)
		t.eq(read({ UnlockedPit = 2 }, 2).regenCost, Formulas.regenCost(2))
	end,
	["cada pico y cada estadística tienen dibujo"] = function(t)
		for tier in Config.Tiers do
			t.truthy(Sprites["pico_" .. tier] ~= nil)
		end
		for _, stat in UpgradeView.Stats do
			t.truthy(Sprites[stat.icon] ~= nil)
			t.truthy(Config.Upgrades[stat.id] ~= nil)
		end
	end,
}
