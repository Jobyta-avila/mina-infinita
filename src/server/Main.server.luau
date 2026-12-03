--!strict
-- Punto de entrada del servidor.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Las pruebas corren antes de conectar los eventos de jugadores.
if RunService:IsStudio() then
	local tests = ServerStorage:FindFirstChild("Tests")
	local runner = tests and tests:FindFirstChild("RunAll")
	if runner and runner:IsA("ModuleScript") then
		(require(runner) :: any).run()
	end
end

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerState = require(script.Parent.PlayerState)
local Kit = require(script.Parent.Kit)
local PitService = require(script.Parent.PitService)

for _, name in { "HitBlock", "Travel", "BuyUpgrade", "Notify" } do
	Remotes.get(name)
end

local function onCharacterAdded(player: Player, _character: Model)
	Kit.give(player)
end

local function onPlayerAdded(player: Player)
	local state = PlayerState.new(player.UserId)
	state.slot = PitService.allocateSlot(player.UserId)
	if state.slot == nil then
		warn("No quedan espacios de pozo libres para " .. player.Name)
	end
	PlayerState.register(player, state)
	PlayerState.publish(player, state)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

local function onPlayerRemoving(player: Player)
	local state = PlayerState.get(player)
	if state and state.slot then
		PitService.freeSlot(state.slot)
	end
	PlayerState.remove(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
