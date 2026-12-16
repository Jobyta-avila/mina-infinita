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
	["el maniquí no da brincos al cambiarse ni al usar el puesto"] = function(t)
		local last = StandFx.turn(0, 0)
		for i = 1, 1500 do
			local now = StandFx.turn(i / 100, i / 100)
			local step = (now - last) % (2 * math.pi)
			t.truthy(step >= 0 and step < math.rad(15), "brinco en " .. i / 100)
			last = now
		end
	end,
	["el maniquí prueba todas las combinaciones de 3 cascos y 4 mochilas"] = function(t)
		local seen, count = {}, 0
		for k = 0, 11 do
			local at = (k + 0.5) * StandFx.OutfitTime
			local key = StandFx.outfit(at, 3) .. "-" .. StandFx.outfit(at, 4)
			if not seen[key] then
				seen[key] = true
				count += 1
			end
		end
		t.eq(count, 12)
		t.eq(StandFx.outfit(5, 0), 1)
	end,
	["de noche alumbran más que de día"] = function(t)
		t.eq(StandFx.mix(0.4, 2, 0), 0.4)
		t.eq(StandFx.mix(0.4, 2, 1), 2)
	end,
}
