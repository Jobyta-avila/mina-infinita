-- Foso del parkour del Pozo 1 (ver "Diseño técnico - Foso del parkour del Pozo 1").
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local PitService = require(ServerScriptService.Server.PitService)

local SLOT = 15
local P = Config.Parkour

local function parkourOf(): Instance?
	local root = workspace:FindFirstChild("Pits")
	local folder = root and root:FindFirstChild("Slot_" .. SLOT)
	return folder and folder:FindFirstChild("Parkour")
end

-- Arma el Pozo `pit` en el espacio de prueba, corre fn(parkour) y borra el espacio.
local function withPit(pit: number, fn: (Instance) -> ())
	PitService.clear(SLOT)
	PitService.build(SLOT, 1, pit, 1, 1, nil)
	local ok, err = pcall(fn, parkourOf() :: Instance)
	PitService.clear(SLOT)
	if not ok then
		error(err, 0)
	end
end

local function floorTop(parkour: Instance): number
	local floor = parkour:FindFirstChild("SueloCaida", true) :: BasePart
	return floor.Position.Y + floor.Size.Y / 2
end

-- Tamaño de cada pieza del kit y dónde queda su pivote respecto del centro de su caja.
local FAKE = {
	Foso_Tablon = { Vector3.new(8, 1.6, 8), Vector3.new(0, -0.8, 0) },
	Foso_BloqueMusgo = { Vector3.new(8, 4, 8), Vector3.new(0, -2, 0) },
	Foso_BloqueCobre = { Vector3.new(8, 4, 8), Vector3.new(0, -2, 0) },
	Foso_BloqueHierro = { Vector3.new(8, 4, 8), Vector3.new(0, -2, 0) },
	Foso_LosaMusgo = { Vector3.new(24, 4, 24), Vector3.new(0, -2, 0) },
	Foso_Cadena = { Vector3.new(0.6, 4, 0.6), Vector3.new(0, 0, 0) },
	Foso_Raiz = { Vector3.new(3.6, 8.6, 1.2), Vector3.new(0, -4.3, -0.6) },
	Foso_Escombros = { Vector3.new(10, 4, 8), Vector3.new(0, 2, 0) },
	Foso_ParedTierra = { Vector3.new(24, 16, 1.2), Vector3.new(0, 0, -0.6) },
	Foso_ParedPiedra = { Vector3.new(24, 16, 2.4), Vector3.new(0, 0, -1.2) },
}

-- Corre fn con ServerStorage.KitFoso: el del place si ya está importado; si no, uno de bloques que se borra al final.
local function withKit(fn: () -> ())
	local ServerStorage = game:GetService("ServerStorage")
	local kit = ServerStorage:FindFirstChild("KitFoso")
	local fake = nil
	if not kit then
		fake = Instance.new("Folder")
		fake.Name = "KitFoso"
		for name, spec in FAKE do
			local model = Instance.new("Model")
			model.Name = name
			local part = Instance.new("Part")
			part.Name = name
			part.Anchored = true
			part.Size = spec[1]
			part.CFrame = CFrame.new(spec[2])
			part.Parent = model
			model.PrimaryPart = part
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

-- Corre fn sin KitFoso en el place y lo devuelve a su lugar.
local function withoutKit(fn: () -> ())
	local ServerStorage = game:GetService("ServerStorage")
	local kit = ServerStorage:FindFirstChild("KitFoso")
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

local function models(foso: Instance, name: string): { Model }
	local out = {}
	for _, m in foso:GetChildren() do
		if m:IsA("Model") and m.Name == name then
			table.insert(out, m)
		end
	end
	return out
end

local function tierName(i: number): string
	if i == 1 or i == 3 then
		return "Foso_Tablon"
	elseif i == 2 then
		return "Foso_BloqueMusgo"
	elseif i <= 6 then
		return "Foso_BloqueCobre"
	end
	return "Foso_BloqueHierro"
end

-- Distancia en planta de un punto al rectángulo de una caja.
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

return {
	["solo el Pozo 1 tiene el tema Foso"] = function(t)
		t.eq(Config.Pits[1].parkourTheme, "Foso")
		t.eq(Config.Pits[2].parkourTheme, nil)
	end,
	["el foso del Pozo 1 baja 60 más y el del Pozo 2 queda igual"] = function(t)
		local base = PitLayout.courseOrigin(SLOT).Y - P.StartDrop - P.KillDepth - 4
		withPit(1, function(parkour)
			t.near(floorTop(parkour), base - 60, 0.01, "Pozo 1")
		end)
		withPit(2, function(parkour)
			t.near(floorTop(parkour), base, 0.01, "Pozo 2")
		end)
	end,
	["cada plataforma lleva la pieza de su tramo y la caja queda igual pero invisible"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local course = require(Shared.ParkourCourses)[1]
				local origin = PitLayout.courseOrigin(SLOT)
				local foso = parkour:FindFirstChild("Foso") :: Instance
				t.truthy(foso, "no hay Foso")
				for i, p in course.platforms do
					local box = (parkour :: any).Plataformas["P" .. i] :: BasePart
					t.near((box.Position - (origin + Vector3.new(p.x, p.y - P.Thickness / 2, p.z))).Magnitude, 0, 0.01, "P" .. i .. " se movió")
					t.near((box.Size - Vector3.new(p.size, P.Thickness, p.size)).Magnitude, 0, 0.01, "P" .. i .. " cambió de tamaño")
					t.eq(box.Transparency, 1, "P" .. i .. " se ve")
					t.eq(box.CanCollide, true)
					local found = nil
					for _, m in foso:GetChildren() do
						if m:IsA("Model") and m:GetAttribute("Para") == i then
							found = m
						end
					end
					t.truthy(found, "P" .. i .. " sin pieza")
					t.eq((found :: Model).Name, tierName(i), "P" .. i)
					t.near((found :: Model):GetPivot().Y, box.Position.Y + box.Size.Y / 2 + 0.05, 0.01, "P" .. i .. " a otra altura")
				end
				local start = (parkour :: any).Inicio :: BasePart
				t.eq(start.Transparency, 1)
				t.eq(#models(foso, "Foso_LosaMusgo"), 1)
				t.eq(((parkour :: any).Meta :: BasePart).Transparency, 0, "la meta no cambia")
			end)
		end)
	end,
	["los tablones cuelgan de dos cadenas que llegan al techo"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local foso = parkour:FindFirstChild("Foso") :: Instance
				local ceiling = PitLayout.courseOrigin(SLOT).Y
				for _, i in { 1, 3 } do
					local spots, top = {}, -math.huge
					for _, m in models(foso, "Foso_Cadena") do
						if m:GetAttribute("Cadena") == i then
							local pos = m:GetPivot().Position
							spots[string.format("%.1f,%.1f", pos.X, pos.Z)] = true
							top = math.max(top, pos.Y + 2)
						end
					end
					local n = 0
					for _ in spots do
						n += 1
					end
					t.eq(n, 2, "P" .. i .. " no tiene dos cadenas")
					t.truthy(top >= ceiling - 0.5, "P" .. i .. ": la cadena no llega al techo")
				end
			end)
		end)
	end,
	["el foso lleva paredes, raíces, escombros y niebla, y nada choca"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local foso = parkour:FindFirstChild("Foso") :: Instance
				t.truthy(#models(foso, "Foso_ParedTierra") > 0, "sin pared de tierra")
				t.truthy(#models(foso, "Foso_ParedPiedra") > 0, "sin pared de piedra")
				t.truthy(#models(foso, "Foso_Raiz") > 0, "sin raíces")
				t.truthy(#models(foso, "Foso_Escombros") > 0, "sin escombros")
				t.truthy(foso:FindFirstChild("Niebla", true) ~= nil, "sin niebla")
				for _, d in foso:GetDescendants() do
					if d:IsA("BasePart") then
						t.eq(d.CanCollide, false, d.Name)
						t.eq(d.CanQuery, false, d.Name)
						t.eq(d.CanTouch, false, d.Name)
						t.eq(d.Anchored, true, d.Name)
					end
				end
				local tierra = models(foso, "Foso_ParedTierra")[1]:GetPivot().Y
				local piedra = models(foso, "Foso_ParedPiedra")[1]:GetPivot().Y
				t.truthy(tierra > piedra, "la tierra va arriba de la piedra")
				t.truthy(models(foso, "Foso_Escombros")[1]:GetPivot().Y < floorTop(parkour) + 0.5, "escombros en el aire")
			end)
		end)
	end,
	["ninguna raíz queda a menos de 6 studs de una plataforma"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local foso = parkour:FindFirstChild("Foso") :: Instance
				for _, root in models(foso, "Foso_Raiz") do
					for _, box in boxes(parkour) do
						t.truthy(flatGap(root:GetPivot().Position, box) >= 6, "raíz junto a " .. box.Name)
					end
				end
			end)
		end)
	end,
	["sin kit, solo cambia la hondura: las plataformas se ven como siempre"] = function(t)
		withoutKit(function()
			withPit(1, function(parkour)
				t.eq(((parkour :: any).Plataformas.P1 :: BasePart).Transparency, 0)
				t.eq(((parkour :: any).Inicio :: BasePart).Transparency, 0)
				local foso = parkour:FindFirstChild("Foso")
				for _, m in (if foso then foso:GetChildren() else {}) do
					t.truthy(not m:IsA("Model"), "pieza del kit sin kit: " .. m.Name)
				end
			end)
		end)
	end,
	["el Pozo 2 no lleva foso"] = function(t)
		withKit(function()
			withPit(2, function(parkour)
				t.eq(parkour:FindFirstChild("Foso"), nil)
			end)
		end)
	end,
	["rearmar el espacio con otro pozo no deja restos del foso"] = function(t)
		withKit(function()
			PitService.clear(SLOT)
			PitService.build(SLOT, 1, 1, 1, 1, nil)
			PitService.build(SLOT, 1, 2, 1, 1, nil)
			local parkour = parkourOf()
			local foso = parkour and parkour:FindFirstChild("Foso")
			PitService.clear(SLOT)
			t.eq(foso, nil)
		end)
	end,
	["el foso entero tiene menos de 250 piezas"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local n = 0
				for _, d in (parkour:FindFirstChild("Foso") :: Instance):GetDescendants() do
					if d:IsA("BasePart") then
						n += 1
					end
				end
				t.truthy(n < 250, "son " .. n)
			end)
		end)
	end,
	["las paredes y raíces del foso tienen el relieve hacia adentro de la caverna"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local foso = parkour:FindFirstChild("Foso") :: Instance
				for _, name in { "Foso_ParedTierra", "Foso_ParedPiedra", "Foso_Raiz" } do
					local m = models(foso, name)[1]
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
	["las raíces se reparten por las cuatro paredes"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local cavern = parkour:FindFirstChild("Caverna") :: Instance
				local sides = {}
				for _, root in models(parkour:FindFirstChild("Foso") :: Instance, "Foso_Raiz") do
					local pos = root:GetPivot().Position
					local best, bestGap = nil, math.huge
					for _, wall in cavern:GetChildren() do
						if wall:IsA("BasePart") and string.sub(wall.Name, 1, 5) == "Pared" then
							local local_ = wall.CFrame:PointToObjectSpace(pos)
							local gap = math.max(math.abs(local_.X) - wall.Size.X / 2, 0) + math.max(math.abs(local_.Z) - wall.Size.Z / 2, 0)
							if gap < bestGap then
								best, bestGap = wall.Name, gap
							end
						end
					end
					sides[best :: string] = true
				end
				local n = 0
				for _ in sides do
					n += 1
				end
				t.eq(n, 4, "raíces solo en " .. n .. " paredes")
			end)
		end)
	end,
}
