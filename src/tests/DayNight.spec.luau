local DayNight = require(game:GetService("ReplicatedStorage").Shared.DayNight)

return {
	["el ciclo dura 12 minutos: 8 de día y 4 de noche"] = function(t)
		t.near(DayNight.clockAt(0), 6, 1e-6)
		t.near(DayNight.clockAt(240), 12, 1e-6)
		t.near(DayNight.clockAt(480), 18, 1e-6)
		t.near(DayNight.clockAt(600), 0, 1e-6)
		t.near(DayNight.clockAt(660), 3, 1e-6)
		t.near(DayNight.clockAt(720), 6, 1e-6)
		t.near(DayNight.clockAt(720 * 5000 + 240), 12, 1e-3)
	end,
	["la noche entra y sale con rampas suaves"] = function(t)
		t.near(DayNight.nightFactor(12), 0, 1e-6)
		t.near(DayNight.nightFactor(17), 0, 1e-6)
		t.near(DayNight.nightFactor(18), 0.5, 1e-6)
		t.near(DayNight.nightFactor(19), 1, 1e-6)
		t.near(DayNight.nightFactor(23), 1, 1e-6)
		t.near(DayNight.nightFactor(0), 1, 1e-6)
		t.near(DayNight.nightFactor(6), 0.5, 1e-6)
		t.near(DayNight.nightFactor(7), 0, 1e-6)
	end,
	["las farolas se prenden de 17:30 a 6:30"] = function(t)
		t.eq(DayNight.lampsOn(12), false)
		t.eq(DayNight.lampsOn(17), false)
		t.eq(DayNight.lampsOn(17.5), true)
		t.eq(DayNight.lampsOn(22), true)
		t.eq(DayNight.lampsOn(3), true)
		t.eq(DayNight.lampsOn(6.5), true)
		t.eq(DayNight.lampsOn(6.6), false)
	end,
	["la lámpara de mano solo se apaga de día en la superficie"] = function(t)
		t.eq(DayNight.handLampOn(12, false), false)
		t.eq(DayNight.handLampOn(22, false), true)
		t.eq(DayNight.handLampOn(12, true), true)
		t.eq(DayNight.handLampOn(22, true), true)
	end,
}
