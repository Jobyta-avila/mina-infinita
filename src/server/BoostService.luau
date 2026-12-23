--!strict
-- Potenciadores (ver "Diseño técnico - Potenciadores"): el servidor ofrece la elección al romper un bloque y valida lo
-- elegido. El remote ChooseBoost vive en Main; los efectos, en MiningService y VeinService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Boosts = require(Shared.Boosts)
local Config = require(Shared.Config)
local PlayerState = require(script.Parent.PlayerState)
local VeinService = require(script.Parent.VeinService)

local BoostService = {}

-- Llamar al final de un golpe que rompió un bloque y dio mineral. Devuelve el número de la elección si nace una oferta.
-- Con una veta encendida o el Poder activo espera al siguiente bloque.
function BoostService.offer(state: PlayerState.State, now: number): number?
	local pit = state.pit
	if not pit or state.boostOffer[pit] then
		return nil
	end
	local index = Boosts.due(pit, PlayerState.deepestIn(state, pit), state.boosts[pit])
	if index == 0 or (state.slot and VeinService.active(state.slot)) or (state.rainbowUntil and now < state.rainbowUntil) then
		return nil
	end
	state.boostOffer[pit] = index
	-- El combo espera mientras se elige. Un golpe que ya venía en camino no lo reanuda (MiningService mira la hora).
	state.boostPauseUntil = now + Config.Boosts.Grace
	local chain = state.fever
	if chain and not chain.paused then
		chain.paused = math.max(chain.deadline - now, 0)
	end
	return index
end

-- `index` es el número de la elección que veía el jugador: así un doble toque no gasta la siguiente.
function BoostService.choose(state: PlayerState.State, id: any, index: any): boolean
	local pit = state.pit
	if not pit or typeof(id) ~= "string" or not Boosts.byId[id] or index == nil or state.boostOffer[pit] ~= index then
		return false
	end
	local chosen = state.boosts[pit] or {}
	table.insert(chosen, id)
	state.boosts[pit] = chosen
	local due = Boosts.due(pit, PlayerState.deepestIn(state, pit), chosen)
	state.boostOffer[pit] = if due > 0 then due else nil
	return true
end

-- El jugador cerró la ventana con "Después". True la primera vez por elección (solo sirve para la analítica).
function BoostService.later(state: PlayerState.State, index: any): boolean
	local pit = state.pit
	if not pit or index == nil or state.boostOffer[pit] ~= index or state.boostLater[pit] == index then
		return false
	end
	state.boostLater[pit] = index
	return true
end

return BoostService
