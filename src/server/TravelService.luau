--!strict
-- Viajes: entrada de la mina, al spawn y a la última profundidad. Al salir del pozo, el pozo se borra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local PitService = require(script.Parent.PitService)
local PlayerState = require(script.Parent.PlayerState)

-- "Ok": viajó. "Busy": ya había un viaje en curso. "NoSlot": todos los pozos están ocupados.
export type TravelResult = "Ok" | "Busy" | "NoSlot"

local TravelService = {}

function TravelService.canTravel(state: PlayerState.State, now: number): boolean
	return now - state.lastTravel >= Config.TeleportCooldown
end

function TravelService.deepestStartLayer(state: PlayerState.State, pit: number): number
	return math.max(1, PlayerState.deepestIn(state, pit))
end

-- Quien entró al juego cuando no quedaban pozos recibe uno en cuanto se libere.
function TravelService.ensureSlot(state: PlayerState.State): boolean
	if state.slot == nil then
		state.slot = PitService.allocateSlot(state.userId)
	end
	return state.slot ~= nil
end

-- Un viaje a la vez por jugador: mientras uno espera a que cargue la zona, otro no puede rehacer el pozo.
function TravelService.tryBegin(state: PlayerState.State): boolean
	if state.travelling then
		return false
	end
	state.travelling = true
	return true
end

function TravelService.finish(state: PlayerState.State)
	state.travelling = false
end

local function moveTo(player: Player, position: Vector3)
	pcall(function()
		player:RequestStreamAroundAsync(position)
	end)
	local character = player.Character
	if character then
		character:PivotTo(CFrame.new(position))
	end
end

local function spawnPosition(): Vector3
	local spawnLocation = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawnLocation then
		return spawnLocation.Position + Vector3.new(0, 4, 0)
	end
	return Vector3.new(0, 10, 0)
end

local function intoPit(player: Player, state: PlayerState.State, layer: number): TravelResult
	if not TravelService.ensureSlot(state) then
		return "NoSlot"
	end
	if not TravelService.tryBegin(state) then
		return "Busy"
	end
	local slot = state.slot :: number
	local ok, err = pcall(function()
		PitService.build(slot, state.userId, 1, layer)
		state.pit = 1
		moveTo(player, PitLayout.standPosition(slot, layer))
		PlayerState.publish(player, state)
	end)
	TravelService.finish(state) -- siempre, aunque falle, para no bloquear los viajes
	if not ok then
		warn("Fallo al entrar al pozo: " .. tostring(err))
	end
	return "Ok"
end

function TravelService.enterMine(player: Player, state: PlayerState.State): TravelResult
	return intoPit(player, state, 1)
end

function TravelService.toDeepest(player: Player, state: PlayerState.State): TravelResult
	return intoPit(player, state, TravelService.deepestStartLayer(state, 1))
end

-- Sale del pozo sin mover al jugador (por ejemplo, al morir): el pozo se borra.
function TravelService.leavePit(player: Player, state: PlayerState.State)
	if state.slot then
		PitService.clear(state.slot)
	end
	state.pit = nil
	PlayerState.publish(player, state)
end

function TravelService.toSpawn(player: Player, state: PlayerState.State): TravelResult
	if not TravelService.tryBegin(state) then
		return "Busy"
	end
	local ok, err = pcall(function()
		TravelService.leavePit(player, state)
		moveTo(player, spawnPosition())
	end)
	TravelService.finish(state)
	if not ok then
		warn("Fallo al volver al spawn: " .. tostring(err))
	end
	return "Ok"
end

return TravelService
