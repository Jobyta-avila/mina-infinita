--!strict
-- Reliquias al romper bloques: tira, guarda la nueva y suma los títulos que se completen. Sin remotes (eso es de Main).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Relics = require(Shared.Relics)
local Formulas = require(Shared.Formulas)
local PlayerState = require(script.Parent.PlayerState)

local RelicService = {}

-- Devuelve la reliquia nueva (o nil) y los títulos nuevos en orden: el del pozo y luego "Title_Legend".
function RelicService.onBlockBroken(state: PlayerState.State, pit: number, r: number): (string?, { string })
	-- Mientras carga el guardado no se tira: la carga pisaría la reliquia y aún no se conocen los prestigios.
	if not (state.saveEnabled or state.loadFailed) then
		return nil, {}
	end
	-- El Buscador de reliquias agranda las tres franjas por igual.
	local luck = Formulas.perkEffect("Reliquias", state.perks.Reliquias or 0)
	local id = Relics.roll(state.relics, pit, r / luck, state.prestiges)
	if not id then
		return nil, {}
	end
	state.relics[id] = true
	state.permDirty = true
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
	return id, fresh
end

return RelicService
