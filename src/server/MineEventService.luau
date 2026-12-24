--!strict
-- Eventos en la mina: marca los bloques de cada jugador, recuerda qué evento le tocó y paga una sola vez.
-- Main llama a step varias veces por segundo; MiningService llama a claim al romper un bloque.
-- El evento se queda en el pozo donde empezó: si el pozo se arma de nuevo, los bloques que faltan se vuelven a marcar.

local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local MineEvents = require(Shared.MineEvents)
local BlockMarks = require(script.Parent.BlockMarks)
local PitMemory = require(script.Parent.PitMemory)
local PitService = require(script.Parent.PitService)
local PlayerState = require(script.Parent.PlayerState)
local RelicService = require(script.Parent.RelicService)

local cfg = Config.MineEvents
local TAG, MARK = MineEvents.TAG, MineEvents.MARK

type State = PlayerState.State
type Run = {
	id: number,
	kind: string,
	pit: number,
	mem: PitMemory.Memory, -- si la memoria del pozo pasa a ser otra (regenerar, prestigio, modo prueba), se cierra
	marks: { [BasePart]: string }, -- bloque -> "capa:x:z"
	given: number,
	broken: number,
	shakes: number, -- sacudidas dadas
	skipped: number, -- sacudidas que pasaron antes de que llegara
	closed: boolean,
}

-- Cómo le fue a un jugador en un evento, para la analítica.
export type Result = { kind: string, pit: number, broken: number, total: number }
-- Lo que da un bloque marcado al romperse. units: minerales que entrega en vez de 1.
export type Prize = { kind: string, units: number, fragments: number, canBuild: boolean, money: number }

local MineEventService = {}

local rng = Random.new()
local runs: { [number]: Run } = {} -- userId -> evento en curso
local gone: { [number]: number } = {} -- userId -> evento que ya jugó antes de salir del servidor
local goneId = 0

local function unmark(block: BasePart)
	CollectionService:RemoveTag(block, TAG)
	block:SetAttribute(MARK, nil)
end

local function put(run: Run, block: BasePart, key: string)
	run.marks[block] = key
	block:SetAttribute(MARK, run.kind)
	CollectionService:AddTag(block, TAG)
	if run.kind == "Temblor" then
		block:SetAttribute("HP", math.min(1, block:GetAttribute("HP") :: number))
		local layer, x, z = string.match(key, "(%d+):(%d+):(%d+)")
		PitMemory.record(run.mem, tonumber(layer) :: number, tonumber(x) :: number, tonumber(z) :: number, 1)
	end
end

local function keyOf(block: BasePart): string
	return block:GetAttribute("Layer") .. ":" .. block:GetAttribute("X") .. ":" .. block:GetAttribute("Z")
end

local function layerFolder(slot: number, layer: number): Instance?
	local pits = workspace:FindFirstChild("Pits")
	local node = pits and pits:FindFirstChild("Slot_" .. slot)
	local blocks = node and node:FindFirstChild("Blocks")
	return blocks and blocks:FindFirstChild("Layer_" .. layer)
end

-- Bloques normales que ya se pueden picar y que no tienen otro encima (los tapados no se verían).
local function candidates(state: State): { BasePart }
	local list: { BasePart } = {}
	local slot = state.slot
	local top = if slot then PitService.topOpenLayer(slot) else nil
	if not slot or not top then
		return list
	end
	local above: { [string]: boolean } = {}
	for layer = top, top + Config.Pit.MaxShaft - 1 do
		local here: { [string]: boolean } = {}
		local folder = layerFolder(slot, layer)
		for _, block in if folder then folder:GetChildren() else {} do
			if not block:IsA("BasePart") or block:GetAttribute("Ore") == nil then
				continue
			end
			local column = block:GetAttribute("X") .. ":" .. block:GetAttribute("Z")
			here[column] = true
			if not above[column] and block:GetAttribute("Owner") == state.userId and block:GetAttribute("Pit") == state.pit and BlockMarks.free(block) then
				table.insert(list, block)
			end
		end
		for column in above do
			here[column] = true
		end
		above = here
	end
	return list
end

local function give(state: State, run: Run)
	local list = candidates(state)
	rng:Shuffle(list)
	for i = 1, math.min(cfg.Blocks[run.kind], #list) do
		put(run, list[i], keyOf(list[i]))
		run.given += 1
	end
end

-- El pozo se armó de nuevo desde su memoria: los bloques marcados son otros en el mismo lugar.
local function remark(state: State, run: Run)
	for block, key in run.marks do
		if block.Parent then
			continue
		end
		run.marks[block] = nil
		local layer = tonumber(string.match(key, "^%d+")) :: number
		local folder = layerFolder(state.slot :: number, layer)
		local found = false
		for _, other in if folder then folder:GetChildren() else {} do
			if other:IsA("BasePart") and BlockMarks.free(other) and keyOf(other) == key then
				put(run, other, key)
				found = true
				break
			end
		end
		if not found then
			run.given -= 1
		end
	end
end

-- Se van el brillo y las geodas; lo agrietado se queda agrietado.
local function drop(run: Run)
	for block in run.marks do
		if run.kind ~= "Temblor" and block.Parent then
			unmark(block)
		end
	end
	table.clear(run.marks)
end

local function total(run: Run): number
	local pending = if run.kind == "Temblor" then #cfg.Shakes - run.skipped - run.shakes else 0
	return run.given + pending * cfg.Blocks[run.kind]
end

local function result(run: Run): Result
	return { kind = run.kind, pit = run.pit, broken = run.broken, total = if run.closed then run.given else total(run) }
end

local function ready(state: State): boolean
	return state.saveEnabled or state.loadFailed or state.testMode
end

-- Avanza el evento de un jugador. t: MineEvents.now(). hold: ahora no se le interrumpe.
-- Devuelve cómo le fue cuando el evento termina, una sola vez.
function MineEventService.step(state: State, t: number, hold: boolean): Result?
	local event = MineEvents.at(t)
	local live = event and event.phase == "During"
	local run = runs[state.userId]
	if run and (not live or (event :: MineEvents.Event).id ~= run.id) then
		drop(run)
		runs[state.userId] = nil
		return result(run)
	end
	if not live or not event then
		return nil
	end
	if run and not run.closed and state.memory[run.pit] ~= run.mem then
		run.given = run.broken
		run.closed = true
		drop(run)
	end
	local pit = state.pit
	if hold or not pit or not state.slot or (run and (run.closed or run.pit ~= pit)) then
		return nil
	end
	local due = MineEvents.shakesDue(event.elapsed)
	if not run then
		if pit < cfg.FromPit or state.unlockedPit < cfg.FromPit or event.left < cfg.LateLimit or not ready(state)
			or (goneId == event.id and gone[state.userId]) or #candidates(state) == 0 then
			return nil
		end
		local fresh: Run = {
			id = event.id,
			kind = event.kind,
			pit = pit,
			mem = PitMemory.forPit(state.memory, pit),
			marks = {},
			given = 0,
			broken = 0,
			shakes = 0,
			skipped = if event.kind == "Temblor" then due - 1 else 0,
			closed = false,
		}
		runs[state.userId] = fresh
		run = fresh
		if event.kind ~= "Temblor" then
			give(state, fresh)
		end
	else
		remark(state, run)
	end
	if run.kind == "Temblor" and run.skipped + run.shakes < due then
		run.shakes += 1
		give(state, run)
	end
	return nil
end

-- Al romper `block`, antes de destruirlo. Devuelve lo que da si era de su evento.
function MineEventService.claim(state: State, block: BasePart): Prize?
	local run = runs[state.userId]
	if not run then
		return nil
	end
	-- Las grietas que quedaron de otro temblor se ven igual: también suman, sin pasar del total.
	local old = run.kind == "Temblor" and not run.closed and block:GetAttribute(MARK) == run.kind
		and block:GetAttribute("Owner") == state.userId and block:GetAttribute("Pit") == run.pit
	if not run.marks[block] and not old then
		return nil
	end
	run.marks[block] = nil
	run.broken = math.min(run.broken + 1, total(run))
	local prize: Prize = { kind = run.kind, units = 1, fragments = 0, canBuild = false, money = 0 }
	if run.kind == "Apagon" then
		prize.units = cfg.GlowUnits
	elseif run.kind == "Geodas" then
		prize.fragments, prize.canBuild = RelicService.addFragment(state, run.pit)
		if prize.fragments == 0 then
			-- Pozo completo, o ya con todos los fragmentos que puede usar: paga como un bloque dorado.
			prize.money = Formulas.sellValue({ [block:GetAttribute("Ore") :: string] = Config.Special.GoldBonus }, PlayerState.valueMult(state))
			state.money += prize.money
			state.roundEarned += prize.money
		end
	end
	return prize
end

-- Avance que ve el cliente (atributo MineEvent).
function MineEventService.progress(state: State): MineEvents.Progress?
	local run = runs[state.userId]
	if not run then
		return nil
	end
	return { id = run.id, pit = if run.closed then 0 else run.pit, broken = run.broken, total = total(run), shakes = run.shakes }
end

-- Sale del servidor. Si vuelve durante el mismo evento, no se le repite.
function MineEventService.leave(state: State): Result?
	local run = runs[state.userId]
	if not run then
		return nil
	end
	runs[state.userId] = nil
	if goneId ~= run.id then
		goneId = run.id
		table.clear(gone)
	end
	gone[state.userId] = run.id
	drop(run)
	return result(run)
end

return MineEventService
