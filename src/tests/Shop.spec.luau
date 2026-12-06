local Server = game:GetService("ServerScriptService").Server
local ShopService = require(Server.ShopService)
local PlayerState = require(Server.PlayerState)
local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

return {
	["vender cobra y vacía la mochila"] = function(t)
		local s = PlayerState.new(1)
		s.backpack.counts = { Roca = 3, Cobre = 1 }
		s.backpack.used = 4
		t.eq(ShopService.sell(s), 18)
		t.eq(s.money, 18)
		t.eq(s.backpack.used, 0)
	end,
	["comprar una mejora cobra y sube el nivel"] = function(t)
		local s = PlayerState.new(1)
		s.money = 10
		local ok = ShopService.buyUpgrade(s, "Power")
		t.eq(ok, true)
		t.eq(s.money, 0)
		t.eq(s.levels.Power, 1)
	end,
	["con dinero sobre 2^53 comprar una mejora no deja el dinero negativo"] = function(t)
		local s = PlayerState.new(1)
		s.money = 12e15
		local ok = ShopService.buyUpgrade(s, "Power")
		t.eq(ok, true)
		t.eq(s.levels.Power, 1)
		t.truthy(s.money >= 0 and s.money < 12e15, "dinero: " .. tostring(s.money))
	end,
	["con dinero sobre 2^53 comprar Max no deja el dinero negativo"] = function(t)
		local s = PlayerState.new(1)
		s.money = 12e15
		local ok = ShopService.buyUpgradeMax(s, "Power")
		t.eq(ok, true)
		t.truthy(s.levels.Power > 1, "nivel: " .. tostring(s.levels.Power))
		t.truthy(s.money >= 0, "dinero negativo: " .. tostring(s.money))
	end,
	["con dinero sobre 2^63 comprar una mejora cobra y no deja el dinero negativo"] = function(t)
		local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
		local L = 0
		while Formulas.upgradeCost(L) <= 1e5 do
			L += 1
		end
		local s = PlayerState.new(1)
		s.money = 2e19
		s.levels.Power = L
		local ok = ShopService.buyUpgrade(s, "Power")
		t.eq(ok, true)
		t.eq(s.levels.Power, L + 1)
		t.truthy(s.money >= 0 and s.money < 2e19, "dinero: " .. tostring(s.money))
	end,
	["con dinero sobre 2^63 comprar Max cobra y no deja el dinero negativo"] = function(t)
		local Formulas = require(game:GetService("ReplicatedStorage").Shared.Formulas)
		local L = 0
		while Formulas.upgradeCost(L) <= 1e5 do
			L += 1
		end
		local s = PlayerState.new(1)
		s.money = 2e19
		s.levels.Power = L
		local ok = ShopService.buyUpgradeMax(s, "Power")
		t.eq(ok, true)
		t.truthy(s.levels.Power > L + 1, "nivel: " .. tostring(s.levels.Power))
		t.truthy(s.money >= 0 and s.money < 2e19, "dinero: " .. tostring(s.money))
	end,
	["sin dinero suficiente no compra"] = function(t)
		local s = PlayerState.new(1)
		s.money = 5
		local ok, reason = ShopService.buyUpgrade(s, "Power")
		t.eq(ok, false)
		t.eq(reason, "NotEnoughMoney")
		t.eq(s.money, 5)
		t.eq(s.levels.Power, 0)
	end,
	["mejora inventada se rechaza"] = function(t)
		local s = PlayerState.new(1)
		s.money = 1000
		local ok, reason = ShopService.buyUpgrade(s, "Hack")
		t.eq(ok, false)
		t.eq(reason, "UnknownStat")
		t.eq(s.money, 1000)
	end,
	["velocidad al máximo no se compra"] = function(t)
		local s = PlayerState.new(1)
		s.levels.Speed = 40
		s.money = 1e12
		local ok, reason = ShopService.buyUpgrade(s, "Speed")
		t.eq(ok, false)
		t.eq(reason, "MaxLevel")
		t.eq(s.money, 1e12)
		t.eq(s.levels.Speed, 40)
	end,
	["comprar max sube varios niveles y cobra la suma"] = function(t)
		local s = PlayerState.new(1)
		s.money = 49
		local ok, reason, n = ShopService.buyUpgradeMax(s, "Power")
		t.eq(ok, true)
		t.eq(reason, nil)
		t.eq(n, 4)
		t.eq(s.money, 0)
		t.eq(s.levels.Power, 4)
	end,
	["comprar max sin dinero no compra"] = function(t)
		local s = PlayerState.new(1)
		s.money = 5
		local ok, reason = ShopService.buyUpgradeMax(s, "Power")
		t.eq(ok, false)
		t.eq(reason, "NotEnoughMoney")
		t.eq(s.money, 5)
		t.eq(s.levels.Power, 0)
	end,
	["comprar max con velocidad al tope o mejora inventada"] = function(t)
		local s = PlayerState.new(1)
		s.levels.Speed = 40
		s.money = 1e12
		t.eq(select(2, ShopService.buyUpgradeMax(s, "Speed")), "MaxLevel")
		t.eq(s.money, 1e12)
		t.eq(select(2, ShopService.buyUpgradeMax(s, "Hack")), "UnknownStat")
	end,
	["comprar max de capacidad agranda la mochila"] = function(t)
		local s = PlayerState.new(1)
		s.money = 21
		ShopService.buyUpgradeMax(s, "Capacity")
		t.eq(s.levels.Capacity, 2)
		t.eq(s.backpack.capacity, 30)
	end,
	["comprar capacidad agranda la mochila"] = function(t)
		local s = PlayerState.new(1)
		s.money = 10
		ShopService.buyUpgrade(s, "Capacity")
		t.eq(s.backpack.capacity, 25)
	end,
	["la tienda ya no vende picos"] = function(t)
		t.eq((ShopService :: any).buyTier == nil, true)
		t.eq((pcall(Remotes.get, "BuyTier")), false)
	end,
	["vender suma lo ganado en la ronda"] = function(t)
		local s = PlayerState.new(1)
		s.backpack.counts = { Roca = 3, Cobre = 1 }; s.backpack.used = 4
		ShopService.sell(s)
		t.eq(s.roundEarned, 18)
		s.backpack.counts = { Roca = 3, Cobre = 1 }; s.backpack.used = 4
		ShopService.sell(s)
		t.eq(s.roundEarned, 36)
	end,
	["Ojo de tasador sube la venta"] = function(t)
		local s = PlayerState.new(1)
		s.perks.Tasador = 1
		s.backpack.counts = { Roca = 3, Cobre = 1 }; s.backpack.used = 4
		t.eq(ShopService.sell(s), 21)
	end,
	["comprar la lámpara cobra y la marca"] = function(t)
		local s = PlayerState.new(1)
		s.money = 250
		local ok = ShopService.buyLamp(s)
		t.eq(ok, true)
		t.eq(s.money, 0)
		t.eq(s.hasLamp, true)
	end,
	["la lámpara no se compra dos veces"] = function(t)
		local s = PlayerState.new(1)
		s.hasLamp = true
		s.money = 1000
		local ok, reason = ShopService.buyLamp(s)
		t.eq(ok, false)
		t.eq(reason, "AlreadyOwned")
		t.eq(s.money, 1000)
	end,
	["sin dinero no compra la lámpara"] = function(t)
		local s = PlayerState.new(1)
		s.money = 249
		local ok, reason = ShopService.buyLamp(s)
		t.eq(ok, false)
		t.eq(reason, "NotEnoughMoney")
		t.eq(s.hasLamp, false)
		t.eq(s.money, 249)
	end,
	["la lámpara se compra encendida"] = function(t)
		local s = PlayerState.new(1)
		s.lampOn = false
		s.money = 250
		ShopService.buyLamp(s)
		t.eq(s.lampOn, true)
	end,
	["guardar y sacar la lámpara"] = function(t)
		local s = PlayerState.new(1)
		s.hasLamp = true
		local ok = ShopService.toggleLamp(s, false)
		t.eq(ok, true)
		t.eq(s.lampOn, false)
		ok = ShopService.toggleLamp(s, true)
		t.eq(ok, true)
		t.eq(s.lampOn, true)
	end,
	["sin lámpara no se puede guardar ni sacar"] = function(t)
		local s = PlayerState.new(1)
		local ok, reason = ShopService.toggleLamp(s, true)
		t.eq(ok, false)
		t.eq(reason, "NoLamp")
	end,
	["el interruptor solo acepta true o false"] = function(t)
		local s = PlayerState.new(1)
		s.hasLamp = true
		local ok, reason = ShopService.toggleLamp(s, "no" :: any)
		t.eq(ok, false)
		t.eq(reason, "Rejected")
		t.eq(s.lampOn, true)
	end,
}
