--!strict
-- Matemática de la corona del altar de prestigio (ver "Diseño técnico - Altar de prestigio nuevo"): giro, sube y
-- baja, y qué tan encendida está. Pura, para poder probarla.

local AltarFx = {}

AltarFx.IdlePeriod = 12 -- segundos por vuelta cuando todavía no se puede prestigiar
AltarFx.ReadyPeriod = 4 -- y cuando ya se puede
AltarFx.Ramp = 1.5 -- segundos que tarda en pasar de un estado al otro
AltarFx.BobPeriod = 4
AltarFx.BobHeight = 0.15 -- studs; más bajo que el hueco entre la punta del cristal y el plato

-- level: 0 = en calma, 1 = listo para prestigiar.
export type State = { angle: number, level: number }

function AltarFx.new(): State
	return { angle = 0, level = 0 }
end

-- Avanza dt segundos. El ángulo se acumula: al cambiar la velocidad, la corona no brinca.
function AltarFx.step(state: State, dt: number, ready: boolean)
	local change = dt / AltarFx.Ramp
	state.level = math.clamp(state.level + (if ready then change else -change), 0, 1)
	local turns = AltarFx.mix(1 / AltarFx.IdlePeriod, 1 / AltarFx.ReadyPeriod, state.level)
	state.angle = (state.angle + turns * 2 * math.pi * dt) % (2 * math.pi)
end

function AltarFx.bob(t: number): number
	return math.sin(t / AltarFx.BobPeriod * 2 * math.pi) * AltarFx.BobHeight
end

-- Valor entre `idle` (en calma) y `ready` (listo) según el nivel.
function AltarFx.mix(idle: number, ready: number, level: number): number
	return idle + (ready - idle) * level
end

return AltarFx
