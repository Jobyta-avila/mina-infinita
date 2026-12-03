--!strict
-- Estado de cada jugador en el servidor. La lógica trabaja sobre State; publish() lo copia a atributos del Player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Backpack = require(Shared.Backpack)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)

export type State = {
	userId: number,
	money: number,
	levels: { [string]: number },
	backpack: Backpack.Backpack,
	deepestLayer: number,
	slot: number?,
	inPit: boolean,
	lastHit: number,
	lastTravel: number,
	travelling: boolean, -- hay un viaje en curso (evita que dos se pisen)
}

local PlayerState = {}

local states: { [Player]: State } = {}

function PlayerState.new(userId: number): State
	local levels = {}
	for stat in Config.Upgrades do
		levels[stat] = 0
	end
	return {
		userId = userId,
		money = 0,
		levels = levels,
		backpack = Backpack.new(Formulas.statValue("Capacity", 0)),
		deepestLayer = 0,
		slot = nil,
		inPit = false,
		lastHit = 0,
		lastTravel = -math.huge,
		travelling = false,
	}
end

function PlayerState.stat(state: State, name: string): number
	return Formulas.statValue(name, state.levels[name] or 0)
end

-- Ajusta la capacidad de la mochila a su nivel actual, sin tocar lo que lleva.
function PlayerState.refreshCapacity(state: State)
	state.backpack.capacity = PlayerState.stat(state, "Capacity")
end

function PlayerState.register(player: Player, state: State)
	states[player] = state
end

function PlayerState.remove(player: Player)
	states[player] = nil
end

function PlayerState.get(player: Player): State?
	return states[player]
end

-- Copia el estado a atributos del Player para que el cliente lo muestre.
function PlayerState.publish(player: Player, state: State)
	player:SetAttribute("Money", state.money)
	player:SetAttribute("BackpackUsed", state.backpack.used)
	player:SetAttribute("BackpackCapacity", state.backpack.capacity)
	player:SetAttribute("DeepestLayer", state.deepestLayer)
	player:SetAttribute("InPit", state.inPit)
	for stat, level in state.levels do
		player:SetAttribute("Level_" .. stat, level)
		player:SetAttribute("Stat_" .. stat, PlayerState.stat(state, stat))
	end
end

return PlayerState
