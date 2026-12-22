--!strict
-- Pedir opinión: qué avisos del cliente cuentan y cuándo queda guardado que ya se pidió.
-- La ventana de opinar es la de Roblox; aquí no llega lo que escribe el jugador.

local PlayerState = require(script.Parent.PlayerState)

local FeedbackService = {}

-- Vio la tarjeta, tocó Opinar, tocó Ahora no, o usó el botón fijo del menú lateral.
local ACTIONS: { [string]: boolean } = { shown = true, open = true, later = true, menu = true }

-- `sent`: lo ya contado de ese jugador en esta sesión. Devuelve true si la acción es válida y es la primera vez.
function FeedbackService.record(state: PlayerState.State, sent: { [string]: boolean }, action: any): boolean
	if typeof(action) ~= "string" or not ACTIONS[action] or sent[action] then
		return false
	end
	sent[action] = true
	if action == "shown" then
		state.feedbackAsked = true
		state.permDirty = true
	end
	return true
end

return FeedbackService
