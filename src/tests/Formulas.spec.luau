local F = require(game:GetService("ReplicatedStorage").Shared.Formulas)

return {
	["costo de mejora por nivel"] = function(t)
		t.eq(F.upgradeCost(0), 10)
		t.eq(F.upgradeCost(1), 11)
		t.eq(F.upgradeCost(5), 20)
		t.eq(F.upgradeCost(10), 40)
	end,
	["valor de cada estadística"] = function(t)
		t.eq(F.statValue("Power", 0), 2)
		t.eq(F.statValue("Power", 3), 5)
		t.near(F.statValue("Speed", 5), 3, 1e-9)
		t.eq(F.statValue("Speed", 100), 10)
		t.near(F.statValue("Value", 4), 1.4, 1e-9)
		t.eq(F.statValue("Capacity", 2), 30)
	end,
	["mineral de cada capa"] = function(t)
		t.eq(F.oreForLayer(1).id, "Roca")
		t.eq(F.oreForLayer(10).id, "Roca")
		t.eq(F.oreForLayer(11).id, "Cobre")
		t.eq(F.oreForLayer(30).id, "Hierro")
		t.eq(F.oreForLayer(0), nil)
		t.eq(F.oreForLayer(31), nil)
	end,
	["valor de venta redondeado hacia abajo"] = function(t)
		t.eq(F.sellValue({ Roca = 3, Cobre = 1 }, 1), 18)
		t.eq(F.sellValue({ Hierro = 1 }, 1.15), 92)
		t.eq(F.sellValue({}, 2), 0)
	end,
	["intervalo mínimo entre golpes"] = function(t)
		t.near(F.minHitInterval(2), 0.4, 1e-9)
	end,
}
