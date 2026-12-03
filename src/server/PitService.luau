--!strict
-- Pozos individuales: un espacio físico por jugador, con solo las capas cercanas creadas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PitLayout = require(Shared.PitLayout)

local Pit = Config.Pit

local PitService = {}

local owners: { [number]: number } = {} -- slot -> userId
local generated: { [number]: { lo: number, hi: number } } = {} -- capas creadas por espacio
local current: { [number]: number } = {} -- pozo armado en cada espacio

local function pitsFolder(): Folder
	local existing = workspace:FindFirstChild("Pits")
	if existing then
		return existing :: Folder
	end
	local folder = Instance.new("Folder")
	folder.Name = "Pits"
	folder.Parent = workspace
	return folder
end

local function wallPart(name: string, size: Vector3, position: Vector3, parent: Instance)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part:SetAttribute("Unbreakable", true)
	part.Parent = parent
end

-- Paredes y suelo de roca madre: se crean una vez por espacio y no se borran.
local function buildStructure(slot: number, slotFolder: Instance)
	local structure = Instance.new("Folder")
	structure.Name = "Structure"
	local origin = PitLayout.slotOrigin(slot)
	local inner = Pit.Width * Pit.BlockSize
	local depth = Pit.Layers * Pit.BlockSize
	local above = 12
	local thick = 2
	local height = depth + above
	local centerY = origin.Y + above - height / 2
	local offset = inner / 2 + thick / 2
	wallPart("ParedNorte", Vector3.new(inner + thick * 2, height, thick), Vector3.new(origin.X, centerY, origin.Z - offset), structure)
	wallPart("ParedSur", Vector3.new(inner + thick * 2, height, thick), Vector3.new(origin.X, centerY, origin.Z + offset), structure)
	wallPart("ParedOeste", Vector3.new(thick, height, inner), Vector3.new(origin.X - offset, centerY, origin.Z), structure)
	wallPart("ParedEste", Vector3.new(thick, height, inner), Vector3.new(origin.X + offset, centerY, origin.Z), structure)
	wallPart("RocaMadre", Vector3.new(inner + thick * 2, thick, inner + thick * 2), Vector3.new(origin.X, origin.Y - depth - thick / 2, origin.Z), structure)
	structure.Parent = slotFolder
end

-- Pinta paredes y roca madre con el bioma del pozo.
local function paint(slotFolder: Instance, pitDef: Config.PitDef)
	local structure = slotFolder:FindFirstChild("Structure")
	if not structure then
		return
	end
	for _, part in structure:GetChildren() do
		if part:IsA("BasePart") then
			part.Color = pitDef.wallColor
			part.Material = pitDef.wallMaterial
		end
	end
end

local function slotFolder(slot: number): Instance
	local root = pitsFolder()
	local name = "Slot_" .. slot
	local folder = root:FindFirstChild(name)
	if folder then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = name
	local blocks = Instance.new("Folder")
	blocks.Name = "Blocks"
	blocks.Parent = created
	buildStructure(slot, created)
	created.Parent = root
	return created
end

local function blocksFolder(slot: number): Instance
	return slotFolder(slot):FindFirstChild("Blocks") :: Instance
end

local function createLayer(slot: number, ownerUserId: number, pit: number, layer: number, parent: Instance)
	local ore = Formulas.oreForLayer(pit, layer)
	if not ore then
		return
	end
	local layerFolder = Instance.new("Folder")
	layerFolder.Name = "Layer_" .. layer
	for x = 1, Pit.Width do
		for z = 1, Pit.Width do
			local block = Instance.new("Part")
			block.Name = ore.id
			block.Anchored = true
			block.Size = Vector3.one * Pit.BlockSize
			block.Position = PitLayout.blockPosition(slot, layer, x, z)
			block.Color = ore.color
			block.Material = ore.material or Enum.Material.Rock
			block:SetAttribute("Ore", ore.id)
			block:SetAttribute("HP", ore.hp)
			block:SetAttribute("Layer", layer)
			block:SetAttribute("Owner", ownerUserId)
			block:SetAttribute("Slot", slot)
			block:SetAttribute("Pit", pit)
			block.Parent = layerFolder
		end
	end
	layerFolder.Parent = parent
end

local function createLayers(slot: number, ownerUserId: number, pit: number, fromLayer: number, toLayer: number)
	local parent = blocksFolder(slot)
	for layer = fromLayer, toLayer do
		createLayer(slot, ownerUserId, pit, layer, parent)
	end
end

function PitService.allocateSlot(userId: number): number?
	for slot = 1, Pit.MaxSlots do
		if owners[slot] == nil then
			owners[slot] = userId
			return slot
		end
	end
	return nil
end

function PitService.freeSlot(slot: number)
	PitService.clear(slot)
	owners[slot] = nil
end

-- Borra el pozo y lo crea de nuevo desde fromLayer, con PreloadLayers capas más debajo.
function PitService.build(slot: number, ownerUserId: number, pit: number, fromLayer: number)
	PitService.clear(slot)
	local pitDef = Config.Pits[pit]
	paint(slotFolder(slot), pitDef)
	local from = math.clamp(fromLayer, 1, Pit.Layers)
	local to = math.min(from + Pit.PreloadLayers, Pit.Layers)
	createLayers(slot, ownerUserId, pit, from, to)
	generated[slot] = { lo = from, hi = to }
	current[slot] = pit
end

-- Crea las capas que falten hasta uptoLayer + PreloadLayers (nunca repite una capa)
-- y borra las que quedan más de PreloadLayers por encima, para no acumular bloques.
function PitService.ensureLayers(slot: number, ownerUserId: number, uptoLayer: number)
	local range = generated[slot]
	local pit = current[slot]
	if not range or not pit then
		return
	end
	local target = math.min(uptoLayer + Pit.PreloadLayers, Pit.Layers)
	if target > range.hi then
		createLayers(slot, ownerUserId, pit, range.hi + 1, target)
		range.hi = target
	end
	local keepFrom = uptoLayer - Pit.PreloadLayers
	if keepFrom > range.lo then
		local blocks = blocksFolder(slot)
		for layer = range.lo, keepFrom - 1 do
			local folder = blocks:FindFirstChild("Layer_" .. layer)
			if folder then
				folder:Destroy()
			end
		end
		range.lo = keepFrom
	end
end

function PitService.clear(slot: number)
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. slot)
	local blocks = folder and folder:FindFirstChild("Blocks")
	if blocks then
		blocks:ClearAllChildren()
	end
	generated[slot] = nil
	current[slot] = nil
end

-- Pozo armado ahora en el espacio (nil si no hay ninguno).
function PitService.currentPit(slot: number): number?
	return current[slot]
end

function PitService.blockCount(slot: number): number
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. slot)
	local blocks = folder and folder:FindFirstChild("Blocks")
	if not blocks then
		return 0
	end
	local count = 0
	for _, descendant in blocks:GetDescendants() do
		if descendant:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

return PitService
