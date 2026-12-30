--!strict
-- Venta desde el pozo con el pase Venta Express: solo decide si se puede. Cobrar es ShopService.sell, como en el puesto.

local PlayerState = require(script.Parent.PlayerState)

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

return ExpressService
