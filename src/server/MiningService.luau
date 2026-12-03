--!strict
-- Golpes al pozo. applyHit es la lógica pura (sin chequeo de distancia); el handler del remote vive en Main.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Backpack = require(Shared.Backpack)
local Formulas = require(Shared.Formulas)
local Config = require(Shared.Config)
local PitService = require(script.Parent.PitService)
local PortalService = require(script.Parent.PortalService)
local PlayerState = require(script.Parent.PlayerState)

-- "BrokenNoOre": se rompió sin dar mineral porque el tier es bajo.
-- "BackpackFull": la mochila está llena, así que el golpe no hace nada.
export type HitResult = "Rejected" | "Hit" | "Broken" | "BrokenNoOre" | "BackpackFull"

local MiningService = {}

function MiningService.applyHit(state: PlayerState.State, block: Instance, now: number): HitResult
	if typeof(block) ~= "Instance" or not block:IsA("BasePart") or block.Parent == nil then
		return "Rejected"
	end
	if block:GetAttribute("Owner") ~= state.userId then
		return "Rejected"
	end
	local pit = block:GetAttribute("Pit")
	if typeof(pit) ~= "number" or pit ~= state.pit then
		return "Rejected"
	end
	local hp = block:GetAttribute("HP")
	local oreId = block:GetAttribute("Ore")
	local layer = block:GetAttribute("Layer")
	if typeof(hp) ~= "number" or typeof(oreId) ~= "string" or typeof(layer) ~= "number" then
		return "Rejected"
	end
	if now - state.lastHit < Formulas.minHitInterval(PlayerState.stat(state, "Speed")) * Formulas.slowdown(state.tier, pit) then
		return "Rejected"
	end
	state.lastHit = now
	-- Con la mochila llena no se pica: hay que ir a vender.
	if state.backpack.used >= state.backpack.capacity then
		return "BackpackFull"
	end

	local remaining = hp - PlayerState.power(state)
	if remaining > 0 then
		block:SetAttribute("HP", remaining)
		return "Hit"
	end

	block:Destroy()
	local extracted = Formulas.canExtract(state.tier, pit)
	if extracted then
		Backpack.add(state.backpack, oreId)
	end
	if layer > PlayerState.deepestIn(state, pit) then
		state.deepest[pit] = layer
	end
	-- Siempre, no solo al superar la profundidad: quien vuelve por la entrada también necesita capas nuevas.
	if state.slot then
		PitService.ensureLayers(state.slot, state.userId, layer)
	end
	-- Al romper el fondo de un pozo con salida, aparece el portal.
	if layer == Config.Pit.Layers and state.pit and Config.Pits[state.pit].portalTo then
		PortalService.openIn(state)
	end
	return if extracted then "Broken" else "BrokenNoOre"
end

return MiningService
