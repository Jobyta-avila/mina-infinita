--!strict
-- Reliquias: las que salen por suerte al romper bloques y las que se arman con fragmentos. Guarda la nueva y suma los
-- títulos que se completen. Sin remotes (eso es de Main).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Relics = require(Shared.Relics)
local Formulas = require(Shared.Formulas)
local RelicConfig = require(Shared.RelicConfig)
local PlayerState = require(script.Parent.PlayerState)

local RelicService = {}

-- Mientras carga el guardado no se gana nada: la carga lo pisaría y aún no se conocen los prestigios.
local function ready(state: PlayerState.State): boolean
	return state.saveEnabled or state.loadFailed
end

-- El Buscador de reliquias agranda por igual las tres franjas de suerte y el avance de los fragmentos.
local function luckOf(state: PlayerState.State): number
	return Formulas.perkEffect("Reliquias", state.perks.Reliquias or 0)
end

-- Deja los puntos del pozo dentro de su tope; sin puntos no queda nada guardado.
local function setPoints(state: PlayerState.State, pit: number, points: number)
	local kept = Relics.clampPoints(state.relics, pit, points)
	state.fragments[pit] = if kept > 0 then kept else nil
end

-- Entrega la reliquia. Devuelve los títulos nuevos en orden: el del pozo y luego "Title_Legend".
local function grant(state: PlayerState.State, id: string): { string }
	local pit = RelicConfig.byId[id].pit
	state.relics[id] = true
	state.permDirty = true
	setPoints(state, pit, state.fragments[pit] or 0)
	local fresh = {}
	local pitTitle = Relics.titleFor(state.relics, pit)
	if pitTitle and not state.titles[pitTitle] then
		state.titles[pitTitle] = true
		table.insert(fresh, pitTitle)
	end
	if not state.titles.Title_Legend and Relics.legendComplete(state.relics) then
		state.titles.Title_Legend = true
		table.insert(fresh, "Title_Legend")
	end
	return fresh
end

-- Tirada de un bloque roto. Devuelve la reliquia nueva (o nil) y los títulos nuevos.
function RelicService.onBlockBroken(state: PlayerState.State, pit: number, r: number): (string?, { string })
	if not ready(state) then
		return nil, {}
	end
	local id = Relics.roll(state.relics, pit, r / luckOf(state), state.prestiges)
	if not id then
		return nil, {}
	end
	return id, grant(state, id)
end

-- Suma los bloques rotos en ese pozo. Devuelve los fragmentos nuevos y si con ellos ya alcanza para otra reliquia.
function RelicService.addBlocks(state: PlayerState.State, pit: number, blocks: number): (number, boolean)
	if not ready(state) or type(pit) ~= "number" then
		return 0, false
	end
	local before = state.fragments[pit] or 0
	setPoints(state, pit, before + blocks * Relics.pointsPerBlock(luckOf(state)))
	local after = state.fragments[pit] or 0
	return Relics.fragments(after) - Relics.fragments(before), Relics.reached(state.relics, pit, before, after, state.prestiges)
end

-- Un fragmento entero del pozo, sin el Buscador de reliquias. Da 0 si ya no caben (pozo completo o en su tope).
function RelicService.addFragment(state: PlayerState.State, pit: number): (number, boolean)
	if not ready(state) then
		return 0, false
	end
	local before = state.fragments[pit] or 0
	setPoints(state, pit, before + Relics.pointsFor(1))
	local after = state.fragments[pit] or 0
	return Relics.fragments(after) - Relics.fragments(before), Relics.reached(state.relics, pit, before, after, state.prestiges)
end

-- Arma en el Álbum la reliquia pedida por el cliente, si le falta y le alcanza. Devuelve si se armó y los títulos nuevos.
function RelicService.build(state: PlayerState.State, id: any): (boolean, { string })
	local relic = if type(id) == "string" then RelicConfig.byId[id] else nil
	if not ready(state) or not relic then
		return false, {}
	end
	local points = state.fragments[relic.pit] or 0
	if not Relics.canBuild(state.relics, id, points, state.prestiges) then
		return false, {}
	end
	state.fragments[relic.pit] = Relics.spend(id, points)
	return true, grant(state, id)
end

return RelicService
