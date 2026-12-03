--!strict
-- Viajes: entrada de la mina, al spawn y a la última profundidad. Al salir del pozo, el pozo se borra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local PitService = require(script.Parent.PitService)
local PlayerState = require(script.Parent.PlayerState)

local TravelService = {}

function TravelService.canTravel(state: PlayerState.State, now: number): boolean
	return now - state.lastTravel >= Config.TeleportCooldown
end

function TravelService.deepestStartLayer(state: PlayerState.State): number
	return math.max(1, state.deepestLayer)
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

local function intoPit(player: Player, state: PlayerState.State, layer: number)
	local slot = state.slot
	if not slot then
		return
	end
	PitService.build(slot, state.userId, layer)
	state.inPit = true
	moveTo(player, PitLayout.standPosition(slot, layer))
	PlayerState.publish(player, state)
end

function TravelService.enterMine(player: Player, state: PlayerState.State)
	intoPit(player, state, 1)
end

function TravelService.toDeepest(player: Player, state: PlayerState.State)
	intoPit(player, state, TravelService.deepestStartLayer(state))
end

-- Sale del pozo sin mover al jugador (por ejemplo, al morir): el pozo se borra.
function TravelService.leavePit(player: Player, state: PlayerState.State)
	if state.slot then
		PitService.clear(state.slot)
	end
	state.inPit = false
	PlayerState.publish(player, state)
end

function TravelService.toSpawn(player: Player, state: PlayerState.State)
	TravelService.leavePit(player, state)
	moveTo(player, spawnPosition())
end

return TravelService
