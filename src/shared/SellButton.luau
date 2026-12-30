--!strict
-- Cuentas del botón "Vender" del pozo (pase Venta Express): qué muestra, cuánto mide y dónde cabe en el teléfono.

export type Mode = "hidden" | "sell" | "full" | "empty" | "offer"
export type Info = {
	inPit: boolean,
	owned: boolean, -- tiene el pase
	hasSold: boolean, -- ya vendió alguna vez en el spawn
	forSale: boolean, -- el pase ya existe en Roblox
	checked: boolean, -- Roblox ya respondió si tiene el pase
	used: number,
	capacity: number,
}

local SellButton = {}

function SellButton.mode(info: Info): Mode
	if not info.inPit then
		return "hidden"
	end
	local full = info.capacity > 0 and info.used >= info.capacity
	if info.owned then
		return if full then "full" elseif info.used > 0 then "sell" else "empty"
	end
	return if full and info.hasSold and info.forSale and info.checked then "offer" else "hidden"
end

-- La oferta aparece justo cuando se llena la mochila, con el jugador tocando la pantalla para picar: los toques de los
-- primeros instantes no cuentan. `since` es cuándo apareció (nil: no se ve).
local BUY_DELAY = 0.8
function SellButton.canBuy(since: number?, now: number): boolean
	return since ~= nil and now - since >= BUY_DELAY - 1e-6
end

local DEPTH, DEPTH_M = 6, 4 -- cuánto sobresale la base bajo la cara

-- Medidas de diseño, con la base incluida.
function SellButton.size(compact: boolean, offer: boolean): (number, number)
	if compact then
		return if offer then 150 else 104, 40 + DEPTH_M
	end
	return if offer then 206 else 142, 54 + DEPTH
end

-- Píxeles fijos de Roblox: la casilla de la lámpara termina a 95 del centro y la barra mide 65 de alto. El botón de
-- salto empieza a 95 del borde derecho en teléfonos y a 170 en tabletas.
local LAMP_RIGHT, BAR_TOP = 95, 65
local JUMP_PHONE, JUMP_TABLET, PHONE_SIDE = 95 + 8, 170 + 8, 500
local GAP, FLOOR = 16, 12

-- Lugar en pantallas táctiles, en medidas de diseño: `x` desde el centro hasta el borde izquierdo del botón, y `up`
-- desde abajo. Va a la derecha de la lámpara; si ahí no cabe, centrado encima de la barra.
function SellButton.touchPlace(screen: Vector2, scale: number, width: number): { x: number, up: number }
	local x = LAMP_RIGHT / scale + GAP
	local jump = if math.min(screen.X, screen.Y) <= PHONE_SIDE then JUMP_PHONE else JUMP_TABLET
	if screen.X / 2 + (x + width) * scale <= screen.X - jump then
		return { x = x, up = FLOOR }
	end
	return { x = -width / 2, up = BAR_TOP / scale + 14 }
end

return SellButton
