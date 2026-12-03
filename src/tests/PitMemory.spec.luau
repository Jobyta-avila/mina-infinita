local ServerScriptService = game:GetService("ServerScriptService")
local PitMemory = require(ServerScriptService.Server.PitMemory)
local PlayerState = require(ServerScriptService.Server.PlayerState)

return {
	["un pozo nuevo empieza en la capa 1 y sin bloques"] = function(t)
		local mem = PitMemory.forPit({}, 1)
		t.eq(mem.lo, 1)
		t.eq(PitMemory.hpAt(mem, 1, 1, 1), nil)
	end,
	["cada pozo tiene su memoria"] = function(t)
		local memory = {}
		PitMemory.record(PitMemory.forPit(memory, 1), 3, 2, 4, 0)
		t.eq(PitMemory.hpAt(PitMemory.forPit(memory, 2), 3, 2, 4), nil)
		t.eq(PitMemory.hpAt(PitMemory.forPit(memory, 1), 3, 2, 4), 0)
	end,
	["anota roto y dañado"] = function(t)
		local mem = PitMemory.forPit({}, 1)
		PitMemory.record(mem, 3, 2, 4, 0)
		PitMemory.record(mem, 3, 2, 5, 120)
		t.eq(PitMemory.hpAt(mem, 3, 2, 4), 0)
		t.eq(PitMemory.hpAt(mem, 3, 2, 5), 120)
	end,
	["recortar borra lo de arriba"] = function(t)
		local mem = PitMemory.forPit({}, 1)
		PitMemory.record(mem, 2, 1, 1, 0)
		PitMemory.record(mem, 7, 1, 1, 0)
		PitMemory.trimAbove(mem, 5)
		t.eq(mem.lo, 5)
		t.eq(PitMemory.hpAt(mem, 2, 1, 1), nil)
		t.eq(PitMemory.hpAt(mem, 7, 1, 1), 0)
	end,
	["recortar nunca baja lo"] = function(t)
		local mem = PitMemory.forPit({}, 1)
		PitMemory.trimAbove(mem, 5)
		PitMemory.trimAbove(mem, 3)
		t.eq(mem.lo, 5)
	end,
	["no anota encima de lo"] = function(t)
		local mem = PitMemory.forPit({}, 1)
		PitMemory.trimAbove(mem, 5)
		PitMemory.record(mem, 2, 1, 1, 0)
		t.eq(PitMemory.hpAt(mem, 2, 1, 1), nil)
	end,
	["reset deja todos los pozos nuevos"] = function(t)
		local memory = {}
		PitMemory.record(PitMemory.forPit(memory, 1), 4, 1, 1, 0)
		PitMemory.trimAbove(PitMemory.forPit(memory, 2), 6)
		PitMemory.reset(memory)
		t.eq(PitMemory.forPit(memory, 1).lo, 1)
		t.eq(next(PitMemory.forPit(memory, 1).blocks), nil)
		t.eq(PitMemory.forPit(memory, 2).lo, 1)
	end,
	["el estado nuevo trae memoria vacía"] = function(t)
		t.eq(next(PlayerState.new(1).memory), nil)
	end,
}
