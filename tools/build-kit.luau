--!nocheck
-- (El KitFoso ya no se usa: desde 2026-12-15 el Pozo 1 lleva KitVia, de tools/build-via.js.)
-- Arma los kits de Blender (ServerStorage.KitFoso, KitGeoda y KitTaller) con lo que el importador 3D
-- dejó en Workspace (Foso_Kit, Geoda_Kit y Taller_Kit, de tools/blender-foso.py, blender-geoda.py y blender-taller.py).
-- Correr en Studio (modo edición) con la barra de comandos o execute_luau. Un kit que ya existe no se toca.
-- Ver "Diseño técnico - Foso del parkour del Pozo 1" y "Diseño técnico - Geoda del Pozo 2".
--
-- El importador deja cada pieza como una MeshPart con hijas (una por material), sin colores y con el origen de Blender
-- perdido. En Blender las piezas van en una grilla de 28 (5 por fila, en el orden de `order`); aquí la columna crece
-- hacia -X y la fila hacia -Z. `base` da dónde quedó el origen de la pieza 0 a partir de una pieza centrada.
-- Cada pieza queda como un Model con su pivote en el origen de Blender y su frente (-Y en Blender) hacia -Z. El importador
-- a veces deja todo girado media vuelta y a veces no: `probe` es un panel de pared (relieve delante de su base) que dice
-- hacia dónde quedó el frente.
-- Las mallas de cristal llevan el atributo "Cristal" (el juego las pinta y les da el brillo).

local CHS = game:GetService("ChangeHistoryService")
local SS = game:GetService("ServerStorage")

local SPACING = 28

local KITS = {
	{
		imported = "Foso_Kit",
		kit = "KitFoso",
		probe = "Foso_ParedPiedra",
		order = {
			"Foso_Tablon", "Foso_BloqueMusgo", "Foso_BloqueCobre", "Foso_BloqueHierro", "Foso_LosaMusgo",
			"Foso_Cadena", "Foso_Raiz", "Foso_Escombros", "Foso_ParedTierra", "Foso_ParedPiedra",
		},
		-- la cadena (columna 0, fila 1) está centrada en su origen
		base = function(imported)
			return imported:FindFirstChild("Foso_Cadena").Position + Vector3.new(0, 0, SPACING)
		end,
		-- material de Blender → color y material de Roblox (los mismos que en tools/blender-foso.py)
		materials = {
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
		},
		-- material del objeto principal de cada pieza (el primero que usa en Blender)
		main = {
			Foso_Tablon = "Wood", Foso_BloqueMusgo = "Stone", Foso_BloqueCobre = "Stone", Foso_BloqueHierro = "Stone",
			Foso_LosaMusgo = "Stone", Foso_Cadena = "Iron", Foso_Raiz = "Root", Foso_Escombros = "Stone",
			Foso_ParedTierra = "EarthDark", Foso_ParedPiedra = "StoneDark",
		},
		noShadow = { Moss = true },
		crystals = {},
	},
	{
		imported = "Geoda_Kit",
		kit = "KitGeoda",
		probe = "Geo_ParedPizarra",
		order = {
			"Geo_Marca", "Geo_RocaCuarzo", "Geo_RocaAmatista", "Geo_RocaEsmeralda", "Geo_LosaPizarra",
			"Geo_RacimoPared", "Geo_RacimoTecho", "Geo_RacimoSueloA", "Geo_RacimoSueloB", "Geo_CristalGigante",
			"Geo_ParedPizarra", "Geo_Arco",
		},
		-- la marca (pieza 0) es un cubo centrado en su origen; no queda en el kit
		base = function(imported)
			return imported:FindFirstChild("Geo_Marca").Position
		end,
		skip = { Geo_Marca = true },
		materials = {
			Slate = { Color3.fromRGB(62, 70, 88), Enum.Material.Slate },
			SlateDark = { Color3.fromRGB(42, 48, 62), Enum.Material.Slate },
			SlateLight = { Color3.fromRGB(88, 98, 118), Enum.Material.Slate },
			Quartz = { Color3.fromRGB(214, 234, 246), Enum.Material.SmoothPlastic },
			Amethyst = { Color3.fromRGB(156, 92, 220), Enum.Material.SmoothPlastic },
			Emerald = { Color3.fromRGB(40, 196, 120), Enum.Material.SmoothPlastic },
			CrystalA = { Color3.fromRGB(214, 234, 246), Enum.Material.SmoothPlastic },
			CrystalB = { Color3.fromRGB(156, 92, 220), Enum.Material.SmoothPlastic },
		},
		main = {
			Geo_Marca = "SlateDark", Geo_RocaCuarzo = "Slate", Geo_RocaAmatista = "Slate", Geo_RocaEsmeralda = "Slate",
			Geo_LosaPizarra = "Slate", Geo_RacimoPared = "CrystalA", Geo_RacimoTecho = "CrystalA",
			Geo_RacimoSueloA = "CrystalA", Geo_RacimoSueloB = "CrystalA", Geo_CristalGigante = "CrystalA",
			Geo_ParedPizarra = "SlateDark", Geo_Arco = "Slate",
		},
		noShadow = {},
		crystals = { Quartz = true, Amethyst = true, Emerald = true, CrystalA = true, CrystalB = true },
	},
	{
		imported = "Taller_Kit",
		kit = "KitTaller",
		probe = "Tal_Marca", -- su hija (Frente) va 2 studs delante
		order = { "Tal_Marca", "Tal_Mesa", "Tal_Cartel", "Tal_Plataforma" },
		base = function(imported)
			return imported:FindFirstChild("Tal_Marca").Position
		end,
		skip = { Tal_Marca = true },
		-- los mismos que en tools/blender-taller.py
		materials = {
			Marble = { Color3.fromRGB(226, 212, 186), Enum.Material.SmoothPlastic }, -- el blanco del museo
			Wood = { Color3.fromRGB(150, 100, 60), Enum.Material.Wood },
			WoodDark = { Color3.fromRGB(108, 70, 42), Enum.Material.Wood },
			Gold = { Color3.fromRGB(212, 165, 74), Enum.Material.Metal }, -- el dorado del museo
			Paper = { Color3.fromRGB(236, 222, 184), Enum.Material.SmoothPlastic },
			Ink = { Color3.fromRGB(58, 92, 156), Enum.Material.SmoothPlastic },
			Iron = { Color3.fromRGB(80, 84, 94), Enum.Material.Metal },
			Crystal = { Color3.fromRGB(150, 92, 220), Enum.Material.SmoothPlastic },
			Glow = { Color3.fromRGB(255, 206, 110), Enum.Material.Neon },
			Frente = { Color3.fromRGB(200, 60, 60), Enum.Material.SmoothPlastic },
		},
		main = { Tal_Marca = "Marble", Tal_Mesa = "Marble", Tal_Cartel = "Wood", Tal_Plataforma = "Marble" },
		noShadow = { Glow = true },
		crystals = {},
	},
}

local function buildKit(spec)
	if SS:FindFirstChild(spec.kit) then
		return spec.kit .. " ya existe"
	end
	local imported = workspace:FindFirstChild(spec.imported)
	if not imported then
		return "falta Workspace." .. spec.imported
	end
	local base = spec.base(imported)
	-- ¿el relieve del panel quedó hacia +Z? entonces el frente está girado media vuelta
	local probe = imported:FindFirstChild(spec.probe)
	local relief = probe:FindFirstChildWhichIsA("BasePart", true)
	local turned = relief.Position.Z > probe.Position.Z
	local turn = if turned then CFrame.Angles(0, math.pi, 0) else CFrame.new()
	local kit = Instance.new("Folder")
	kit.Name = spec.kit
	local report = {}
	for i, name in spec.order do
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
			local suffix = if p == main then spec.main[name] else string.sub(p.Name, #name + 2)
			local look = spec.materials[suffix]
			assert(look, "sin material: " .. p.Name)
			p.Color = look[1]
			p.Material = look[2]
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = not spec.noShadow[suffix]
			if spec.crystals[suffix] then
				p:SetAttribute("Cristal", true)
			end
			p.Parent = model
		end
		model.PrimaryPart = main
		-- Si la geometría quedó girada media vuelta, el pivote se gira igual: al llevarlo a CFrame.new() el frente queda
		-- en -Z (el LookVector del pivote).
		-- Con PrimaryPart, el pivote es su PivotOffset (asignar WorldPivot no lo cambia).
		main.PivotOffset = main.CFrame:ToObjectSpace(CFrame.new(origin) * turn)
		model:PivotTo(CFrame.new())
		if spec.skip and spec.skip[name] then
			model:Destroy()
		else
			model.Parent = kit
			table.insert(report, name .. "=" .. #parts)
		end
	end
	kit.Parent = SS
	imported:Destroy()
	return spec.kit .. (if turned then " (girado)" else "") .. ": " .. table.concat(report, " ")
end

local rec = CHS:TryBeginRecording("Armar kits del parkour")
local out = {}
for _, spec in KITS do
	table.insert(out, buildKit(spec))
end
if rec then
	CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit)
end
return table.concat(out, " | ")
