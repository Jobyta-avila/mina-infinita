--!strict
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Server
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local MineEvents = require(Shared.MineEvents)
local RelicConfig = require(Shared.RelicConfig)
local Relics = require(Shared.Relics)
local BlockMarks = require(Server.BlockMarks)
local Excavation = require(Server.Excavation)
local Events = require(Server.MineEventService)
local MiningService = require(Server.MiningService)
local PitMemory = require(Server.PitMemory)
local PitService = require(Server.PitService)
local PlayerState = require(Server.PlayerState)
local Special = require(Server.SpecialBlocks)
local VeinService = require(Server.VeinService)

local cfg = Config.MineEvents
local SLOT = 12
local OWNER = 999
local turn = 0 -- cada prueba usa eventos distintos

local function setup(pit: number?)
	local at = pit or 2
	local state = PlayerState.new(OWNER)
	state.slot = SLOT
	state.pit = at
	state.unlockedPit = math.max(at, 2)
	state.tier = #Config.Tiers
	state.saveEnabled = true
	state.backpack.capacity = 500
	PitService.build(SLOT, OWNER, at, 1, 5, PitMemory.forPit(state.memory, at))
	return state
end

-- Segundo en que empieza un evento nuevo de ese tipo.
local function start(kind: string): number
	turn += 1
	return (turn * #cfg.Order + (table.find(cfg.Order, kind) :: number) - 1) * cfg.Every
end

local function marked(): { BasePart }
	local out = {}
	for _, block in CollectionService:GetTagged(MineEvents.TAG) do
		if block:IsDescendantOf(workspace) and block:GetAttribute("Owner") == OWNER then
			table.insert(out, block :: BasePart)
		end
	end
	return out
end

local clock = 1000
local function breakIt(state: any, block: BasePart): any
	local report: any = { hits = {} }
	local result
	repeat
		clock += 5
		result = MiningService.applyHit(state, block, clock, report)
	until result ~= "Hit"
	return report, result
end

local function done(state: any)
	Events.leave(state)
	PitService.clear(SLOT)
end

local function blockIn(layer: number): { BasePart }
	return workspace.Pits["Slot_" .. SLOT].Blocks["Layer_" .. layer]:GetChildren() :: any
end

return {
	["temblor: 4 bloques por sacudida, a un golpe y anotados en la memoria"] = function(t)
		local state, at = setup(), start("Temblor")
		t.eq(Events.step(state, at + 0.2, false), nil)
		local first = marked()
		t.eq(#first, 4)
		for _, block in first do
			t.eq(block:GetAttribute("HP"), 1)
			t.eq(block:GetAttribute(MineEvents.MARK), "Temblor")
			t.eq(PitMemory.hpAt(state.memory[2], block:GetAttribute("Layer") :: number, block:GetAttribute("X") :: number, block:GetAttribute("Z") :: number), 1)
		end
		Events.step(state, at + 19, false)
		t.eq(#marked(), 4)
		Events.step(state, at + 20, false)
		t.eq(#marked(), 8)
		Events.step(state, at + 41, false)
		t.eq(#marked(), 12)
		Events.step(state, at + 55, false)
		t.eq(#marked(), 12)
		local p = Events.progress(state) :: MineEvents.Progress
		t.eq(p.total, 12)
		t.eq(p.shakes, 3)
		done(state)
	end,
	["temblor: un golpe rompe lo agrietado y lo cuenta; al terminar sigue agrietado"] = function(t)
		local state, at = setup(), start("Temblor")
		Events.step(state, at, false)
		clock += 5
		local result = MiningService.applyHit(state, marked()[1], clock)
		t.eq(result, "Broken")
		t.eq((Events.progress(state) :: MineEvents.Progress).broken, 1)
		local ended = Events.step(state, at + 60, false) :: Events.Result
		t.eq(ended.kind, "Temblor")
		t.eq(ended.broken, 1)
		t.eq(ended.pit, 2)
		t.eq(#marked(), 3, "las grietas se quedan")
		t.eq(Events.progress(state), nil)
		t.eq(Events.step(state, at + 61, false), nil, "avisa una sola vez")
		done(state)
	end,
	["las grietas de un temblor anterior también suman en el nuevo, sin pasarse del total"] = function(t)
		local state, at = setup(), start("Temblor")
		Events.step(state, at, false)
		Events.step(state, at + 60, false)
		local old = marked()
		t.eq(#old, 4)
		turn += 1 -- gasta también el temblor siguiente
		Events.step(state, at + 900, false)
		t.eq(#marked(), 8)
		t.eq((Events.claim(state, old[1]) :: any).kind, "Temblor")
		local p = Events.progress(state) :: MineEvents.Progress
		t.eq(p.broken, 1)
		t.eq(p.total, 12)
		Events.step(state, at + 920, false)
		Events.step(state, at + 940, false)
		for _, block in marked() do
			Events.claim(state, block)
		end
		p = Events.progress(state) :: MineEvents.Progress
		t.eq(p.broken, 12)
		t.eq(p.total, 12)
		done(state)
	end,
	["llegar tarde al temblor da la sacudida que toca y las que faltan"] = function(t)
		local state, at = setup(), start("Temblor")
		Events.step(state, at + 25, false)
		t.eq(#marked(), 4)
		t.eq((Events.progress(state) :: MineEvents.Progress).total, 8)
		Events.step(state, at + 40, false)
		t.eq(#marked(), 8)
		done(state)
	end,
	["con menos de 10 segundos ya no se entra"] = function(t)
		local state, at = setup(), start("Apagon")
		Events.step(state, at + 50.5, false)
		t.eq(#marked(), 0)
		t.eq(Events.progress(state), nil)
		done(state)
	end,
	["apagón: 8 bloques dan 3 minerales y no cuentan como veta"] = function(t)
		local state, at = setup(), start("Apagon")
		Events.step(state, at, false)
		local blocks = marked()
		t.eq(#blocks, 8)
		t.eq(blocks[1]:GetAttribute("HP"), Formulas.oreById(blocks[1]:GetAttribute("Ore") :: string).hp)
		local report = breakIt(state, blocks[1])
		t.eq(report.event.kind, "Apagon")
		t.eq(report.event.units, 3)
		t.eq(report.wave, nil)
		t.eq(state.backpack.used, 3)
		Events.step(state, at + 60, false)
		t.eq(#marked(), 0, "el brillo se va")
		t.eq(blocks[2]:GetAttribute(MineEvents.MARK), nil)
		done(state)
	end,
	["apagón con la mochila casi llena: entra lo que cabe"] = function(t)
		local state, at = setup(), start("Apagon")
		state.backpack.capacity = 2
		Events.step(state, at, false)
		local report = breakIt(state, marked()[1])
		t.eq(report.event.units, 2)
		t.eq(state.backpack.used, 2)
		done(state)
	end,
	["geodas: 2, y cada una da 1 fragmento exacto aunque tenga el Buscador"] = function(t)
		local state, at = setup(), start("Geodas")
		state.perks.Reliquias = 10
		Events.step(state, at, false)
		local blocks = marked()
		t.eq(#blocks, 2)
		local report = breakIt(state, blocks[1])
		t.eq(report.event.fragments, 1)
		t.eq(report.event.money, 0)
		t.eq(state.fragments[2], Relics.pointsFor(1))
		t.eq(state.backpack.used, 1)
		done(state)
	end,
	["geoda con el pozo completo o en su tope: paga como un bloque dorado"] = function(t)
		for _, full in { true, false } do
			local state, at = setup(), start("Geodas")
			for _, relic in RelicConfig.ofPit(2) do
				if full then
					state.relics[relic.id] = true
				end
			end
			state.fragments[2] = if full then nil else Relics.clampPoints({}, 2, math.huge)
			local kept = state.fragments[2]
			Events.step(state, at, false)
			local block = marked()[1]
			local ore = block:GetAttribute("Ore") :: string
			local money, earned = state.money, state.roundEarned
			local report = breakIt(state, block)
			local expected = Formulas.sellValue({ [ore] = Config.Special.GoldBonus }, PlayerState.valueMult(state))
			t.truthy(expected > 0)
			t.eq(report.event.fragments, 0)
			t.near(report.event.money, expected, 1e-6)
			t.near(state.money - money, expected, 1e-6)
			t.near(state.roundEarned - earned, expected, 1e-6)
			t.eq(state.fragments[2], kept)
			done(state)
		end
	end,
	["solo marca bloques normales, a la vista y que se pueden picar"] = function(t)
		for _ = 1, 6 do
			local state = setup()
			for _, block in blockIn(1) do
				if ((block:GetAttribute("X") :: number) + (block:GetAttribute("Z") :: number)) % 3 == 0 then
					block:Destroy() -- huecos: se ve la capa 2
				end
			end
			Events.step(state, start("Apagon"), false)
			t.eq(#marked(), 8)
			for _, block in marked() do
				for _, name in { "Special", "VeinEnds", "Buried", "MoleRock" } do
					t.eq(block:GetAttribute(name), nil)
				end
				local layer = block:GetAttribute("Layer") :: number
				t.truthy(layer <= Config.Pit.MaxShaft)
				for _, other in if layer > 1 then blockIn(layer - 1) else {} do
					t.truthy(other:GetAttribute("X") ~= block:GetAttribute("X") or other:GetAttribute("Z") ~= block:GetAttribute("Z"), "tapado")
				end
			end
			done(state)
		end
	end,
	["vetas, cofre enterrado, bombas y rayos respetan lo marcado"] = function(t)
		local state = setup()
		Events.step(state, start("Temblor"), false)
		local keep = marked()[1]
		for _, block in blockIn(1) do
			if BlockMarks.free(block) then
				block:SetAttribute("MoleRock", true)
			end
		end
		VeinService.clear(SLOT)
		local saved = VeinService.roll
		VeinService.roll = function()
			return 0
		end
		local vein = VeinService.refresh(SLOT, 1, 0)
		VeinService.roll = saved
		t.eq(vein, nil)
		state.quests.charge = state.quests.need
		t.eq(Excavation.reveal(state, keep.Position), nil)
		for _, block in blockIn(1) do
			block:SetAttribute("MoleRock", nil)
		end
		for _, block in blockIn(1) do
			for _, kind in { "Bomb", "Bolt" } do
				for _, hit in Special.targets(block, kind, 8) do
					t.eq(hit:GetAttribute(MineEvents.MARK), nil)
				end
			end
		end
		done(state)
	end,
	["vender y volver no lo repite; otro pozo tampoco, y al regresar sigue lo que faltaba"] = function(t)
		local state, at = setup(), start("Geodas")
		Events.step(state, at, false)
		breakIt(state, marked()[1])
		local left = marked()[1]
		local x, z, layer = left:GetAttribute("X"), left:GetAttribute("Z"), left:GetAttribute("Layer")
		state.pit = nil
		Events.step(state, at + 5, false)
		t.eq(#marked(), 1, "en la superficie sigue ahí")
		state.pit = 2
		Events.step(state, at + 10, false)
		t.eq(#marked(), 1)
		-- Va al Pozo 3 y regresa: el espacio se arma de nuevo cada vez.
		state.unlockedPit = 3
		state.pit = 3
		PitService.build(SLOT, OWNER, 3, 1, 5, PitMemory.forPit(state.memory, 3))
		Events.step(state, at + 20, false)
		t.eq(#marked(), 0)
		state.pit = 2
		PitService.build(SLOT, OWNER, 2, 1, 5, PitMemory.forPit(state.memory, 2))
		Events.step(state, at + 30, false)
		local again = marked()
		t.eq(#again, 1)
		t.eq(again[1]:GetAttribute("X"), x)
		t.eq(again[1]:GetAttribute("Z"), z)
		t.eq(again[1]:GetAttribute("Layer"), layer)
		breakIt(state, again[1])
		local p = Events.progress(state) :: MineEvents.Progress
		t.eq(p.broken, 2)
		t.eq(p.total, 2)
		done(state)
	end,
	["regenerar, prestigiar o cambiar de partida cierra el evento sin repetirlo"] = function(t)
		local state, at = setup(), start("Geodas")
		Events.step(state, at, false)
		state.memory[2] = nil
		PitService.build(SLOT, OWNER, 2, 1, 5, PitMemory.forPit(state.memory, 2))
		Events.step(state, at + 5, false)
		Events.step(state, at + 6, false)
		t.eq(#marked(), 0)
		t.eq((Events.progress(state) :: MineEvents.Progress).pit, 0)
		t.eq((Events.step(state, at + 60, false) :: Events.Result).broken, 0)
		done(state)
	end,
	["salir del servidor y volver en el mismo evento no lo repite"] = function(t)
		local state, at = setup(), start("Geodas")
		Events.step(state, at, false)
		t.eq((Events.leave(state) :: Events.Result).total, 2)
		t.eq(#marked(), 0)
		Events.step(state, at + 5, false)
		t.eq(#marked(), 0)
		Events.step(state, at + cfg.Every, false)
		t.eq(#marked(), 4, "el siguiente sí")
		done(state)
	end,
	["Pozo 1, sin el Pozo 2, sin partida cargada o en pausa: no empieza"] = function(t)
		local one = setup(1)
		Events.step(one, start("Apagon"), false)
		t.eq(#marked(), 0)
		done(one)
		local state, at = setup(), start("Apagon")
		state.unlockedPit = 1
		Events.step(state, at, false)
		t.eq(#marked(), 0)
		state.unlockedPit = 2
		state.saveEnabled = false
		Events.step(state, at + 1, false)
		t.eq(#marked(), 0)
		state.saveEnabled = true
		Events.step(state, at + 2, true)
		t.eq(#marked(), 0)
		Events.step(state, at + 3, false)
		t.eq(#marked(), 8, "al acabar la pausa, sí")
		done(state)
	end,
	["los bloques de otro jugador no cuentan"] = function(t)
		local state = setup()
		Events.step(state, start("Geodas"), false)
		local other = PlayerState.new(OWNER + 1)
		t.eq(Events.claim(other, marked()[1]), nil)
		t.eq((Events.progress(state) :: MineEvents.Progress).broken, 0)
		done(state)
	end,
}
