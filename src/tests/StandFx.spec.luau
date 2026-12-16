local StandFx = require(game:GetService("ReplicatedStorage").Shared.StandFx)

return {
	["en calma la balanza se mece poco"] = function(t)
		local most = 0
		for i = 0, 100 do
			most = math.max(most, math.abs(StandFx.tilt(i / 10, math.huge)))
		end
		t.truthy(most <= math.rad(4), "se mece demasiado")
		t.truthy(most >= math.rad(1), "no se nota")
	end,
	["al vender se inclina más y vuelve a la calma"] = function(t)
		local most = 0
		for i = 0, 30 do
			most = math.max(most, math.abs(StandFx.tilt(0, i / 20)))
		end
		t.truthy(most > math.rad(6), "la venta no se nota")
		t.near(StandFx.tilt(2, StandFx.SaleTime), StandFx.tilt(2, math.huge), 1e-6)
	end,
	["al vender no da un brinco"] = function(t)
		t.near(StandFx.tilt(1, 0), StandFx.tilt(1, math.huge), 1e-6)
	end,
	["las brasas laten sin apagarse"] = function(t)
		for i = 0, 200 do
			local g = StandFx.glow(i / 10)
			t.truthy(g >= 0.6 and g <= 1.4, "brillo fuera de rango: " .. g)
		end
	end,
	["sin venta no hay monedas, y nunca pasan del tope"] = function(t)
		t.eq(StandFx.coins(0), 0)
		t.eq(StandFx.coins(-5), 0)
		t.eq(StandFx.coins(0 / 0), 0)
		t.truthy(StandFx.coins(1) >= 5)
		t.truthy(StandFx.coins(1e6) > StandFx.coins(10))
		t.eq(StandFx.coins(1e300), StandFx.MaxCoins)
		t.eq(StandFx.coins(math.huge), StandFx.MaxCoins)
		t.eq(StandFx.MaxCoins, 24)
	end,
	["de noche alumbran más que de día"] = function(t)
		t.eq(StandFx.mix(0.4, 2, 0), 0.4)
		t.eq(StandFx.mix(0.4, 2, 1), 2)
	end,
}
