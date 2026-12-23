--!strict
-- Mini tutorial (ver "Diseño técnico - Mini tutorial" en el vault): qué paso mostrarle al jugador ahora.
-- Función pura: el cliente le pasa lo que el servidor ya publica en atributos; no se guarda nada.

local Formulas = require(script.Parent.Formulas)

local Tutorial = {}

export type Step = "Mine" | "Descend" | "Dig" | "Return" | "Sell" | "Upgrade" | "Back" | "Prestige"

export type Info = {
	inPit: boolean,
	above: boolean?, -- en la plataforma del pozo, todavía sin bajar
	used: number, -- minerales en la mochila
	capacity: number,
	money: number,
	veteran: boolean, -- ya compró una mejora, hizo prestigio o desbloqueó el pozo 2
	prestiges: number,
	canPrestige: boolean,
	firstUpgrade: boolean?, -- acaba de comprar su primera mejora y aún no vuelve al pozo
}

function Tutorial.step(info: Info): Step?
	if not info.inPit and info.canPrestige and info.prestiges == 0 then
		return "Prestige"
	end
	if info.firstUpgrade and not info.inPit then
		return if info.used > 0 then "Sell" else "Back"
	end
	if info.veteran then
		return nil
	end
	if info.inPit then
		if info.used >= info.capacity then
			return "Return"
		elseif info.above then
			return "Descend"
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

export type Turn = "Left" | "Right"

local BEHIND = 0.1 -- justo detrás (menos de unos 6° a cada lado) se queda con el lado que ya mostraba

-- Hacia qué lado girar para ver el objetivo, o nil si ya cabe a lo ancho de la pantalla.
-- relative: el objetivo visto desde la cámara (CFrame:PointToObjectSpace); halfWidth: tangente de medio campo de visión.
function Tutorial.turn(relative: Vector3, halfWidth: number, previous: Turn?): Turn?
	local front = -relative.Z
	if front > 0 and math.abs(relative.X) <= front * halfWidth then
		return nil
	end
	if previous and math.abs(relative.X) < BEHIND * relative.Magnitude then
		return previous
	end
	return if relative.X < 0 then "Left" else "Right"
end

return Tutorial
