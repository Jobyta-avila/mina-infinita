--!nocheck
-- Arma ServerStorage.KitFoso con lo que el importador 3D dejó en Workspace.Foso_Kit (de tools/blender-foso.py).
-- Correr en Studio (modo edición) con la barra de comandos o execute_luau. Si ya existe KitFoso, no hace nada.
-- Ver "Diseño técnico - Foso del parkour del Pozo 1".
--
-- El importador deja cada pieza como una MeshPart con hijas (una por material), sin colores y con el origen de Blender
-- perdido. En Blender las piezas van en una grilla de 28 (5 por fila, en el orden de KIT); aquí la columna crece hacia
-- -X y la fila hacia -Z, y el origen de cada una queda donde está el centro de la cadena (columna 0, fila 1) más 28 en Z.
-- Cada pieza queda como un Model con su pivote en el origen de Blender y su frente (-Y en Blender) hacia -Z.

local CHS = game:GetService("ChangeHistoryService")
local SS = game:GetService("ServerStorage")
if SS:FindFirstChild("KitFoso") then
	return "ya existe KitFoso"
end
local imported = workspace:FindFirstChild("Foso_Kit")
if not imported then
	return "falta Workspace.Foso_Kit (importar assets/models/Foso_Kit.fbx)"
end

local SPACING = 28
local ORDER = {
	"Foso_Tablon", "Foso_BloqueMusgo", "Foso_BloqueCobre", "Foso_BloqueHierro", "Foso_LosaMusgo",
	"Foso_Cadena", "Foso_Raiz", "Foso_Escombros", "Foso_ParedTierra", "Foso_ParedPiedra",
}
-- Material de Blender → color y material de Roblox (los mismos que en tools/blender-foso.py).
local MATERIALS = {
	Stone = { Color3.fromRGB(122, 122, 128), Enum.Material.Slate },
	StoneDark = { Color3.fromRGB(86, 86, 94), Enum.Material.Slate },
	Moss = { Color3.fromRGB(92, 132, 62), Enum.Material.Grass },
	Wood = { Color3.fromRGB(150, 104, 62), Enum.Material.Wood },
	WoodDark = { Color3.fromRGB(98, 66, 40), Enum.Material.Wood },
	Iron = { Color3.fromRGB(64, 66, 76), Enum.Material.Metal },
	Copper = { Color3.fromRGB(214, 116, 52), Enum.Material.Metal },
	Gold = { Color3.fromRGB(232, 182, 64), Enum.Material.Metal },
	Shard = { Color3.fromRGB(156, 166, 182), Enum.Material.Metal },
	Earth = { Color3.fromRGB(112, 80, 54), Enum.Material.Ground },
	EarthDark = { Color3.fromRGB(80, 56, 38), Enum.Material.Ground },
	Root = { Color3.fromRGB(92, 64, 42), Enum.Material.Wood },
}
-- Material del objeto principal de cada pieza (el primero que usa en Blender).
local MAIN = {
	Foso_Tablon = "Wood", Foso_BloqueMusgo = "Stone", Foso_BloqueCobre = "Stone", Foso_BloqueHierro = "Stone",
	Foso_LosaMusgo = "Stone", Foso_Cadena = "Iron", Foso_Raiz = "Root", Foso_Escombros = "Stone",
	Foso_ParedTierra = "EarthDark", Foso_ParedPiedra = "StoneDark",
}

local chain = imported:FindFirstChild("Foso_Cadena")
local base = chain.Position + Vector3.new(0, 0, SPACING) -- origen de la pieza 0

local rec = CHS:TryBeginRecording("Armar KitFoso")
local kit = Instance.new("Folder")
kit.Name = "KitFoso"
local report = {}
for i, name in ORDER do
	local main = imported:FindFirstChild(name)
	assert(main, "falta " .. name)
	local col, row = (i - 1) % 5, (i - 1) // 5
	local origin = base + Vector3.new(-col * SPACING, 0, -row * SPACING)
	local model = Instance.new("Model")
	model.Name = name
	local parts = { main }
	for _, d in main:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	for _, p in parts do
		local suffix = if p == main then MAIN[name] else string.sub(p.Name, #name + 2)
		local look = MATERIALS[suffix]
		assert(look, "sin material: " .. p.Name)
		p.Color = look[1]
		p.Material = look[2]
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = suffix ~= "Moss"
		p.Parent = model
	end
	model.PrimaryPart = main
	-- El importador deja la geometría girada media vuelta (el frente de Blender, -Y, queda en +Z). El pivote se pone en
	-- el origen y girado igual, así al llevarlo a CFrame.new() el frente queda en -Z (el LookVector del pivote).
	-- Con PrimaryPart, el pivote es su PivotOffset (asignar WorldPivot no lo cambia).
	main.PivotOffset = main.CFrame:ToObjectSpace(CFrame.new(origin) * CFrame.Angles(0, math.pi, 0))
	model:PivotTo(CFrame.new())
	model.Parent = kit
	table.insert(report, name .. "=" .. #parts)
end
kit.Parent = SS
imported:Destroy()
if rec then
	CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit)
end
return table.concat(report, " ")
