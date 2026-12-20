-- NO CORRER (15 dic 2026): borraría la fuente nueva (Spawn.Ambiente) y volvería a mostrar los caminos viejos bajo
-- Spawn.CaminosLosas. Ver "Diseño técnico - Rediseño de la fuente" y "Diseño técnico - Caminos de losas del spawn".
-- Layout del campamento del spawn (ver "Diseño técnico - Layout del spawn" en el vault).
-- Uso: en Studio, modo edición (Studio MCP o barra de comandos). Edita el lugar abierto; Rojo no lo sincroniza.
-- Se puede correr las veces que haga falta: mueve los puestos a posiciones fijas y rehace Spawn.Caminos y
-- Spawn.Ambiente. Si falta una pieza en ServerStorage.Modelos, la salta con un aviso.
-- Antes de la primera vez se dejó una copia en ServerStorage.Spawn_Respaldo.
--
-- Ejes: "fondo" = +z (Museo), "frente" = -z (Entrada a la mina). El pasto está en y = 0.5.
-- Alturas de la cara de arriba (sin caras coplanares): senderos 0.58, uniones 0.62, borde de la plaza 0.66,
-- plaza 0.72, anillo de la fuente 0.76.

local models = game:GetService("ServerStorage"):WaitForChild("Modelos")
local spawnFolder = workspace:WaitForChild("Spawn")
local decor = spawnFolder:WaitForChild("Decoracion")
local warnings = {}

local GROUND = 0.5
local CENTER = Vector3.new(0, 0, 4) -- centro de la plaza
local PLAZA_R = 16
local PATH_COLOR = BrickColor.new("Sand yellow")

local OFFSET = {
	Env_MinecartLoaded = Vector3.new(0, 2.395, 0),
	Env_RailStraight = Vector3.new(0, 0.25, 0),
	Env_Barrel = Vector3.new(0, 1.53, 0.085),
	Env_SupplyCrate = Vector3.new(0, 1.53, -0.014),
	Env_Fountain = Vector3.new(0, 2.95, 0),
	Env_LampPost = Vector3.new(0, 3.675, 0),
	Env_Bench = Vector3.new(0, 1.24, 0.134),
	Env_FlowerBed = Vector3.new(0, 0.759, 0),
	Env_RailCurve = Vector3.new(1.443, 0.25, 4.655), -- origen = inicio del eje (ver blender-campamento.py)
}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Rehace una carpeta hija de Spawn.
local function freshFolder(name: string): Folder
	local old = spawnFolder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = spawnFolder
	return f
end

-- Copia de una pieza del kit con su origen de Blender en `origin` (CFrame).
local function placeCF(name: string, origin: CFrame, parent: Instance, collide: boolean?): BasePart?
	local template = models:FindFirstChild(name)
	if not template then
		table.insert(warnings, "falta ServerStorage.Modelos." .. name)
		return nil
	end
	local p = template:Clone() :: BasePart
	p.Anchored = true
	p.CanCollide = if collide == nil then true else collide
	p.CFrame = origin * CFrame.new(OFFSET[name])
	p.Parent = parent
	return p
end

-- Igual, en (x, z) sobre el pasto (más `y`), con el frente mirando hacia `look` (un punto).
local function placeAt(name: string, x: number, z: number, look: Vector3?, parent: Instance, y: number?, collide: boolean?): BasePart?
	local at = Vector3.new(x, GROUND + (y or 0), z)
	local cf = if look then CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)) else CFrame.new(at)
	return placeCF(name, cf, parent, collide)
end

-- 1. Puestos ------------------------------------------------------------------------------------------
-- Cada puesto se mueve entero (prompt, cartel y etiqueta van dentro) y mira al centro de la plaza.
local STATIONS = {
	PuntoVenta = Vector3.new(-32, 0, -16),
	StandMejoras = Vector3.new(-32, 0, 16),
	StandSkins = Vector3.new(32, 0, -16),
	Leaderboards = Vector3.new(33, 0, 16),
}
local fronts: { [string]: Vector3 } = {}
for name, pos in STATIONS do
	local part = spawnFolder:FindFirstChild(name) :: BasePart
	local before = part.CFrame
	local at = Vector3.new(pos.X, part.Position.Y, pos.Z)
	part.CFrame = CFrame.lookAt(at, Vector3.new(CENTER.X, at.Y, CENTER.Z))
	fronts[name] = flat(at + part.CFrame.LookVector * (part.Size.Z / 2 + 2.5))
	if name == "StandSkins" then -- la vitrina de skins va pegada al stand
		local show = spawnFolder:FindFirstChild("ExhibicionSkins")
		if show and show:IsA("Model") then
			show:PivotTo(part.CFrame * before:Inverse() * show:GetPivot())
		end
	end
end
-- Altar junto al Museo, mirando al sendero del Museo.
local altar = spawnFolder:FindFirstChild("AltarPrestigio") :: BasePart
do
	local at = Vector3.new(34, altar.Position.Y, 44)
	altar.CFrame = CFrame.lookAt(at, at + Vector3.new(-1, 0, 0))
	fronts.AltarPrestigio = flat(at + altar.CFrame.LookVector * (altar.Size.Z / 2 + 2.5))
end
-- Aparece en el frente de la plaza mirando a la fuente y al Museo.
local spawnLoc = spawnFolder:FindFirstChildWhichIsA("SpawnLocation") :: SpawnLocation
spawnLoc.CFrame = CFrame.lookAt(Vector3.new(0, 0.72, -7), Vector3.new(0, 0.72, 10))

-- 2. Plaza y senderos ---------------------------------------------------------------------------------
for _, name in { "PlazaSpawn", "SenderoMuseo" } do
	local old = spawnFolder:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
local paths = freshFolder("Caminos")

local function disk(name: string, center: Vector3, radius: number, top: number, height: number, material: Enum.Material, color: BrickColor): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.Size = Vector3.new(height, radius * 2, radius * 2)
	p.CFrame = CFrame.new(center.X, top - height / 2, center.Z) * CFrame.Angles(0, 0, math.pi / 2)
	p.Material = material
	p.BrickColor = color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = paths
	return p
end

disk("BordePlaza", CENTER, PLAZA_R + 1.5, 0.66, 0.3, Enum.Material.Slate, BrickColor.new("Dark stone grey"))
disk("Plaza", CENTER, PLAZA_R, 0.72, 0.3, Enum.Material.Cobblestone, BrickColor.new("Linen"))
disk("AnilloFuente", CENTER, 7, 0.76, 0.2, Enum.Material.Slate, BrickColor.new("Medium stone grey"))

local function segment(a: Vector3, b: Vector3, width: number)
	local len = (b - a).Magnitude
	local p = Instance.new("Part")
	p.Name = "Sendero"
	p.Anchored = true
	p.Size = Vector3.new(width, 0.16, len + 0.02)
	p.CFrame = CFrame.lookAt(Vector3.new((a.X + b.X) / 2, 0.5, (a.Z + b.Z) / 2), Vector3.new(b.X, 0.5, b.Z))
	p.Material = Enum.Material.Cobblestone
	p.BrickColor = PATH_COLOR
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = paths
end

-- Sendero curvo (Bézier cuadrática s → c → e) en tramos de ~3 studs, con un disco en cada unión.
local function curvedPath(s: Vector3, c: Vector3, e: Vector3, width: number)
	local approx = (c - s).Magnitude + (e - c).Magnitude
	local n = math.max(2, math.ceil(approx / 3))
	local pts = {}
	for i = 0, n do
		local t = i / n
		table.insert(pts, s * (1 - t) ^ 2 + c * 2 * (1 - t) * t + e * t ^ 2)
	end
	for i = 1, n do
		segment(pts[i], pts[i + 1], width)
	end
	for i = 1, n + 1 do
		local j = disk("Union", pts[i], width / 2, 0.62, 0.2, Enum.Material.Cobblestone, PATH_COLOR)
		j.Name = "Union"
	end
end

-- Mina y Museo: rectos, de una pieza (sin uniones).
segment(Vector3.new(0, 0, CENTER.Z - PLAZA_R + 1), Vector3.new(0, 0, -43), 8)
segment(Vector3.new(0, 0, CENTER.Z + PLAZA_R - 1), Vector3.new(0, 0, 62.5), 8)
-- Puestos de los lados: salen de la plaza girados 20° hacia el eje este-oeste y se curvan hasta el frente.
for _, name in { "PuntoVenta", "StandMejoras", "StandSkins", "Leaderboards" } do
	local f = fronts[name]
	local d = f - CENTER
	local a = math.atan2(d.Z, d.X)
	local horizontal = if math.abs(a) > math.pi / 2 then math.pi * math.sign(a) else 0
	a += math.rad(20) * math.sign(horizontal - a)
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	curvedPath(CENTER + dir * (PLAZA_R + 0.5), CENTER + dir * (PLAZA_R + 8), f, 6)
end
-- Altar: ramal desde el borde del sendero del Museo.
curvedPath(Vector3.new(4, 0, 36), Vector3.new(20, 0, 36), fronts.AltarPrestigio, 6)

-- 3. Detalles: lo suelto de Decoracion dentro del campamento se rehace en Ambiente -------------------------
for _, c in decor:GetChildren() do
	local loose = c.Name == "Env_Barrel" or c.Name == "Env_SupplyCrate" or c.Name == "Env_MinecartLoaded" or c.Name == "Env_RailStraight"
	if loose and c:IsA("BasePart") and math.abs(c.Position.X) < 50 and c.Position.Z < 100 then
		c:Destroy()
	end
end
local amb = freshFolder("Ambiente")

-- Fuente con agua sobre el anillo central.
placeCF("Env_Fountain", CFrame.new(CENTER.X, 0.76, CENTER.Z), amb)
do
	local water = Instance.new("Part")
	water.Name = "Agua"
	water.Shape = Enum.PartType.Cylinder
	water.Anchored = true
	water.CanCollide = false
	water.Size = Vector3.new(0.3, 7.9, 7.9)
	water.CFrame = CFrame.new(CENTER.X, 0.76 + 1.25 - 0.15, CENTER.Z) * CFrame.Angles(0, 0, math.pi / 2)
	water.Material = Enum.Material.Glass
	water.Color = Color3.fromRGB(80, 170, 230)
	water.Transparency = 0.3
	water.Parent = amb
end

-- Faroles con luz tenue: sendero del Museo, sendero de la mina (lado este) y diagonales de la plaza.
local lamps = { { -6, 30 }, { 6, 30 }, { -6, 46 }, { 6, 46 }, { 6.5, -24 }, { 6.5, -36 } }
for _, k in { 1, 3, 5, 7 } do
	local a = math.rad(45 * k)
	table.insert(lamps, { math.cos(a) * (PLAZA_R + 3.5), CENTER.Z + math.sin(a) * (PLAZA_R + 3.5) })
end
for _, xz in lamps do
	local lamp = placeAt("Env_LampPost", xz[1], xz[2], nil, amb)
	if lamp then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 205, 130)
		light.Brightness = 0.8
		light.Range = 12
		light.Parent = lamp
	end
end

-- Bancas en la plaza mirando a la fuente.
for _, k in { 1, 3, 5, 7 } do
	local a = math.rad(45 * k)
	placeAt("Env_Bench", math.cos(a) * 12, CENTER.Z + math.sin(a) * 12, CENTER, amb, 0.22)
end

-- Macizos de flores: rincones entre senderos, entrada del Museo, junto a la plaza y al Leaderboard.
local flowers = { { 12, 50 }, { -12, 50 }, { 10, -17 }, { -9, -15 } }
for _, k in { 1, 3, 5, 7 } do
	local a = math.rad(45 * k)
	table.insert(flowers, { math.cos(a) * (PLAZA_R + 8), CENTER.Z + math.sin(a) * (PLAZA_R + 8) })
end
local board = spawnFolder:FindFirstChild("Leaderboards") :: BasePart
for _, side in { -1, 1 } do
	local p = board.CFrame * Vector3.new(side * 8, 0, 0.5)
	table.insert(flowers, { p.X, p.Z })
end
for _, xz in flowers do
	placeAt("Env_FlowerBed", xz[1], xz[2], CENTER, amb, 0, false)
end

-- Barriles y cajas junto a Vender, Mejoras y la mina (en ejes del puesto: +X derecha, +Z detrás).
local function near(station: string, items: { { any } })
	local part = spawnFolder:FindFirstChild(station) :: BasePart
	local base = CFrame.new(part.Position.X, GROUND, part.Position.Z) * part.CFrame.Rotation
	for _, it in items do
		local p = base * Vector3.new(it[2], 0, it[3])
		placeCF(it[1], CFrame.new(p.X, GROUND + (it[4] or 0), p.Z) * CFrame.Angles(0, math.rad(it[5] or 0), 0), amb)
	end
end
near("PuntoVenta", { { "Env_Barrel", 6.5, 1 }, { "Env_Barrel", 6.8, -1.6, 0, 40 }, { "Env_SupplyCrate", -6.8, 1.5, 0, 15 } })
near("StandMejoras", { { "Env_SupplyCrate", 6.8, 1.5, 0, -10 }, { "Env_SupplyCrate", 6.8, 1.5, 3.06, 20 }, { "Env_Barrel", -6.5, 1 } })
near("EntradaMina", { { "Env_SupplyCrate", -9.5, -2, 0, 12 }, { "Env_Barrel", -12.5, -1 }, { "Env_Barrel", -9.5, 1.6, 0, 70 } })

-- Vía: sale de la mina por el lado oeste del sendero y gira hacia Vender, con la vagoneta cargada.
do
	local up = Vector3.yAxis
	local p = Vector3.new(-5, 0, -43)
	local d = Vector3.new(0, 0, 1)
	local Y = 0.05
	local function straight()
		local c = p + d * 3
		placeCF("Env_RailStraight", CFrame.lookAt(Vector3.new(c.X, GROUND + Y, c.Z), Vector3.new(c.X, GROUND + Y, c.Z) + d), amb, false)
		p += d * 6
		return c
	end
	-- Curva de 45° hacia la izquierda: el tramo se recorre al revés (de su final a su origen).
	local function curveLeft()
		local e = (CFrame.fromAxisAngle(up, math.rad(-45)) * d).Unit -- d girado 45° hacia -x (yendo hacia +z)
		local z = -e
		local x = up:Cross(z)
		local origin = p - x * 3.515 - z * 8.485
		placeCF("Env_RailCurve", CFrame.fromMatrix(Vector3.new(origin.X, GROUND + Y, origin.Z), x, up, z), amb, false)
		p, d = origin, e
	end
	straight()
	curveLeft()
	local mid = straight()
	curveLeft()
	placeCF("Env_MinecartLoaded", CFrame.lookAt(Vector3.new(mid.X, GROUND + Y + 0.5, mid.Z), Vector3.new(mid.X, GROUND + Y + 0.5, mid.Z) + d), amb)
end

return { warnings = warnings, caminos = #paths:GetChildren(), ambiente = #amb:GetChildren() }
