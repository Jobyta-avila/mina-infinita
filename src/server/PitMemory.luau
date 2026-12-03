--!strict
-- Memoria de bloques por pozo: qué bloques se rompieron o dañaron. Solo vive en el servidor.
-- No depende de PlayerState (PlayerState usa el tipo Memory).

export type Memory = {
	lo: number, -- capa más alta (número menor) que aún se recuerda
	blocks: { [string]: number }, -- "<capa>:<x>:<z>" -> vida que queda (0 = roto)
}

local PitMemory = {}

local function key(layer: number, x: number, z: number): string
	return layer .. ":" .. x .. ":" .. z
end

function PitMemory.forPit(memory: { [number]: Memory }, pit: number): Memory
	local mem = memory[pit]
	if not mem then
		mem = { lo = 1, blocks = {} }
		memory[pit] = mem
	end
	return mem
end

function PitMemory.record(mem: Memory, layer: number, x: number, z: number, hp: number)
	if layer < mem.lo then
		return
	end
	mem.blocks[key(layer, x, z)] = hp
end

function PitMemory.hpAt(mem: Memory, layer: number, x: number, z: number): number?
	return mem.blocks[key(layer, x, z)]
end

function PitMemory.trimAbove(mem: Memory, lo: number)
	if lo <= mem.lo then
		return
	end
	mem.lo = lo
	for k in mem.blocks do
		local layer = tonumber(string.match(k, "^(%d+):"))
		if layer and layer < lo then
			mem.blocks[k] = nil
		end
	end
end

-- Para el prestigio (Fase 2B): olvida todos los pozos.
function PitMemory.reset(memory: { [number]: Memory })
	table.clear(memory)
end

return PitMemory
