local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local ParkourGen = require(Shared.ParkourGen)

return {
	["el personaje de Config coincide con StarterPlayer"] = function(t)
		local sp = game:GetService("StarterPlayer")
		t.near(sp.CharacterWalkSpeed, Config.Parkour.WalkSpeed, 1e-3)
		t.near(sp.CharacterJumpHeight, Config.Parkour.JumpHeight, 1e-3)
		t.near(workspace.Gravity, Config.Parkour.Gravity, 1e-2)
	end,
	["alcance en plano es unos 8.7 studs"] = function(t)
		t.near(ParkourGen.reach(0), 8.67, 0.05)
		t.eq(ParkourGen.reach(7.3), 0)
		t.truthy(ParkourGen.reach(3) < ParkourGen.reach(0))
	end,
	["la dificultad sube y nunca llega a 1"] = function(t)
		t.near(ParkourGen.difficulty(1), 0.18, 1e-3)
		t.near(ParkourGen.difficulty(10), 0.8626, 1e-3)
		t.truthy(ParkourGen.difficulty(30) < 1)
	end,
	["parámetros de la escala"] = function(t)
		local p1, p10 = ParkourGen.params(1), ParkourGen.params(10)
		t.eq(p1.jumps, 8)
		t.eq(p10.jumps, 24)
		t.near(p1.gapFrac, 0.45, 1e-6)
		t.near(p10.gapFrac, 0.80, 1e-6)
		t.near(p1.size, 8, 1e-6)
		t.near(p10.size, 3, 1e-6)
		t.eq(ParkourGen.params(3).moveFrac, 0)
		t.truthy(ParkourGen.params(4).moveFrac > 0)
		t.eq(ParkourGen.params(5).vanishFrac, 0)
		t.truthy(ParkourGen.params(6).vanishFrac > 0)
		t.truthy(ParkourGen.params(40).gapFrac <= Config.Parkour.SafeRatio)
		t.truthy(ParkourGen.params(40).size >= 2.5)
	end,
	["misma semilla, mismo recorrido"] = function(t)
		local a, b = ParkourGen.generate(5, 77), ParkourGen.generate(5, 77)
		t.eq(#a.platforms, #b.platforms)
		t.eq(a.platforms[3].x, b.platforms[3].x)
		t.eq(a.finish.z, b.finish.z)
	end,
	["los recorridos generados del 1 al 15 son válidos"] = function(t)
		for pit = 1, 15 do
			local ok, errs = ParkourGen.validate(ParkourGen.generate(pit, 1000 + pit))
			t.truthy(ok, "pozo " .. pit .. ": " .. table.concat(errs, "; "))
		end
	end,
	["el validador rechaza un salto imposible"] = function(t)
		local c = ParkourGen.generate(2, 5)
		c.platforms[2].z += 20
		t.eq((ParkourGen.validate(c)), false)
	end,
	["el validador rechaza poder saltarse una plataforma"] = function(t)
		local d = ParkourGen.generate(2, 5)
		d.platforms[3] = table.clone(d.platforms[2]) -- la 1 llega a la 3 sin pasar por la 2
		d.platforms[3].z = d.platforms[2].z + 0.5
		t.eq((ParkourGen.validate(d)), false)
	end,
	["bajo el techo entra el personaje saltando"] = function(t)
		-- unos 5 studs de personaje más lo que sube al saltar, con margen
		t.truthy(Config.Parkour.Headroom >= 5 + Config.Parkour.JumpHeight + 0.5, "techo muy bajo")
	end,
	["con bóveda, lejos del pozo se puede subir más; bajo el pozo no"] = function(t)
		local c = ParkourGen.generate(1, 1001)
		c.platforms[#c.platforms].y = 2 -- muy por encima de la capa 30
		t.eq((ParkourGen.validate(c)), false, "sin bóveda tendría que rechazarla")
		c.roof = 40
		local _, errs = ParkourGen.validate(c)
		t.truthy(not string.find(table.concat(errs, "; "), "techo", 1, true), table.concat(errs, "; "))
		local d = ParkourGen.generate(1, 1001)
		d.roof = 40
		d.platforms[1] = { x = 0, y = -12, z = 0, size = 4, kind = "Static", ax = 0, az = 0, period = 0 } -- bajo el hueco del pozo
		local _, errs2 = ParkourGen.validate(d)
		t.truthy(string.find(table.concat(errs2, "; "), "techo", 1, true), "bajo el pozo el techo sigue en 0")
	end,
	["el validador rechaza una plataforma pegada al techo"] = function(t)
		local c = ParkourGen.generate(1, 1001)
		c.platforms[#c.platforms].y = -Config.Parkour.Headroom + 1
		local ok, errs = ParkourGen.validate(c)
		t.eq(ok, false)
		t.truthy(string.find(table.concat(errs, "; "), "techo", 1, true), "no dice que es el techo")
		local f = ParkourGen.generate(1, 1001)
		f.finish.y = -4 -- la meta del Pozo 6 que no dejaba moverse
		t.eq((ParkourGen.validate(f)), false)
	end,
	["los pozos 1 a 3 no tienen piezas que se mueven ni que desaparecen"] = function(t)
		for pit = 1, 3 do
			for _, p in ParkourGen.generate(pit, 1000 + pit).platforms do
				t.eq(p.kind, "Static", "pozo " .. pit)
			end
		end
	end,
}
