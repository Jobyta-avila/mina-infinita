--!strict
-- Golpes al pozo. applyHit es la lógica pura (sin chequeo de distancia); el handler del remote vive en Main.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Backpack = require(Shared.Backpack)
local Boosts = require(Shared.Boosts)
local Formulas = require(Shared.Formulas)
local Config = require(Shared.Config)
local Fever = require(Shared.Fever)
local BoostService = require(script.Parent.BoostService)
local MineEventService = require(script.Parent.MineEventService)
local Special = require(script.Parent.SpecialBlocks)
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

-- La onda deja los cuatro vecinos de la misma capa a un golpe. Solo romperlos da botín.
local function shockwave(folder: Instance, state: PlayerState.State, pit: number, layer: number, x: number, z: number)
	local mem = if state.slot then PitService.memoryOf(state.slot) else nil
	for _, part in folder:GetChildren() do
		if not part:IsA("BasePart") or part:GetAttribute("Owner") ~= state.userId
			or part:GetAttribute("Pit") ~= pit or part:GetAttribute("Layer") ~= layer then continue end
		local i, j, hp = part:GetAttribute("X"), part:GetAttribute("Z"), part:GetAttribute("HP")
		if typeof(i) == "number" and typeof(j) == "number" and typeof(hp) == "number"
			and hp > 1 and math.abs(i-x) + math.abs(j-z) == 1 then
			part:SetAttribute("HP", 1)
			if mem then PitMemory.record(mem, layer, i, j, 1) end
		end
	end
end

-- El segundo valor es true solo si este golpe creó el portal (primera vez por pozo construido).
-- El tercero son las unidades que entraron por romper una Veta Sobrecargada a tiempo (0 si no).
function MiningService.applyHit(state: PlayerState.State, block: Instance, now: number, output: Special.Report?): (HitResult, boolean, number)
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
	local chain = Fever.active(state.fever, pit, now)
	local chosen = state.boosts[pit]
	local speed = PlayerState.stat(state, "Speed") * Fever.speed(if chain then chain.count else 0, Boosts.comboBonus(chosen))
	if now - state.lastHit < Formulas.minHitInterval(speed) * Formulas.slowdown(state.tier, pit) then
		return "Rejected", false, 0
	end
	state.lastHit = now
	-- Con la mochila llena no se pica: hay que ir a vender.
	if state.backpack.used >= state.backpack.capacity then
		return "BackpackFull", false, 0
	end

	-- Cada golpe queda en la memoria del pozo (si el espacio tiene una).
	local mem = if state.slot then PitService.memoryOf(state.slot) else nil
	local boost = if state.rainbowUntil and now < state.rainbowUntil then Config.Special.Power else 1
	local remaining = hp - PlayerState.power(state)*boost*Boosts.damage(chosen)
	local frenzy, veinChance = Boosts.frenzy(chosen), Boosts.veinChance(chosen)
	-- Recién salida la ventana de ayudas, el combo sigue en pausa aunque llegue un golpe que ya venía.
	local choosing = state.boostPauseUntil ~= nil and now < state.boostPauseUntil
	if remaining > 0 then
		block:SetAttribute("HP", remaining)
		if mem then
			PitMemory.record(mem, layer, bx, bz, remaining)
		end
		if Formulas.canExtract(state.tier, pit) then
			state.fever = Fever.hit(chain, pit, now, false, choosing, frenzy)
		end
		-- Reservar la primera tirada hasta que haya un hueco junto al jugador.
		if state.slot and (state.blocksMined > 0 or pit ~= 1) then
			VeinService.refresh(state.slot, topOpen, now, nil, veinChance)
		end
		return "Hit", false, 0
	end

	-- Se anota antes de ensureLayers, que puede recortar la memoria.
	if mem then
		PitMemory.record(mem, layer, bx, bz, 0)
	end
	-- Antes de destruirlo: la veta se cobra (o se apaga) con el bloque todavía vivo.
	local units = if state.slot then VeinService.claim(state.slot, block, now) else 1
	local parent, position = block.Parent, block.Position
	local extracted = Formulas.canExtract(state.tier, pit)
	local first = pit == 1 and state.blocksMined == 0
	local report: Special.Report = output or {hits={}}
	report.event = MineEventService.claim(state, block)
	local kind = block:GetAttribute("Special")
	local others: {BasePart} = {}
	if extracted and typeof(kind) == "string" then
		others = Special.targets(block,kind,state.backpack.capacity-state.backpack.used-units)
		Special.reward(state,oreId,kind,now,report)
	end
	block:Destroy()
	local veinUnits = 0
	if extracted then
		-- Hay al menos un hueco (se comprobó arriba); el bonus para justo en la capacidad.
		-- Lo que brilla en el apagón da más, sin contar como veta: no la avisa ni hace su onda.
		local added = Backpack.addMany(state.backpack, oreId, math.max(units, if report.event then report.event.units else 1))
		if report.event then
			report.event.units = added
		end
		local nextChain, wave = Fever.hit(chain, pit, now, true, choosing or state.backpack.used >= state.backpack.capacity, frenzy)
		state.fever = nextChain
		-- Con Buen ojo, la veta rota a tiempo hace la misma onda.
		if (wave or (units > 1 and Boosts.level(chosen, "Ojo") > 0)) and parent then
			report.wave = position
			shockwave(parent, state, pit, layer, bx, bz)
		end
		for _, other in others do
			local x,z = other:GetAttribute("X"),other:GetAttribute("Z")
			if Backpack.addMany(state.backpack,oreId,1) ~= 1 then break end
			if mem then PitMemory.record(mem,layer,x,z,0) end
			table.insert(report.hits,other.Position)
			other:Destroy()
			local c, pulse = Fever.hit(state.fever,pit,now,true,choosing or state.backpack.used >= state.backpack.capacity,frenzy)
			state.fever = c
			if pulse and parent then
				report.wave = other.Position
				shockwave(parent,state,pit,layer,x,z)
			end
		end
		if units > 1 then
			veinUnits = added
		end
	end
	if layer > PlayerState.deepestIn(state, pit) then
		state.deepest[pit] = layer
	end
	-- Métricas históricas del leaderboard (permanentes: el prestigio no las toca).
	state.blocksMined += 1 + #report.hits
	state.maxDepth = math.max(state.maxDepth, Formulas.depthScore(pit, layer))
	-- Siempre, no solo al superar la profundidad: quien vuelve por la entrada también necesita capas nuevas.
	if state.slot then
		PitService.ensureLayers(state.slot, state.userId, layer)
		VeinService.refresh(state.slot, PitService.topOpenLayer(state.slot), now, if first then position else nil, veinChance)
	end
	if extracted then
		report.offer = BoostService.offer(state, now)
	end
	local opened = false
	-- Al romper el fondo de un pozo con salida, aparece el portal.
	if layer == Config.Pit.Layers and state.pit and Config.Pits[state.pit].portalTo then
		opened = PortalService.openIn(state) ~= nil
	end
	return (if extracted then "Broken" else "BrokenNoOre"), opened, veinUnits
end

return MiningService
