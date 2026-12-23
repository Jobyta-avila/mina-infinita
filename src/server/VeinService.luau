--!strict
-- Vetas Sobrecargadas: al activarse una capa (la primera sin terminar) puede encenderse un bloque unos
-- segundos. Si se rompe a tiempo da Config.Vein.Multiplier unidades. El servidor es la fuente de verdad:
-- la hora de fin es os.clock() y el hilo task.delay solo apaga los efectos y avisa.
-- No requiere PitService (PitService.clear llama a VeinService.clear).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

type Vein = {
	block: BasePart,
	layer: number,
	endsAt: number,
	thread: thread?,
	destroying: RBXScriptConnection?,
}

local VeinService = {}

VeinService.TAG = "VetaSobrecargada"

local rng = Random.new()
-- Tirada en [0, 1). Las pruebas la reemplazan.
VeinService.roll = function(): number
	return rng:NextNumber()
end
-- Se llama con el userId del dueño cuando una veta se agota sin romperse. Main lo conecta al aviso.
VeinService.onExpired = nil :: ((userId: number) -> ())?

local veins: { [number]: Vein } = {} -- slot -> veta encendida
local lastLayer: { [number]: number } = {} -- slot -> última capa activa que ya tiró el azar

-- Quita efectos, hilo y conexión de la veta del espacio, sin avisar.
local function dropVein(slot: number)
	local vein = veins[slot]
	if not vein then
		return
	end
	veins[slot] = nil
	if vein.thread and coroutine.running() ~= vein.thread then
		pcall(task.cancel, vein.thread)
	end
	if vein.destroying then
		vein.destroying:Disconnect()
	end
	local block = vein.block
	for _, name in { "VetaAura", "VetaChispas" } do
		local fx = block:FindFirstChild(name)
		if fx then
			fx:Destroy()
		end
	end
	CollectionService:RemoveTag(block, VeinService.TAG)
	block:SetAttribute("VeinEnds", nil)
end

-- Enciende `block` como veta (apaga la que hubiera en el espacio).
function VeinService.spawn(slot: number, block: BasePart, now: number)
	dropVein(slot)
	local cfg = Config.Vein
	local layer = block:GetAttribute("Layer")
	local vein: Vein = {
		block = block,
		layer = if typeof(layer) == "number" then layer else 0,
		endsAt = now + cfg.Duration,
	}
	lastLayer[slot] = vein.layer

	local aura = Instance.new("Highlight")
	aura.Name = "VetaAura"
	aura.FillColor = block.Color
	aura.FillTransparency = 0.55
	aura.OutlineColor = cfg.OutlineColor
	aura.OutlineTransparency = 0
	aura.DepthMode = Enum.HighlightDepthMode.Occluded
	aura.Parent = block

	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "VetaChispas"
	sparks.Color = ColorSequence.new(cfg.OutlineColor, block.Color)
	sparks.LightEmission = 1
	sparks.Rate = 14
	sparks.Lifetime = NumberRange.new(0.6, 1)
	sparks.Speed = NumberRange.new(1.5, 3)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparks.Transparency = NumberSequence.new(0.1, 1)
	sparks.Parent = block

	-- Solo para el indicador del cliente: hora del servidor compartida.
	block:SetAttribute("VeinEnds", workspace:GetServerTimeNow() + cfg.Duration)
	CollectionService:AddTag(block, VeinService.TAG)

	vein.destroying = block.Destroying:Connect(function()
		if veins[slot] == vein then
			dropVein(slot)
		end
	end)
	vein.thread = task.delay(cfg.Duration, function()
		if veins[slot] == vein then
			VeinService.expire(slot)
		end
	end)
	veins[slot] = vein
end

-- Llamar con la capa activa del espacio (nil si no hay). Solo tira el azar cuando la capa cambia.
-- `chance`: probabilidad de veta (por defecto Config.Vein.Chance). Devuelve el bloque que se encendió, si alguno.
function VeinService.refresh(slot: number, layer: number?, now: number, firstAt: Vector3?, chance: number?): BasePart?
	if layer == nil then
		if lastLayer[slot] ~= nil then
			VeinService.clear(slot)
		end
		return nil
	end
	if lastLayer[slot] == layer then
		return nil
	end
	lastLayer[slot] = layer
	local vein = veins[slot]
	if vein and vein.layer ~= layer then
		dropVein(slot)
	end
	if veins[slot] or (not firstAt and VeinService.roll() >= (chance or Config.Vein.Chance)) then
		return nil
	end
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. slot)
	local blocks = folder and folder:FindFirstChild("Blocks")
	local layerFolder = blocks and blocks:FindFirstChild("Layer_" .. layer)
	if not layerFolder then
		return nil
	end
	local candidates: { BasePart } = {}
	for _, child in layerFolder:GetChildren() do
		if child:IsA("BasePart") and child:GetAttribute("Ore") ~= nil and not child:GetAttribute("Special") and not child:GetAttribute("Buried") and not child:GetAttribute("MoleRock") then
			table.insert(candidates, child)
		end
	end
	if #candidates == 0 then
		return nil
	end
	local block = candidates[rng:NextInteger(1, #candidates)]
	if firstAt then
		for _, other in candidates do
			if (other.Position - firstAt).Magnitude < (block.Position - firstAt).Magnitude then
				block = other
			end
		end
	end
	VeinService.spawn(slot, block, now)
	return block
end

-- Al romper `block`: devuelve cuántas unidades da (Multiplier si era la veta y no venció, si no 1).
-- La veta se apaga en ambos casos; si venció, se avisa como agotada.
function VeinService.claim(slot: number, block: Instance, now: number): number
	local vein = veins[slot]
	if not vein or vein.block ~= block then
		return 1
	end
	if now <= vein.endsAt then
		dropVein(slot)
		return Config.Vein.Multiplier
	end
	VeinService.expire(slot)
	return 1
end

-- La veta se agotó: se apaga y se avisa al dueño.
function VeinService.expire(slot: number)
	local vein = veins[slot]
	if not vein then
		return
	end
	local owner = vein.block:GetAttribute("Owner")
	dropVein(slot)
	local cb = VeinService.onExpired
	if cb and typeof(owner) == "number" then
		cb(owner)
	end
end

-- Limpieza total del espacio (cambio de pozo, salida, desconexión, modo prueba).
function VeinService.clear(slot: number)
	dropVein(slot)
	lastLayer[slot] = nil
end

function VeinService.active(slot: number): BasePart?
	local vein = veins[slot]
	return if vein then vein.block else nil
end

return VeinService
