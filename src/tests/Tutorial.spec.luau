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
}
