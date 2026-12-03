--!strict
-- Viajes: entrada de la mina, al spawn y a la última profundidad. Al salir del pozo, el pozo se borra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PitLayout = require(Shared.PitLayout)
local PitService = require(script.Parent.PitService)
local PlayerState = require(script.Parent.PlayerState)
local PortalService = require(script.Parent.PortalService)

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

-- ¿Puede entrar a ese pozo? Acepta cualquier valor (el cliente puede mandar basura).
function TravelService.canEnter(state: PlayerState.State, pit: any): boolean
	return Formulas.pitAvailable(pit) and pit <= state.unlockedPit
end

local function intoPit(player: Player, state: PlayerState.State, pit: number, layer: number): TravelResult
	if not TravelService.ensureSlot(state) then
		return "NoSlot"
	end
	if not TravelService.tryBegin(state) then
		return "Busy"
	end
	local slot = state.slot :: number
	local ok, err = pcall(function()
		PitService.build(slot, state.userId, pit, layer, layer)
		state.pit = pit
		-- Quien ya llegó al fondo encuentra el portal abierto.
		if PlayerState.deepestIn(state, pit) >= Config.Pit.Layers then
			PortalService.openIn(state)
		end
		moveTo(player, PitLayout.standPosition(slot, layer))
		PlayerState.publish(player, state)
	end)
	TravelService.finish(state) -- siempre, aunque falle, para no bloquear los viajes
	if not ok then
		warn("Fallo al entrar al pozo: " .. tostring(err))
	end
	return "Ok"
end

function TravelService.toPit(player: Player, state: PlayerState.State, pit: number, layer: number): TravelResult
	return intoPit(player, state, pit, layer)
end

function TravelService.enterMine(player: Player, state: PlayerState.State): TravelResult
	return TravelService.toPit(player, state, 1, 1)
end

function TravelService.toDeepest(player: Player, state: PlayerState.State, pit: number): TravelResult
	return TravelService.toPit(player, state, pit, TravelService.deepestStartLayer(state, pit))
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
