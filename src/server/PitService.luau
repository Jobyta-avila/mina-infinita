--!strict
-- Pozos individuales: un espacio físico por jugador, con solo las capas cercanas creadas.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local PitLayout = require(Shared.PitLayout)
local PitAccent = require(Shared.PitAccent)
local PitMemory = require(script.Parent.PitMemory)
local VeinService = require(script.Parent.VeinService)
local Special = require(script.Parent.SpecialBlocks)
local RoomDecor = require(Shared.RoomDecor)
local ParkourService = require(script.Parent.ParkourService)
local ParkourGeoda = require(script.Parent.ParkourGeoda)
local PlatformRoom = require(script.Parent.PlatformRoom)

local Pit = Config.Pit

local PitService = {}

local owners: { [number]: number } = {} -- slot -> userId
local generated: { [number]: { lo: number, hi: number } } = {} -- capas creadas por espacio
local current: { [number]: number } = {} -- pozo armado en cada espacio
local memories: { [number]: PitMemory.Memory } = {} -- memoria que usa cada espacio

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

-- Bloque de un mineral: copia del modelo de Blender (ServerStorage.Modelos) si existe; si no, una pieza simple.
-- El color se pone igual: en el modelo no se ve (manda la textura), pero los efectos del golpe lo usan.
local function oreBlock(ore: Config.Ore): BasePart
	local folder = ServerStorage:FindFirstChild("Modelos")
	local model = ore.model and folder and folder:FindFirstChild(ore.model)
	if model and model:IsA("BasePart") then
		local block = model:Clone()
		for _, child in block:GetChildren() do
			if not child:IsA("SurfaceAppearance") then -- la textura y la máscara de brillo se quedan
				child:Destroy()
			end
		end
		block.CanCollide = true
		return block
	end
	return Instance.new("Part")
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

-- Plataforma de Blender (ServerStorage.Modelos.Plataforma): se clona con la abertura centrada sobre el pozo
-- y el piso a Origin.Y + PlatformHeight. Devuelve false si el modelo no existe.
local function buildPlatformModel(slot: number, structure: Instance): boolean
	local models = ServerStorage:FindFirstChild("Modelos")
	local template = models and models:FindFirstChild("Plataforma")
	if not template or not (template:IsA("BasePart") or template:IsA("Model")) then
		return false
	end
	local clone = template:Clone()
	clone.Name = "Plataforma"
	local origin = PitLayout.slotOrigin(slot)
	local floorY = origin.Y + Pit.PlatformHeight - Pit.PlatformModelDeck -- base del modelo
	local parts: { BasePart } = {}
	if clone:IsA("BasePart") then
		table.insert(parts, clone)
	else
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
	end
	for _, part in parts do
		part.Anchored = true
		part:SetAttribute("Unbreakable", true)
	end
	if clone:IsA("BasePart") then
		clone.Position = Vector3.new(origin.X, floorY + clone.Size.Y / 2, origin.Z)
	else
		local model = clone :: Model
		local boxCFrame, boxSize = model:GetBoundingBox()
		local pivotOffset = model:GetPivot().Position - boxCFrame.Position
		model:PivotTo(CFrame.new(Vector3.new(origin.X, floorY + boxSize.Y / 2, origin.Z) + pivotOffset))
	end
	clone.Parent = structure
	return true
end

-- Plataforma de obra: marco de tablones alrededor de la boca, con barandas afuera. La abertura queda libre.
local function buildPlatform(slot: number, structure: Instance)
	if buildPlatformModel(slot, structure) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Plataforma"
	local origin = PitLayout.slotOrigin(slot)
	local inner = Pit.Width * Pit.BlockSize
	local width = Pit.PlatformWidth
	local y = origin.Y + Pit.PlatformHeight
	local plank = 1
	local railHeight = 3
	local railThick = 0.5
	local reach = inner / 2 + width -- distancia del centro al borde exterior
	local mid = inner / 2 + width / 2
	local function wood(name: string, size: Vector3, position: Vector3)
		wallPart(name, size, position, folder)
		local part = folder:FindFirstChild(name) :: BasePart
		part.Color = Color3.fromRGB(150, 105, 60)
		part.Material = Enum.Material.Wood
	end
	wood("TablonSur", Vector3.new(inner + width * 2, plank, width), Vector3.new(origin.X, y, origin.Z + mid))
	wood("TablonNorte", Vector3.new(inner + width * 2, plank, width), Vector3.new(origin.X, y, origin.Z - mid))
	wood("TablonOeste", Vector3.new(width, plank, inner), Vector3.new(origin.X - mid, y, origin.Z))
	wood("TablonEste", Vector3.new(width, plank, inner), Vector3.new(origin.X + mid, y, origin.Z))
	local railY = y + plank / 2 + railHeight / 2
	local edge = reach - railThick / 2
	wood("BarandaSur", Vector3.new(reach * 2, railHeight, railThick), Vector3.new(origin.X, railY, origin.Z + edge))
	wood("BarandaNorte", Vector3.new(reach * 2, railHeight, railThick), Vector3.new(origin.X, railY, origin.Z - edge))
	wood("BarandaOeste", Vector3.new(railThick, railHeight, reach * 2), Vector3.new(origin.X - edge, railY, origin.Z))
	wood("BarandaEste", Vector3.new(railThick, railHeight, reach * 2), Vector3.new(origin.X + edge, railY, origin.Z))
	folder.Parent = structure
end

local PANEL_DEPTH = 1 -- grosor de Wall_Panel; el frente queda al ras de la cara interior del pozo
local PANEL_MATERIAL = Enum.Material.SmoothPlastic -- el modelo no tiene UV: un material con textura se vería raro
local TRIM_SHADE = 0.35 -- la cornisa es el color de la pared oscurecido

-- Clon de un modelo de pared (MeshPart) ajustado a `size` y mirando hacia `inward`.
local function wallModule(template: BasePart, name: string, size: Vector3, position: Vector3, inward: Vector3, parent: Instance)
	local part = template:Clone()
	part:ClearAllChildren()
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = CFrame.lookAt(position, position + inward)
	part.Material = PANEL_MATERIAL
	part:SetAttribute("Unbreakable", true)
	part.Parent = parent
	return part
end

-- Paneles de Blender (Modelos.Wall_Panel, opcional Wall_PanelAlt y Wall_Trim) sobre las cuatro caras interiores:
-- uno por capa, desde la base de la capa 30 hasta `top`, más una cornisa arriba y un poste en cada esquina.
-- Devuelve false si no está Wall_Panel; entonces las paredes quedan como piezas lisas.
local function buildPanels(slot: number, structure: Instance, top: number): boolean
	local models = ServerStorage:FindFirstChild("Modelos")
	local panel = models and models:FindFirstChild("Wall_Panel")
	if not panel or not panel:IsA("BasePart") then
		return false
	end
	local altModel = models and models:FindFirstChild("Wall_PanelAlt")
	local alt: BasePart = if altModel and altModel:IsA("BasePart") then altModel else panel
	local trimModel = models and models:FindFirstChild("Wall_Trim")
	local origin = PitLayout.slotOrigin(slot)
	local inner = Pit.Width * Pit.BlockSize
	local B = Pit.BlockSize
	local bottom = PitLayout.courseOrigin(slot).Y
	local rows = math.round((top - bottom) / B)
	local reach = inner / 2 + PANEL_DEPTH / 2
	local folder = Instance.new("Folder")
	folder.Name = "Paneles"
	local sides = {
		{ "Norte", Vector3.new(0, 0, -1) },
		{ "Sur", Vector3.new(0, 0, 1) },
		{ "Oeste", Vector3.new(-1, 0, 0) },
		{ "Este", Vector3.new(1, 0, 0) },
	}
	for w, side in sides do
		local name, out = side[1] :: string, side[2] :: Vector3
		local wall = Instance.new("Folder")
		wall.Name = name
		local base = Vector3.new(origin.X, 0, origin.Z) + out * reach
		for row = 1, rows do
			-- una variante cada tres filas, corrida en cada pared para que no se alineen
			local isAlt = (row + w) % 3 == 0
			local y = bottom + (row - 0.5) * B
			wallModule(if isAlt then alt else panel, if isAlt then "PanelAlt" else "Panel",
				Vector3.new(inner, B, PANEL_DEPTH), base + Vector3.new(0, y, 0), -out, wall)
		end
		if trimModel and trimModel:IsA("BasePart") then
			local trim = wallModule(trimModel, "Cornisa", Vector3.new(inner, 0.6, 0.5),
				base + out * 0.25 + Vector3.new(0, top + 0.3, 0), -out, wall)
			trim.CanCollide = false
		end
		wall.Parent = folder
	end
	-- los paneles miden lo mismo que el pozo: las esquinas quedan con un hueco de 1 x 1 que tapa un poste
	for _, corner in { Vector3.new(1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(-1, 0, -1) } do
		local post = Instance.new("Part")
		post.Name = "Esquina"
		post.Anchored = true
		post.Material = PANEL_MATERIAL
		post.Size = Vector3.new(PANEL_DEPTH, top - bottom, PANEL_DEPTH)
		post.Position = Vector3.new(origin.X, (top + bottom) / 2, origin.Z) + corner * reach
		post:SetAttribute("Unbreakable", true)
		post.Parent = folder
	end
	folder.Parent = structure
	return true
end

-- Paredes del pozo hasta la capa 30 (debajo está la caverna del parkour): se crean una vez por espacio y no se borran.
-- Con paneles de Blender, la pared lisa se corre hacia afuera y queda detrás de ellos.
local function buildStructure(slot: number, slotFolder: Instance)
	local structure = Instance.new("Folder")
	structure.Name = "Structure"
	local origin = PitLayout.slotOrigin(slot)
	local inner = Pit.Width * Pit.BlockSize
	local depth = Pit.Layers * Pit.BlockSize -- hasta la cara inferior de la capa 30
	local above = 12
	local thick = 2
	local height = depth + above
	local centerY = origin.Y + above - height / 2
	local inset = if buildPanels(slot, structure, origin.Y + above) then PANEL_DEPTH else 0
	local wallThick = thick - inset
	local offset = inner / 2 + inset + wallThick / 2
	local span = inner + inset * 2
	wallPart("ParedNorte", Vector3.new(span + wallThick * 2, height, wallThick), Vector3.new(origin.X, centerY, origin.Z - offset), structure)
	wallPart("ParedSur", Vector3.new(span + wallThick * 2, height, wallThick), Vector3.new(origin.X, centerY, origin.Z + offset), structure)
	wallPart("ParedOeste", Vector3.new(wallThick, height, span), Vector3.new(origin.X - offset, centerY, origin.Z), structure)
	wallPart("ParedEste", Vector3.new(wallThick, height, span), Vector3.new(origin.X + offset, centerY, origin.Z), structure)
	buildPlatform(slot, structure)
	local models = ServerStorage:FindFirstChild("Modelos")
	local panel = models and models:FindFirstChild("Wall_Panel")
	local lantern = models and models:FindFirstChild("Prop_WallLantern")
	PlatformRoom.build(slot, structure, if panel and panel:IsA("BasePart") then panel else nil,
		if lantern and lantern:IsA("BasePart") then lantern else nil)
	structure.Parent = slotFolder
end

-- Pinta las paredes con el bioma del pozo.
local function paint(slotFolder: Instance, pitDef: Config.PitDef)
	local structure = slotFolder:FindFirstChild("Structure")
	if not structure then
		return
	end
	for _, part in structure:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "Plataforma" then -- el modelo de la plataforma lleva su propia textura
			part.Color = pitDef.wallColor
			part.Material = pitDef.wallMaterial
		end
	end
	PlatformRoom.paint(structure, pitDef)
	local panels = structure:FindFirstChild("Paneles")
	if panels then
		local trimColor = pitDef.wallColor:Lerp(Color3.new(0, 0, 0), TRIM_SHADE)
		for _, part in panels:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = if part.Name == "Cornisa" then trimColor else pitDef.wallColor
			end
		end
	end
end

-- Espacios armados por este servidor. Uno que ya estaba (guardado en el lugar por una prueba en Edit) puede traer
-- una estructura vieja, como la roca madre que taparía la caverna: se borra y se arma de nuevo.
local builtHere: { [Instance]: boolean } = {}

local function slotFolder(slot: number): Instance
	local root = pitsFolder()
	local name = "Slot_" .. slot
	local folder = root:FindFirstChild(name)
	if folder and builtHere[folder] then
		return folder
	end
	if folder then
		folder:Destroy()
	end
	local created = Instance.new("Folder")
	created.Name = name
	local blocks = Instance.new("Folder")
	blocks.Name = "Blocks"
	blocks.Parent = created
	buildStructure(slot, created)
	builtHere[created] = true
	created.Destroying:Connect(function()
		builtHere[created] = nil
	end)
	created.Parent = root
	return created
end

local function blocksFolder(slot: number): Instance
	return slotFolder(slot):FindFirstChild("Blocks") :: Instance
end

local function createLayer(slot: number, ownerUserId: number, pit: number, layer: number, parent: Instance, mem: PitMemory.Memory?)
	local ore = Formulas.oreForLayer(pit, layer)
	if not ore then
		return
	end
	local layerFolder = Instance.new("Folder")
	layerFolder.Name = "Layer_" .. layer
	local specials = Special.layout(ownerUserId, pit, layer)
	for x = 1, Pit.Width do
		for z = 1, Pit.Width do
			local remembered = if mem then PitMemory.hpAt(mem, layer, x, z) else nil
			if remembered == 0 then
				continue -- ya se rompió: no se vuelve a crear
			end
			local block = oreBlock(ore)
			block.Name = ore.id
			block.Anchored = true
			block.Size = Vector3.one * Pit.BlockSize
			block.Position = PitLayout.blockPosition(slot, layer, x, z)
			block.Color = ore.color
			-- El modelo trae sus colores en la textura: un material como Glass lo volvería vidrio entero.
			block.Material = if block:IsA("MeshPart") then Enum.Material.Rock else ore.material or Enum.Material.Rock
			block:SetAttribute("Ore", ore.id)
			block:SetAttribute("HP", remembered or ore.hp)
			block:SetAttribute("X", x)
			block:SetAttribute("Z", z)
			block:SetAttribute("Layer", layer)
			block:SetAttribute("Owner", ownerUserId)
			block:SetAttribute("Slot", slot)
			local special = specials[(x-1)*Pit.Width + z]
			if special then
				block:SetAttribute("Special", special)
				CollectionService:AddTag(block, "MineralEspecial")
			end
			block:SetAttribute("Pit", pit)
			block.Parent = layerFolder
		end
	end
	layerFolder.Parent = parent
end

local function createLayers(slot: number, ownerUserId: number, pit: number, fromLayer: number, toLayer: number, mem: PitMemory.Memory?)
	local parent = blocksFolder(slot)
	for layer = fromLayer, toLayer do
		createLayer(slot, ownerUserId, pit, layer, parent, mem)
	end
end

-- Cofre de la sala: Model "Cofre" con Base y Tapa, apoyado en el suelo, centrado en chestSpot, de frente al centro de
-- la meta (+X). Copia de Prop_Chest (ServerStorage.Modelos) si existe; si no, piezas simples.
-- El modelo mira a -Z; este giro lo pone mirando a +X.
local CHEST_TURN = CFrame.Angles(0, -math.pi / 2, 0)
local CHEST_GOLD = Color3.fromRGB(255, 205, 110)
local CHEST_LIGHT_ON = 0.6
local CHEST_LIGHT_OFF = 0.25

-- Luz dorada y destellos sobre el cofre (solo en salas con decoración).
local function chestGlow(base: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.Name = "BrilloCofre"
	attachment.Position = Vector3.new(0, base.Size.Y / 2 + 2.5, 0)
	local light = Instance.new("PointLight")
	light.Name = "LuzCofre"
	light.Color = CHEST_GOLD
	light.Range = 12
	light.Brightness = CHEST_LIGHT_ON
	light.Parent = attachment
	local fx = Instance.new("ParticleEmitter")
	fx.Name = "Destellos"
	fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	fx.Color = ColorSequence.new(CHEST_GOLD, Color3.fromRGB(255, 245, 200))
	fx.LightEmission = 0.8
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	fx.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	fx.Lifetime = NumberRange.new(1, 1.6)
	fx.Rate = 6
	fx.Speed = NumberRange.new(0.5, 1.5)
	fx.SpreadAngle = Vector2.new(180, 180)
	fx.Acceleration = Vector3.new(0, 0.8, 0)
	fx.Parent = attachment
	attachment.Parent = base
end

-- Motas que flotan despacio sobre la meta del parkour.
local function motes(slot: number, pit: number, parent: Instance)
	local inner = Pit.Width * Pit.BlockSize
	local height = Pit.RoomLayers * Pit.BlockSize
	local box = Instance.new("Part")
	box.Name = "Motas"
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.Transparency = 1
	box.Size = Vector3.new(inner - 2, height - 4, inner - 2)
	box.Position = PitLayout.finishCenter(slot, pit) + Vector3.new(0, height / 2, 0)
	local fx = Instance.new("ParticleEmitter")
	fx.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	fx.Color = ColorSequence.new(Color3.fromRGB(220, 200, 255))
	fx.LightEmission = 0.5
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.18), NumberSequenceKeypoint.new(1, 0) })
	fx.Transparency = NumberSequence.new(0.3)
	fx.Lifetime = NumberRange.new(5, 8)
	fx.Rate = 3
	fx.Speed = NumberRange.new(0.2, 0.6)
	fx.SpreadAngle = Vector2.new(180, 180)
	fx.Shape = Enum.ParticleEmitterShape.Box
	fx.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	fx.Parent = box
	box.Parent = parent
end

-- Las plantillas de decoración se hicieron con el cofre junto al borde +Z y el portal junto al -Z (donde se llega).
-- Ahora el portal va al fondo (+Z) y el cofre a la derecha (-X): su pedestal y el marco del portal se mueven con
-- ellos. Las cajas, barriles, farol y pico viejo se quitan: en su lado (+X, a la izquierda) va la puerta de volver al
-- inicio, y juntos confundían.
local OLD_CHEST = Vector3.new(0, 0, Pit.Width * Pit.BlockSize / 2 - Config.Room.ChestWallGap - 1.2)
local OLD_PORTAL = Vector3.new(0, 0, -Pit.Width * Pit.BlockSize / 2 + Config.Room.PortalWallGap + 4)
local SIDE_PROPS = { Sala_Crate = true, Sala_Barrel = true, Sala_FloorLantern = true, Sala_OldPickaxe = true }

local function arrangeDecor(decor: Instance, slot: number, pit: number)
	local center = PitLayout.finishCenter(slot, pit)
	local floorChest = PitLayout.chestSpot(slot, pit)
	local floorPortal = PitLayout.portalSpot(slot, pit)
	local toChest = CFrame.new(floorChest) * CHEST_TURN * CFrame.new(center + OLD_CHEST):Inverse()
	local toPortal = CFrame.new(floorPortal) * CFrame.Angles(0, math.pi, 0) * CFrame.new(center + OLD_PORTAL):Inverse()
	for _, item in decor:GetChildren() do
		if SIDE_PROPS[item.Name] then
			item:Destroy()
			continue
		end
		local move = if item.Name == "Sala_ChestPedestal" then toChest
			elseif item.Name == "Sala_PortalFrame" then toPortal
			else nil
		if move and item:IsA("Model") then
			item:PivotTo(move * item:GetPivot())
		elseif move and item:IsA("BasePart") then
			item.CFrame = move * item.CFrame
		end
	end
end

-- Copia la plantilla del pozo (ServerStorage.Modelos.SalaDecor o la de decorTemplate: Model con PrimaryPart en el centro del suelo de la sala) como carpeta Decor.
local function buildDecor(slot: number, pit: number, pitDef: Config.PitDef)
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	local models = ServerStorage:FindFirstChild("Modelos")
	local template = models and models:FindFirstChild(RoomDecor.templateName(pitDef))
	if template and template:IsA("Model") and template.PrimaryPart then
		local copy = template:Clone()
		copy:PivotTo(CFrame.new(PitLayout.finishCenter(slot, pit)))
		local anchor = copy.PrimaryPart
		for _, item in copy:GetChildren() do
			if item ~= anchor then
				item.Parent = decor
			end
		end
		copy:Destroy()
		arrangeDecor(decor, slot, pit)
		for _, d in decor:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d:SetAttribute("Unbreakable", true)
			end
		end
		RoomDecor.paint(decor, pitDef)
		if pitDef.parkourTheme == "Geoda" then
			local spot = if pitDef.portalTo then PitLayout.portalSpot(slot, pit) else nil
			ParkourGeoda.dressRoom(decor, spot, ServerStorage:FindFirstChild("KitGeoda"), slot * 100 + pit)
		end
	end
	motes(slot, pit, decor)
	decor.Parent = slotFolder(slot)
end

-- Copia invisible del pico que guarda el cofre: el cliente la hace subir al abrirlo (ChestAnim).
local function addPrize(chest: Model, base: BasePart, tier: number)
	local models = ServerStorage:FindFirstChild("Modelos")
	local template = models and models:FindFirstChild("PicoTier" .. tier)
	if not template or not template:IsA("BasePart") then
		return
	end
	local prize = template:Clone()
	prize.Name = "PicoPremio"
	prize.Transparency = 1
	prize.Anchored = true
	prize.CanCollide = false
	prize.CanQuery = false
	prize.CanTouch = false
	prize.CastShadow = false
	prize.CFrame = base.CFrame
	prize.Parent = chest
end

local function buildChest(slot: number, ownerUserId: number, pit: number, tier: number, decorated: boolean, claimed: boolean)
	local spot = PitLayout.chestSpot(slot, pit, decorated)
	local models = ServerStorage:FindFirstChild("Modelos")
	local template = models and models:FindFirstChild("Prop_Chest")
	local chest: Model
	if template and template:IsA("Model") and template:FindFirstChild("Base") and template:FindFirstChild("Tapa") then
		chest = template:Clone()
		local boxCFrame, boxSize = chest:GetBoundingBox()
		local pivotInBox = boxCFrame:ToObjectSpace(chest:GetPivot())
		chest:PivotTo(CFrame.new(spot.X, spot.Y + boxSize.Y / 2, spot.Z) * CHEST_TURN * pivotInBox)
	else
		chest = Instance.new("Model")
		local base = Instance.new("Part")
		base.Name = "Base"
		base.Size = Vector3.new(3, 1.4, 2.4)
		base.Material = Enum.Material.Wood
		base.Color = Color3.fromRGB(120, 78, 45)
		base.CFrame = CFrame.new(spot.X, spot.Y + 0.7, spot.Z) * CHEST_TURN
		base.Parent = chest
		local lid = Instance.new("Part")
		lid.Name = "Tapa"
		lid.Size = Vector3.new(3, 0.6, 2.4)
		lid.Material = Enum.Material.Metal
		lid.Color = Color3.fromRGB(230, 185, 60)
		lid.CFrame = CFrame.new(spot.X, spot.Y + 1.4 + 0.3, spot.Z) * CHEST_TURN
		lid.Parent = chest
	end
	chest.Name = "Cofre"
	for _, d in chest:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local base = chest:FindFirstChild("Base") :: BasePart
	local lid = chest:FindFirstChild("Tapa") :: BasePart
	lid.CanCollide = false
	local gem = chest:FindFirstChild("Gema")
	if gem and gem:IsA("BasePart") then
		gem.CanCollide = false
		gem.Color = PitAccent.gem(pit) or gem.Color
	end
	if not claimed then
		addPrize(chest, base, tier)
	end
	base:SetAttribute("Owner", ownerUserId)
	base:SetAttribute("ChestTier", tier)
	base:SetAttribute("Pit", pit)
	base:SetAttribute("ActionText", "Abrir cofre")
	CollectionService:AddTag(base, "TreasureChest")
	if decorated then
		chestGlow(base)
	end
	chest.Parent = slotFolder(slot)
end

-- Base del cofre del espacio (nil si no hay).
function PitService.chest(slot: number): BasePart?
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. slot)
	local chest = folder and folder:FindFirstChild("Cofre")
	local base = chest and chest:FindFirstChild("Base")
	return if base and base:IsA("BasePart") then base else nil
end

-- Gira la tapa sobre su bisagra (borde trasero inferior, +Z local) y cambia el texto. Si ya está abierto, no gira.
function PitService.markChestOpen(slot: number)
	local base = PitService.chest(slot)
	local lid = base and base.Parent and base.Parent:FindFirstChild("Tapa")
	if not base or not lid or not lid:IsA("BasePart") then
		return
	end
	base:SetAttribute("ActionText", "Cofre ya reclamado")
	local fx = base:FindFirstChild("Destellos", true)
	if fx and fx:IsA("ParticleEmitter") then
		fx.Enabled = false
	end
	local light = base:FindFirstChild("LuzCofre", true)
	if light and light:IsA("PointLight") then
		light.Brightness = CHEST_LIGHT_OFF
	end
	local prompt = base:FindFirstChild("Prompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ActionText = "Cofre ya reclamado"
	end
	if base:GetAttribute("Opened") == true then
		return
	end
	base:SetAttribute("Opened", true)
	local hinge = lid.CFrame * CFrame.new(0, -lid.Size.Y / 2, lid.Size.Z / 2)
	lid.CFrame = hinge * CFrame.Angles(math.rad(Config.Room.LidOpenDegrees), 0, 0) * hinge:Inverse() * lid.CFrame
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

-- Borra el pozo y lo crea de nuevo desde fromLayer hasta uptoLayer + PreloadLayers,
-- aplicando la memoria (bloques rotos o dañados) si se da.
function PitService.build(slot: number, ownerUserId: number, pit: number, fromLayer: number, uptoLayer: number, mem: PitMemory.Memory?, chestClaimed: boolean?)
	PitService.clear(slot)
	local pitDef = Config.Pits[pit]
	paint(slotFolder(slot), pitDef)
	ParkourService.build(slot, ownerUserId, pit) -- la caverna con el recorrido; la meta lleva decoración, cofre y portal
	local from = math.clamp(fromLayer, 1, Pit.Layers)
	local upto = math.clamp(uptoLayer, 1, Pit.Layers)
	local to = math.min(upto + Pit.PreloadLayers, Pit.Layers)
	createLayers(slot, ownerUserId, pit, from, to, mem)
	generated[slot] = { lo = from, hi = to }
	current[slot] = pit
	memories[slot] = mem
	if pitDef.roomDecor then
		buildDecor(slot, pit, pitDef)
	end
	if pitDef.chestTier then
		buildChest(slot, ownerUserId, pit, pitDef.chestTier, pitDef.roomDecor == true, chestClaimed == true)
		if chestClaimed then
			PitService.markChestOpen(slot)
		end
	end
end

-- Memoria que usa el espacio (nil si no hay).
function PitService.memoryOf(slot: number): PitMemory.Memory?
	return memories[slot]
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
		createLayers(slot, ownerUserId, pit, range.hi + 1, target, memories[slot])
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
		local mem = memories[slot]
		if mem then
			PitMemory.trimAbove(mem, keepFrom)
		end
	end
end

function PitService.clear(slot: number)
	VeinService.clear(slot) -- apaga la veta y cancela su hilo
	ParkourService.clear(slot)
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. slot)
	local blocks = folder and folder:FindFirstChild("Blocks")
	if blocks then
		blocks:ClearAllChildren()
	end
	local portal = folder and folder:FindFirstChild("Portal")
	if portal then
		portal:Destroy()
	end
	local chest = folder and folder:FindFirstChild("Cofre")
	if chest then
		chest:Destroy()
	end
	local decor = folder and folder:FindFirstChild("Decor")
	if decor then
		decor:Destroy()
	end
	generated[slot] = nil
	current[slot] = nil
	memories[slot] = nil
end

-- Portal del espacio (nil si no hay).
function PitService.portal(slot: number): BasePart?
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. slot)
	local portal = folder and folder:FindFirstChild("Portal")
	return if portal and portal:IsA("BasePart") then portal else nil
end

local PORTAL_COLOR = Color3.fromRGB(150, 90, 255)
local PORTAL_LIGHT_COLOR = Color3.fromRGB(150, 80, 200)

-- Crea el portal sobre la meta del parkour si el pozo actual lleva a otro.
function PitService.openPortal(slot: number, ownerUserId: number, actionText: string): BasePart?
	local pit = current[slot]
	local def = pit and Config.Pits[pit]
	local portalTo = def and def.portalTo
	if not portalTo or PitService.portal(slot) then
		return nil
	end
	-- Color del pozo de destino; sin él, morado y el modelo sin teñir.
	local tint = Config.Pits[portalTo] and Config.Pits[portalTo].portalColor
	local spot = PitLayout.portalSpot(slot, pit :: number) -- sobre la meta, junto al borde norte
	local thickness = 0.4
	local floorY = spot.Y
	local portal = Instance.new("Part")
	portal.Name = "Portal"
	portal.Shape = Enum.PartType.Cylinder -- el eje es X: se gira para que quede plano
	portal.Size = Vector3.new(thickness, 8, 8)
	portal.CFrame = CFrame.new(spot.X, floorY + thickness / 2, spot.Z) * CFrame.Angles(0, 0, math.pi / 2)
	portal.Anchored = true
	portal.CanCollide = false
	portal.CanQuery = false
	portal.CanTouch = false
	portal.Material = Enum.Material.Neon
	portal.Color = tint or PORTAL_COLOR
	portal:SetAttribute("Owner", ownerUserId)
	portal:SetAttribute("PortalTo", portalTo)
	portal:SetAttribute("ActionText", actionText)
	-- Si ya está el modelo de Blender, se pone sobre el suelo (por la base de su caja), centrado.
	local models = ServerStorage:FindFirstChild("Modelos")
	local template = models and models:FindFirstChild("Portal")
	if template and (template:IsA("Model") or template:IsA("BasePart")) then
		local clone = template:Clone()
		local center = Vector3.new(spot.X, floorY, spot.Z)
		if clone:IsA("Model") then
			for _, d in clone:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
				end
			end
			local boxCFrame, boxSize = clone:GetBoundingBox()
			local pivotOffset = clone:GetPivot().Position - boxCFrame.Position
			clone:PivotTo(CFrame.new(center + Vector3.new(0, boxSize.Y / 2, 0) + pivotOffset))
		else
			local part = clone :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Position = center + Vector3.new(0, part.Size.Y / 2, 0)
		end
		if tint then
			local looks = clone:GetDescendants()
			for _, d in looks do
				if d:IsA("SurfaceAppearance") then
					d.Color = tint
				end
			end
		end
		clone.Parent = portal
		portal.Transparency = 1
	end
	-- La emisión de Blender no pasa a Roblox: el brillo es una luz (morada, o del color del destino).
	local light = Instance.new("PointLight")
	light.Color = tint or PORTAL_LIGHT_COLOR
	light.Range = 14
	light.Brightness = 2
	light.Parent = portal
	CollectionService:AddTag(portal, "Portal")
	-- lo que llena el arco del balcón se enciende con el portal: el velo dorado de la Bóveda Áurea (Pozo 3) o la lava
	-- de la Calzada Volcánica (Pozo 4)
	local decor = slotFolder(slot):FindFirstChild("Decor")
	for _, name in { "Balcon_Velo", "Balcon_Lava" } do
		local veil = decor and decor:FindFirstChild(name)
		if veil and veil:IsA("BasePart") then
			veil.Transparency = 0
		end
	end
	portal.Parent = slotFolder(slot)
	return portal
end

-- Pozo armado ahora en el espacio (nil si no hay ninguno).
function PitService.currentPit(slot: number): number?
	return current[slot]
end

-- Primera capa (la de más arriba) que todavía tiene bloques, o nil. Las capas recortadas por
-- ensureLayers ya no existen y cuentan como terminadas.
function PitService.topOpenLayer(slot: number): number?
	local range = generated[slot]
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. slot)
	local blocks = folder and folder:FindFirstChild("Blocks")
	if not range or not blocks then
		return nil
	end
	for layer = range.lo, range.hi do
		local layerFolder = blocks:FindFirstChild("Layer_" .. layer)
		if layerFolder then
			for _, block in layerFolder:GetChildren() do
				if block:IsA("BasePart") and block:GetAttribute("Ore") ~= nil then
					return layer
				end
			end
		end
	end
	return nil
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
