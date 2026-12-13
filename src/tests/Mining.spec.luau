local Server = game:GetService("ServerScriptService").Server
local MiningService = require(Server.MiningService)
local PitService = require(Server.PitService)
local PlayerState = require(Server.PlayerState)
local PitMemory = require(Server.PitMemory)
local SPEED = require(game:GetService("ReplicatedStorage").Shared.Config).MiningSpeed -- ritmo: multiplica el poder

local SLOT = 12
local OWNER = 999

local function setup(pit: number?)
	PitService.build(SLOT, OWNER, pit or 1, 1, 1)
	local state = PlayerState.new(OWNER)
	state.slot = SLOT
	state.pit = pit or 1
	return state
end

local function blockAt(layer: number): BasePart
	local folder = workspace.Pits["Slot_" .. SLOT].Blocks:FindFirstChild("Layer_" .. layer)
	return folder:FindFirstChildWhichIsA("BasePart") :: BasePart
end

-- Arma el pozo 1 con ServerStorage.Modelos.Block_Stone preparado por `prepare` (el real se aparta y se
-- devuelve al final) y cuenta cómo quedó un bloque de la capa 1 (Roca).
local function withStoneModel(prepare: (Folder) -> ()): { [string]: any }
	local ServerStorage = game:GetService("ServerStorage")
	local folder = ServerStorage:FindFirstChild("Modelos") :: Folder?
	local created = folder == nil
	if not folder then
		local f = Instance.new("Folder")
		f.Name = "Modelos"
		f.Parent = ServerStorage
		folder = f
	end
	local modelos = folder :: Folder
	local original = modelos:FindFirstChild("Block_Stone")
	if original then
		original.Parent = nil
	end
	prepare(modelos)
	PitService.build(SLOT, OWNER, 1, 1, 1)
	local block = blockAt(1)
	local fake = modelos:FindFirstChild("Block_Stone")
	local seen = {
		marca = block:GetAttribute("Marca"),
		name = block.Name,
		class = block.ClassName,
		size = block.Size,
		anchored = block.Anchored,
		hp = block:GetAttribute("HP"),
		color = block.Color,
		fakeSize = fake and (fake :: BasePart).Size,
	}
	PitService.clear(SLOT)
	if fake then
		fake:Destroy()
	end
	if original then
		original.Parent = modelos
	end
	if created then
		modelos:Destroy()
	end
	return seen
end

-- Golpea con tiempos válidos hasta que el resultado deje de ser "Hit".
-- Vacía las capas 1..upto, como si el jugador ya las hubiera terminado (regla de MaxShaft).
local function clearLayers(upto: number)
	for layer = 1, upto do
		local folder = workspace.Pits["Slot_" .. SLOT].Blocks:FindFirstChild("Layer_" .. layer)
		if folder then
			folder:ClearAllChildren()
		end
	end
end

local function breakBlock(state, block, startTime: number): (string, number)
	local now = startTime
	local result = MiningService.applyHit(state, block, now)
	while result == "Hit" do
		now += 1
		result = MiningService.applyHit(state, block, now)
	end
	return result, now
end

return {
	["un golpe quita el poder del pico"] = function(t)
		local state = setup()
		local block = blockAt(1)
		t.eq(MiningService.applyHit(state, block, 100), "Hit")
		t.near(block:GetAttribute("HP"), 10 - 2 * SPEED, 1e-9) -- Roca 10, Poder 2
		PitService.clear(SLOT)
	end,
	["golpear más rápido que la velocidad se rechaza"] = function(t)
		local state = setup()
		local block = blockAt(1)
		MiningService.applyHit(state, block, 100)
		t.eq(MiningService.applyHit(state, block, 100.1), "Rejected")
		t.near(block:GetAttribute("HP"), 10 - 2 * SPEED, 1e-9) -- Roca 10, Poder 2
		PitService.clear(SLOT)
	end,
	["romper un bloque lo guarda en la mochila"] = function(t)
		local state = setup()
		local block = blockAt(1)
		local result = breakBlock(state, block, 100)
		t.eq(result, "Broken")
		t.eq(block.Parent, nil)
		t.eq(state.backpack.counts.Roca, 1)
		t.eq(PlayerState.deepestIn(state, 1), 1)
		t.eq(state.blocksMined, 1)
		t.eq(state.maxDepth, 1)
		PitService.clear(SLOT)
	end,
	["romper en una capa menos honda no baja el récord de profundidad"] = function(t)
		local state = setup()
		state.maxDepth = 95
		breakBlock(state, blockAt(1), 100)
		PitService.clear(SLOT)
		t.eq(state.maxDepth, 95)
		t.eq(state.blocksMined, 1)
	end,
	["bloque de otro jugador o algo que no es bloque se rechaza"] = function(t)
		local state = setup()
		local block = blockAt(1)
		block:SetAttribute("Owner", 123)
		t.eq(MiningService.applyHit(state, block, 100), "Rejected")
		t.eq(block:GetAttribute("HP"), 10)
		t.eq(MiningService.applyHit(state, Instance.new("Folder"), 200), "Rejected")
		t.eq(MiningService.applyHit(state, nil :: any, 300), "Rejected")
		PitService.clear(SLOT)
	end,
	["con la mochila llena no se puede picar"] = function(t)
		local state = setup()
		state.backpack.used = state.backpack.capacity
		local block = blockAt(1)
		local first = MiningService.applyHit(state, block, 100)
		local second = MiningService.applyHit(state, block, 101)
		local hp, parent = block:GetAttribute("HP"), block.Parent
		PitService.clear(SLOT)
		t.eq(first, "BackpackFull")
		t.eq(second, "BackpackFull")
		t.eq(hp, 10, "el bloque recibió daño")
		t.truthy(parent ~= nil, "el bloque se rompió")
		t.eq(state.backpack.used, state.backpack.capacity)
	end,
	["el último hueco de la mochila se llena al romper"] = function(t)
		local state = setup()
		state.backpack.used = state.backpack.capacity - 1
		local block = blockAt(1)
		local result = breakBlock(state, block, 100)
		PitService.clear(SLOT)
		t.eq(result, "Broken")
		t.eq(state.backpack.used, state.backpack.capacity)
	end,
	["romper en la capa 6 precarga hasta la 11"] = function(t)
		local state = setup()
		clearLayers(3)
		local block = blockAt(6)
		breakBlock(state, block, 100)
		t.eq(PlayerState.deepestIn(state, 1), 6)
		t.truthy(workspace.Pits["Slot_" .. SLOT].Blocks:FindFirstChild("Layer_11") ~= nil)
		PitService.clear(SLOT)
	end,
	["volver por la entrada sigue creando capas al bajar"] = function(t)
		local state = setup()
		state.deepest[1] = 10
		clearLayers(3)
		breakBlock(state, blockAt(6), 100)
		local created = workspace.Pits["Slot_" .. SLOT].Blocks:FindFirstChild("Layer_7") ~= nil
		PitService.clear(SLOT)
		t.eq(PlayerState.deepestIn(state, 1), 10)
		t.truthy(created, "falta la capa 7")
	end,
	["la capa más honda se cuenta por pozo"] = function(t)
		local state = setup(2); state.tier = 2
		local block = blockAt(1); block:SetAttribute("HP", 1)
		local result = MiningService.applyHit(state, block, 100)
		PitService.clear(SLOT)
		t.eq(result, "Broken"); t.eq(PlayerState.deepestIn(state, 2), 1); t.eq(PlayerState.deepestIn(state, 1), 0)
		t.eq(state.maxDepth, 31)
	end,
	["un bloque de otro pozo se rechaza"] = function(t)
		local state = setup(1); blockAt(1):SetAttribute("Pit", 2)
		local result = MiningService.applyHit(state, blockAt(1), 100)
		PitService.clear(SLOT)
		t.eq(result, "Rejected")
	end,
	["el pico de hierro duplica el daño"] = function(t)
		local state = setup(1); state.tier = 2
		local block = blockAt(1)
		MiningService.applyHit(state, block, 100)
		local hp = block:GetAttribute("HP"); PitService.clear(SLOT)
		t.near(hp, 10 - 4 * SPEED, 1e-9) -- Poder 2 × pico 2
	end,
	["con tier bajo en el Pozo 2 se pica a la mitad de ritmo"] = function(t)
		local state = setup(2) -- tier 1, Velocidad 2: intervalo 0.4 × 2 = 0.8
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		local c = MiningService.applyHit(state, block, 100.9)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "Hit")
	end,
	["con tier bajo el bloque se rompe sin dar mineral"] = function(t)
		local state = setup(2)
		local block = blockAt(2); block:SetAttribute("HP", 1)
		local result = MiningService.applyHit(state, block, 100)
		local created = workspace.Pits["Slot_" .. SLOT].Blocks:FindFirstChild("Layer_7") ~= nil
		PitService.clear(SLOT)
		t.eq(result, "BrokenNoOre"); t.eq(state.backpack.used, 0)
		t.eq(PlayerState.deepestIn(state, 2), 2); t.truthy(created, "falta la capa 7")
	end,
	["en el Pozo 3 con tier 2 se pica lento y sin mineral"] = function(t)
		local state = setup(3)
		state.tier = 2
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		block:SetAttribute("HP", 1)
		local c = MiningService.applyHit(state, block, 101)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "BrokenNoOre")
		t.eq(state.backpack.used, 0)
	end,
	["en el Pozo 4 con tier 3 se pica lento y sin mineral"] = function(t)
		local state = setup(4)
		state.tier = 3
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		block:SetAttribute("HP", 1)
		local c = MiningService.applyHit(state, block, 101)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "BrokenNoOre")
		t.eq(state.backpack.used, 0)
	end,
	["en el Pozo 5 con tier 4 se pica lento y sin mineral"] = function(t)
		local state = setup(5)
		state.tier = 4
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		block:SetAttribute("HP", 1)
		local c = MiningService.applyHit(state, block, 101)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "BrokenNoOre")
		t.eq(state.backpack.used, 0)
	end,
	["en el Pozo 6 con tier 5 se pica lento y sin mineral"] = function(t)
		local state = setup(6)
		state.tier = 5
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		block:SetAttribute("HP", 1)
		local c = MiningService.applyHit(state, block, 101)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "BrokenNoOre")
		t.eq(state.backpack.used, 0)
	end,
	["en el Pozo 7 con tier 6 se pica lento y sin mineral"] = function(t)
		local state = setup(7)
		state.tier = 6
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		block:SetAttribute("HP", 1)
		local c = MiningService.applyHit(state, block, 101)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "BrokenNoOre")
		t.eq(state.backpack.used, 0)
	end,
	["en el Pozo 8 con tier 7 se pica lento y sin mineral"] = function(t)
		local state = setup(8)
		state.tier = 7
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		block:SetAttribute("HP", 1)
		local c = MiningService.applyHit(state, block, 101)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "BrokenNoOre")
		t.eq(state.backpack.used, 0)
	end,
	["en el Pozo 9 con tier 8 se pica lento y sin mineral"] = function(t)
		local state = setup(9)
		state.tier = 8
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		block:SetAttribute("HP", 1)
		local c = MiningService.applyHit(state, block, 101)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "BrokenNoOre")
		t.eq(state.backpack.used, 0)
	end,
	["en el Pozo 10 con tier 9 se pica lento y sin mineral"] = function(t)
		local state = setup(10)
		state.tier = 9
		local block = blockAt(1)
		local a = MiningService.applyHit(state, block, 100)
		local b = MiningService.applyHit(state, block, 100.5)
		block:SetAttribute("HP", 1)
		local c = MiningService.applyHit(state, block, 101)
		PitService.clear(SLOT)
		t.eq(a, "Hit"); t.eq(b, "Rejected"); t.eq(c, "BrokenNoOre")
		t.eq(state.backpack.used, 0)
	end,
	["un golpe que no rompe queda anotado"] = function(t)
		local mem = PitMemory.forPit({}, 1)
		PitService.build(SLOT, OWNER, 1, 1, 1, mem)
		local state = PlayerState.new(OWNER)
		state.slot = SLOT
		state.pit = 1
		local block = blockAt(1)
		local result = MiningService.applyHit(state, block, 100)
		local x, z = block:GetAttribute("X") :: number, block:GetAttribute("Z") :: number
		local noted, hp = PitMemory.hpAt(mem, 1, x, z), block:GetAttribute("HP")
		PitService.clear(SLOT)
		t.eq(result, "Hit")
		t.eq(noted, hp)
	end,
	["romper queda anotado como 0"] = function(t)
		local mem = PitMemory.forPit({}, 1)
		PitService.build(SLOT, OWNER, 1, 1, 1, mem)
		local state = PlayerState.new(OWNER)
		state.slot = SLOT
		state.pit = 1
		local block = blockAt(1)
		local x, z = block:GetAttribute("X") :: number, block:GetAttribute("Z") :: number
		local result = breakBlock(state, block, 100)
		local noted = PitMemory.hpAt(mem, 1, x, z)
		PitService.clear(SLOT)
		t.eq(result, "Broken")
		t.eq(noted, 0)
	end,
	["sin X ni Z el golpe se rechaza"] = function(t)
		local state = setup()
		local fake = Instance.new("Part")
		fake:SetAttribute("Owner", OWNER)
		fake:SetAttribute("Pit", 1)
		fake:SetAttribute("HP", 10)
		fake:SetAttribute("Ore", "Roca")
		fake:SetAttribute("Layer", 1)
		fake.Parent = workspace
		local result = MiningService.applyHit(state, fake, 100)
		fake:Destroy()
		PitService.clear(SLOT)
		t.eq(result, "Rejected")
	end,
	["con el tier justo el Pozo 2 da mineral"] = function(t)
		local state = setup(2); state.tier = 2
		local block = blockAt(1); block:SetAttribute("HP", 1)
		local result = MiningService.applyHit(state, block, 100)
		PitService.clear(SLOT)
		t.eq(result, "Broken"); t.eq(state.backpack.counts.Cuarzo, 1)
	end,
	["si hay modelo del mineral, el bloque es una copia del modelo"] = function(t)
		local fake
		local seen = withStoneModel(function(folder)
			fake = Instance.new("Part")
			fake.Name = "Block_Stone"
			fake.Size = Vector3.one
			fake.Anchored = false
			fake:SetAttribute("Marca", true)
			fake.Parent = folder
		end)
		t.truthy(seen.marca, "no usó el modelo")
		t.eq(seen.name, "Roca")
		t.eq(seen.size, Vector3.one * 4)
		t.eq(seen.anchored, true)
		t.eq(seen.hp, 10)
		t.eq(seen.color, Color3.fromRGB(120, 120, 120))
		t.eq(seen.fakeSize, Vector3.one) -- el modelo de ServerStorage no se toca
	end,
	["sin modelo del mineral, el bloque es una pieza simple"] = function(t)
		local seen = withStoneModel(function() end)
		t.eq(seen.marca, nil)
		t.eq(seen.class, "Part")
		t.eq(seen.size, Vector3.one * 4)
		t.eq(seen.color, Color3.fromRGB(120, 120, 120))
	end,
	["la cuarta capa bajo una sin terminar se rechaza"] = function(t)
		local state = setup()
		local deep = blockAt(4)
		local hp = deep:GetAttribute("HP")
		t.eq(MiningService.applyHit(state, deep, 100), "TooDeep")
		t.eq(deep:GetAttribute("HP"), hp)
		t.eq(state.lastHit, 0) -- no gasta el golpe
		t.eq(MiningService.applyHit(state, blockAt(3), 101), "Hit")
		PitService.clear(SLOT)
	end,
	["con la capa de arriba terminada se puede bajar una más"] = function(t)
		local state = setup()
		for _, block in workspace.Pits["Slot_" .. SLOT].Blocks.Layer_1:GetChildren() do
			block:Destroy()
		end
		t.eq(PitService.topOpenLayer(SLOT), 2)
		t.eq(MiningService.applyHit(state, blockAt(4), 100), "Hit")
		t.eq(MiningService.applyHit(state, blockAt(5), 101), "TooDeep")
		PitService.clear(SLOT)
	end,
	["las capas recortadas arriba cuentan como terminadas"] = function(t)
		PitService.build(SLOT, OWNER, 1, 10, 10)
		t.eq(PitService.topOpenLayer(SLOT), 10)
		PitService.clear(SLOT)
	end,
}
