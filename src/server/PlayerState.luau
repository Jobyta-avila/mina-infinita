--!strict
-- Estado de cada jugador en el servidor. La lógica trabaja sobre State; publish() lo copia a atributos del Player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Backpack = require(Shared.Backpack)
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PitMemory = require(script.Parent.PitMemory)

export type State = {
	userId: number,
	money: number,
	levels: { [string]: number },
	backpack: Backpack.Backpack,
	pit: number?, -- pozo en el que está (nil = en el spawn)
	unlockedPit: number,
	tier: number,
	deepest: { [number]: number }, -- capa más honda por pozo
	slot: number?,
	lastHit: number,
	lastTravel: number,
	travelling: boolean, -- hay un viaje en curso (evita que dos se pisen)
	memory: { [number]: PitMemory.Memory }, -- bloques rotos/dañados por pozo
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
		pit = nil,
		unlockedPit = 1,
		tier = 1,
		deepest = {},
		slot = nil,
		lastHit = 0,
		lastTravel = -math.huge,
		travelling = false,
		memory = {},
	}
end

function PlayerState.stat(state: State, name: string): number
	return Formulas.statValue(name, state.levels[name] or 0)
end

-- Capa más honda a la que llegó en un pozo (0 si nunca picó ahí).
function PlayerState.deepestIn(state: State, pit: number): number
	return state.deepest[pit] or 0
end

-- Poder efectivo: el de las mejoras por el multiplicador del pico.
function PlayerState.power(state: State): number
	return PlayerState.stat(state, "Power") * Formulas.tierPowerMult(state.tier)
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
	player:SetAttribute("Pit", state.pit or 0)
	player:SetAttribute("InPit", state.pit ~= nil)
	player:SetAttribute("UnlockedPit", state.unlockedPit)
	player:SetAttribute("Tier", state.tier)
	for index in Config.Pits do
		player:SetAttribute("Deepest_" .. index, PlayerState.deepestIn(state, index))
	end
	for stat, level in state.levels do
		player:SetAttribute("Level_" .. stat, level)
		local value = if stat == "Power" then PlayerState.power(state) else PlayerState.stat(state, stat)
		player:SetAttribute("Stat_" .. stat, value)
	end
end

return PlayerState
