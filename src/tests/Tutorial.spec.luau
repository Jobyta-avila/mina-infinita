local Shared = game:GetService("ReplicatedStorage").Shared
local Tutorial = require(Shared.Tutorial)
local Formulas = require(Shared.Formulas)

local function info(over: { [string]: any })
	local base = { inPit = false, used = 0, capacity = 20, money = 0, veteran = false, prestiges = 0, canPrestige = false }
	for k, v in over do
		base[k] = v
	end
	return base
end

return {
	["jugador nuevo en el spawn va a la mina"] = function(t)
		t.eq(Tutorial.step(info({})), "Mine")
	end,
	["en el pozo con la mochila vacía aprende a minar"] = function(t)
		t.eq(Tutorial.step(info({ inPit = true })), "Dig")
	end,
	["en el pozo minando no muestra nada"] = function(t)
		t.eq(Tutorial.step(info({ inPit = true, used = 5 })), nil)
	end,
	["mochila llena en el pozo: volver al spawn"] = function(t)
		t.eq(Tutorial.step(info({ inPit = true, used = 20 })), "Return")
	end,
	["en el spawn con minerales va a vender"] = function(t)
		t.eq(Tutorial.step(info({ used = 20 })), "Sell")
	end,
	["con dinero para la primera mejora va a Mejoras"] = function(t)
		t.eq(Tutorial.step(info({ money = Formulas.upgradeCost(0) })), "Upgrade")
		t.eq(Tutorial.step(info({ money = Formulas.upgradeCost(0) - 1 })), "Mine")
	end,
	["un veterano no ve los primeros pasos"] = function(t)
		t.eq(Tutorial.step(info({ veteran = true })), nil)
		t.eq(Tutorial.step(info({ veteran = true, inPit = true, used = 20 })), nil)
		t.eq(Tutorial.step(info({ veteran = true, used = 5 })), nil)
	end,
	["el primer prestigio se marca en el spawn"] = function(t)
		t.eq(Tutorial.step(info({ veteran = true, canPrestige = true })), "Prestige")
		t.eq(Tutorial.step(info({ veteran = true, canPrestige = true, inPit = true })), nil)
		t.eq(Tutorial.step(info({ veteran = true, canPrestige = true, prestiges = 1 })), nil)
	end,
	-- turn: el objetivo visto desde la cámara (x a la derecha, z negativa al frente). 1 = se ve hasta 45° a cada lado.
	["con el objetivo a la vista no hay que girar"] = function(t)
		t.eq(Tutorial.turn(Vector3.new(0, 0, -20), 1, nil), nil)
		t.eq(Tutorial.turn(Vector3.new(15, 0, -20), 1, nil), nil)
	end,
	["fuera de la vista, la flecha va al lado más corto"] = function(t)
		t.eq(Tutorial.turn(Vector3.new(30, 0, -20), 1, nil), "Right")
		t.eq(Tutorial.turn(Vector3.new(-30, 0, -20), 1, nil), "Left")
		t.eq(Tutorial.turn(Vector3.new(10, 0, 20), 1, nil), "Right")
		t.eq(Tutorial.turn(Vector3.new(-10, 0, 20), 1, nil), "Left")
	end,
	["justo detrás no salta de un lado al otro"] = function(t)
		t.eq(Tutorial.turn(Vector3.new(0.5, 0, 20), 1, "Left"), "Left")
		t.eq(Tutorial.turn(Vector3.new(-0.5, 0, 20), 1, "Right"), "Right")
		t.eq(Tutorial.turn(Vector3.new(10, 0, 20), 1, "Left"), "Right", "ya no está justo detrás")
		t.truthy(Tutorial.turn(Vector3.new(0, 0, 20), 1, nil), "siempre hay un lado")
	end,
	["en la plataforma del pozo primero hay que bajar"] = function(t)
		t.eq(Tutorial.step(info({ inPit = true, above = true })), "Descend")
		t.eq(Tutorial.step(info({ inPit = true, above = true, used = 5 })), "Descend")
		t.eq(Tutorial.step(info({ inPit = true, above = true, used = 20 })), "Return", "con la mochila llena no se baja")
		t.eq(Tutorial.step(info({ inPit = true, above = true, veteran = true })), nil)
	end,
	["tras la primera mejora toca volver a la mina"] = function(t)
		t.eq(Tutorial.step(info({ veteran = true, firstUpgrade = true })), "Back")
		t.eq(Tutorial.step(info({ veteran = true, firstUpgrade = true, used = 5 })), "Sell", "antes vende lo que trae")
		t.eq(Tutorial.step(info({ veteran = true, firstUpgrade = true, inPit = true, above = true })), nil, "ya volvió")
	end,
}
