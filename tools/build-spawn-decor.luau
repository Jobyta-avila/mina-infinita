-- Decoración del spawn (campamento minero en un cañón) con el kit Env_ de tools/blender-entorno.py.
-- Uso: ejecutar en Studio (modo edición) por la barra de comandos o el Studio MCP, después de build-spawn-map.luau.
-- Rehace workspace.Spawn.Decoracion desde cero. No forma parte del juego: Rojo no lo sincroniza.
--
-- Plaza de 80x80 centrada en el origen, superficie en Y = 0.5. Puestos: mina (0, -30), venta (-22, -8),
-- mejoras (22, -8), skins (22, 14), leaderboards (-22, 14), altar (0, 18).
-- Anillo de paredes del cañón fuera de la plaza (esquinas en ±46), valla con faroles en x = ±34 y z = 34,
-- vía con la vagoneta de la mina hacia el punto de venta, barriles y cajas junto a los puestos, pinos, y una barrera
-- invisible delante de las rocas para que no se pueda escalar el cañón.

local models = game:GetService("ServerStorage"):WaitForChild("Modelos")
local spawnFolder = workspace:WaitForChild("Spawn")
local old = spawnFolder:FindFirstChild("Decoracion")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Decoracion"

local GROUND = 0.5
-- Tinte de las paredes del cañón: SurfaceAppearance.Color multiplica el ColorMap. Lleva el marrón de
-- PaletaEntorno (164, 112, 76) a un chocolate rojizo (~82, 46, 36) sin volver a subir la textura.
local WALL_TINT = Color3.fromRGB(128, 105, 121)
-- Las montañas de fondo, más oscuras que el cañón para que se lean como lejanas.
local MOUNTAIN_TINT = Color3.fromRGB(104, 88, 104)
local rng = Random.new(7)

-- Centro de la caja de cada prop respecto de su origen de Blender (centro de la base), en ejes locales de Roblox:
-- X = -x de Blender, Y = z de Blender, Z = y de Blender (el frente de Blender, -Y, queda en el LookVector).
local OFFSET = {
	Env_MinecartLoaded = Vector3.new(0, 2.395, 0),
	Env_RailStraight = Vector3.new(0, 0.25, 0),
	Env_Barrel = Vector3.new(0, 1.53, 0.085),
	Env_SupplyCrate = Vector3.new(0, 1.53, -0.014),
	Env_FencePost = Vector3.new(0, 2.925, -0.407),
	Env_FenceSegment = Vector3.new(0, 2.45, -0.036),
	Env_PineTree = Vector3.new(-0.061, 5.76, 0.124),
	Env_CliffWall_Wide = Vector3.new(0, 7.631, -0.443),
	Env_CliffWall_Ledge = Vector3.new(0, 8.254, -0.546),
	Env_CliffWall_Corner = Vector3.new(-3.95, 7.652, -3.95),
	Env_Mountain_Peak = Vector3.new(1.014, 27.5, -0.673),
	Env_Mountain_Twin = Vector3.new(-1.397, 25, -1.228),
	Env_Mountain_Ridge = Vector3.new(-1.198, 17.5, -0.342),
}

-- Ángulo Y con el que el frente (LookVector) mira hacia la dirección (dx, dz).
local function facing(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- Pone una copia de `name` con su origen de Blender en (x, y, z) sobre la plaza, girada `yaw`.
-- `scale` es un número o un Vector3 en ejes locales de Roblox.
local function place(name: string, x: number, z: number, yaw: number, scale: (number | Vector3)?, y: number?, collide: boolean?)
	local template = models:FindFirstChild(name)
	if not template then
		warn("Falta ServerStorage.Modelos." .. name)
		return nil
	end
	local s = if typeof(scale) == "Vector3" then scale else Vector3.one * ((scale :: number?) or 1)
	local p = template:Clone()
	p.Size = template.Size * s
	p.Anchored = true
	p.CanCollide = if collide == nil then true else collide
	p.CFrame = CFrame.new(x, GROUND + (y or 0), z) * CFrame.Angles(0, yaw, 0) * CFrame.new(OFFSET[name] * s)
	local tint = if name:find("^Env_CliffWall") then WALL_TINT elseif name:find("^Env_Mountain") then MOUNTAIN_TINT else nil
	if tint then
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if sa then
			sa.Color = tint
		end
	end
	p.Parent = folder
	return p
end

-- Paredes del cañón -------------------------------------------------------------------------------
local LINE = 46 -- distancia del centro al rincón de las esquinas y a la línea de las paredes
for _, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
	local sx, sz = c[1], c[2]
	-- la esquina en L abre hacia sus -X y -Z locales: esos dos frentes miran a la plaza
	local yaw = if sx == sz then (if sz == 1 then 0 else math.pi) else sx * math.pi / 2
	place("Env_CliffWall_Corner", sx * LINE, sz * LINE, yaw, 1.05)
end

-- 5 tramos por lado entre las alas de las esquinas (que llegan a ±35), alternando ancho y cornisa
local SIDES = {
	{ axis = "x", fixed = -LINE, look = Vector3.new(0, 0, 1) }, -- norte (detrás de la mina)
	{ axis = "x", fixed = LINE, look = Vector3.new(0, 0, -1) }, -- sur
	{ axis = "z", fixed = -LINE, look = Vector3.new(1, 0, 0) }, -- oeste
	{ axis = "z", fixed = LINE, look = Vector3.new(-1, 0, 0) }, -- este
}
for si, side in SIDES do
	for i = 0, 4 do
		local t = -28 + 14 * i
		local wide = (i + si) % 2 == 0
		local name = if wide then "Env_CliffWall_Wide" else "Env_CliffWall_Ledge"
		local s = if wide then rng:NextNumber(0.95, 1.1) else rng:NextNumber(1.15, 1.25)
		local line = side.fixed + rng:NextNumber(-0.8, 0.8) * math.sign(side.fixed)
		if si == 1 and i == 2 then -- el tramo detrás de la mina se adelanta para enmarcarla
			line, s, name = -38.5, 1.25, "Env_CliffWall_Ledge"
		end
		local x, z = if side.axis == "x" then t else line, if side.axis == "x" then line else t
		local yaw = facing(side.look.X, side.look.Z) + math.rad(rng:NextNumber(-4, 4))
		place(name, x, z, yaw, s)
	end
end

-- Valla con faroles ---------------------------------------------------------------------------------
local FENCE = 34
local function fenceRun(a: Vector3, b: Vector3, n: number, look: Vector3, skipFirst: boolean)
	local step = (b - a) / n
	local span = step.Magnitude
	local runYaw = facing(look.X, look.Z)
	for i = 0, n do
		if not (skipFirst and i == 0) then
			local p = a + step * i
			place("Env_FencePost", p.X, p.Z, runYaw)
		end
		if i < n then
			local m = a + step * (i + 0.5)
			place("Env_FenceSegment", m.X, m.Z, runYaw, Vector3.new(span / 6, 1, 1))
		end
	end
end
fenceRun(Vector3.new(-FENCE, 0, -22), Vector3.new(-FENCE, 0, FENCE), 8, Vector3.new(1, 0, 0), false) -- oeste
fenceRun(Vector3.new(FENCE, 0, -22), Vector3.new(FENCE, 0, FENCE), 8, Vector3.new(-1, 0, 0), false) -- este
-- sur: sin repetir los postes de las esquinas
do
	local a, b, n = Vector3.new(-FENCE, 0, FENCE), Vector3.new(FENCE, 0, FENCE), 10
	local step = (b - a) / n
	for i = 0, n do
		if i > 0 and i < n then
			local p = a + step * i
			place("Env_FencePost", p.X, p.Z, 0)
		end
		if i < n then
			local m = a + step * (i + 0.5)
			place("Env_FenceSegment", m.X, m.Z, 0, Vector3.new(step.Magnitude / 6, 1, 1))
		end
	end
end

-- Vía de la mina al punto de venta, con la vagoneta cargada -------------------------------------------
do
	local start = Vector3.new(-1.0, 0, -27.2) -- donde terminan los rieles de la entrada de la mina
	local dir = Vector3.new(-1, 0, 1).Unit
	local yaw = facing(dir.X, dir.Z)
	for i = 0, 2 do
		local c = start + dir * (3 + 6 * i)
		place("Env_RailStraight", c.X, c.Z, yaw, 1, 0, false)
	end
	local cart = start + dir * 13.5
	place("Env_MinecartLoaded", cart.X, cart.Z, yaw, 1, 0.5)
end

-- Barriles, cajas y pinos ------------------------------------------------------------------------------
local function barrel(x: number, z: number)
	place("Env_Barrel", x, z, math.rad(rng:NextNumber(0, 360)), rng:NextNumber(0.9, 1.05))
end
local function crate(x: number, z: number, onTop: boolean?)
	local s = rng:NextNumber(0.9, 1.05)
	place("Env_SupplyCrate", x, z, math.rad(rng:NextNumber(-25, 25)), s, if onTop then 3.06 else 0)
end
local function pine(x: number, z: number, s: number)
	place("Env_PineTree", x, z, math.rad(rng:NextNumber(0, 360)), s)
end

-- junto a la mina
crate(-9.5, -29)
crate(-9.5, -29, true)
crate(-12.6, -28)
barrel(9, -28.5)
barrel(11.2, -27)
barrel(9.6, -26)
-- punto de venta
barrel(-28.5, -11)
barrel(-29, -8.3)
crate(-16.8, -12.2) -- tope al final de la vía
-- mejoras
crate(28.5, -11)
crate(28.5, -11, true)
barrel(16, -12.5)
-- skins y leaderboards
barrel(27.5, 17.5)
crate(-29, 18.5)
barrel(-26.5, 19.5)
-- junto a la valla
barrel(-31.5, 31.5)
barrel(31.5, 31.5)
crate(31, 4)

-- pinos: franja entre la valla y las paredes, y a los lados de la mina
pine(-38.5, -30, 1.15)
pine(38.5, -26, 1.0)
pine(-38.5, 4, 0.95)
pine(38.5, 10, 1.2)
pine(-38, 26, 1.1)
pine(38, 30, 0.9)
pine(-20, 38.5, 1.05)
pine(6, 38.5, 1.2)
pine(24, 38, 0.95)
pine(-15, -35, 1.25)
pine(16, -35.5, 1.1)

-- Barrera invisible -----------------------------------------------------------------------------------
-- Cuatro paredes transparentes justo antes de donde empiezan las rocas, para que nadie pueda subirse a las
-- paredes del cañón y ver la nada de afuera. Medido: las rocas empiezan en z = -32 (norte, detrás de la mina,
-- que llega a -31.6), z = 34 (sur, en la valla) y x = ±39 (oeste y este).
do
	local BARRIER_HEIGHT = 60
	local THICK = 1
	local NORTH, SOUTH, WEST, EAST = -31.8, 33.8, -37.5, 37.5
	local barrier = Instance.new("Folder")
	barrier.Name = "Barrera"
	local function wall(name: string, cx: number, cz: number, sx: number, sz: number)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = true
		p.CanTouch = false
		p.Transparency = 1
		p.CastShadow = false
		p.Size = Vector3.new(sx, BARRIER_HEIGHT, sz)
		p.CFrame = CFrame.new(cx, GROUND + BARRIER_HEIGHT / 2, cz)
		p.Parent = barrier
	end
	local w, d = EAST - WEST + 2 * THICK, SOUTH - NORTH + 2 * THICK
	wall("Norte", (WEST + EAST) / 2, NORTH - THICK / 2, w, THICK)
	wall("Sur", (WEST + EAST) / 2, SOUTH + THICK / 2, w, THICK)
	wall("Oeste", WEST - THICK / 2, (NORTH + SOUTH) / 2, THICK, d)
	wall("Este", EAST + THICK / 2, (NORTH + SOUTH) / 2, THICK, d)
	barrier.Parent = folder
end

-- Montañas de fondo y suelo exterior ------------------------------------------------------------------
-- Un anillo cerrado de montañas detrás del cañón (radio ~100, 90–130 de alto, solapadas) y una placa de tierra
-- debajo, para que no se vea el Baseplate desde la plaza, la valla ni con la cámara alejada. Sin colisión: la
-- barrera ya impide llegar. Usan su propio Random para no cambiar el acomodo de lo de arriba.
do
	local mrng = Random.new(85)
	local RING = { -- pieza, escala mínima y máxima (altura final 90–130)
		{ "Env_Mountain_Peak", 1.7, 2.3 }, { "Env_Mountain_Ridge", 2.6, 3.2 }, { "Env_Mountain_Twin", 1.8, 2.5 },
		{ "Env_Mountain_Peak", 1.9, 2.3 }, { "Env_Mountain_Ridge", 2.6, 3.0 }, { "Env_Mountain_Twin", 2.0, 2.5 },
		{ "Env_Mountain_Ridge", 2.7, 3.2 }, { "Env_Mountain_Peak", 1.7, 2.2 }, { "Env_Mountain_Twin", 1.9, 2.4 },
		{ "Env_Mountain_Ridge", 2.6, 3.1 },
	}
	for i, m in RING do
		local a = (i - 1) * math.pi * 2 / #RING + math.rad(mrng:NextNumber(-4, 4))
		local r = mrng:NextNumber(97, 103)
		local x, z = r * math.cos(a), r * math.sin(a)
		local s = mrng:NextNumber(m[2], m[3])
		-- la base se hunde un poco en SueloExterior (cara de arriba en 0.3) para que no quede rendija debajo;
		-- sin sombra: con el sol bajo taparía la plaza
		local mt = place(m[1], x, z, facing(-x, -z) + math.rad(mrng:NextNumber(-6, 6)), s, -0.3, false)
		if mt then
			mt.CastShadow = false
		end
	end
	local ground = Instance.new("Part")
	ground.Name = "SueloExterior"
	ground.Anchored = true
	ground.CanCollide = false
	ground.CanTouch = false
	ground.Material = Enum.Material.Sand -- Ground color tierra se leía gris plano con la bruma
	ground.Color = Color3.fromRGB(150, 98, 70)
	-- del tamaño del Baseplate (2048): desde la cámara alta se ve por encima de las montañas; no llega a los pozos (x ≈ 2000)
	ground.Size = Vector3.new(2048, 1, 2048)
	ground.CFrame = CFrame.new(0, GROUND - 0.2 - 0.5, 0) -- la cara de arriba queda en y = 0.3, bajo la plaza (0.5)
	ground.Parent = folder
end

folder.Parent = spawnFolder
return #folder:GetChildren()
