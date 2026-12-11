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
local VeinService = require(script.Parent.VeinService)

-- "BrokenNoOre": se rompió sin dar mineral porque el tier es bajo.
-- "BackpackFull": la mochila está llena, así que el golpe no hace nada.
-- "TooDeep": el bloque está más de MaxShaft capas debajo de la primera sin terminar.
export type HitResult = "Rejected" | "Hit" | "Broken" | "BrokenNoOre" | "BackpackFull" | "TooDeep"

local MiningService = {}

-- El segundo valor es true solo si este golpe creó el portal (primera vez por pozo construido).
-- El tercero son las unidades que entraron por romper una Veta Sobrecargada a tiempo (0 si no).
function MiningService.applyHit(state: PlayerState.State, block: Instance, now: number): (HitResult, boolean, number)
	if typeof(block) ~= "Instance" or not block:IsA("BasePart") or block.Parent == nil then
		return "Rejected", false, 0
	end
	if block:GetAttribute("Owner") ~= state.userId then
		return "Rejected", false, 0
	end
	local pit = block:GetAttribute("Pit")
	if typeof(pit) ~= "number" or pit ~= state.pit then
		return "Rejected", false, 0
	end
	local hp = block:GetAttribute("HP")
	local oreId = block:GetAttribute("Ore")
	local layer = block:GetAttribute("Layer")
	local bx, bz = block:GetAttribute("X"), block:GetAttribute("Z")
	if typeof(hp) ~= "number" or typeof(oreId) ~= "string" or typeof(layer) ~= "number" or typeof(bx) ~= "number" or typeof(bz) ~= "number" then
		return "Rejected", false, 0
	end
	-- No se baja más de MaxShaft capas por un solo hueco: antes hay que terminar las de arriba.
	local topOpen = if state.slot then PitService.topOpenLayer(state.slot) else nil
	if topOpen and not Formulas.canDigLayer(layer, topOpen) then
		return "TooDeep", false, 0
	end
	if now - state.lastHit < Formulas.minHitInterval(PlayerState.stat(state, "Speed")) * Formulas.slowdown(state.tier, pit) then
		return "Rejected", false, 0
	end
	state.lastHit = now
	-- Con la mochila llena no se pica: hay que ir a vender.
	if state.backpack.used >= state.backpack.capacity then
		return "BackpackFull", false, 0
	end

	-- Cada golpe queda en la memoria del pozo (si el espacio tiene una).
	local mem = if state.slot then PitService.memoryOf(state.slot) else nil
	local remaining = hp - PlayerState.power(state)
	if remaining > 0 then
		block:SetAttribute("HP", remaining)
		if mem then
			PitMemory.record(mem, layer, bx, bz, remaining)
		end
		-- La capa activa puede haber cambiado (primer golpe en el pozo): tira el azar de la veta.
		if state.slot then
			VeinService.refresh(state.slot, topOpen, now)
		end
		return "Hit", false, 0
	end

	-- Se anota antes de ensureLayers, que puede recortar la memoria.
	if mem then
		PitMemory.record(mem, layer, bx, bz, 0)
	end
	-- Antes de destruirlo: la veta se cobra (o se apaga) con el bloque todavía vivo.
	local units = if state.slot then VeinService.claim(state.slot, block, now) else 1
	block:Destroy()
	local extracted = Formulas.canExtract(state.tier, pit)
	local veinUnits = 0
	if extracted then
		-- Hay al menos un hueco (se comprobó arriba); el bonus para justo en la capacidad.
		local added = Backpack.addMany(state.backpack, oreId, units)
		if units > 1 then
			veinUnits = added
		end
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
		VeinService.refresh(state.slot, PitService.topOpenLayer(state.slot), now)
	end
	local opened = false
	-- Al romper el fondo de un pozo con salida, aparece el portal.
	if layer == Config.Pit.Layers and state.pit and Config.Pits[state.pit].portalTo then
		opened = PortalService.openIn(state) ~= nil
	end
	return (if extracted then "Broken" else "BrokenNoOre"), opened, veinUnits
end

return MiningService
