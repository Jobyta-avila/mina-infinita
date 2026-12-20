local AltarFx = require(game:GetService("ReplicatedStorage").Shared.AltarFx)

return {
	["en calma da una vuelta por periodo y no se enciende"] = function(t)
		local s = AltarFx.new()
		for _ = 1, 30 do
			AltarFx.step(s, AltarFx.IdlePeriod / 120, false)
		end
		t.near(s.angle, math.pi / 2, 1e-4)
		t.eq(s.level, 0)
	end,
	["lista para prestigiar gira más rápido"] = function(t)
		local calm, ready = AltarFx.new(), { angle = 0, level = 1 }
		AltarFx.step(calm, 0.5, false)
		AltarFx.step(ready, 0.5, true)
		t.truthy(ready.angle > calm.angle * 2, "casi no se nota la diferencia")
	end,
	["se enciende y se apaga poco a poco, sin pasarse"] = function(t)
		local s = AltarFx.new()
		AltarFx.step(s, AltarFx.Ramp / 2, true)
		t.near(s.level, 0.5, 1e-6)
		AltarFx.step(s, 10, true)
		t.eq(s.level, 1)
		AltarFx.step(s, 10, false)
		t.eq(s.level, 0)
	end,
	["el sube y baja no toca el plato"] = function(t)
		for i = 0, 40 do
			t.truthy(math.abs(AltarFx.bob(i / 10)) <= AltarFx.BobHeight + 1e-6)
		end
		t.near(AltarFx.bob(AltarFx.BobPeriod / 4), AltarFx.BobHeight, 1e-6)
	end,
}
