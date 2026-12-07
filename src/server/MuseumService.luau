--!strict
-- Museo en el servidor: depositar de la mochila en un monumento y publicar el progreso al cliente.

local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Museum = require(Shared.Museum)
local MuseumConfig = require(Shared.MuseumConfig)
local PlayerState = require(script.Parent.PlayerState)

local MuseumService = {}

-- Devuelve lo movido por mineral (puede ser {}), o nil si el id no vale o aún carga el guardado.
-- El segundo valor es true si este depósito terminó el monumento.
function MuseumService.deposit(state: PlayerState.State, monId: any): ({ [string]: number }?, boolean)
	if not (state.saveEnabled or state.loadFailed) then
		return nil, false -- la carga pisaría lo depositado
	end
	local mon = if typeof(monId) == "string" then MuseumConfig.byId[monId] else nil
	if not mon then
		return nil, false
	end
	local progress = state.museum[mon.id] or {}
	local wasDone = Museum.isDone(progress, mon)
	local moved = Museum.deposit(progress, mon, state.backpack)
	if next(moved) then
		state.museum[mon.id] = progress
		state.permDirty = true
	end
	return moved, not wasDone and Museum.isDone(progress, mon)
end

-- El cliente lee el progreso del atributo "Museum" (JSON { [monId]: { [ore]: n } }).
function MuseumService.apply(player: Player, state: PlayerState.State)
	player:SetAttribute("Museum", HttpService:JSONEncode(state.museum))
end

return MuseumService
