--!strict
-- Parkour de la sala del fondo: arma la caverna de cada espacio (Slot_<n>.Parkour) con el recorrido de
-- shared/ParkourCourses, mueve las plataformas móviles y hace desaparecer las que desaparecen.
-- Etapa 1: bloques simples del color del pozo (las piezas de Blender vienen en otros planes).
-- En los pozos con jefe (BossConfig.forPit) arma su arena en vez del recorrido: misma carpeta, mismas puertas.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossConfig = require(Shared.BossConfig)
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local ParkourCourses = require(Shared.ParkourCourses)
local ParkourGen = require(Shared.ParkourGen)
local BossArena = require(script.Parent.BossArena)
local ParkourRun = require(script.Parent.ParkourRun)
local ParkourFoso = require(script.Parent.ParkourFoso)
local ParkourGeoda = require(script.Parent.ParkourGeoda)
local ParkourEncantada = require(script.Parent.ParkourEncantada)
local ParkourAurea = require(script.Parent.ParkourAurea)
local ParkourCalzada = require(script.Parent.ParkourCalzada)
local ParkourTemplo = require(script.Parent.ParkourTemplo)
local ParkourKit = require(script.Parent.ParkourKit)

-- Temas de la caverna: cuánto más hondo queda el suelo, qué módulo la viste y con qué kit del place; margin (opcional):
-- distancia de la caja del recorrido a las paredes.
type Theme = { depth: number, dress: (Instance, Vector3, ParkourKit.Box, { [number]: BasePart }, Instance?) -> (), kit: string, margin: number? }
local THEMES: { [string]: Theme } = {
	Foso = { depth = Config.ParkourFoso.ExtraDepth, dress = ParkourFoso.dress, kit = "KitVia" },
	Geoda = { depth = Config.ParkourGeoda.ExtraDepth, dress = ParkourGeoda.dress, kit = "KitGeoda" },
	Encantada = {
		depth = Config.ParkourEncantada.ExtraDepth,
		dress = ParkourEncantada.dress,
		kit = "KitGeodaEncantada",
		margin = Config.ParkourEncantada.Margin,
	},
	Aurea = {
		depth = Config.ParkourAurea.ExtraDepth,
		dress = ParkourAurea.dress,
		kit = "KitBovedaAurea",
		margin = Config.ParkourAurea.Margin,
	},
	Calzada = {
		depth = Config.ParkourCalzada.ExtraDepth,
		dress = ParkourCalzada.dress,
		kit = "KitCalzadaVolcanica",
		margin = Config.ParkourCalzada.Margin,
	},
	Templo = {
		depth = Config.ParkourTemplo.ExtraDepth,
		dress = ParkourTemplo.dress,
		kit = "KitTemploEsmeralda",
		margin = Config.ParkourTemplo.Margin,
	},
}
local PlayerState = require(script.Parent.PlayerState)

local P = Config.Parkour
local Pit = Config.Pit

local ParkourService = {}

type Mover = { constraint: PrismaticConstraint, amp: number, period: number, phase: number }

type Built = {
	pit: number,
	owner: number,
	course: ParkourGen.Course,
	folder: Folder,
	pieces: { [number]: BasePart }, -- 0 = inicio, 1..n = plataformas, n + 1 = meta
	movers: { Mover },
	vanishing: { [number]: boolean }, -- índices que están desapareciendo ahora
	run: ParkourRun.Run, -- el intento vive con el espacio armado: al rearmar o borrar, se va
}

local built: { [number]: Built } = {}

type Room = { pit: number, folder: Folder, arena: BossArena.Arena }
local rooms: { [number]: Room } = {} -- espacios con jefe

local MARGIN = 16 -- de la caja del recorrido a las paredes de la caverna
local WALL = 2 -- grosor de paredes, techo y suelo
local SHAFT = Pit.Width * Pit.BlockSize -- ancho del pozo (el hueco del techo)

local function slotFolder(slot: number): Instance?
	local root = workspace:FindFirstChild("Pits")
	return root and root:FindFirstChild("Slot_" .. slot)
end

local function block(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part:SetAttribute("Unbreakable", true)
	part.Parent = parent
	return part
end

local DOOR_HEIGHT = 8

-- Puerta en un borde de una plataforma de 24×24 (top = centro de su cara de arriba; side = hacia qué borde), mirando a
-- su centro.
-- Usa el marco de la entrada de la mina del spawn (Prop_MineEntrance, hecho en Blender) a menor escala; sin el
-- modelo, un bloque de madera. No choca: está al borde y no debe empujar a nadie al vacío.
local function door(name: string, top: Vector3, side: Vector3, parent: Instance): BasePart
	local models = ServerStorage:FindFirstChild("Modelos")
	local template = models and models:FindFirstChild("Prop_MineEntrance")
	if template and template:IsA("MeshPart") then
		local part = template:Clone()
		local scale = DOOR_HEIGHT / template.Size.Y
		part.Size = template.Size * scale
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part:SetAttribute("Unbreakable", true)
		local spot = top + side * (P.EndSize / 2 - part.Size.Z / 2 - 0.5) + Vector3.new(0, DOOR_HEIGHT / 2, 0)
		part.CFrame = CFrame.lookAt(spot, Vector3.new(top.X, spot.Y, top.Z))
		part.Parent = parent
		return part
	end
	local spot = top + side * (P.EndSize / 2 - 1.5) + Vector3.new(0, DOOR_HEIGHT / 2, 0)
	local plank = block(name, Vector3.new(6, DOOR_HEIGHT, 1), spot, Color3.fromRGB(150, 105, 60), Enum.Material.Wood, parent)
	plank.CFrame = CFrame.lookAt(spot, Vector3.new(top.X, spot.Y, top.Z))
	return plank
end

local function lighten(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end

-- Luz cálida colgada sobre una pieza.
local function addLight(part: BasePart, range: number)
	local light = Instance.new("PointLight")
	light.Color = Config.Room.LanternColor
	light.Range = range
	light.Brightness = 0.8
	light.Parent = part
end

-- Plataforma móvil: pieza suelta unida a un ancla invisible con un PrismaticConstraint en modo Servo.
local function makeMover(part: Part, p: ParkourGen.Platform, parent: Instance): Mover
	local anchor = Instance.new("Part")
	anchor.Name = part.Name .. "_Ancla"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = part.CFrame
	anchor:SetAttribute("Unbreakable", true)
	anchor.Parent = parent

	-- el eje del Prismatic es el X de la Attachment0: para moverse en Z se gira 90° sobre Y
	local rot = if p.az ~= 0 then CFrame.Angles(0, math.rad(90), 0) else CFrame.identity
	local a0 = Instance.new("Attachment")
	a0.Name = "Eje"
	a0.CFrame = rot
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Name = "Eje"
	a1.CFrame = rot
	a1.Parent = part

	local amp = math.max(math.abs(p.ax), math.abs(p.az))
	local slider = Instance.new("PrismaticConstraint")
	slider.Attachment0 = a0
	slider.Attachment1 = a1
	slider.ActuatorType = Enum.ActuatorType.Servo
	slider.ServoMaxForce = 1e7
	slider.Speed = 4 * amp / math.max(p.period, 0.5) -- recorre 2·amp cada medio período
	slider.LimitsEnabled = true
	slider.LowerLimit = -amp
	slider.UpperLimit = amp
	slider.TargetPosition = amp
	slider.Parent = part

	local level = Instance.new("AlignOrientation")
	level.Mode = Enum.OrientationAlignmentMode.OneAttachment
	level.Attachment0 = a1
	level.RigidityEnabled = true
	level.CFrame = CFrame.identity
	level.Parent = part

	part.Anchored = false
	part.Parent = parent
	return { constraint = slider, amp = amp, period = p.period, phase = 0 }
end

-- Paredes, techo con el hueco del pozo y suelo de caída alrededor de la caja del recorrido.
local function buildCavern(slot: number, course: ParkourGen.Course, pitDef: Config.PitDef, parent: Instance): ParkourKit.Box
	local origin = PitLayout.courseOrigin(slot)
	local limit = P.HalfWidthX + MARGIN -- nunca más lejos: los pozos están a SlotSpacing
	local theme = pitDef.parkourTheme and THEMES[pitDef.parkourTheme]
	local margin = theme and theme.margin or MARGIN
	local minX, maxX = -P.EndSize / 2, P.EndSize / 2
	local minZ, maxZ = -P.EndSize / 2, P.EndSize / 2
	local function grow(x: number, z: number, half: number)
		minX, maxX = math.min(minX, x - half), math.max(maxX, x + half)
		minZ, maxZ = math.min(minZ, z - half), math.max(maxZ, z + half)
	end
	for _, p in course.platforms do
		grow(p.x, p.z, p.size / 2 + math.max(math.abs(p.ax), math.abs(p.az)))
	end
	grow(course.finish.x, course.finish.z, P.EndSize / 2)
	minX, maxX = math.max(minX - margin, -limit), math.min(maxX + margin, limit)
	minZ, maxZ = minZ - margin, maxZ + margin
	local killY = -P.StartDrop - ParkourGen.killDepthOf(course)
	local floorTop = killY - 4 -- el torso de quien pisa el suelo queda bajo la línea de caída
	if theme then
		floorTop -= theme.depth -- abismo hondo: se cae más allá de la línea de caída
	end
	local roof = course.roof or 0 -- con bóveda, el techo sube tanto (el tubo del pozo baja hasta 0 por el hueco)
	local top = roof + WALL -- el techo va de la cara inferior de la capa 30 (o de la bóveda) hacia arriba
	local bottom = floorTop - WALL
	local height = top - bottom
	local cx, cz = (minX + maxX) / 2, (minZ + maxZ) / 2
	local w, d = maxX - minX, maxZ - minZ
	local cavern = Instance.new("Folder")
	cavern.Name = "Caverna"
	local color, material = pitDef.wallColor, pitDef.wallMaterial
	local function at(x: number, y: number, z: number): Vector3
		return origin + Vector3.new(x, y, z)
	end
	-- paredes por dentro del límite del espacio
	block("ParedOeste", Vector3.new(WALL, height, d), at(minX + WALL / 2, (top + bottom) / 2, cz), color, material, cavern)
	block("ParedEste", Vector3.new(WALL, height, d), at(maxX - WALL / 2, (top + bottom) / 2, cz), color, material, cavern)
	block("ParedNorte", Vector3.new(w, height, WALL), at(cx, (top + bottom) / 2, minZ + WALL / 2), color, material, cavern)
	block("ParedSur", Vector3.new(w, height, WALL), at(cx, (top + bottom) / 2, maxZ - WALL / 2), color, material, cavern)
	-- techo en cuatro losas alrededor del hueco del pozo (24 × 24 en el centro)
	local h = SHAFT / 2
	local ty = roof + WALL / 2
	block("TechoNorte", Vector3.new(w, WALL, -h - minZ), at(cx, ty, (minZ - h) / 2), color, material, cavern)
	block("TechoSur", Vector3.new(w, WALL, maxZ - h), at(cx, ty, (maxZ + h) / 2), color, material, cavern)
	block("TechoOeste", Vector3.new(-h - minX, WALL, SHAFT), at((minX - h) / 2, ty, 0), color, material, cavern)
	block("TechoEste", Vector3.new(maxX - h, WALL, SHAFT), at((maxX + h) / 2, ty, 0), color, material, cavern)
	-- suelo de caída, más oscuro
	local floor = block("SueloCaida", Vector3.new(w, WALL, d), at(cx, floorTop - WALL / 2, cz), color:Lerp(Color3.new(), 0.4), material, cavern)
	floor:SetAttribute("ParkourFloor", true)
	cavern.Parent = parent
	return { minX = minX + WALL, maxX = maxX - WALL, minZ = minZ + WALL, maxZ = maxZ - WALL, floorTop = floorTop }
end

-- Puertas del atajo (borde oeste del inicio) y de volver al inicio (en la meta, a la izquierda de quien llega: borde
-- +X, frente al cofre; al fondo queda el portal).
local function addDoors(slot: number, pit: number, ownerUserId: number, folder: Folder)
	local shortcut = door("Atajo", PitLayout.startStand(slot) - Vector3.new(0, 3, 0), Vector3.new(-1, 0, 0), folder)
	shortcut:SetAttribute("Owner", ownerUserId)
	CollectionService:AddTag(shortcut, "ParkourShortcut")
	local restart = door("Reinicio", PitLayout.finishCenter(slot, pit), Vector3.new(1, 0, 0), folder)
	restart:SetAttribute("Owner", ownerUserId)
	CollectionService:AddTag(restart, "ParkourRestart")
end

function ParkourService.build(slot: number, ownerUserId: number, pit: number)
	ParkourService.clear(slot)
	local boss = BossConfig.forPit(pit)
	local home = slotFolder(slot)
	if boss and home then
		local room = Instance.new("Folder")
		room.Name = "Parkour"
		local arena = BossArena.build(boss, PitLayout.bossCenter(slot, boss), ownerUserId, room)
		addDoors(slot, pit, ownerUserId, room)
		room.Parent = home
		rooms[slot] = { pit = pit, folder = room, arena = arena }
		return
	end
	local course = ParkourCourses[pit]
	local pitDef = Config.Pits[pit]
	local root = slotFolder(slot)
	if not course or not pitDef or not root then
		return
	end
	local origin = PitLayout.courseOrigin(slot)
	local folder = Instance.new("Folder")
	folder.Name = "Parkour"
	local pieces: { [number]: BasePart } = {}
	local movers: { Mover } = {}
	local endColor = lighten(pitDef.wallColor, 0.25)
	local colors = pitDef.decorColors
	local stepColor = if colors and colors[1] then colors[1] else lighten(pitDef.wallColor, 0.45)
	local T = P.Thickness

	local start = block("Inicio", Vector3.new(P.EndSize, T, P.EndSize), origin + Vector3.new(0, -P.StartDrop - T / 2, 0), endColor, pitDef.wallMaterial, folder)
	addLight(start, 40)
	pieces[0] = start

	local steps = Instance.new("Folder")
	steps.Name = "Plataformas"
	steps.Parent = folder
	for i, p in course.platforms do
		local part = block("P" .. i, Vector3.new(p.size, T, p.size), origin + Vector3.new(p.x, p.y - T / 2, p.z), stepColor, Enum.Material.SmoothPlastic, steps)
		part:SetAttribute("Index", i)
		part:SetAttribute("Kind", p.kind)
		if p.kind == "Vanishing" then
			part.Material = Enum.Material.Glass
			part.Transparency = 0.25
			part.Color = lighten(stepColor, 0.35)
		elseif p.kind == "Moving" then
			part.Material = Enum.Material.Metal
			table.insert(movers, makeMover(part, p, steps))
		end
		if i % 4 == 0 then
			addLight(part, 30)
		end
		pieces[i] = part
	end

	local finishTop = PitLayout.finishCenter(slot, pit)
	local finish = block("Meta", Vector3.new(P.EndSize, T, P.EndSize), finishTop - Vector3.new(0, T / 2, 0), endColor, pitDef.wallMaterial, folder)
	addLight(finish, 40)
	pieces[#course.platforms + 1] = finish

	addDoors(slot, pit, ownerUserId, folder)

	local box = buildCavern(slot, course, pitDef, folder)
	local theme = pitDef.parkourTheme and THEMES[pitDef.parkourTheme]
	if theme then
		theme.dress(folder, origin, box, pieces, ServerStorage:FindFirstChild(theme.kit))
	end
	folder.Parent = root
	for _, m in movers do
		local part = m.constraint.Parent :: BasePart
		part:SetNetworkOwner(nil) -- el servidor manda: los demás jugadores la ven igual (solo dentro de workspace)
	end
	built[slot] = {
		pit = pit,
		owner = ownerUserId,
		course = course,
		folder = folder,
		pieces = pieces,
		movers = movers,
		vanishing = {},
		run = ParkourRun.new(course, origin, ParkourService.boxOf(slot)),
	}
end

-- Caja actual de cada índice (las móviles, donde estén ahora). Sin caverna, cajas lejanas que nadie pisa.
function ParkourService.boxOf(slot: number): (index: number) -> ParkourRun.Box
	return function(index: number): ParkourRun.Box
		local b = built[slot]
		local part = b and b.pieces[index]
		if not part or not part.Parent then
			return { center = Vector3.new(0, -1e6, 0), size = Vector3.zero }
		end
		if b.vanishing[index] and not part.CanCollide then
			return { center = Vector3.new(0, -1e6, 0), size = Vector3.zero } -- desaparecida: no se puede pisar
		end
		return { center = part.Position + Vector3.new(0, part.Size.Y / 2, 0), size = part.Size }
	end
end

-- Pozo y recorrido armados en el espacio (nil si no hay caverna).
function ParkourService.courseOf(slot: number): ParkourGen.Course?
	local b = built[slot]
	return b and b.course
end

-- Intento del espacio armado (nil si no hay caverna).
function ParkourService.runFor(slot: number): ParkourRun.Run?
	local b = built[slot]
	return b and b.run
end

-- Pozo de la caverna armada en el espacio (nil si no hay).
function ParkourService.pitOf(slot: number): number?
	local b = built[slot] or rooms[slot]
	return b and b.pit
end

-- Arena del jefe armada en el espacio (nil si no hay).
function ParkourService.arenaOf(slot: number): BossArena.Arena?
	local room = rooms[slot]
	return room and room.arena
end

-- Adónde lleva el atajo: la meta, si la pieza es el atajo del jugador y ya venció ese parkour o a su jefe. Si no, nil.
-- El segundo valor dice por qué no: "Locked" (es suyo pero no lo venció) o "Rejected".
function ParkourService.shortcutTarget(state: PlayerState.State, part: any): (Vector3?, string?)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or part:GetAttribute("Owner") ~= state.userId then
		return nil, "Rejected"
	end
	local slot = state.slot
	local b = slot and (built[slot] or rooms[slot])
	if not slot or not b or b.folder ~= part.Parent or state.pit ~= b.pit then
		return nil, "Rejected"
	end
	if not PlayerState.passed(state, b.pit) then
		return nil, "Locked"
	end
	return PitLayout.finishStand(slot, b.pit), nil
end

-- Anota un recorrido terminado o un jefe vencido. Devuelve (primeraVez, mejorMarca); nil mientras carga el guardado.
function ParkourService.record(state: PlayerState.State, pit: number, ms: number): (boolean?, boolean)
	if not (state.saveEnabled or state.loadFailed) then
		return nil, false
	end
	local times = if BossConfig.forPit(pit) then state.boss else state.parkour
	local previous = times[pit]
	local value = math.max(math.floor(ms), 1)
	if previous and previous <= value then
		return false, false
	end
	times[pit] = value
	state.permDirty = true
	return previous == nil, true
end

function ParkourService.clear(slot: number)
	built[slot] = nil
	rooms[slot] = nil
	local root = slotFolder(slot)
	local folder = root and root:FindFirstChild("Parkour")
	if folder then
		folder:Destroy()
	end
end

-- La plataforma que desaparece se va VanishDelay después de pisarla y vuelve VanishSeconds después.
function ParkourService.touchVanishing(slot: number, index: number)
	local b = built[slot]
	local part = b and b.pieces[index]
	if not b or not part or b.vanishing[index] or part:GetAttribute("Kind") ~= "Vanishing" then
		return
	end
	b.vanishing[index] = true
	local folder = b.folder
	task.delay(P.VanishDelay, function()
		if built[slot] ~= b or not part.Parent then
			return
		end
		local rest = part.Transparency -- 1 si un kit la viste (se esconde la pieza, no la caja)
		part.CanCollide = false
		part.Transparency = math.max(rest, 0.9)
		task.delay(P.VanishSeconds, function()
			if built[slot] ~= b or not part.Parent or folder.Parent == nil then
				return
			end
			part.CanCollide = true
			part.Transparency = rest
			b.vanishing[index] = nil
		end)
	end)
end

-- Un solo bucle mueve todas las plataformas móviles de los espacios armados.
local started = false
function ParkourService.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			local dt = task.wait(0.1)
			for _, b in built do
				for _, m in b.movers do
					m.phase += dt
					if m.phase >= m.period / 2 then
						m.phase -= m.period / 2
						m.constraint.TargetPosition = -m.constraint.TargetPosition
					end
				end
			end
		end
	end)
end

return ParkourService
