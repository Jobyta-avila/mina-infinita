local PitService = require(game:GetService("ServerScriptService").Server.PitService)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local SLOT = 12
local PER_LAYER = 6 * 6

return {
	["construir crea las capas cercanas"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1)
		t.eq(PitService.blockCount(SLOT), PER_LAYER * 6)
		PitService.clear(SLOT)
	end,
	["ensureLayers no repite capas y precarga"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1)
		PitService.ensureLayers(SLOT, 1, 1)
		t.eq(PitService.blockCount(SLOT), PER_LAYER * 6)
		PitService.ensureLayers(SLOT, 1, 3)
		t.eq(PitService.blockCount(SLOT), PER_LAYER * 8)
		PitService.clear(SLOT)
	end,
	["al bajar se borran las capas que quedan muy arriba"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 1)
		PitService.ensureLayers(SLOT, 1, 10)
		local blocks = workspace.Pits["Slot_" .. SLOT].Blocks
		local count = PitService.blockCount(SLOT)
		local layer4 = blocks:FindFirstChild("Layer_4")
		local layer5 = blocks:FindFirstChild("Layer_5")
		local layer15 = blocks:FindFirstChild("Layer_15")
		PitService.clear(SLOT)
		t.eq(layer4, nil, "la capa 4 sigue")
		t.truthy(layer5 ~= nil, "falta la capa 5")
		t.truthy(layer15 ~= nil, "falta la capa 15")
		t.eq(count, PER_LAYER * 11)
	end,
	["construir cerca del fondo no pasa de la capa 30"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 1, 1, 28)
		t.eq(PitService.blockCount(SLOT), PER_LAYER * 3)
		PitService.clear(SLOT)
		t.eq(PitService.blockCount(SLOT), 0)
	end,
	["los bloques llevan sus atributos"] = function(t)
		PitService.clear(SLOT)
		PitService.build(SLOT, 77, 1, 1)
		local block = workspace.Pits["Slot_" .. SLOT].Blocks:FindFirstChildWhichIsA("BasePart", true) :: BasePart
		t.eq(block:GetAttribute("Owner"), 77)
		t.eq(block:GetAttribute("Slot"), SLOT)
		t.truthy(block:GetAttribute("HP") ~= nil)
		t.truthy(block:GetAttribute("Ore") ~= nil)
		t.truthy(block:GetAttribute("Layer") ~= nil)
		PitService.clear(SLOT)
	end,
	["asignar y liberar espacios"] = function(t)
		local taken = {}
		local seen = {}
		while true do
			local slot = PitService.allocateSlot(1000 + #taken)
			if slot == nil then
				break
			end
			t.eq(seen[slot], nil, "espacio repetido")
			seen[slot] = true
			table.insert(taken, slot)
			t.truthy(#taken <= 12, "más de 12 espacios")
		end
		t.truthy(#taken >= 1)
		local freed = taken[1]
		PitService.freeSlot(freed)
		t.eq(PitService.allocateSlot(999), freed)
		for _, slot in taken do
			PitService.freeSlot(slot)
		end
	end,
	["liberar un espacio borra sus bloques"] = function(t)
		local slot = PitService.allocateSlot(555)
		t.truthy(slot ~= nil)
		PitService.build(slot :: number, 555, 1, 1)
		t.truthy(PitService.blockCount(slot :: number) > 0)
		PitService.freeSlot(slot :: number)
		t.eq(PitService.blockCount(slot :: number), 0)
	end,
	["el Pozo 2 se arma con sus minerales y paredes"] = function(t)
		PitService.build(SLOT, 1, 2, 1)
		local slotFolder = workspace.Pits["Slot_" .. SLOT]
		local block = slotFolder.Blocks.Layer_1:FindFirstChildWhichIsA("BasePart")
		local ore, pitAttr, wall, current = block:GetAttribute("Ore"), block:GetAttribute("Pit"), slotFolder.Structure.ParedNorte.Color, PitService.currentPit(SLOT)
		PitService.build(SLOT, 1, 1, 1)
		local wallBack = slotFolder.Structure.ParedNorte.Color
		PitService.clear(SLOT)
		t.eq(ore, "Cuarzo"); t.eq(pitAttr, 2); t.eq(current, 2)
		t.eq(wall, Config.Pits[2].wallColor); t.eq(wallBack, Config.Pits[1].wallColor)
		t.eq(PitService.currentPit(SLOT), nil)
	end,
}
