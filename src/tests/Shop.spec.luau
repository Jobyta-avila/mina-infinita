local Server = game:GetService("ServerScriptService").Server
local ShopService = require(Server.ShopService)
local PlayerState = require(Server.PlayerState)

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
	["comprar capacidad agranda la mochila"] = function(t)
		local s = PlayerState.new(1)
		s.money = 10
		ShopService.buyUpgrade(s, "Capacity")
		t.eq(s.backpack.capacity, 25)
	end,
	["comprar el pico de hierro cobra y sube el tier"] = function(t)
		local s = PlayerState.new(1)
		s.money = 3500 -- precio del Tier 2 en Config
		t.eq(ShopService.buyTier(s, 2), true)
		t.eq(s.money, 0)
		t.eq(s.tier, 2)
	end,
	["sin dinero no se compra el pico"] = function(t)
		local s = PlayerState.new(1)
		s.money = 3499
		local ok, reason = ShopService.buyTier(s, 2)
		t.eq(ok, false)
		t.eq(reason, "NotEnoughMoney")
		t.eq(s.tier, 1)
		t.eq(s.money, 3499)
	end,
	["el pico ya comprado no se cobra otra vez"] = function(t)
		local s = PlayerState.new(1)
		s.tier = 2
		s.money = 10000
		local ok, reason = ShopService.buyTier(s, 2)
		t.eq(ok, false)
		t.eq(reason, "AlreadyOwned")
		t.eq(s.money, 10000)
	end,
	["un tier inventado se rechaza"] = function(t)
		local s = PlayerState.new(1)
		s.money = 1e9
		for _, bad in { 3, "2", 1.5, 0 / 0, nil, {} } do
			local ok, reason = ShopService.buyTier(s, bad :: any)
			t.eq(ok, false)
			t.eq(reason, "UnknownTier")
		end
		t.eq(s.tier, 1)
		t.eq(s.money, 1e9)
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
}
