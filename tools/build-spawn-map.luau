-- Construye el mapa provisional del spawn en el lugar abierto de Studio (modo edición).
-- Uso: pegar en la barra de comandos de Studio (o ejecutar por Studio MCP) y guardar el lugar.
-- No forma parte del juego: Rojo no lo sincroniza.

local CollectionService = game:GetService("CollectionService")
local old = workspace:FindFirstChild("Spawn")
if old then
	old:Destroy()
end
local spawnFolder = Instance.new("Folder")
spawnFolder.Name = "Spawn"

local function label(part, text, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 50)
	gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 2.5, 0)
	gui.MaxDistance = 120
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Text = text
	tl.TextScaled = true
	tl.Font = Enum.Font.GothamBlack
	tl.TextColor3 = color
	tl.TextStrokeTransparency = 0.2
	tl.Parent = gui
	gui.Parent = part
end

local PLAZA_TOP = 0.5 -- superficie superior de la plaza
local models = game:GetService("ServerStorage"):FindFirstChild("Modelos")

-- Puesto del spawn. Si existe ServerStorage.Modelos[prop] (kit de props de Blender), se usa una copia
-- apoyada en la plaza y con el frente mirando al centro; si no, la pieza simple de siempre.
-- La etiqueta (tag) y el cartel van en la pieza que quede, así los prompts y menús siguen funcionando.
local function stand(name, tag, size, pos, color, material, text, prop)
	local template = prop and models and models:FindFirstChild(prop)
	local p
	if template and template:IsA("BasePart") then
		p = template:Clone()
		p.Name = name
		p.Anchored = true
		local at = Vector3.new(pos.X, PLAZA_TOP + p.Size.Y / 2, pos.Z)
		local center = Vector3.new(0, at.Y, 0)
		p.CFrame = if (center - at).Magnitude > 0.01 then CFrame.lookAt(at, center) else CFrame.new(at)
	else
		p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.Position = pos
		p.Color = color
		p.Material = material
	end
	if tag then
		CollectionService:AddTag(p, tag)
	end
	label(p, text, Color3.new(1, 1, 1))
	p.Parent = spawnFolder
	return p
end

local plaza = Instance.new("Part")
plaza.Name = "Plaza"
plaza.Anchored = true
plaza.Size = Vector3.new(80, 1, 80)
plaza.Position = Vector3.new(0, 0, 0)
plaza.Material = Enum.Material.Grass
plaza.Color = Color3.fromRGB(78, 138, 70) -- pasto, entre los verdes de Env_PineTree
plaza.Parent = spawnFolder

local sl = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
sl.Anchored = true
sl.Position = Vector3.new(0, 1, 0)
sl.Duration = 0
sl.Parent = spawnFolder

stand("EntradaMina", "MineEntrance", Vector3.new(12, 10, 2), Vector3.new(0, 5.5, -30), Color3.fromRGB(45, 35, 30), Enum.Material.Slate, "Entrada a la mina", "Prop_MineEntrance")
stand("PuntoVenta", "SellPoint", Vector3.new(8, 4, 4), Vector3.new(-22, 2.5, -8), Color3.fromRGB(60, 160, 80), Enum.Material.WoodPlanks, "Vender", "Prop_SellStation")
stand("StandMejoras", "UpgradeStand", Vector3.new(8, 4, 4), Vector3.new(22, 2.5, -8), Color3.fromRGB(60, 110, 200), Enum.Material.WoodPlanks, "Mejoras", "Prop_UpgradeStand")
stand("StandSkins", nil, Vector3.new(8, 4, 4), Vector3.new(22, 2.5, 14), Color3.fromRGB(150, 70, 170), Enum.Material.WoodPlanks, "Skins — Próximamente", "Prop_SkinsStand")
stand("Leaderboards", nil, Vector3.new(10, 8, 1), Vector3.new(-22, 4.5, 14), Color3.fromRGB(70, 70, 70), Enum.Material.SmoothPlastic, "Leaderboards — Próximamente", "Prop_LeaderboardFrame")

spawnFolder.Parent = workspace

-- Altar del prestigio: clon de ServerStorage.Modelos.Altar si existe; si no, una pieza morada simple.
-- La base del altar descansa sobre la plaza (superficie superior en Y = 0.5).
local altarXZ = Vector3.new(0, 0, 18)
local altarPart
local template = models and models:FindFirstChild("Altar")
if template then
	local clone = template:Clone()
	clone.Name = "AltarPrestigio"
	if clone:IsA("Model") then
		local cf, size = clone:GetBoundingBox()
		clone:PivotTo(clone:GetPivot() + (altarXZ + Vector3.new(0, PLAZA_TOP + size.Y / 2, 0) - cf.Position))
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		altarPart = clone.PrimaryPart or clone:FindFirstChildWhichIsA("BasePart", true)
	elseif clone:IsA("BasePart") then
		clone.Anchored = true
		clone.Position = altarXZ + Vector3.new(0, PLAZA_TOP + clone.Size.Y / 2, 0)
		altarPart = clone
	end
	if altarPart then
		clone.Parent = spawnFolder
	else
		clone:Destroy()
	end
end
if not altarPart then
	altarPart = stand("AltarPrestigio", nil, Vector3.new(6, 5, 6), altarXZ + Vector3.new(0, PLAZA_TOP + 2.5, 0), Color3.fromRGB(130, 60, 200), Enum.Material.Neon, "Prestigio")
end
CollectionService:AddTag(altarPart, "PrestigeAltar")
local glow = Instance.new("PointLight")
glow.Name = "Brillo"
glow.Color = Color3.fromRGB(170, 90, 255)
glow.Range = 16
glow.Enabled = false
glow.Parent = altarPart
