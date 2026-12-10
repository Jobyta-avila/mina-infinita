-- Pasto y flores sueltas en el césped del spawn (ver "Diseño técnico - Pasto y flores del spawn" en el vault).
-- Uso: en Studio, modo edición (Studio MCP o barra de comandos). Edita el lugar abierto; Rojo no lo sincroniza.
-- Se puede correr las veces que haga falta: rehace Spawn.Foliage con la misma semilla, así queda igual.
-- Necesita en ServerStorage.Modelos: Env_GrassTuft, Env_GrassTuftDark y Env_Wildflowers (de blender-campamento.py).
--
-- Arma grupos de 3 a 6 matas junto a vallas, pinos, barriles, cajas, faroles, macizos y bordes de los senderos.
-- Cada mata se descarta si cae sobre un sendero, la plaza, un puesto, el Museo, la vía u otro objeto.

local TARGET = 250
local GROUND = 0.5
local CENTER = Vector3.new(0, 0, 4) -- centro de la plaza
local PLAZA_CLEAR = 18.5 -- radio del borde de la plaza más un margen
local MIN_X, MAX_X, MIN_Z, MAX_Z = -49, 49, -47, 110 -- dentro de las vallas

local models = game:GetService("ServerStorage"):WaitForChild("Modelos")
local spawnFolder = workspace:WaitForChild("Spawn")
local rng = Random.new(20261209)

-- Centro de la caja de cada pieza respecto de su origen de Blender (salida de blender-campamento.py).
local KINDS = {
	{ name = "Env_GrassTuft", weight = 0.4, offset = Vector3.new(0.022, 0.606, 0.08) },
	{ name = "Env_GrassTuftDark", weight = 0.3, offset = Vector3.new(-0.04, 0.524, 0.065) },
	{ name = "Env_Wildflowers", weight = 0.3, offset = Vector3.new(-0.046, 0.505, -0.088) },
}

local templates: { [string]: MeshPart } = {}
local missing = {}
for _, kind in KINDS do
	local t = models:FindFirstChild(kind.name)
	if t and t:IsA("MeshPart") then
		templates[kind.name] = t
	else
		table.insert(missing, kind.name)
	end
end
if #missing > 0 then
	return { error = "faltan en ServerStorage.Modelos: " .. table.concat(missing, ", ") }
end

local old = spawnFolder:FindFirstChild("Foliage")
if old then
	old:Destroy()
end
local foliage = Instance.new("Folder")
foliage.Name = "Foliage"

-- Lo que NO cuenta como obstáculo: el pasto, el suelo de afuera, las barreras invisibles y el propio follaje.
local ignore: { Instance } = { foliage }
for _, name in { "Plaza" } do
	local g = spawnFolder:FindFirstChild(name)
	if g then
		table.insert(ignore, g)
	end
end
local decor = spawnFolder:FindFirstChild("Decoracion")
for _, name in { "SueloExterior", "Barrera" } do
	local g = decor and decor:FindFirstChild(name)
	if g then
		table.insert(ignore, g)
	end
end
local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	table.insert(ignore, baseplate)
end
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = ignore

local placed: { Vector3 } = {}

local function free(p: Vector3): boolean
	if p.X < MIN_X or p.X > MAX_X or p.Z < MIN_Z or p.Z > MAX_Z then
		return false
	end
	if (Vector3.new(p.X, 0, p.Z) - CENTER).Magnitude < PLAZA_CLEAR then
		return false
	end
	for _, q in placed do
		if (q - p).Magnitude < 0.9 then
			return false
		end
	end
	-- caja de 1.3 x 1.9 x 1.3 justo encima del pasto (0.55..2.45): toca senderos (0.58), plaza, pisos y objetos
	local hits = workspace:GetPartBoundsInBox(CFrame.new(p.X, 1.5, p.Z), Vector3.new(1.3, 1.9, 1.3), params)
	return #hits == 0
end

local function pickKind()
	local r = rng:NextNumber()
	for _, kind in KINDS do
		r -= kind.weight
		if r <= 0 then
			return kind
		end
	end
	return KINDS[1]
end

local function plant(p: Vector3)
	local kind = pickKind()
	local s = rng:NextNumber(0.8, 1.3)
	local part = templates[kind.name]:Clone()
	part.Size = templates[kind.name].Size * s
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(p.X, GROUND, p.Z) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0) * CFrame.new(kind.offset * s)
	part.Parent = foliage
	table.insert(placed, p)
end

-- Puntos de anclaje: objetos del campamento y los dos bordes de cada tramo de sendero.
local anchors: { { pos: Vector3, reach: number } } = {}
local ANCHOR_NAMES = {
	Env_FencePost = 2.5, Env_PineTree = 4, Env_Barrel = 2.5, Env_SupplyCrate = 3,
	Env_LampPost = 2, Env_FlowerBed = 3.5, Env_Bench = 0, -- las bancas están en la plaza
	Env_OakTree = 3.5, Env_CrystalTree = 3,
}
for _, inst in spawnFolder:GetDescendants() do
	local reach = inst:IsA("BasePart") and ANCHOR_NAMES[inst.Name]
	if reach and reach > 0 then
		local pos = inst.Position
		-- los postes de la valla están en x = ±51: el grupo va hacia adentro
		if inst.Name == "Env_FencePost" then
			pos = Vector3.new(pos.X - math.sign(pos.X) * 2.5, 0, pos.Z)
		end
		table.insert(anchors, { pos = Vector3.new(pos.X, 0, pos.Z), reach = reach })
	end
end
local caminos = spawnFolder:FindFirstChild("Caminos")
if caminos then
	for _, seg in caminos:GetChildren() do
		if seg.Name == "Sendero" and seg:IsA("BasePart") then
			local cf = seg.CFrame
			local half = seg.Size.Z / 2
			local d = -half
			while d <= half do
				for _, side in { -1, 1 } do
					local p = cf * Vector3.new(side * (seg.Size.X / 2 + 1.6), 0, d)
					table.insert(anchors, { pos = Vector3.new(p.X, 0, p.Z), reach = 1.2 })
				end
				d += 7
			end
		end
	end
end

-- Mezcla los anclajes y planta un grupo por anclaje hasta llegar al total.
for i = #anchors, 2, -1 do
	local j = rng:NextInteger(1, i)
	anchors[i], anchors[j] = anchors[j], anchors[i]
end
local groups = 0
for _, a in anchors do
	if #placed >= TARGET then
		break
	end
	local center = a.pos + Vector3.new(rng:NextNumber(-a.reach, a.reach), 0, rng:NextNumber(-a.reach, a.reach))
	local n = rng:NextInteger(3, 6)
	local got = 0
	for _ = 1, n * 3 do
		if got >= n or #placed >= TARGET then
			break
		end
		local p = center + Vector3.new(rng:NextNumber(-1.8, 1.8), 0, rng:NextNumber(-1.8, 1.8))
		if free(p) then
			plant(p)
			got += 1
		end
	end
	if got > 0 then
		groups += 1
	end
end

foliage.Parent = spawnFolder
return { matas = #placed, grupos = groups, anclajes = #anchors }
