-- Mina abandonada del parkour del Pozo 1 (ver "Diseño técnico - Vía rota del parkour del Pozo 1").
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local ParkourCourses = require(Shared.ParkourCourses)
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

-- Kit de bloques a la medida del recorrido del Pozo 1. `shift` corre la caja de la plataforma 4, como si el recorrido
-- hubiera cambiado después de hacer los modelos.
local function fakeKit(shift: number?): Instance
	local course = ParkourCourses[1]
	local kit = Instance.new("Folder")
	kit.Name = "KitVia"
	local function piece(name: string, spot: Vector3, size: Vector3, stop: { any }?)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part:SetAttribute("Lugar", spot)
		if stop then
			part:SetAttribute("Para", stop[1])
			part:SetAttribute("Caja", stop[2])
			part:SetAttribute("Lado", stop[3])
		end
		part.Parent = kit
	end
	local function stop(name: string, index: number, top: Vector3, side: number)
		piece(name, top + Vector3.new(0, 0.05 - 5, 0), Vector3.new(side, 10, side), { index, top, side })
	end
	stop("Via_Inicio", 0, Vector3.new(0, -P.StartDrop, 0), P.EndSize)
	for i, p in course.platforms do
		stop("Via_P" .. i, i, Vector3.new(p.x + (if i == 4 then shift or 0 else 0), p.y, p.z), p.size)
	end
	stop("Via_Meta", #course.platforms + 1, Vector3.new(course.finish.x, course.finish.y, course.finish.z), P.EndSize)
	piece("Via_Pared_01", Vector3.new(-50, -41, 40), Vector3.new(4, 84, 40))
	piece("Via_Faroles", Vector3.new(0, -6, 50), Vector3.new(4, 4, 4))
	kit:SetAttribute("Farol1", Vector3.new(0, -8, 34))
	kit:SetAttribute("Farol2", Vector3.new(0, -8, 70))
	return kit
end

-- Corre fn con `kit` como único ServerStorage.KitVia (nil = sin kit) y deja el del place como estaba.
local function swapKit(kit: Instance?, fn: () -> ())
	local own = ServerStorage:FindFirstChild("KitVia")
	if own then
		own.Parent = nil
	end
	if kit then
		kit.Parent = ServerStorage
	end
	local ok, err = pcall(fn)
	if kit then
		kit:Destroy()
	end
	if own then
		own.Parent = ServerStorage
	end
	if not ok then
		error(err, 0)
	end
end

-- Corre fn con el kit del place; si no está, con uno de bloques.
local function withKit(fn: () -> ())
	if ServerStorage:FindFirstChild("KitVia") then
		fn()
	else
		swapKit(fakeKit(), fn)
	end
end

-- Las cajas donde se pisa, con su índice: 0 = inicio, 1..n = plataformas, n + 1 = meta.
local function boxes(parkour: Instance): { [number]: BasePart }
	local out = { [0] = (parkour :: any).Inicio }
	local n = #ParkourCourses[1].platforms
	for i = 1, n do
		out[i] = (parkour :: any).Plataformas["P" .. i]
	end
	out[n + 1] = (parkour :: any).Meta
	return out
end

local function foso(parkour: Instance): Instance
	return parkour:FindFirstChild("Foso") :: Instance
end

local function plain(t: any, parkour: Instance)
	for i, box in boxes(parkour) do
		t.eq(box.Transparency, 0, "la caja " .. i .. " no se ve")
		t.eq(box.CanCollide, true)
	end
	for _, d in foso(parkour):GetChildren() do
		t.eq(d.Name, "Niebla", "pieza de más")
	end
end

return {
	["solo el Pozo 1 tiene el tema Foso"] = function(t)
		t.eq(Config.Pits[1].parkourTheme, "Foso")
		t.eq(Config.Pits[5].parkourTheme, nil) -- el Pozo 3 tiene la Bóveda Áurea y el 4 la Calzada Volcánica (2026-12-20)
	end,
	["el foso del Pozo 1 baja 60 más y el del Pozo 7 queda igual"] = function(t)
		local base = PitLayout.courseOrigin(SLOT).Y - P.StartDrop - P.KillDepth - 4
		withPit(1, function(parkour)
			t.near(floorTop(parkour), base - 60, 0.01, "Pozo 1")
		end)
		withPit(7, function(parkour)
			t.near(floorTop(parkour), base, 0.01, "Pozo 7")
		end)
	end,
	-- Las demás pruebas usan un kit de bloques si falta el del place; esta no: el 2026-12-19 el KitVia se perdió del place
	-- y el parkour volvió a las plataformas lisas sin que ninguna prueba fallara.
	["el place tiene el KitVia de la vía rota y calza con el recorrido del Pozo 1"] = function(t)
		local kit = ServerStorage:FindFirstChild("KitVia")
		t.truthy(kit ~= nil, "falta ServerStorage.KitVia: rearmarlo con tools/build-via.luau (ver la nota de la Vía rota)")
		t.truthy((kit :: Instance).Name == "KitVia" and (kit :: Instance):FindFirstChild("Via_Techo") ~= nil, "el KitVia del place no es el de la vía rota")
		withPit(1, function(parkour)
			for i, box in boxes(parkour) do
				t.eq(box.Transparency, 1, "el kit del place no calza: la caja " .. i .. " se ve")
			end
		end)
	end,
	["las cajas donde se pisa no cambian de lugar ni de tamaño, solo dejan de verse"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local course = ParkourCourses[1]
				local origin = PitLayout.courseOrigin(SLOT)
				local all = boxes(parkour)
				for i, p in course.platforms do
					t.near((all[i].Position - (origin + Vector3.new(p.x, p.y - P.Thickness / 2, p.z))).Magnitude, 0, 0.01, "P" .. i .. " se movió")
					t.near((all[i].Size - Vector3.new(p.size, P.Thickness, p.size)).Magnitude, 0, 0.01, "P" .. i .. " cambió de tamaño")
				end
				for i, box in all do
					t.eq(box.Transparency, 1, "la caja " .. i .. " se ve")
					t.eq(box.CanCollide, true, "la caja " .. i .. " no sostiene")
				end
			end)
		end)
	end,
	["cada caja lleva su pieza encima, centrada y sin taparla"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				for i, box in boxes(parkour) do
					local found: BasePart? = nil
					for _, piece in foso(parkour):GetChildren() do
						if piece:GetAttribute("Para") == i then
							t.eq(found, nil, "la caja " .. i .. " tiene dos piezas")
							found = piece
						end
					end
					t.truthy(found, "la caja " .. i .. " no tiene pieza")
					local piece = found :: BasePart
					t.truthy(math.abs(piece.Position.X - box.Position.X) < 1 and math.abs(piece.Position.Z - box.Position.Z) < 1, piece.Name .. " corrida")
					t.truthy(piece.Size.X >= box.Size.X and piece.Size.Z >= box.Size.Z, piece.Name .. " más chica que su caja")
					-- rieles y tablas asoman menos de medio stud; las cadenas de la tercera sí suben al techo
					local over = piece.Position.Y + piece.Size.Y / 2 - (box.Position.Y + box.Size.Y / 2)
					t.truthy(over > 0 and (i == 3 or over < 0.5), piece.Name .. " asoma " .. over)
				end
			end)
		end)
	end,
	["nada del foso choca, se toca ni tapa la cámara"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				for _, d in foso(parkour):GetDescendants() do
					if d:IsA("BasePart") then
						t.eq(d.CanCollide, false, d.Name)
						t.eq(d.CanQuery, false, d.Name)
						t.eq(d.CanTouch, false, d.Name)
						t.eq(d.Anchored, true, d.Name)
					end
				end
				t.truthy(foso(parkour):FindFirstChild("Niebla") ~= nil, "sin niebla")
			end)
		end)
	end,
	["el foso es liviano: menos de 60 piezas y no más de 8 luces"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local parts, lights = 0, 0
				for _, d in parkour:GetDescendants() do
					if d:IsA("PointLight") then
						lights += 1
					elseif d:IsA("BasePart") and d:IsDescendantOf(foso(parkour)) then
						parts += 1
					end
				end
				t.truthy(parts < 60, "son " .. parts .. " piezas")
				t.truthy(lights > 2 and lights <= 8, "son " .. lights .. " luces")
			end)
		end)
	end,
	["cada farol alumbra donde está el farol"] = function(t)
		withKit(function()
			withPit(1, function(parkour)
				local kit = ServerStorage:FindFirstChild("KitVia") :: Instance
				local holder = foso(parkour):FindFirstChild("Via_Faroles") :: BasePart
				local at = holder:FindFirstChild("Farol1") :: Attachment
				t.truthy(at:FindFirstChildOfClass("PointLight") ~= nil, "farol sin luz")
				t.near((at.WorldPosition - PitLayout.courseOrigin(SLOT) - kit:GetAttribute("Farol1")).Magnitude, 0, 0.05)
			end)
		end)
	end,
	["sin kit, las plataformas se ven como siempre"] = function(t)
		swapKit(nil, function()
			withPit(1, function(parkour)
				plain(t, parkour)
			end)
		end)
	end,
	["si el recorrido cambió y el kit ya no calza, no se pone nada encima"] = function(t)
		swapKit(fakeKit(1), function()
			withPit(1, function(parkour)
				plain(t, parkour)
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
			local left = parkour and parkour:FindFirstChild("Foso")
			PitService.clear(SLOT)
			t.eq(left, nil)
		end)
	end,
}
