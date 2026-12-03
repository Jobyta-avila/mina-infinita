--!strict
-- Golpes al pozo. applyHit es la lógica pura (sin chequeo de distancia); el handler del remote vive en Main.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Backpack = require(Shared.Backpack)
local Formulas = require(Shared.Formulas)
local PitService = require(script.Parent.PitService)
local PlayerState = require(script.Parent.PlayerState)

export type HitResult = "Rejected" | "Hit" | "Broken" | "BackpackFull"

local MiningService = {}

function MiningService.applyHit(state: PlayerState.State, block: Instance, now: number): HitResult
	if typeof(block) ~= "Instance" or not block:IsA("BasePart") or block.Parent == nil then
		return "Rejected"
	end
	if block:GetAttribute("Owner") ~= state.userId then
		return "Rejected"
	end
	local hp = block:GetAttribute("HP")
	local oreId = block:GetAttribute("Ore")
	local layer = block:GetAttribute("Layer")
	if typeof(hp) ~= "number" or typeof(oreId) ~= "string" or typeof(layer) ~= "number" then
		return "Rejected"
	end
	if now - state.lastHit < Formulas.minHitInterval(PlayerState.stat(state, "Speed")) then
		return "Rejected"
	end
	state.lastHit = now

	local remaining = hp - PlayerState.stat(state, "Power")
	if remaining > 0 then
		block:SetAttribute("HP", remaining)
		return "Hit"
	end

	block:Destroy()
	local added = Backpack.add(state.backpack, oreId)
	if layer > state.deepestLayer then
		state.deepestLayer = layer
	end
	-- Siempre, no solo al superar la profundidad: quien vuelve por la entrada también necesita capas nuevas.
	if state.slot then
		PitService.ensureLayers(state.slot, state.userId, layer)
	end
	return if added then "Broken" else "BackpackFull"
end

return MiningService
