--!strict
-- Matemática de los puestos de Vender, Mejoras y Skins (ver sus diseños técnicos): cuánto gira el maniquí, cuánto se
-- inclina la balanza, cómo laten las brasas y cuántas monedas saltan. Pura, para poder probarla.

local StandFx = {}

StandFx.SaleTime = 1.5 -- segundos que tarda la balanza en calmarse después de vender
StandFx.MaxCoins = 24

local IDLE_TILT, IDLE_PERIOD = math.rad(3), 5
local SALE_TILT, SALE_PERIOD = math.rad(16), 0.75

-- Inclinación en radianes a los t segundos; sinceSale: segundos desde la última venta (math.huge si no hubo).
function StandFx.tilt(t: number, sinceSale: number): number
	local idle = math.sin(t / IDLE_PERIOD * 2 * math.pi) * IDLE_TILT
	if sinceSale < 0 or sinceSale >= StandFx.SaleTime then
		return idle
	end
	local left = 1 - sinceSale / StandFx.SaleTime
	return idle + math.sin(sinceSale / SALE_PERIOD * 2 * math.pi) * SALE_TILT * left * left
end

-- Latido de las brasas, alrededor de 1.
function StandFx.glow(t: number): number
	return 1 + 0.2 * math.sin(t * 2.1) + 0.12 * math.sin(t * 5.3)
end

-- Monedas que saltan según lo ganado: más con cada cero, hasta el tope.
function StandFx.coins(earned: number): number
	if not (earned > 0) then
		return 0
	end
	return math.clamp(6 + math.floor(math.min(math.log10(earned), 100) * 2), 6, StandFx.MaxCoins)
end

StandFx.SpinTime = 0.9 -- segundos de la vuelta rápida del maniquí
StandFx.OutfitTime = 6 -- cada cuánto se cambia de ropa

local TURN_PERIOD = 16

-- Vuelta completa que arranca y termina suave; fuera de ella, 0.
local function spin(since: number): number
	if since < 0 or since >= StandFx.SpinTime then
		return 0
	end
	local p = since / StandFx.SpinTime
	return 2 * math.pi * p * p * (3 - 2 * p)
end

-- Ángulo del maniquí: gira despacio, da una vuelta rápida al cambiarse (la ropa cambia a la mitad) y otra al usar el puesto.
function StandFx.turn(t: number, sinceUse: number): number
	return t / TURN_PERIOD * 2 * math.pi + spin((t + StandFx.SpinTime / 2) % StandFx.OutfitTime) + spin(sinceUse)
end

-- Qué prenda de `count` toca a los t segundos (1 a count).
function StandFx.outfit(t: number, count: number): number
	return math.floor(t / StandFx.OutfitTime) % math.max(count, 1) + 1
end

function StandFx.mix(day: number, night: number, level: number): number
	return day + (night - day) * level
end

return StandFx
