--!strict
-- Turno de los avisos grandes: el banner de reliquia (arriba) y la tarjeta de emblema (abajo) salen uno tras otro.
-- Juntos tapaban el centro del pozo justo cuando asoma el cofre.

local ToastTurn = {}
ToastTurn.__index = ToastTurn

export type Turn = typeof(setmetatable({} :: { owner: string? }, ToastTurn))

function ToastTurn.new(): Turn
	return setmetatable({ owner = nil :: string? }, ToastTurn)
end

-- Toma el turno si está libre (o ya es suyo) y devuelve si lo tiene.
function ToastTurn.take(self: Turn, name: string): boolean
	if self.owner == nil then
		self.owner = name
	end
	return self.owner == name
end

function ToastTurn.release(self: Turn, name: string)
	if self.owner == name then
		self.owner = nil
	end
end

ToastTurn.shared = ToastTurn.new() -- el que usan todos los avisos del cliente

return ToastTurn
