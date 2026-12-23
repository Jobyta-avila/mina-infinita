-- Potenciadores: cuándo toca elegir y qué suma cada ayuda (ver "Diseño técnico - Potenciadores").
local Shared = game:GetService("ReplicatedStorage").Shared
local Boosts = require(Shared.Boosts)
local Fever = require(Shared.Fever)

return {
	["las tres ayudas van siempre en el mismo orden"] = function(t)
		t.eq(#Boosts.List, 3)
		t.eq(Boosts.List[1].id .. Boosts.List[2].id .. Boosts.List[3].id, "PicoOjoRacha")
	end,
	["la elección toca en las capas 11 y 21 desde el Pozo 2"] = function(t)
		t.eq(Boosts.due(2, 10, {}), 0)
		t.eq(Boosts.due(2, 11, {}), 1)
		t.eq(Boosts.due(2, 11, nil), 1)
		t.eq(Boosts.due(2, 11, { "Pico" }), 0)
		t.eq(Boosts.due(2, 20, { "Pico" }), 0)
		t.eq(Boosts.due(2, 21, { "Pico" }), 2)
		t.eq(Boosts.due(2, 30, {}), 1, "si debe dos, primero la primera")
		t.eq(Boosts.due(2, 30, { "Pico", "Ojo" }), 0)
	end,
	["en el Pozo 1 y en el spawn no toca nada"] = function(t)
		t.eq(Boosts.due(1, 30, {}), 0)
		t.eq(Boosts.due(nil, 30, {}), 0)
	end,
	["el nivel cuenta las veces elegida"] = function(t)
		t.eq(Boosts.level(nil, "Pico"), 0)
		t.eq(Boosts.level({ "Pico", "Ojo" }, "Ojo"), 1)
		t.eq(Boosts.level({ "Pico", "Pico" }, "Pico"), 2)
	end,
	["efectos de cada nivel"] = function(t)
		t.eq(Boosts.damage(nil), 1)
		t.near(Boosts.damage({ "Pico" }), 1.1, 1e-9)
		t.near(Boosts.damage({ "Pico", "Pico" }), 1.2, 1e-9)
		t.eq(Boosts.damage({ "Ojo", "Racha" }), 1)
		t.near(Boosts.veinChance({}), 0.15, 1e-9)
		t.near(Boosts.veinChance({ "Ojo" }), 0.35, 1e-9)
		t.near(Boosts.veinChance({ "Ojo", "Ojo" }), 0.55, 1e-9)
		t.eq(Boosts.comboBonus({}), 0)
		t.near(Boosts.comboBonus({ "Racha", "Racha" }), 0.2, 1e-9)
		t.eq(Boosts.frenzy({}), 8)
		t.eq(Boosts.frenzy({ "Racha" }), 10)
		t.eq(Boosts.frenzy({ "Racha", "Racha" }), 12)
	end,
	["el atributo va y vuelve"] = function(t)
		t.eq(#Boosts.parse(""), 0)
		t.eq(#Boosts.parse(nil), 0)
		local two = Boosts.parse("Pico,Racha")
		t.eq(#two, 2)
		t.eq(two[2], "Racha")
	end,
	["la racha suma a los tramos del combo y no al frenesí"] = function(t)
		t.eq(Fever.speed(4, 0.2), 1)
		t.near(Fever.speed(5, 0.1), 1.2, 1e-9)
		t.near(Fever.speed(10, 0.2), 1.4, 1e-9)
		t.eq(Fever.speed(20, 0.2), 1.75)
	end,
	["el frenesí dura lo que diga la ayuda"] = function(t)
		local c
		for i = 1, 20 do
			c = Fever.hit(c, 2, i, true, false, 12)
		end
		t.eq(c.deadline, 32)
	end,
}
