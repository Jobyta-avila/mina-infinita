--!strict
-- Emblemas: qué ganó cada jugador y qué falta entregar a Roblox. En state.achievements, 1 = ganado y 2 = ya entregado.
-- Un emblema entregado no se vuelve a mandar aunque el jugador lo borre de su perfil de Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AchievementConfig = require(ReplicatedStorage:WaitForChild("Shared").AchievementConfig)
local PlayerState = require(script.Parent.PlayerState)

type State = PlayerState.State

local EARNED, DELIVERED = 1, 2

local AchievementService = {}

-- Marca un emblema como ganado. true solo la primera vez. Sin partida cargada o en modo prueba no se gana nada.
function AchievementService.earn(state: State, id: string): boolean
	if state.testMode or not state.saveEnabled or not AchievementConfig.byId[id] or state.achievements[id] then
		return false
	end
	state.achievements[id] = EARNED
	state.permDirty = true
	return true
end

-- Al cargar: marca lo que la partida guardada demuestra que ya hizo. Devuelve los nuevos, en orden.
function AchievementService.catchUp(state: State): { string }
	local upgraded = state.prestiges > 0 or state.bestPit > 1
	for _, level in state.levels do
		upgraded = upgraded or level > 0
	end
	local mined = upgraded or state.blocksMined > 0
	-- La venta no deja marca propia: se da por hecha con la primera mejora, que se paga con ella.
	local proven: { [string]: boolean } = {
		Inicio_Entrar = true,
		Inicio_Mina = mined,
		Inicio_Mineral = mined,
		Inicio_Venta = upgraded,
		Inicio_Mejora = upgraded,
	}
	local new = {}
	for _, a in AchievementConfig.List do
		if proven[a.id] and AchievementService.earn(state, a.id) then
			table.insert(new, a.id)
		end
	end
	return new
end

-- Entregas en curso: award espera a Roblox y mientras tanto el jugador puede ganar otro.
local delivering: { [State]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Entrega a Roblox lo ganado que falte y devuelve cuántos entregó. Si award falla, queda en 1 para la próxima vez.
-- `list` es para las pruebas.
function AchievementService.deliver(state: State, award: (badgeId: number) -> boolean, list: { AchievementConfig.Achievement }?): number
	if state.testMode or not state.saveEnabled or delivering[state] then
		return 0
	end
	delivering[state] = true
	local tried: { [string]: boolean } = {}
	local sent = 0
	local again = true
	while again do -- otra vuelta por si ganó uno mientras Roblox respondía
		again = false
		for _, a in list or AchievementConfig.List do
			if state.achievements[a.id] == EARNED and a.badgeId > 0 and not tried[a.id] then
				tried[a.id] = true
				again = true
				local ok, given = pcall(award, a.badgeId)
				if ok and given then
					state.achievements[a.id] = DELIVERED
					state.permDirty = true
					sent += 1
				end
			end
		end
	end
	delivering[state] = nil
	return sent
end

return AchievementService
