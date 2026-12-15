-- NO CORRER tal cual: desde el 15 de diciembre de 2026 los árboles son los de blender-arboles.py (ServerStorage.KitArboles)
-- y este script borra Spawn.Arboles entera. Ver "Diseño técnico - Rediseño de los árboles".
-- Robles y árboles de cristales en el césped del spawn (ver "Diseño técnico - Árboles nuevos del spawn" en el vault).
-- Uso: en Studio, modo edición (Studio MCP o barra de comandos). Edita el lugar abierto; Rojo no lo sincroniza.
-- Se puede correr las veces que haga falta: rehace Spawn.Arboles con la misma semilla, así queda igual.
-- Necesita en ServerStorage.Modelos: Env_OakTree y Env_CrystalTree (de blender-campamento.py).
-- Después conviene volver a correr place-foliage.luau para que el pasto rodee los árboles.

local GROUND = 0.5
local CENTER = Vector3.new(0, 0, 4) -- centro de la plaza
local PLAZA_CLEAR = 23 -- que no tapen la plaza ni la vista desde el spawn
local TREE_GAP = 9 -- distancia mínima entre árboles (pinos incluidos)
local STATION_GAP = 10 -- distancia mínima a cada puesto, para no tapar su cartel ni su prompt
local MIN_X, MAX_X, MIN_Z, MAX_Z = -46, 46, -44, 108 -- dentro de las vallas, con margen para la copa

local models = game:GetService("ServerStorage"):WaitForChild("Modelos")
local spawnFolder = workspace:WaitForChild("Spawn")
local rng = Random.new(20261210)

-- Centro de la caja de cada árbol respecto de su origen de Blender (salida de blender-campamento.py).
local OFFSET = {
	Env_OakTree = Vector3.new(0.015, 4.01, -0.137),
	Env_CrystalTree = Vector3.new(0.086, 3.275, 0.42),
}
local PLAN = { "Env_OakTree", "Env_OakTree", "Env_OakTree", "Env_OakTree", "Env_OakTree", "Env_OakTree",
	"Env_CrystalTree", "Env_CrystalTree", "Env_CrystalTree", "Env_CrystalTree" }

for name in OFFSET do
	if not models:FindFirstChild(name) then
		return { error = "falta ServerStorage.Modelos." .. name }
	end
end

local old = spawnFolder:FindFirstChild("Arboles")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Arboles"

-- Obstáculos: todo el spawn menos el pasto, el suelo de afuera, las barreras, el follaje y los árboles nuevos.
local ignore: { Instance } = { folder }
for _, path in { { "Plaza" }, { "Foliage" }, { "Decoracion", "SueloExterior" }, { "Decoracion", "Barrera" } } do
	local node: Instance? = spawnFolder
	for _, step in path do
		node = node and node:FindFirstChild(step)
	end
	if node then
		table.insert(ignore, node)
	end
end
local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	table.insert(ignore, baseplate)
end
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = ignore

local trees: { Vector3 } = {}
for _, d in spawnFolder:GetDescendants() do
	if d.Name == "Env_PineTree" and d:IsA("BasePart") then
		table.insert(trees, Vector3.new(d.Position.X, 0, d.Position.Z))
	end
end
local stations: { Vector3 } = {}
for _, name in { "PuntoVenta", "StandMejoras", "StandSkins", "Leaderboards", "AltarPrestigio", "EntradaMina" } do
	local s = spawnFolder:FindFirstChild(name)
	if s and s:IsA("BasePart") then
		table.insert(stations, Vector3.new(s.Position.X, 0, s.Position.Z))
	end
end

local function free(p: Vector3): boolean
	if (p - CENTER).Magnitude < PLAZA_CLEAR then
		return false
	end
	for _, t in trees do
		if (t - p).Magnitude < TREE_GAP then
			return false
		end
	end
	for _, s in stations do
		if (s - p).Magnitude < STATION_GAP then
			return false
		end
	end
	-- caja de 5 x 9 x 5 sobre el pasto: tronco y copa sin tocar senderos, pisos ni objetos
	local hits = workspace:GetPartBoundsInBox(CFrame.new(p.X, 5.1, p.Z), Vector3.new(5, 9, 5), params)
	return #hits == 0
end

local placed = 0
local tries = 0
for _, name in PLAN do
	local ok = false
	while not ok and tries < 4000 do
		tries += 1
		local p = Vector3.new(rng:NextNumber(MIN_X, MAX_X), 0, rng:NextNumber(MIN_Z, MAX_Z))
		if free(p) then
			local s = rng:NextNumber(0.9, 1.15)
			local template = models[name] :: MeshPart
			local tree = template:Clone()
			tree.Size = template.Size * s
			tree.Anchored = true
			tree.CanCollide = true
			tree.CFrame = CFrame.new(p.X, GROUND, p.Z) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
				* CFrame.new(OFFSET[name] * s)
			if name == "Env_CrystalTree" then
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(190, 120, 255)
				light.Brightness = 0.7
				light.Range = 11
				light.Parent = tree
			end
			tree.Parent = folder
			table.insert(trees, p)
			placed += 1
			ok = true
		end
	end
end

folder.Parent = spawnFolder
return { arboles = placed, intentos = tries }
