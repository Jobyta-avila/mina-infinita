--!strict
-- Golpes al pozo. applyHit es la lógica pura (sin chequeo de distancia); el handler del remote vive en Main.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Backpack = require(Shared.Backpack)
local Formulas = require(Shared.Formulas)
local Config = require(Shared.Config)
local PitService = require(script.Parent.PitService)
local PitMemory = require(script.Parent.PitMemory)
local PortalService = require(script.Parent.PortalService)
local PlayerState = require(script.Parent.PlayerState)

-- "BrokenNoOre": se rompió sin dar mineral porque el tier es bajo.
-- "BackpackFull": la mochila está llena, así que el golpe no hace nada.
-- "TooDeep": el bloque está más de MaxShaft capas debajo de la primera sin terminar.
export type HitResult = "Rejected" | "Hit" | "Broken" | "BrokenNoOre" | "BackpackFull" | "TooDeep"

local MiningService = {}

-- El segundo valor es true solo si este golpe creó el portal (primera vez por pozo construido).
function MiningService.applyHit(state: PlayerState.State, block: Instance, now: number): (HitResult, boolean)
	if typeof(block) ~= "Instance" or not block:IsA("BasePart") or block.Parent == nil then
		return "Rejected", false
	end
	if block:GetAttribute("Owner") ~= state.userId then
		return "Rejected", false
	end
	local pit = block:GetAttribute("Pit")
	if typeof(pit) ~= "number" or pit ~= state.pit then
		return "Rejected", false
	end
	local hp = block:GetAttribute("HP")
	local oreId = block:GetAttribute("Ore")
	local layer = block:GetAttribute("Layer")
	local bx, bz = block:GetAttribute("X"), block:GetAttribute("Z")
	if typeof(hp) ~= "number" or typeof(oreId) ~= "string" or typeof(layer) ~= "number" or typeof(bx) ~= "number" or typeof(bz) ~= "number" then
		return "Rejected", false
	end
	-- No se baja más de MaxShaft capas por un solo hueco: antes hay que terminar las de arriba.
	local topOpen = if state.slot then PitService.topOpenLayer(state.slot) else nil
	if topOpen and not Formulas.canDigLayer(layer, topOpen) then
		return "TooDeep", false
	end
	if now - state.lastHit < Formulas.minHitInterval(PlayerState.stat(state, "Speed")) * Formulas.slowdown(state.tier, pit) then
		return "Rejected", false
	end
	state.lastHit = now
	-- Con la mochila llena no se pica: hay que ir a vender.
	if state.backpack.used >= state.backpack.capacity then
		return "BackpackFull", false
	end

	-- Cada golpe queda en la memoria del pozo (si el espacio tiene una).
	local mem = if state.slot then PitService.memoryOf(state.slot) else nil
	local remaining = hp - PlayerState.power(state)
	if remaining > 0 then
		block:SetAttribute("HP", remaining)
		if mem then
			PitMemory.record(mem, layer, bx, bz, remaining)
		end
		return "Hit", false
	end

	-- Se anota antes de ensureLayers, que puede recortar la memoria.
	if mem then
		PitMemory.record(mem, layer, bx, bz, 0)
	end
	block:Destroy()
	local extracted = Formulas.canExtract(state.tier, pit)
	if extracted then
		Backpack.add(state.backpack, oreId)
	end
	if layer > PlayerState.deepestIn(state, pit) then
		state.deepest[pit] = layer
	end
	-- Métricas históricas del leaderboard (permanentes: el prestigio no las toca).
	state.blocksMined += 1
	state.maxDepth = math.max(state.maxDepth, Formulas.depthScore(pit, layer))
	-- Siempre, no solo al superar la profundidad: quien vuelve por la entrada también necesita capas nuevas.
	if state.slot then
		PitService.ensureLayers(state.slot, state.userId, layer)
	end
	local opened = false
	-- Al romper el fondo de un pozo con salida, aparece el portal.
	if layer == Config.Pit.Layers and state.pit and Config.Pits[state.pit].portalTo then
		opened = PortalService.openIn(state) ~= nil
	end
	return (if extracted then "Broken" else "BrokenNoOre"), opened
end

return MiningService
