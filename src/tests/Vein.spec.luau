--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Server = game:GetService("ServerScriptService").Server
local Backpack = require(ReplicatedStorage.Shared.Backpack)
local Config = require(ReplicatedStorage.Shared.Config)
local VeinService = require(Server.VeinService)
local PitService = require(Server.PitService)
local MiningService = require(Server.MiningService)
local PlayerState = require(Server.PlayerState)
local TravelService = require(Server.TravelService)

local SLOT = 12
local OWNER = 999

local function setup()
	PitService.build(SLOT, OWNER, 1, 1, 1)
	local state = PlayerState.new(OWNER)
	state.slot = SLOT
	state.pit = 1
	return state
end

local function layerBlocks(layer: number): { BasePart }
	local out = {}
	local folder = workspace.Pits["Slot_" .. SLOT].Blocks:FindFirstChild("Layer_" .. layer)
	for _, b in folder:GetChildren() do
		if b:IsA("BasePart") then
			table.insert(out, b)
		end
	end
	return out
end

local function hasEffects(block: BasePart): boolean
	return block:FindFirstChild("VetaAura") ~= nil
		or block:FindFirstChild("VetaChispas") ~= nil
		or CollectionService:HasTag(block, VeinService.TAG)
		or block:GetAttribute("VeinEnds") ~= nil
end

-- Golpea hasta romper (o hasta que el golpe no sea "Hit").
-- Devuelve el resultado y las unidades que dio la veta (0 si no hubo veta a tiempo).
local function breakBlock(state, block: BasePart, start: number): (string, number)
	local now = start
	local result, _, vein = MiningService.applyHit(state, block, now)
	while result == "Hit" do
		now += 1
		result, _, vein = MiningService.applyHit(state, block, now)
	end
	return result, vein
end

local function withRoll(value: number, fn: () -> ())
	local saved = VeinService.roll
	VeinService.roll = function()
		return value
	end
	local ok, err = pcall(fn)
	VeinService.roll = saved
	PitService.clear(SLOT)
	if not ok then
		error(err, 0)
	end
end

return {
	["primera rotura garantiza veta vecina y el doble no cuenta dos veces"] = function(t)
		withRoll(1, function()
			local state = setup()
			local first = layerBlocks(1)[1]
			local pos = first.Position
			breakBlock(state, first, 100)
			local nextBlock = VeinService.active(SLOT) :: BasePart
			t.truthy(nextBlock and hasEffects(nextBlock))
			t.near((nextBlock.Position - pos).Magnitude, Config.Pit.BlockSize, 0.01)
			local _, units = breakBlock(state, nextBlock, 103)
			t.eq(units, 2)
			t.eq(state.backpack.used, 3)
			t.eq(state.fever.count, 2)
			t.eq(VeinService.active(SLOT), nil)
		end)
	end,
	["un veterano no obtiene la garantía otra vez"] = function(t)
		withRoll(1, function()
			local state = setup()
			state.blocksMined = 40
			breakBlock(state, layerBlocks(1)[1], 100)
			t.eq(VeinService.active(SLOT), nil)
		end)
	end,
	["onda solo debilita vecinos ortogonales sin regalar minerales"] = function(t)
		withRoll(1, function()
			local state = setup()
			state.blocksMined = 14
			state.fever = {pit = 1, count = 14, deadline = 104}
			for _, part in layerBlocks(1) do
				if part:GetAttribute("X") == 3 and part:GetAttribute("Z") == 3 then
					breakBlock(state, part, 100)
					break
				end
			end
			local weakened = 0
			for _, part in layerBlocks(1) do
				if part:GetAttribute("HP") == 1 then weakened += 1 end
			end
			t.eq(weakened, 4)
			t.eq(state.blocksMined, 15)
			t.eq(state.backpack.used, 1)
		end)
	end,
	["addMany añade hasta llenar y dice cuántas entraron"] = function(t)
		local bp = Backpack.new(5)
		bp.used = 4
		t.eq(Backpack.addMany(bp, "Roca", 3), 1)
		t.eq(bp.used, 5)
		t.eq(bp.counts.Roca, 1)
		t.eq(Backpack.addMany(bp, "Roca", 2), 0)
		t.eq(bp.used, 5)
	end,
	["la configuración de la veta está en rango"] = function(t)
		local v = Config.Vein
		t.truthy(v.Chance > 0 and v.Chance <= 1, "probabilidad")
		t.truthy(v.Duration >= 5 and v.Duration <= 8, "duración entre 5 y 8 s")
		t.truthy(v.Multiplier == 2 or v.Multiplier == 3, "multiplicador x2 o x3")
	end,
	["al activarse una capa con suerte, un bloque de esa capa se vuelve veta"] = function(t)
		withRoll(0, function()
			setup()
			local block = VeinService.refresh(SLOT, 1, 100)
			t.truthy(block ~= nil, "no salió veta")
			local b = block :: BasePart
			t.eq(b:GetAttribute("Layer"), 1)
			t.truthy(b:FindFirstChild("VetaAura") and b:FindFirstChild("VetaAura"):IsA("Highlight"), "falta el Highlight")
			t.truthy(b:FindFirstChild("VetaChispas") and b:FindFirstChild("VetaChispas"):IsA("ParticleEmitter"), "faltan las partículas")
			t.truthy(CollectionService:HasTag(b, VeinService.TAG), "falta la etiqueta")
			t.eq(typeof(b:GetAttribute("VeinEnds")), "number")
			t.eq(VeinService.active(SLOT), b)
		end)
	end,
	["sin suerte no hay veta y la misma capa no vuelve a tirar"] = function(t)
		withRoll(0.99, function()
			setup()
			t.eq(VeinService.refresh(SLOT, 1, 100), nil)
			VeinService.roll = function()
				return 0
			end
			t.eq(VeinService.refresh(SLOT, 1, 101), nil, "la misma capa volvió a tirar")
			t.truthy(VeinService.refresh(SLOT, 2, 102) ~= nil, "la capa nueva no tiró")
		end)
	end,
	["al cambiar de capa se limpia la veta anterior"] = function(t)
		withRoll(0, function()
			setup()
			local first = VeinService.refresh(SLOT, 1, 100) :: BasePart
			VeinService.refresh(SLOT, 2, 101)
			t.eq(hasEffects(first), false)
		end)
	end,
	["al vencer se apagan los efectos y se avisa al dueño"] = function(t)
		withRoll(0, function()
			setup()
			local warned: number? = nil
			local savedCb = VeinService.onExpired
			VeinService.onExpired = function(userId: number)
				warned = userId
			end
			local block = VeinService.refresh(SLOT, 1, 100) :: BasePart
			VeinService.expire(SLOT)
			VeinService.onExpired = savedCb
			t.eq(hasEffects(block), false)
			t.eq(VeinService.active(SLOT), nil)
			t.eq(warned, OWNER)
			t.truthy(block.Parent ~= nil, "el bloque debe seguir ahí")
		end)
	end,
	["claim a tiempo da el multiplicador, tarde da 1"] = function(t)
		withRoll(0, function()
			setup()
			local savedCb = VeinService.onExpired
			VeinService.onExpired = function() end
			local blocks = layerBlocks(1)
			VeinService.spawn(SLOT, blocks[1], 100)
			t.eq(VeinService.claim(SLOT, blocks[2], 101), 1, "otro bloque no es veta")
			t.eq(VeinService.claim(SLOT, blocks[1], 101), Config.Vein.Multiplier)
			t.eq(VeinService.active(SLOT), nil)
			VeinService.spawn(SLOT, blocks[3], 100)
			t.eq(VeinService.claim(SLOT, blocks[3], 100 + Config.Vein.Duration + 0.1), 1, "vencida")
			t.eq(hasEffects(blocks[3]), false)
			VeinService.onExpired = savedCb
		end)
	end,
	["PitService.clear limpia la veta"] = function(t)
		withRoll(0, function()
			setup()
			VeinService.refresh(SLOT, 1, 100)
			PitService.clear(SLOT)
			t.eq(VeinService.active(SLOT), nil)
		end)
	end,
	["salir del pozo apaga la veta"] = function(t)
		withRoll(0, function()
			local state = setup()
			local block = VeinService.refresh(SLOT, 1, 100) :: BasePart
			local fakePlayer = Instance.new("Folder") -- leavePit solo lo pasa a publish
			pcall(TravelService.leavePit, fakePlayer :: any, state)
			fakePlayer:Destroy()
			t.eq(VeinService.active(SLOT), nil)
			t.eq(hasEffects(block), false)
		end)
	end,
	["romper la veta a tiempo multiplica el mineral sin tocar estadísticas"] = function(t)
		withRoll(1, function()
			local state = setup()
			local block = layerBlocks(1)[1]
			VeinService.spawn(SLOT, block, 100)
			local result, vein = breakBlock(state, block, 100)
			t.eq(result, "Broken")
			t.eq(vein, Config.Vein.Multiplier)
			t.eq(state.backpack.used, Config.Vein.Multiplier)
			t.eq(state.backpack.counts.Roca, Config.Vein.Multiplier)
			t.eq(state.blocksMined, 1)
		end)
	end,
	["con la mochila casi llena el bonus no desborda"] = function(t)
		withRoll(1, function()
			local state = setup()
			state.backpack.used = state.backpack.capacity - 1
			local block = layerBlocks(1)[1]
			VeinService.spawn(SLOT, block, 100)
			local result, vein = breakBlock(state, block, 100)
			t.eq(result, "Broken")
			t.eq(vein, 1)
			t.eq(state.backpack.used, state.backpack.capacity)
			t.eq(state.backpack.counts.Roca, 1)
		end)
	end,
	["romper la veta tarde da lo normal"] = function(t)
		withRoll(1, function()
			local state = setup()
			local savedCb = VeinService.onExpired
			VeinService.onExpired = function() end
			local block = layerBlocks(1)[1]
			VeinService.spawn(SLOT, block, 100)
			local _, vein = breakBlock(state, block, 100 + Config.Vein.Duration + 1)
			VeinService.onExpired = savedCb
			t.eq(state.backpack.used, 1)
			t.eq(vein, 0)
		end)
	end,
}
