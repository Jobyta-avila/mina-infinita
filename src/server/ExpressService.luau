--!strict
-- Venta desde el pozo con el pase Venta Express: decide si se puede y cobra con ShopService.sell, como el puesto.

local PlayerState = require(script.Parent.PlayerState)
local ShopService = require(script.Parent.ShopService)

local ExpressService = {}

ExpressService.Cooldown = 0.5 -- segundos entre ventas

-- Devuelve true, o false y el motivo.
function ExpressService.canSell(state: PlayerState.State, now: number): (boolean, string?)
	if not state.passes.VentaExpress then
		return false, "NoPass"
	elseif not state.pit then
		return false, "NotInPit"
	elseif state.travelling then
		return false, "Busy"
	elseif now - state.lastExpress < ExpressService.Cooldown then
		return false, "Cooldown"
	elseif state.backpack.used <= 0 then
		return false, "Empty"
	end
	return true, nil
end

-- Vende la mochila entera y anota la hora. Devuelve lo cobrado, o nil si no se puede.
function ExpressService.sell(state: PlayerState.State, now: number): number?
	if not ExpressService.canSell(state, now) then
		return nil
	end
	state.lastExpress = now
	return ShopService.sell(state)
end

return ExpressService
