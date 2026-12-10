--!strict
-- Mini tutorial (ver "Diseño técnico - Mini tutorial" en el vault): qué paso mostrarle al jugador ahora.
-- Función pura: el cliente le pasa lo que el servidor ya publica en atributos; no se guarda nada.

local Formulas = require(script.Parent.Formulas)

local Tutorial = {}

export type Step = "Mine" | "Dig" | "Return" | "Sell" | "Upgrade" | "Prestige"

export type Info = {
	inPit: boolean,
	used: number, -- minerales en la mochila
	capacity: number,
	money: number,
	veteran: boolean, -- ya compró una mejora, hizo prestigio o desbloqueó el pozo 2
	prestiges: number,
	canPrestige: boolean,
}

function Tutorial.step(info: Info): Step?
	if not info.inPit and info.canPrestige and info.prestiges == 0 then
		return "Prestige"
	end
	if info.veteran then
		return nil
	end
	if info.inPit then
		if info.used >= info.capacity then
			return "Return"
		elseif info.used == 0 then
			return "Dig"
		end
		return nil
	end
	if info.used > 0 then
		return "Sell"
	elseif info.money >= Formulas.upgradeCost(0) then
		return "Upgrade"
	end
	return "Mine"
end

return Tutorial
