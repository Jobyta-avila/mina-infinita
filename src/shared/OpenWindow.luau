--!strict
-- El lugar de la ventana abierta: solo cabe una. Al abrir otra, la que estaba se cierra sola.

local OpenWindow = {}
OpenWindow.__index = OpenWindow

export type Slot = typeof(setmetatable({} :: { close: (() -> ())? }, OpenWindow))

function OpenWindow.new(): Slot
	return setmetatable({ close = nil :: (() -> ())? }, OpenWindow)
end

-- `close` cierra la ventana que se abre; tiene que ser siempre la misma función para la misma ventana.
function OpenWindow.take(self: Slot, close: () -> ())
	local old = self.close
	if old and old ~= close then
		old()
	end
	self.close = close -- después: al cerrarse, la anterior suelta el lugar
end

function OpenWindow.clear(self: Slot)
	self.close = nil
end

return OpenWindow
