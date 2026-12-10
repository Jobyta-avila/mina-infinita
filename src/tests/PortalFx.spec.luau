local PortalFx = require(game:GetService("ReplicatedStorage").Shared.PortalFx)

return {
	["el disco da una vuelta completa por periodo"] = function(t)
		t.near(PortalFx.spinAngle(0), 0, 1e-6)
		t.near(PortalFx.spinAngle(PortalFx.SpinPeriod / 4), math.pi / 2, 1e-6)
		-- se queda entre 0 y 2π aunque pase mucho tiempo
		local a = PortalFx.spinAngle(PortalFx.SpinPeriod * 1000.5)
		t.near(a, math.pi, 1e-4)
	end,
	["los puntos de emisión van separados 120° sobre el radio"] = function(t)
		local p1 = PortalFx.orbit(0, 1, 3, 3)
		local p2 = PortalFx.orbit(0, 2, 3, 3)
		t.near(p1.X, 3, 1e-6)
		t.near(p1.Z, 0, 1e-6)
		t.near(p1.Y, 0, 1e-6)
		t.near(p2.Magnitude, 3, 1e-6)
		t.near(math.deg(math.acos(p1.Unit:Dot(p2.Unit))), 120, 1e-4)
	end,
	["los puntos de emisión giran con el tiempo"] = function(t)
		local a = PortalFx.orbit(0, 1, 3, 3)
		local b = PortalFx.orbit(PortalFx.OrbitPeriod / 4, 1, 3, 3)
		t.near(b.Magnitude, 3, 1e-6)
		t.near(a:Dot(b), 0, 1e-6) -- un cuarto de vuelta
	end,
	["el whoosh suena solo si el viaje llega poco después de usar el portal"] = function(t)
		t.eq(PortalFx.wasPortalTrip(10, 12), true)
		t.eq(PortalFx.wasPortalTrip(10, 15), true)
		t.eq(PortalFx.wasPortalTrip(10, 15.5), false)
		t.eq(PortalFx.wasPortalTrip(nil, 12), false)
		t.eq(PortalFx.wasPortalTrip(10, 9), false)
	end,
}
