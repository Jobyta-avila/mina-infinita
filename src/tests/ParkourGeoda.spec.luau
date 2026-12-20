-- Geoda del parkour y de la sala del fondo del Pozo 2 (ver "Diseño técnico - Geoda del Pozo 2").
-- Desde 2026-12-18 el Pozo 2 usa la Geoda Encantada; este tema queda de respaldo. Las pruebas lo prueban igual: mientras
-- corren, el Pozo 2 vuelve al tema "Geoda" con su recorrido de antes.
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local PitService = require(ServerScriptService.Server.PitService)
local ParkourCourses = require(Shared.ParkourCourses)

local SLOT = 15
local P = Config.Parkour
local G = Config.ParkourGeoda

local function slotFolder(): Instance?
	local root = workspace:FindFirstChild("Pits")
	return root and root:FindFirstChild("Slot_" .. SLOT)
end

-- El recorrido del Pozo 2 con el que se hizo la Geoda (generado, semilla 1002).
local OLD_COURSE = {
	pit = 2,
	seed = 1002,
	handTuned = false,
	minTime = 3.05,
	finish = { x = 3.81, y = -13, z = 143.07 },
	platforms = {},
}
for _, p in {
	{ 4.51, -15.87, 20 }, { 8.36, -15.41, 31.4 }, { 12.74, -14.92, 42.8 }, { 22.89, -14.23, 52.77 }, { 34.41, -14.64, 60.16 },
	{ 30.83, -15.25, 71.73 }, { 23.9, -15.27, 83.21 }, { 12.56, -14.52, 90.49 }, { 2.2, -13.94, 100.25 }, { -0.6, -13.71, 111.69 },
	{ 2.88, -13, 123.05 },
} do
	table.insert(OLD_COURSE.platforms, { x = p[1], y = p[2], z = p[3], size = 6.92, kind = "Static", ax = 0, az = 0, period = 0 })
end

-- Arma el Pozo `pit` en el espacio de prueba, corre fn(parkour, slot) y borra el espacio. El Pozo 2 se arma con la Geoda.
local function withPit(pit: number, fn: (Instance, Instance) -> ())
	local def = Config.Pits[2]
	local theme, template, course = def.parkourTheme, def.decorTemplate, ParkourCourses[2]
	def.parkourTheme, def.decorTemplate, ParkourCourses[2] = "Geoda", nil, OLD_COURSE :: any
	PitService.clear(SLOT)
	local ok, err = pcall(function()
		PitService.build(SLOT, 1, pit, 1, 1, nil)
		local folder = slotFolder() :: Instance
		fn(folder:FindFirstChild("Parkour") :: Instance, folder)
	end)
	PitService.clear(SLOT)
	def.parkourTheme, def.decorTemplate, ParkourCourses[2] = theme, template, course
	if not ok then
		error(err, 0)
	end
end

-- Tamaño de cada pieza, dónde queda su pivote respecto del centro de su caja y qué cristales lleva como hijas.
local FAKE = {
	Geo_RocaCuarzo = { Vector3.new(8, 6.5, 8), Vector3.new(0, -3.25, 0), { "Quartz" } },
	Geo_RocaAmatista = { Vector3.new(8, 6.5, 8), Vector3.new(0, -3.25, 0), { "Amethyst" } },
	Geo_RocaEsmeralda = { Vector3.new(8, 6.5, 8), Vector3.new(0, -3.25, 0), { "Emerald" } },
	Geo_LosaPizarra = { Vector3.new(24, 9, 24), Vector3.new(0, -4.5, 0), { "Quartz" } },
	Geo_RacimoPared = { Vector3.new(3, 3, 4.5), Vector3.new(0, 0, -2.2), { "CrystalB" }, true },
	Geo_RacimoTecho = { Vector3.new(4, 5.8, 4), Vector3.new(0, -2.9, 0), { "CrystalB" }, true },
	Geo_RacimoSueloA = { Vector3.new(3.5, 5.5, 3.5), Vector3.new(0, 2.75, 0), { "CrystalB" }, true },
	Geo_RacimoSueloB = { Vector3.new(4.3, 4.6, 2.2), Vector3.new(0, 2.3, 0), { "CrystalB" }, true },
	Geo_CristalGigante = { Vector3.new(7, 16, 5), Vector3.new(0, 8, 0), { "CrystalB" }, true },
	Geo_ParedPizarra = { Vector3.new(24, 16, 1), Vector3.new(0, 0, -0.5), {} },
	Geo_Arco = { Vector3.new(15.7, 14, 3), Vector3.new(0, 7, 0), { "Emerald", "Quartz" } },
}

-- Corre fn con ServerStorage.KitGeoda: el del place si ya está importado; si no, uno de bloques que se borra al final.
local function withKit(fn: () -> ())
	local kit = ServerStorage:FindFirstChild("KitGeoda")
	local fake = nil
	if not kit then
		fake = Instance.new("Folder")
		fake.Name = "KitGeoda"
		for name, spec in FAKE do
			local model = Instance.new("Model")
			model.Name = name
			local main = Instance.new("Part")
			main.Name = name
			main.Anchored = true
			main.Size = spec[1]
			main.CFrame = CFrame.new(spec[2])
			if spec[4] then
				main:SetAttribute("Cristal", true) -- en los racimos la principal es el cristal A
			end
			main.Parent = model
			for _, suffix in spec[3] do
				local child = Instance.new("Part")
				child.Name = name .. "_" .. suffix
				child.Anchored = true
				child.Size = Vector3.new(1, 1, 1)
				child.CFrame = CFrame.new(spec[2])
				child:SetAttribute("Cristal", true)
				child.Parent = model
			end
			model.PrimaryPart = main
			model.WorldPivot = CFrame.new()
			model.Parent = fake
		end
		fake.Parent = ServerStorage
	end
	local ok, err = pcall(fn)
	if fake then
		fake:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

local function withoutKit(fn: () -> ())
	local kit = ServerStorage:FindFirstChild("KitGeoda")
	if kit then
		kit.Parent = nil
	end
	local ok, err = pcall(fn)
	if kit then
		kit.Parent = ServerStorage
	end
	if not ok then
		error(err, 0)
	end
end

local function models(folder: Instance, name: string): { Model }
	local out = {}
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and string.sub(m.Name, 1, #name) == name then
			table.insert(out, m)
		end
	end
	return out
end

local function tierName(i: number): string
	if i <= 4 then
		return "Geo_RocaCuarzo"
	elseif i <= 8 then
		return "Geo_RocaAmatista"
	end
	return "Geo_RocaEsmeralda"
end

local function flatGap(point: Vector3, box: BasePart): number
	local dx = math.max(math.abs(point.X - box.Position.X) - box.Size.X / 2, 0)
	local dz = math.max(math.abs(point.Z - box.Position.Z) - box.Size.Z / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

local function boxes(parkour: Instance): { BasePart }
	local out = { parkour:FindFirstChild("Inicio") :: BasePart, parkour:FindFirstChild("Meta") :: BasePart }
	for _, p in (parkour:FindFirstChild("Plataformas") :: Instance):GetChildren() do
		if p:IsA("BasePart") then
			table.insert(out, p)
		end
	end
	return out
end

local function floorTop(parkour: Instance): number
	local floor = parkour:FindFirstChild("SueloCaida", true) :: BasePart
	return floor.Position.Y + floor.Size.Y / 2
end

local function colorKey(c: Color3): string
	return string.format("%d,%d,%d", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end

local GEMS = { [colorKey(G.Quartz)] = true, [colorKey(G.Amethyst)] = true, [colorKey(G.Emerald)] = true }

-- Colores (A, B) de un racimo.
local function pair(m: Model): (Color3, Color3)
	local a, b = nil, nil
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			if string.sub(d.Name, -9) == "_CrystalB" then
				b = d.Color
			elseif d:GetAttribute("Cristal") then
				a = d.Color
			end
		end
	end
	return a :: Color3, b :: Color3
end

return {
	["ningún pozo usa ya la Geoda: el Pozo 2 pasó a la Geoda Encantada"] = function(t)
		t.eq(Config.Pits[2].parkourTheme, "Encantada")
		for i, def in Config.Pits do
			t.truthy(def.parkourTheme ~= "Geoda", "Pozo " .. i)
		end
	end,
	["el abismo del Pozo 2 baja 60 más"] = function(t)
		local base = PitLayout.courseOrigin(SLOT).Y - P.StartDrop - P.KillDepth - 4
		withPit(2, function(parkour)
			t.near(floorTop(parkour), base - G.ExtraDepth, 0.01)
		end)
	end,
	["cada plataforma lleva la roca de su tramo y la caja queda igual pero invisible"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				local course = require(Shared.ParkourCourses)[2]
				local origin = PitLayout.courseOrigin(SLOT)
				local geoda = parkour:FindFirstChild("Geoda") :: Instance
				t.truthy(geoda, "no hay Geoda")
				for i, p in course.platforms do
					local box = (parkour :: any).Plataformas["P" .. i] :: BasePart
					t.near((box.Position - (origin + Vector3.new(p.x, p.y - P.Thickness / 2, p.z))).Magnitude, 0, 0.01, "P" .. i .. " se movió")
					t.near((box.Size - Vector3.new(p.size, P.Thickness, p.size)).Magnitude, 0, 0.01, "P" .. i .. " cambió de tamaño")
					t.eq(box.Transparency, 1, "P" .. i .. " se ve")
					t.eq(box.CanCollide, true)
					local found = nil
					for _, m in geoda:GetChildren() do
						if m:IsA("Model") and m:GetAttribute("Para") == i then
							found = m
						end
					end
					t.truthy(found, "P" .. i .. " sin roca")
					t.eq((found :: Model).Name, tierName(i), "P" .. i)
					t.near((found :: Model):GetPivot().Y, box.Position.Y + box.Size.Y / 2 + 0.05, 0.01, "P" .. i .. " a otra altura")
				end
				t.eq(((parkour :: any).Inicio :: BasePart).Transparency, 1)
				t.eq(#models(geoda, "Geo_LosaPizarra"), 1)
			end)
		end)
	end,
	["la meta (el piso de la sala) pasa a pizarra fría y sigue visible"] = function(t)
		withPit(2, function(parkour)
			local meta = (parkour :: any).Meta :: BasePart
			t.eq(meta.Transparency, 0)
			t.eq(meta.Material, Enum.Material.Slate)
			t.eq(colorKey(meta.Color), colorKey(G.RoomFloorColor))
		end)
	end,
	["nada de la geoda choca, se toca ni se detecta"] = function(t)
		withKit(function()
			withPit(2, function(parkour, slot)
				local n = 0
				for _, folder in { parkour:FindFirstChild("Geoda") :: Instance, slot:FindFirstChild("Decor") :: Instance } do
					for _, d in folder:GetDescendants() do
						if d:IsA("BasePart") and (string.sub(d.Name, 1, 4) == "Geo_" or d.Name == "Niebla") then
							n += 1
							t.eq(d.Anchored, true, d:GetFullName())
							t.eq(d.CanCollide, false, d:GetFullName())
							t.eq(d.CanTouch, false, d:GetFullName())
							t.eq(d.CanQuery, false, d:GetFullName())
						end
					end
				end
				t.truthy(n > 30, "casi no hay piezas: " .. n)
			end)
		end)
	end,
	["los racimos de pared y techo quedan lejos de donde se pisa"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				local geoda = parkour:FindFirstChild("Geoda") :: Instance
				local list = boxes(parkour)
				local wall, roof = models(geoda, "Geo_RacimoPared"), models(geoda, "Geo_RacimoTecho")
				t.truthy(#wall >= 8, "pocos racimos en las paredes: " .. #wall)
				t.truthy(#roof >= 4, "pocos racimos en el techo: " .. #roof)
				for _, group in { wall, roof } do
					for _, m in group do
						local pos = m:GetPivot().Position
						for _, b in list do
							t.truthy(flatGap(pos, b) >= 6, m.Name .. " pegado a " .. b.Name)
						end
					end
				end
			end)
		end)
	end,
	["los racimos llevan dos colores de la geoda y no son todos iguales"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				local geoda = parkour:FindFirstChild("Geoda") :: Instance
				local pairs_ = {}
				for _, m in models(geoda, "Geo_Racimo") do
					local a, b = pair(m)
					t.truthy(GEMS[colorKey(a)], m.Name .. ": A no es de la geoda")
					t.truthy(GEMS[colorKey(b)], m.Name .. ": B no es de la geoda")
					pairs_[colorKey(a) .. "/" .. colorKey(b)] = true
				end
				local n = 0
				for _ in pairs_ do
					n += 1
				end
				t.truthy(n >= 3, "solo " .. n .. " combinaciones")
			end)
		end)
	end,
	["los cristales son lisos y algo transparentes"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				local n = 0
				for _, d in (parkour:FindFirstChild("Geoda") :: Instance):GetDescendants() do
					if d:IsA("BasePart") and d:GetAttribute("Cristal") then
						n += 1
						t.eq(d.Material, Enum.Material.SmoothPlastic, d.Name)
						t.near(d.Transparency, G.CrystalTransparency, 0.001, d.Name)
					end
				end
				t.truthy(n > 10)
			end)
		end)
	end,
	["unas pocas luces suaves, todas en cristales"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				local n = 0
				for _, d in (parkour:FindFirstChild("Geoda") :: Instance):GetDescendants() do
					if d:IsA("PointLight") then
						n += 1
						t.truthy((d.Parent :: Instance):GetAttribute("Cristal"), "luz fuera de un cristal")
						t.truthy(d.Brightness <= 1.5, "luz muy fuerte")
					end
				end
				t.truthy(n >= 6 and n <= G.MaxLights, "luces: " .. n)
			end)
		end)
	end,
	["cristales gigantes en el fondo del abismo"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				local giants = models(parkour:FindFirstChild("Geoda") :: Instance, "Geo_CristalGigante")
				t.truthy(#giants >= 3, "gigantes: " .. #giants)
				local bottom = floorTop(parkour)
				for _, m in giants do
					t.near(m:GetPivot().Y, bottom, 0.01)
				end
			end)
		end)
	end,
	["la sala: racimos variados y el arco en el portal"] = function(t)
		withKit(function()
			withPit(2, function(_, slot)
				local decor = slot:FindFirstChild("Decor") :: Instance
				t.eq(decor:FindFirstChild("Sala_CrystalCluster"), nil, "quedan racimos clonados")
				local floors = models(decor, "Geo_RacimoSuelo")
				t.eq(#floors, 6)
				local looks, colors = {}, {}
				for _, m in floors do
					local _, yaw = m:GetPivot():ToEulerAnglesYXZ()
					looks[string.format("%.2f/%.2f", yaw, m:GetScale())] = true
					local a, b = pair(m)
					colors[colorKey(a) .. "/" .. colorKey(b)] = true
				end
				local nLooks, nColors = 0, 0
				for _ in looks do
					nLooks += 1
				end
				for _ in colors do
					nColors += 1
				end
				t.eq(nLooks, 6, "hay racimos con el mismo giro y tamaño")
				t.truthy(nColors >= 3, "colores: " .. nColors)
				local arches = models(decor, "Geo_Arco")
				t.eq(#arches, 1)
				local spot = PitLayout.portalSpot(SLOT, 2)
				local pivot = arches[1]:GetPivot().Position
				t.near((pivot - spot).Magnitude, 0, 0.01, "el arco no está en el portal")
				local cf, size = arches[1]:GetBoundingBox()
				local roomTop = spot.Y + Config.Pit.RoomLayers * Config.Pit.BlockSize
				t.truthy(cf.Position.Y + size.Y / 2 <= roomTop - 0.5, "el arco atraviesa el techo de la sala")
			end)
		end)
	end,
	["sin el kit: abismo y niebla, plataformas visibles"] = function(t)
		withoutKit(function()
			withPit(2, function(parkour)
				local geoda = parkour:FindFirstChild("Geoda") :: Instance
				t.truthy(geoda and geoda:FindFirstChild("Niebla"), "sin niebla")
				for _, p in (parkour :: any).Plataformas:GetChildren() do
					t.eq(p.Transparency, 0, p.Name)
				end
				t.eq(((parkour :: any).Inicio :: BasePart).Transparency, 0)
			end)
		end)
	end,
	["el Pozo 1 no lleva geoda y rearmar el espacio no deja restos"] = function(t)
		withKit(function()
			PitService.clear(SLOT)
			PitService.build(SLOT, 1, 2, 1, 1, nil)
			PitService.build(SLOT, 1, 1, 1, 1, nil)
			local folder = slotFolder() :: Instance
			local parkour = folder:FindFirstChild("Parkour") :: Instance
			local leftover = parkour:FindFirstChild("Geoda") or (folder:FindFirstChild("Decor") :: Instance):FindFirstChild("Geo_Arco")
			PitService.clear(SLOT)
			t.eq(leftover, nil)
		end)
	end,
	["la geoda no pasa de 300 piezas"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				local n = 0
				for _, d in (parkour:FindFirstChild("Geoda") :: Instance):GetDescendants() do
					if d:IsA("BasePart") then
						n += 1
					end
				end
				t.truthy(n < 300, "piezas: " .. n)
			end)
		end)
	end,
	["las paredes y los racimos de pared tienen el relieve hacia adentro de la caverna"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				local geoda = parkour:FindFirstChild("Geoda") :: Instance
				for _, name in { "Geo_ParedPizarra", "Geo_RacimoPared" } do
					local m = models(geoda, name)[1]
					local pivot = m:GetPivot()
					for _, p in m:GetDescendants() do
						if p:IsA("BasePart") then
							-- el frente de la pieza (-Z de su pivote) mira hacia adentro: nada queda detrás de la pared
							t.truthy(pivot:PointToObjectSpace(p.Position).Z <= 0.05, name .. ": " .. p.Name .. " queda dentro de la pared")
						end
					end
				end
			end)
		end)
	end,
}
