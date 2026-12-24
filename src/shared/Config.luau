--!strict
-- Todos los números ajustables del juego. Ningún otro archivo debe tener números de balance.

export type Ore = {
	id: string,
	name: string,
	hp: number,
	reward: number,
	firstLayer: number,
	lastLayer: number,
	color: Color3,
	material: Enum.Material?, -- si falta, Rock; solo para la pieza simple (con modelo de Blender el bloque es Rock)
	model: string?, -- nombre del modelo en ServerStorage.Modelos; si falta o no existe, pieza simple
}

export type PitDef = {
	id: number,
	name: string,
	ores: { Ore },
	minTier: number,
	portalPrice: number, -- 0: los portales son gratis desde el 2026-12-21. El juego no lo cobra; solo lo leen las simulaciones de tools/
	portalTo: number?,
	chestTier: number?, -- tier que da el cofre de la sala; nil = sin cofre
	portalColor: Color3?, -- color del portal que lleva a este pozo; nil = morado y modelo sin teñir
	minPrestiges: number?, -- prestigios que pide el portal que lleva a este pozo; nil = ninguno
	crystals: number?, -- Cristales por prestigio con este pozo como el más hondo abierto; nil = 0
	unlockCrystals: number?, -- precio en Cristales de "Empieza en este pozo"; nil = no se puede
	startMoney: number?, -- dinero de arranque al empezar la ronda en este pozo; nil = 0. Unos mil bloques de su primera capa: con mucho más, vender no cuenta
	article: string?, -- "el", "las"…; nil = "la" (Formulas.toPit junta "a" + "el" en "al")
	wallColor: Color3,
	wallMaterial: Enum.Material,
	roomDecor: boolean?, -- copia ServerStorage.Modelos.SalaDecor en la sala del fondo; nil = sala lisa
	decorColors: { Color3 }?, -- dos colores para cristales y grietas de la decoración
	decorTemplate: string?, -- plantilla en ServerStorage.Modelos; nil = "SalaDecor"
	parkourTheme: string?, -- aspecto de la caverna del parkour: "Foso" (ParkourFoso), "Geoda" (ParkourGeoda) o "Encantada" (ParkourEncantada) o "Aurea" (ParkourAurea) o "Calzada" (ParkourCalzada) o "Templo" (ParkourTemplo); nil = bloques lisos
}

export type UpgradeDef = {
	base: number,
	perLevel: number,
	max: number?,
}

export type PerkDef = { name: string, costPerLevel: number, perLevel: number, max: number, order: number }

local Config = {}

-- Pozos. Los ids de mineral son únicos entre pozos. El Pozo 11 no tiene minerales (próximamente).
Config.Pits = {
	{
		id = 1,
		name = "Mina Superficial",
		parkourTheme = "Foso",
		ores = {
			{ id = "Roca", name = "Roca", hp = 10, reward = 2, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(120, 120, 120), model = "Block_Stone" },
			{ id = "Cobre", name = "Cobre", hp = 50, reward = 12, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(184, 115, 51), model = "Block_Copper" },
			{ id = "Hierro", name = "Hierro", hp = 300, reward = 80, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(165, 156, 148), model = "Block_Iron" },
		},
		minTier = 1,
		crystals = 0, -- Cristales por prestigio con este pozo como el más hondo abierto (tools/curva-10-pozos.luau)
		portalPrice = 0,
		portalTo = 2,
		chestTier = 2,
		wallColor = Color3.fromRGB(60, 50, 45),
		wallMaterial = Enum.Material.Basalt,
		roomDecor = true,
		decorTemplate = "SalaMina", -- estación de la mina abandonada (tools/blender-meta-mina.py)
		decorColors = { Color3.fromRGB(225, 125, 55), Color3.fromRGB(60, 200, 180) }, -- cobre y pátina
	},
	{
		id = 2,
		name = "Caverna Cristalina",
		parkourTheme = "Encantada", -- antes "Geoda" (kit y sala viejos en ServerStorage.Respaldo_Geoda)
		ores = {
			{ id = "Cuarzo", name = "Cuarzo", hp = 800, reward = 270, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(240, 215, 225), material = Enum.Material.Glass, model = "Block_Quartz" },
			{ id = "Amatista", name = "Amatista", hp = 2000, reward = 800, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(150, 80, 200), material = Enum.Material.Glass, model = "Block_Amethyst" },
			{ id = "Esmeralda", name = "Esmeralda", hp = 5000, reward = 2500, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(40, 190, 110), material = Enum.Material.Glass, model = "Block_Emerald" },
		},
		minTier = 2,
		crystals = 10,
		unlockCrystals = 15,
		startMoney = 250000,
		portalPrice = 0,
		portalTo = 3,
		chestTier = 3,
		wallColor = Color3.fromRGB(56, 66, 98),
		wallMaterial = Enum.Material.Slate,
		roomDecor = true,
		decorTemplate = "SalaSantuario", -- santuario perdido de la Geoda Encantada (tools/build-encantada.luau)
		decorColors = { Color3.fromRGB(30, 190, 95), Color3.fromRGB(168, 85, 247) }, -- esmeralda y amatista
	},
	{
		id = 3,
		name = "Cámara Áurea",
		ores = {
			{ id = "Plata", name = "Plata", hp = 14000, reward = 8500, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(200, 205, 215), material = Enum.Material.Metal, model = "Block_Silver" },
			{ id = "Oro", name = "Oro", hp = 38000, reward = 26000, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(230, 185, 60), material = Enum.Material.Metal, model = "Block_Gold" },
			{ id = "Platino", name = "Platino", hp = 100000, reward = 80000, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(225, 230, 240), material = Enum.Material.Metal, model = "Block_Platinum" },
		},
		minTier = 3,
		crystals = 20,
		unlockCrystals = 30,
		startMoney = 10000000,
		portalPrice = 0,
		portalTo = 4,
		chestTier = 4,
		portalColor = Color3.fromRGB(255, 190, 60),
		wallColor = Color3.fromRGB(90, 70, 40),
		wallMaterial = Enum.Material.Slate,
		roomDecor = true,
		parkourTheme = "Aurea", -- Bóveda Áurea: islas de roca con vetas, cadenas y un balcón con arco dorado
		decorTemplate = "SalaBoveda", -- balcón de la Bóveda Áurea con arco dorado (tools/build-boveda.luau)
		decorColors = { Color3.fromRGB(255, 170, 40), Color3.fromRGB(205, 85, 30) }, -- ámbar y cobre
	},
	{
		id = 4,
		name = "Núcleo Volcánico",
		article = "el",
		ores = {
			{ id = "Basalto", name = "Basalto", hp = 280000, reward = 260000, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(60, 58, 62), material = Enum.Material.Basalt, model = "Block_Basalt" },
			{ id = "Obsidiana", name = "Obsidiana", hp = 750000, reward = 850000, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(40, 30, 60), material = Enum.Material.Basalt, model = "Block_Obsidian" },
			{ id = "Magma", name = "Magma", hp = 2000000, reward = 2800000, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(255, 90, 20), material = Enum.Material.Neon, model = "Block_Magma" },
		},
		minTier = 4,
		crystals = 35,
		unlockCrystals = 50,
		startMoney = 300000000,
		portalPrice = 0,
		-- Las mejoras permanentes se llenan con el primer prestigio en el Pozo 3 (tools/pacing-sim-pozo4.luau):
		-- sin este requisito el Pozo 4 se abriría en la segunda ronda.
		minPrestiges = 5,
		portalTo = 5,
		chestTier = 5,
		portalColor = Color3.fromRGB(255, 100, 30),
		parkourTheme = "Calzada", -- Calzada Volcánica: columnas de basalto sobre un lago de lava, balsas y un balcón con arco de lava
		roomDecor = true,
		decorTemplate = "SalaCalzada", -- balcón de la Calzada Volcánica con arco de lava (tools/build-calzada.luau)
		decorColors = { Color3.fromRGB(255, 110, 30), Color3.fromRGB(150, 80, 220) }, -- lava y obsidiana morada
		wallColor = Color3.fromRGB(35, 28, 26),
		wallMaterial = Enum.Material.Basalt,
	},
	{
		id = 5,
		name = "Glaciar Abisal",
		article = "el",
		ores = {
			{ id = "Permafrost", name = "Permafrost", hp = 5500000, reward = 9000000, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(91, 143, 185), material = Enum.Material.Ice, model = "Block_Permafrost" },
			{ id = "Zafiro", name = "Zafiro", hp = 15000000, reward = 30000000, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(15, 82, 186), material = Enum.Material.Glass, model = "Block_Sapphire" },
			{ id = "Criocristal", name = "Criocristal", hp = 40000000, reward = 100000000, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(0, 245, 212), material = Enum.Material.Neon, model = "Block_Cryocrystal" },
		},
		minTier = 5,
		crystals = 55,
		unlockCrystals = 80,
		startMoney = 10000000000,
		portalPrice = 0,
		-- Igual que el Pozo 4: desde el tercer prestigio las rondas son iguales, así que el freno es un requisito.
		minPrestiges = 8,
		portalTo = 6,
		chestTier = 6,
		portalColor = Color3.fromRGB(90, 200, 255),
		wallColor = Color3.fromRGB(70, 110, 150),
		wallMaterial = Enum.Material.Ice,
	},
	{
		id = 6,
		name = "Ruinas Preciosas",
		article = "las",
		ores = {
			{ id = "Jade", name = "Jade", hp = 110000000, reward = 320000000, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(76, 175, 80), material = Enum.Material.Glass, model = "Block_Jade" },
			{ id = "Malaquita", name = "Malaquita", hp = 300000000, reward = 1050000000, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(0, 121, 107), material = Enum.Material.Glass, model = "Block_Malachite" },
			{ id = "Reliquia", name = "Reliquia Antigua", hp = 800000000, reward = 3500000000, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(212, 175, 55), material = Enum.Material.Metal, model = "Block_AncientRelic" },
		},
		minTier = 6,
		crystals = 80,
		unlockCrystals = 120,
		startMoney = 300000000000,
		portalPrice = 0,
		minPrestiges = 11,
		portalTo = 7,
		chestTier = 7,
		portalColor = Color3.fromRGB(76, 175, 80),
		parkourTheme = "Templo", -- Templo Esmeralda: pilares sobre agua encendida, columpios, losas de jade y un portal redondo
		roomDecor = true,
		decorTemplate = "SalaTemplo", -- balcón del Templo Esmeralda (tools/build-templo.luau)
		decorColors = { Color3.fromRGB(80, 230, 150), Color3.fromRGB(246, 184, 58) }, -- esmeralda y oro
		wallColor = Color3.fromRGB(74, 86, 70),
		wallMaterial = Enum.Material.Slate,
	},
	{
		id = 7,
		name = "Fosa Radiactiva",
		ores = {
			{ id = "Titanio", name = "Titanio", hp = 2200000000, reward = 11000000000, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(113, 128, 150), material = Enum.Material.Metal, model = "Block_Titanium" },
			{ id = "Uranio", name = "Uranio", hp = 6000000000, reward = 36000000000, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(57, 255, 20), material = Enum.Material.Neon, model = "Block_Uranium" },
			{ id = "Plutonio", name = "Plutonio", hp = 16000000000, reward = 120000000000, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(132, 226, 48), material = Enum.Material.Neon, model = "Block_Plutonium" },
		},
		minTier = 7,
		crystals = 110,
		unlockCrystals = 165,
		startMoney = 15000000000000,
		portalPrice = 0,
		minPrestiges = 14,
		portalTo = 8,
		chestTier = 8,
		portalColor = Color3.fromRGB(163, 230, 53),
		wallColor = Color3.fromRGB(58, 62, 56),
		wallMaterial = Enum.Material.DiamondPlate,
	},
	{
		id = 8,
		name = "Abismo del Vacío",
		article = "el",
		ores = {
			{ id = "Sombrita", name = "Sombrita", hp = 44000000000, reward = 350000000000, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(18, 18, 22), material = Enum.Material.Slate, model = "Block_Shadowstone" },
			{ id = "AmatistaOscura", name = "Amatista Oscura", hp = 120000000000, reward = 1100000000000, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(76, 29, 149), material = Enum.Material.Glass, model = "Block_DarkAmethyst" },
			{ id = "MateriaOscura", name = "Materia Oscura", hp = 320000000000, reward = 3400000000000, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(168, 85, 247), material = Enum.Material.Neon, model = "Block_DarkMatter" },
		},
		minTier = 8,
		crystals = 150,
		unlockCrystals = 225,
		startMoney = 500000000000000,
		portalPrice = 0,
		minPrestiges = 17,
		portalTo = 9,
		chestTier = 9,
		portalColor = Color3.fromRGB(139, 92, 246),
		wallColor = Color3.fromRGB(36, 30, 46),
		wallMaterial = Enum.Material.Basalt,
	},
	{
		id = 9,
		name = "Fragua Solar",
		article = "la",
		ores = {
			{ id = "Topacio", name = "Topacio", hp = 880000000000, reward = 11000000000000, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(245, 158, 11), material = Enum.Material.Glass, model = "Block_Topaz" },
			{ id = "RubiSolar", name = "Rubí Solar", hp = 2400000000000, reward = 35000000000000, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(220, 38, 38), material = Enum.Material.Glass, model = "Block_SolarRuby" },
			{ id = "NucleoEstelar", name = "Núcleo Estelar", hp = 6400000000000, reward = 110000000000000, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(251, 191, 36), material = Enum.Material.Neon, model = "Block_StellarCore" },
		},
		minTier = 9,
		crystals = 200,
		unlockCrystals = 300,
		startMoney = 10000000000000000,
		portalPrice = 0,
		minPrestiges = 20,
		portalTo = 10,
		chestTier = 10,
		portalColor = Color3.fromRGB(251, 191, 36),
		wallColor = Color3.fromRGB(226, 204, 150),
		wallMaterial = Enum.Material.Sandstone,
	},
	{
		id = 10,
		name = "Dimensión Cósmica",
		article = "la",
		ores = {
			{ id = "Meteorito", name = "Meteorito", hp = 17600000000000, reward = 352000000000000, firstLayer = 1, lastLayer = 10, color = Color3.fromRGB(30, 41, 59), material = Enum.Material.Slate, model = "Block_Meteorite" },
			{ id = "CristalAstral", name = "Cristal Astral", hp = 48000000000000, reward = 1120000000000000, firstLayer = 11, lastLayer = 20, color = Color3.fromRGB(6, 182, 212), material = Enum.Material.Glass, model = "Block_AstralCrystal" },
			{ id = "Singularidad", name = "Singularidad", hp = 128000000000000, reward = 3520000000000000, firstLayer = 21, lastLayer = 30, color = Color3.fromRGB(0, 245, 212), material = Enum.Material.Neon, model = "Block_Singularity" },
		},
		minTier = 10,
		crystals = 260,
		unlockCrystals = 390,
		startMoney = 1000000000000000000,
		portalPrice = 0,
		minPrestiges = 23,
		portalColor = Color3.fromRGB(34, 211, 238),
		wallColor = Color3.fromRGB(22, 30, 58),
		wallMaterial = Enum.Material.Slate,
	},
	{
		id = 11,
		name = "???",
		article = "el",
		ores = {},
		minTier = 11,
		portalPrice = 0,
		wallColor = Color3.fromRGB(12, 12, 18),
		wallMaterial = Enum.Material.Slate,
	},
} :: { PitDef }

-- Tiers de pico: el índice es el tier.
-- "price" ya no lo usa el juego (los picos salen del cofre de la sala del fondo); solo lo leen las simulaciones
-- de ritmo viejas (tools/pacing-sim-2a y 2b).
Config.Tiers = {
	{ name = "Pico básico", price = 0, powerMult = 1 },
	{ name = "Pico de hierro", price = 3500, powerMult = 2 },
	{ name = "Pico de acero", price = 0, powerMult = 7 }, -- tools/pacing-sim-pozo3.luau
	{ name = "Pico de diamante", price = 0, powerMult = 25 }, -- tools/pacing-sim-pozo4.luau
	{ name = "Pico criogénico", price = 0, powerMult = 400 }, -- tools/pacing-sim-pozo5.luau
	{ name = "Pico ancestral", price = 0, powerMult = 8000 }, -- tools/pacing-sim-pozo6.luau
	{ name = "Pico de fisión", price = 0, powerMult = 160000 }, -- tools/pacing-sim-pozo7.luau
	{ name = "Pico del vacío", price = 0, powerMult = 3200000 }, -- tools/pacing-sim-pozo8.luau
	{ name = "Pico solar", price = 0, powerMult = 64000000 }, -- tools/pacing-sim-pozo9.luau
	{ name = "Pico cósmico", price = 0, powerMult = 640000000 }, -- tools/pacing-sim-pozo10.luau
} ::{ { name: string, price: number, powerMult: number } }
Config.LowTierSlowdown = 2 -- factor de lentitud al picar un pozo que pide más tier
-- Ritmo: multiplica el poder de todos los picos. Con 2.2 cada pozo se alcanza en ~50 % del tiempo que con 1
-- (tools/curva-10-pozos.luau, 12 de diciembre de 2026: Pozo 10 en 5.2 h en vez de 10.75 h, con 4 bloques por capa).
Config.MiningSpeed = 2.2

Config.Special = {
	GoldBonus = 2, -- dos valores extra al romper + el mineral normal al vender
	ChainLength = 5,
	Power = 2, Seconds = 12,
	CrystalFrom = 8, CrystalTo = 15, -- una aparición por pozo generado
}

Config.Fever = {
	Window = 5, -- entre golpes válidos, también en bloques resistentes
	First = 5, Second = 10, Wave = 15, Goal = 20,
	FirstSpeed = 1.10, SecondSpeed = 1.20,
	Duration = 8, FrenzySpeed = 1.75,
}

-- Potenciadores: al romper el primer bloque de cada capa de Layers se elige 1 de 3 ayudas para ese pozo.
-- Las listas van por nivel (I, II).
Config.Boosts = {
	FromPit = 2, -- en el Pozo 1 saldrían en los primeros minutos, que se están midiendo con jugadores nuevos
	Layers = { 11, 21 },
	Guard = 0.6, -- segundos que los botones no responden al abrirse la ventana
	Grace = 1, -- segundos tras ofrecer en que un golpe en camino no reanuda el combo
	Power = { 0.10, 0.20 }, -- Pico afilado: daño extra
	Vein = { 0.35, 0.55 }, -- Buen ojo: probabilidad de veta por capa
	Speed = { 0.10, 0.20 }, -- Racha fiera: se suma a FirstSpeed y SecondSpeed
	Frenzy = { 10, 12 }, -- Racha fiera: segundos de frenesí
}

-- Eventos en la mina: con el reloj del servidor, para todos a la vez (ver "Diseño técnico - Eventos en la mina").
-- Más de 12 bloques agrietados por temblor acortan el juego: con 18 pasaba de 8 %.
Config.MineEvents = {
	FromPit = 2, -- como los potenciadores: los primeros minutos del Pozo 1 se están midiendo
	Every = 300, -- segundos entre el inicio de un evento y el del siguiente
	Length = 60,
	Warn = 15, -- segundos de aviso antes de empezar
	LateLimit = 10, -- con menos segundos que estos ya no se entra
	Order = { "Temblor", "Apagon", "Geodas" },
	Shakes = { 0, 20, 40 }, -- segundos de cada sacudida del temblor
	Blocks = { Temblor = 4, Apagon = 8, Geodas = 2 } :: { [string]: number }, -- en el temblor, por sacudida
	GlowUnits = 3, -- minerales que da un bloque que brilla
}

-- Vetas Sobrecargadas: al activarse una capa (la primera sin terminar) puede encenderse un bloque.
Config.Vein = {
	Chance = 0.15, -- probabilidad por capa activada (0 a 1)
	Duration = 6.5, -- segundos que dura el aura (entre 5 y 8)
	Multiplier = 2, -- unidades en total al romperla a tiempo (2 o 3)
	OutlineColor = Color3.fromRGB(255, 210, 90), -- contorno dorado del aura y de las chispas
}

Config.Pit = {
	Layers = 30,
	RoomLayers = 4, -- alto de la sala del fondo, en bloques (16 studs)
	Width = 6,
	BlockSize = 4,
	PreloadLayers = 5,
	MaxShaft = 3, -- capas que se pueden picar desde la primera sin terminar (esa incluida); la siguiente se bloquea
	MaxSlots = 12,
	SlotSpacing = 200,
	Origin = Vector3.new(2000, 0, 0),
	PlatformWidth = 8, -- ancho del marco de la plataforma alrededor de la boca
	PlatformHeight = 12, -- altura del piso de la plataforma sobre la cara superior de la capa 1
	PlatformModelDeck = 11.88, -- altura del piso sobre la base del modelo de Blender (medida en la malla)
}

-- Cueva que encierra la plataforma (ver PlatformRoom).
Config.PlatformRoom = {
	HalfWidth = 34, -- del centro del pozo a la pared
	Headroom = 26, -- del piso de la plataforma al techo
	BarrierReach = 19.3, -- del centro a la barrera invisible, justo sobre la baranda
	BarrierTag = "BarreraPlataforma",
	PanelRows = 6,
	PanelColumns = 2,
	Lighten = 0.15,
	LanternScale = 2.5,
	LanternHeight = 9, -- sobre el piso de la plataforma
	LanternRange = 38,
	LanternBrightness = 0.5,
}

Config.Room = {
	PromptDistance = 6, -- alcance de los prompts del portal y del cofre
	ClaimMargin = 4, -- el servidor acepta hasta PromptDistance + ClaimMargin del cofre (lag)
	PortalWallGap = 1, -- espacio entre el borde del portal y la pared norte
	ChestWallGap = 0.5, -- espacio entre la parte de atrás del cofre y la pared sur
	LanternColor = Color3.fromRGB(255, 225, 185), -- luces de la caverna del parkour: blanco cálido, deja ver el color de cada pozo
	LidOpenDegrees = 95, -- giro de la tapa abierta
	ChestPedestalHeight = 0.8, -- alto del pedestal del cofre en las salas con decoración
}

-- Parkour de la sala del fondo (ver "Diseño técnico - Parkour de la sala del fondo" en el vault).
-- El personaje: los valores de StarterPlayer y Workspace (una prueba revisa que coincidan).
Config.Parkour = {
	WalkSpeed = 16,
	JumpHeight = 7.2,
	Gravity = 196.2,
	SafeRatio = 0.85, -- ningún salto pasa de esta fracción del alcance (distancia y subida)
	StartDrop = 16, -- la cara superior del inicio queda tantos studs bajo la cara inferior de la capa 30
	Headroom = 13, -- ninguna plataforma sube más arriba que esto bajo el techo: el personaje (~5) salta 7.2 sin pegarse
	KillDepth = 30, -- por debajo del inicio a esta distancia cuenta como caída
	EndSize = 24, -- ancho del inicio y de la meta (el del pozo)
	Thickness = 2, -- grosor de las plataformas
	HalfWidthX = 45, -- el recorrido no se aleja más que esto del centro del pozo en X (los pozos están a 200)
	SampleSeconds = 0.1, -- cada cuánto el servidor mira dónde está el jugador
	VanishDelay = 0.6, -- lo que aguanta una plataforma que desaparece después de pisarla
	VanishSeconds = 2.5, -- lo que tarda en volver
}

-- Mina abandonada del parkour (tema "Foso" del Pozo 1). Ver "Diseño técnico - Vía rota del parkour del Pozo 1".
Config.ParkourFoso = {
	ExtraDepth = 60, -- el suelo baja tanto más; la caída se sigue contando a KillDepth
	FogHeight = 28, -- la niebla flota a esta altura sobre el suelo: tapa dónde terminan las torres
	LampRange = 44, -- luz de los faroles del kit
	LampBrightness = 0.5,
	EndBrightness = 0.35, -- luz que queda en el inicio y la meta
}

-- Geoda del parkour y de la sala del fondo (tema "Geoda" del Pozo 2). Ver "Diseño técnico - Geoda del Pozo 2".
Config.ParkourGeoda = {
	ExtraDepth = 60, -- abismo: el suelo baja tanto más, como en el foso
	FogHeight = 12,
	FogColor = Color3.fromRGB(96, 78, 168), -- niebla violeta-azulada
	WallColor = Color3.fromRGB(56, 64, 82), -- pizarra fría
	FloorColor = Color3.fromRGB(30, 30, 52),
	RoomFloorColor = Color3.fromRGB(70, 80, 100), -- piso de la sala (la meta)
	Quartz = Color3.fromRGB(214, 234, 246),
	Amethyst = Color3.fromRGB(156, 92, 220),
	Emerald = Color3.fromRGB(40, 196, 120),
	CrystalTransparency = 0.15, -- se ven las facetas, no una mancha de neón
	MaxLights = 14, -- luces puntuales en toda la caverna
}

-- Geoda Encantada del parkour del Pozo 2 (tema "Encantada"). Ver "Diseño técnico - Geoda Encantada del Pozo 2".
-- Alturas relativas al origen del recorrido (cara de abajo de la capa 30).
-- Bóveda Áurea del parkour del Pozo 3 (ver "Diseño técnico - Bóveda Áurea del Pozo 3").
Config.ParkourAurea = {
	ExtraDepth = 60, -- abismo: el suelo baja tanto más; la caída se sigue contando a KillDepth
	Margin = 24, -- de la caja del recorrido a las paredes: una cámara ancha, como la del Pozo 2
	FogHeight = 14, -- niebla espesa sobre el suelo del abismo
	FogMidY = -60, -- segunda capa, más rala
	FogColor = Color3.fromRGB(200, 160, 90), -- niebla dorada
	CavernColor = Color3.fromRGB(46, 34, 22), -- las piezas lisas que quedan detrás de la roca del kit
	FloorColor = Color3.fromRGB(28, 20, 12),
	MotesLow = -50, -- polvo dorado entre estas alturas
	MotesHigh = 30,
	MotesRate = 14,
	LightScale = 1, -- multiplica el brillo de las luces del kit
}

-- Calzada Volcánica (tema "Calzada", el del Pozo 4; ver "Diseño técnico - Calzada Volcánica del Pozo 4").
Config.ParkourCalzada = {
	ExtraDepth = 6, -- el suelo queda bajo la lava: nadie se para sobre la línea de caída (el recorrido usa killDepth = 7)
	Margin = 24, -- de la caja del recorrido a las paredes: una cámara ancha, como la del Pozo 3
	LavaY = -22, -- superficie del lago de lava, desde el origen del recorrido
	LavaColor = Color3.fromRGB(255, 110, 30),
	CavernColor = Color3.fromRGB(34, 32, 32), -- basalto: las piezas lisas que quedan detrás de la roca del kit
	FloorColor = Color3.fromRGB(60, 20, 8),
	EmberLow = -22, -- brasas que suben desde la lava hasta esta altura
	EmberHigh = 20,
	EmberRate = 16,
	LightScale = 1, -- multiplica el brillo de las luces del kit
}

-- Templo Esmeralda (tema "Templo", el del Pozo 6; ver "Diseño técnico - Templo Esmeralda del Pozo 6").
Config.ParkourTemplo = {
	ExtraDepth = 6, -- el suelo queda bajo el agua: nadie se para sobre la línea de caída (el recorrido usa killDepth = 23)
	Margin = 24, -- de la caja del recorrido a las paredes: la medida con que se hizo el kit
	WaterY = -38.4, -- superficie del agua de relleno; la del kit, en facetas, queda en -38
	WaterColor = Color3.fromRGB(42, 190, 100),
	CavernColor = Color3.fromRGB(34, 40, 52), -- las piezas lisas que quedan detrás de la roca del kit
	FloorColor = Color3.fromRGB(14, 58, 44),
	MistY = -34, -- bruma verde sobre el agua
	MistRate = 12,
	MistTransparency = 0.72,
	MistColor = Color3.fromRGB(70, 210, 130),
	MotesHigh = 24, -- motas desde el agua hasta esta altura
	MotesRate = 14,
	Shafts = { Vector3.new(22, 36, 58), Vector3.new(0, 36, 90), Vector3.new(-28, 36, 118) }, -- de dónde bajan los haces de luz
	ShaftTransparency = 0.87,
	RopeColor = Color3.fromRGB(200, 148, 82),
	LightScale = 1, -- multiplica el brillo de las luces del kit
}

Config.ParkourEncantada = {
	ExtraDepth = 60, -- abismo: el suelo baja tanto más; la caída se sigue contando a KillDepth
	Margin = 24, -- de la caja del recorrido a las paredes (16 en las demás cavernas): una cámara más ancha
	FogHeight = 14, -- niebla espesa sobre el suelo del abismo
	FogMidY = -60, -- segunda capa, más rala, entre el recorrido y el fondo
	FogColor = Color3.fromRGB(166, 120, 212), -- #A678D4
	CavernColor = Color3.fromRGB(26, 24, 44), -- las piezas lisas que quedan detrás de la roca del kit
	FloorColor = Color3.fromRGB(16, 12, 28),
	MotesLow = -50, -- motas de luz entre estas alturas
	MotesHigh = 30,
	MotesRate = 18,
	LightScale = 1, -- multiplica el brillo de las luces del kit
	StartBrightness = 0.35, -- luz que queda en el inicio
}

-- Lámpara de minero: compra única por ronda en el stand de mejoras; va soldada a la mano izquierda.
-- Regenerar un pozo desde el menú de Mejoras (ver "Diseño técnico - Regenerar pozo").
Config.Regen = {
	CostFraction = 0.1, -- del valor base del pozo completo (sin las mejoras de valor)
}

Config.Lamp = {
	Price = 250, -- unas 3–4 capas de roca: se compra hacia la capa 8–10 del Pozo 1
	LightRange = 30,
	LightBrightness = 1.8,
	LightColor = Color3.fromRGB(255, 200, 120),
	LightForward = 0.8, -- la luz va por delante del cristal para que la lámpara no se tape a sí misma
}

Config.Upgrades = {
	Power = { base = 2, perLevel = 1 },
	Speed = { base = 2, perLevel = 0.2, max = 10 },
	Value = { base = 1, perLevel = 0.1 },
	Capacity = { base = 20, perLevel = 5 },
} :: { [string]: UpgradeDef }

Config.UpgradeBaseCost = 10
Config.UpgradeCostGrowth = 1.15
Config.TeleportCooldown = 5
-- Al viajar, el jugador queda quieto hasta que su dispositivo ve el suelo del destino (o pasan Timeout segundos).
Config.Landing = { Timeout = 10, FloorDistance = 15 }
Config.Reach = 12
Config.HitTolerance = 0.8


Config.Prestige = {
	MinPit = 2, -- hay que haber desbloqueado este pozo para prestigiar
	ConfirmSeconds = 3, -- el botón "Prestigiar" pide un segundo toque durante este tiempo
	ConfirmMinSeconds = 0.4, -- el segundo toque se ignora si llega antes de esto (evita que un doble clic confirme)
	Perks = {
		Fuerza = { name = "Fuerza de cristal", costPerLevel = 3, perLevel = 0.4, max = 10, order = 1 },
		Tasador = { name = "Ojo de tasador", costPerLevel = 3, perLevel = 0.2, max = 10, order = 2 },
		Capital = { name = "Capital inicial", costPerLevel = 2, perLevel = 500, max = 10, order = 3 },
		-- Mejoras para el final (ver "Diseño técnico - Mejoras de cristal nuevas").
		Auto = { name = "Minado automático", costPerLevel = 150, perLevel = 1, max = 1, order = 4 },
		Mochila = { name = "Mochila de cristal", costPerLevel = 25, perLevel = 0.2, max = 10, order = 5 },
		Reliquias = { name = "Buscador de reliquias", costPerLevel = 60, perLevel = 0.15, max = 5, order = 6 },
	} :: { [string]: PerkDef },
}

-- Modo prueba del menú de admin (solo en Studio).
Config.Admin = {
	MoneyStep = 100000, -- lo que suma el botón "Dinero +"
	CrystalStep = 500, -- lo que suma el botón "Cristales +"
}

-- Leaderboards globales: una OrderedDataStore "LB_<métrica>" por métrica; el tablero del spawn muestra las pestañas.
Config.Leaderboard = {
	Metrics = { "Prestiges", "MaxDepthScore", "BlocksMinedTotal", "RelicsFound", "MonumentsBuilt" },
	Tabs = {
		{ metric = "Prestiges", title = "Prestigios" },
		{ metric = "MaxDepthScore", title = "Profundidad" },
		{ metric = "BlocksMinedTotal", title = "Bloques" },
		{ metric = "RelicsFound", title = "Reliquias" },
		{ metric = "Parkour", title = "Parkour" }, -- un tablero por pozo: Top_Parkour_P<N>
	},
	Top = 10,
	PushSeconds = 300, -- subida de las métricas de cada jugador (y al salir)
	FetchSeconds = 120, -- lectura del top de cada pestaña
	RotateSeconds = 10, -- el tablero pasa solo a la siguiente pestaña
	ParkourFetchSeconds = 30, -- se lee un pozo del parkour por vez, en ronda
}

Config.Save = {
	StoreName = "Permanente_v1",
	Version = 13, -- 2: reliquias, títulos y título equipado; 3: progreso del museo; 4: pozo de inicio y pozo más hondo;
	-- 5: casco y mochila puestos del stand de skins; 6: la ronda en curso;
	-- 7: profundidad máxima y bloques minados (leaderboards); 8: música silenciada;
	-- 9: parkour vencido y mejor tiempo por pozo; 10: jefes vencidos y mejor tiempo; 11: emblemas;
	-- 12: ayudas elegidas por pozo en la ronda; 13: fragmentos de reliquias por pozo
	Retries = 3, -- intentos por carga o guardado
	RetryBaseSeconds = 1, -- espera antes del intento n+1: RetryBaseSeconds × 2^(n−1)
	AutosaveSeconds = 60,
	-- Bloqueo de sesión: el servidor que usa el perfil lo marca y lo renueva en cada autoguardado.
	LockStaleSeconds = 180, -- una marca sin renovar en este tiempo es de un servidor caído
	LockWaitSeconds = 30, -- cuánto se espera a que otro servidor suelte el perfil antes de tomarlo
	LockPollSeconds = 5, -- cada cuánto se vuelve a mirar mientras se espera
}

-- Reliquias: probabilidad por bloque roto en el Pozo 1 (common es por cada una de las dos comunes).
-- pitMult[p] escala las tres en el pozo p. Valores de tools/relic-sim.luau (4 bloques por capa): cada común ~80 % en
-- la primera ronda en el pozo, la rara en ~3 rondas, la mítica en ~5 (con prestigio).
Config.Relics = {
	common = 0.01332,
	rare = 0.00333,
	mythic = 0.00185,
	MythicMinPrestiges = 1, -- sin este número de prestigios la franja mítica no da nada
	pitMult = { 1.00, 0.24, 0.20, 0.08, 0.13, 0.12, 1.00, 0.10, 0.08, 1.03 },
	-- Fragmentos: se ganan picando en el pozo y con ellos se arma en el Álbum la reliquia que falte.
	Fragments = {
		Blocks = 20, -- bloques por fragmento (el Buscador de reliquias los acelera)
		Cost = { Comun = 5, Rara = 12, Mitica = 20 } :: { [string]: number },
	},
}

return Config
