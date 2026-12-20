--!strict
-- Hora del día (ver "Diseño técnico - Día y noche"): ciclo de 12 minutos, 8 de día (6:00 a 18:00) y
-- 4 de noche (18:00 a 6:00). Pura, para poder probarla; el cliente la usa con el reloj del servidor.

local DayNight = {}

DayNight.Cycle = 720 -- segundos por día completo
DayNight.DayShare = 2 / 3 -- parte del ciclo que es de día

-- Hora (0 a 24) a los t segundos del reloj del servidor. El ciclo empieza a las 6:00.
function DayNight.clockAt(t: number): number
	local p = (t % DayNight.Cycle) / DayNight.Cycle
	if p < DayNight.DayShare then
		return 6 + p / DayNight.DayShare * 12
	end
	return (18 + (p - DayNight.DayShare) / (1 - DayNight.DayShare) * 12) % 24
end

-- 0 de día, 1 de noche; sube de 17 a 19 y baja de 5 a 7.
function DayNight.nightFactor(clock: number): number
	if clock >= 7 and clock <= 17 then
		return 0
	elseif clock > 17 and clock < 19 then
		return (clock - 17) / 2
	elseif clock > 5 and clock < 7 then
		return (7 - clock) / 2
	end
	return 1
end

-- Las farolas se prenden de 17:30 a 6:30.
function DayNight.lampsOn(clock: number): boolean
	return DayNight.nightFactor(clock) >= 0.25
end

-- La lámpara de mano alumbra siempre dentro de un pozo; en la superficie, a la misma hora que las farolas.
function DayNight.handLampOn(clock: number, inPit: boolean): boolean
	return inPit or DayNight.lampsOn(clock)
end

return DayNight
