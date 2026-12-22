-- Templo Esmeralda del parkour del Pozo 6 (ver "Diseño técnico - Templo Esmeralda del Pozo 6").
-- Pilares sobre agua encendida, dos columpios que se mueven, dos losas de jade que se desvanecen y un balcón al fondo.
-- El kit (ServerStorage.KitTemploEsmeralda) y el balcón (Modelos.SalaTemplo) viven en el place (tools/build-templo.luau).
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local ParkourCourses = require(Shared.ParkourCourses)
local ParkourGen = require(Shared.ParkourGen)
local PitService = require(ServerScriptService.Server.PitService)
local ParkourService = require(ServerScriptService.Server.ParkourService)
local ParkourRun = require(ServerScriptService.Server.ParkourRun)

local SLOT = 15
local PIT = 6
local P = Config.Parkour
local E = Config.ParkourTemplo

-- La tabla del diseño: x, y, z, lado, tipo, vaivén en X, periodo (tools/curso-templo.js).
local DESIGN: { { any } } = {
	{ -4.87, -15.5, 19.49, 6, "Static", 0, 0 },
	{ 3.39, -14.5, 29.2, 5.5, "Static", 0, 0 },
	{ 12.94, -13, 37.16, 5.5, "Static", 0, 0 },
	{ 9.4, -11.5, 47.28, 5, "Static", 0, 0 },
	{ -1.17, -13, 52.04, 5, "Static", 0, 0 },
	{ -6.48, -11.5, 62.66, 6.5, "Vanishing", 0, 0 },
	{ -17.38, -10, 68.65, 5, "Static", 0, 0 },
	{ -15.8, -11, 79.16, 4.75, "Moving", 2, 4.4 },
	{ -14.81, -9.5, 89.06, 4.75, "Moving", 2, 3.8 },
	{ -21.86, -8.5, 96.89, 5, "Static", 0, 0 },
	{ -24.01, -7.5, 107.65, 6, "Vanishing", 0, 0 },
	{ -13.68, -6, 114.88, 4.75, "Static", 0, 0 },
	{ -6.68, -7.5, 124.88, 4.5, "Static", 0, 0 },
	{ -11.51, -5.5, 134.55, 4.5, "Static", 0, 0 },
}
local LIFT = 0.05
local WALL = 2
local SWINGS = { Tem_P8 = true, Tem_P9 = true } -- los columpios van sueltos, pegados a su caja que se mueve
local KILL_Y = -39 -- relativo al origen del recorrido: justo bajo la superficie del agua (-38)

local function slotFolder(): Instance?
	local root = workspace:FindFirstChild("Pits")
	return root and root:FindFirstChild("Slot_" .. SLOT)
end

local function withPit(pit: number, fn: (Instance, Instance) -> ())
	PitService.clear(SLOT)
	local ok, err = pcall(function()
		PitService.build(SLOT, 1, pit, 1, 1, nil)
		local folder = slotFolder() :: Instance
		fn(folder:FindFirstChild("Parkour") :: Instance, folder)
	end)
	PitService.clear(SLOT)
	if not ok then
		error(err, 0)
	end
end

local function boxes(parkour: Instance): { [number]: BasePart }
	local out: { [number]: BasePart } = { [0] = parkour:FindFirstChild("Inicio") :: BasePart }
	local steps = parkour:FindFirstChild("Plataformas") :: Instance
	local n = #ParkourCourses[PIT].platforms
	for i = 1, n do
		out[i] = steps:FindFirstChild("P" .. i) :: BasePart
	end
	out[n + 1] = parkour:FindFirstChild("Meta") :: BasePart
	return out
end

local function stopName(i: number, n: number): string
	return if i == 0 then "Tem_Inicio" elseif i == n + 1 then "Tem_Meta" else "Tem_P" .. i
end

-- Arma el Pozo 6 sin el kit (lo saca un momento del place si está).
local function withoutKit(fn: (Instance) -> ())
	local kit = ServerStorage:FindFirstChild("KitTemploEsmeralda")
	if kit then
		kit.Parent = nil
	end
	local ok, err = pcall(withPit, PIT, fn)
	if kit then
		kit.Parent = ServerStorage
	end
	if not ok then
		error(err, 0)
	end
end

return {
	["solo el Pozo 6 usa el Templo Esmeralda"] = function(t)
		t.eq(Config.Pits[PIT].parkourTheme, "Templo")
		for i, def in Config.Pits do
			if i ~= PIT then
				t.truthy(def.parkourTheme ~= "Templo", "Pozo " .. i)
			end
		end
	end,
	["el recorrido es el de la tabla: 14 plataformas, losas en 6 y 11, columpios en 8 y 9, killDepth 23, pasa validate"] = function(t)
		local c = ParkourCourses[PIT]
		t.eq(c.handTuned, true)
		t.eq(c.roof, 48)
		t.eq(c.killDepth, 23)
		t.eq(#c.platforms, #DESIGN)
		for i, p in c.platforms do
			local d = DESIGN[i]
			t.near(p.x, d[1], 0.01, "x de " .. i)
			t.near(p.y, d[2], 0.01, "y de " .. i)
			t.near(p.z, d[3], 0.01, "z de " .. i)
			t.near(p.size, d[4], 0.01, "lado de " .. i)
			t.eq(p.kind, d[5], "tipo de " .. i)
			t.near(p.ax, d[6], 0.01, "vaivén de " .. i)
			t.eq(p.az, 0)
			t.near(p.period, d[7], 0.01, "periodo de " .. i)
			t.truthy(p.y > E.WaterY + 10, "la " .. i .. " queda muy cerca del agua")
		end
		t.near(c.finish.x, -23, 0.01)
		t.near(c.finish.y, -3.5, 0.01)
		t.near(c.finish.z, 153.71, 0.01)
		t.near(c.minTime, 4.2, 0.001)
		local ok, errs = ParkourGen.validate(c)
		t.truthy(ok, table.concat(errs, " | "))
		t.near(c.minTime, math.floor(math.max(0.9 * ParkourGen.pathLength(c) / P.WalkSpeed, 0.5) * 100 + 0.5) / 100, 0.001)
		t.near(-P.StartDrop - ParkourGen.killDepthOf(c), KILL_Y, 0.001)
		t.near(E.WaterY, -38, 0.5)
	end,
	["caer en el agua devuelve al inicio, con o sin intento"] = function(t)
		withPit(PIT, function()
			local origin = PitLayout.courseOrigin(SLOT)
			local water = origin + Vector3.new(DESIGN[6][1], KILL_Y - 0.5, DESIGN[6][3])
			local above = origin + Vector3.new(DESIGN[6][1], KILL_Y + 0.5, DESIGN[6][3])
			local run = ParkourService.runFor(SLOT) :: ParkourRun.Run
			ParkourRun.reset(run)
			run.phase = "Running"
			run.startT = 0
			t.eq(ParkourRun.sample(run, above, 1), nil, "sobre la línea todavía no cae")
			t.eq(ParkourRun.sample(run, water, 1.1), "Fell", "con intento")
			ParkourRun.reset(run)
			t.eq(ParkourRun.sample(run, water, 2), "Lost", "sin intento")
		end)
	end,
	["no hay piso que choque sobre la línea de caída"] = function(t)
		withPit(PIT, function(parkour)
			local origin = PitLayout.courseOrigin(SLOT)
			local own: { [Instance]: boolean } = {}
			for _, b in boxes(parkour) do
				own[b] = true
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { parkour }
			-- entre columnas: bajando desde arriba de cada salto, lo primero que choca queda bajo la línea de caída
			for i = 1, #DESIGN - 1 do
				local a, b = DESIGN[i], DESIGN[i + 1]
				local mid = origin + Vector3.new((a[1] + b[1]) / 2, 10, (a[3] + b[3]) / 2)
				local hit = workspace:Raycast(mid, Vector3.new(0, -200, 0), params)
				while hit and own[hit.Instance] do
					hit = workspace:Raycast(hit.Position - Vector3.new(0, 0.05, 0), Vector3.new(0, -200, 0), params)
				end
				t.truthy(hit, "no hay suelo bajo el salto " .. i)
				if hit then
					t.truthy(hit.Position.Y < origin.Y + KILL_Y - 3, "se puede parar sobre la línea de caída en el salto " .. i .. ": " .. hit.Instance.Name)
				end
			end
		end)
	end,
	["el agua se ve, no choca y queda en su altura"] = function(t)
		withPit(PIT, function(parkour)
			local origin = PitLayout.courseOrigin(SLOT)
			local folder = parkour:FindFirstChild("TemploEsmeralda") :: Instance
			t.truthy(folder, "no se vistió")
			local water = folder:FindFirstChild("Agua") :: BasePart
			t.truthy(water, "falta el agua")
			t.near(water.Position.Y + water.Size.Y / 2, origin.Y + E.WaterY, 0.05)
			t.eq(water.CanCollide, false)
			t.eq(water.CanTouch, false)
			t.eq(water.CanQuery, false)
			t.truthy(water.Transparency < 0.5, "el agua no se ve")
			t.truthy(water.Material ~= Enum.Material.Neon, "el agua usa Neon")
		end)
	end,
	["la barrera queda detrás del inicio, sin quitarle piso"] = function(t)
		if not ServerStorage:FindFirstChild("KitTemploEsmeralda") then
			return -- sin kit no hay barrera; la prueba del kit en el place avisa que falta
		end
		withPit(PIT, function(parkour)
			local wall = parkour:FindFirstChild("BarreraInicio", true) :: BasePart
			local start = parkour:FindFirstChild("Inicio") :: BasePart
			t.truthy(wall, "falta la barrera")
			local front = wall.Position.Z + wall.Size.Z / 2
			local edge = start.Position.Z - start.Size.Z / 2
			t.truthy(front <= edge - 0.5, "la barrera pisa el inicio")
			t.truthy(front >= edge - 1, "la barrera queda lejos del borde")
		end)
	end,
	["sin el kit: agua y cajas visibles"] = function(t)
		withoutKit(function(parkour)
			local folder = parkour:FindFirstChild("TemploEsmeralda") :: Instance
			t.truthy(folder, "no se vistió")
			t.eq(folder:FindFirstChild("Tem_Inicio"), nil)
			t.truthy(folder:FindFirstChild("Agua"))
			for i, box in boxes(parkour) do
				t.truthy(box.Transparency < 1, "la caja " .. i .. " no se ve")
			end
		end)
	end,
	["el place tiene KitTemploEsmeralda y calza con el recorrido del Pozo 6"] = function(t)
		t.truthy(ServerStorage:FindFirstChild("KitTemploEsmeralda"), "falta el kit en el place (tools/build-templo.luau)")
		t.truthy(ServerStorage.Modelos:FindFirstChild("SalaTemplo"), "falta la plantilla del balcón en el place")
		withPit(PIT, function(parkour)
			t.truthy((parkour:FindFirstChild("TemploEsmeralda") :: Instance):FindFirstChild("Tem_Inicio"), "el kit no calzó con el recorrido")
		end)
	end,
	["el kit calza: piezas en su lugar, cajas invisibles que siguen chocando"] = function(t)
		t.truthy(ServerStorage:FindFirstChild("KitTemploEsmeralda"), "falta el kit en el place")
		withPit(PIT, function(parkour)
			local folder = parkour:FindFirstChild("TemploEsmeralda") :: Instance
			local n = #ParkourCourses[PIT].platforms
			local list = boxes(parkour)
			for i = 0, n + 1 do
				local box = list[i]
				t.eq(box.Transparency, 1, "la caja " .. i .. " se ve")
				t.eq(box.CanCollide, true, "la caja " .. i .. " no choca")
				local piece = folder:FindFirstChild(stopName(i, n)) :: BasePart
				t.truthy(piece, "falta " .. stopName(i, n))
				-- la tapa queda apenas sobre la caja; las molduras asoman unos centímetros
				local top = piece.Position.Y + piece.Size.Y / 2
				local floor = box.Position.Y + box.Size.Y / 2 + LIFT
				t.truthy(top >= floor - 0.12 and top <= floor + 0.7, stopName(i, n) .. " arriba: " .. (top - floor))
				local half = box.Size.X / 2
				for _, axis in { "X", "Z" } do
					local lo = piece.Position[axis] - piece.Size[axis] / 2
					local hi = piece.Position[axis] + piece.Size[axis] / 2
					t.truthy(lo <= box.Position[axis] - half + 0.01 and hi >= box.Position[axis] + half - 0.01, stopName(i, n) .. " no cubre la caja en " .. axis)
				end
			end
		end)
	end,
	["nada del kit choca, se toca ni se detecta; solo la barrera del inicio choca"] = function(t)
		withPit(PIT, function(parkour)
			local folder = parkour:FindFirstChild("TemploEsmeralda") :: Instance
			local count = 0
			for _, d in folder:GetDescendants() do
				if d:IsA("BasePart") and d.Name ~= "Agua" then
					count += 1
					t.eq(d.CanTouch, false, d.Name)
					t.eq(d.Anchored, not SWINGS[d.Name], d.Name .. (if SWINGS[d.Name] then " no va suelta" else " no está anclada"))
					if d.Name == "BarreraInicio" then
						t.eq(d.CanCollide, true)
						t.eq(d.Transparency, 1)
					else
						t.eq(d.CanCollide, false, d.Name .. " choca")
						t.eq(d.CanQuery, false, d.Name)
					end
				end
			end
			t.truthy(count >= 30 and count <= 60, "piezas: " .. count)
		end)
	end,
	["el kit queda dentro del espacio del pozo"] = function(t)
		local kit = ServerStorage:FindFirstChild("KitTemploEsmeralda")
		t.truthy(kit, "falta el kit en el place")
		local roof = ParkourCourses[PIT].roof
		for _, piece in (kit :: Instance):GetChildren() do
			if piece:IsA("BasePart") then
				local spot = piece:GetAttribute("Lugar") :: Vector3
				t.truthy(math.abs(spot.X) + piece.Size.X / 2 <= 61.01, piece.Name .. " se sale del pozo en X")
				if piece.Name ~= "Tem_Chimenea" then -- la chimenea rodea el tubo del pozo, que sigue para arriba
					t.truthy(spot.Y + piece.Size.Y / 2 <= roof + WALL + 0.01, piece.Name .. " pasa la bóveda")
				end
			end
		end
	end,
	["pocas luces y partículas, sin neón; los efectos quedan dentro de la sala"] = function(t)
		withPit(PIT, function(parkour, slot)
			local lights, emitters, neon = 0, 0, 0
			for _, d in parkour:GetDescendants() do
				if d:IsA("PointLight") then
					lights += 1
					t.eq(d.Shadows, false, d.Name)
				elseif d:IsA("ParticleEmitter") then
					emitters += 1
				elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
					neon += 1
				end
			end
			t.truthy(lights >= 6 and lights <= 11, "luces en la caverna: " .. lights)
			t.truthy(emitters <= 4, "partículas en la caverna: " .. emitters)
			t.eq(neon, 0)
			local decor = slot:FindFirstChild("Decor") :: Instance
			local roomLights = 0
			for _, d in decor:GetDescendants() do
				if d:IsA("PointLight") then
					roomLights += 1
				end
			end
			t.truthy(roomLights >= 1 and roomLights <= 3, "luces en el balcón: " .. roomLights)
		end)
	end,
	["el balcón: arco sobre el portal, pedestal del cofre, baranda y escalera que chocan"] = function(t)
		t.truthy(ServerStorage.Modelos:FindFirstChild("SalaTemplo"), "falta la plantilla en el place")
		withPit(PIT, function(_, slot)
			local decor = slot:FindFirstChild("Decor") :: Instance
			local arch = decor:FindFirstChild("Balcon_Arco") :: BasePart
			local pedestal = decor:FindFirstChild("Balcon_Pedestal") :: BasePart
			t.truthy(arch and pedestal, "faltan piezas")
			local portal = PitLayout.portalSpot(SLOT, PIT)
			t.near(arch.Position.X, portal.X, 0.2)
			t.near(arch.Position.Z, portal.Z, 0.2)
			t.eq(arch.CanCollide, true)
			local chest = PitLayout.chestSpot(SLOT, PIT, true)
			t.near(pedestal.Position.Y + pedestal.Size.Y / 2, chest.Y, 0.15)
			for _, name in { "Balcon_Baranda", "Balcon_Escalera", "Balcon_Pedestal" } do
				local part = decor:FindFirstChild(name) :: BasePart
				t.truthy(part and part.CanCollide, name)
			end
			for _, name in { "Balcon_Adornos", "Balcon_Velo" } do
				local part = decor:FindFirstChild(name) :: BasePart
				t.truthy(part, "falta " .. name)
				t.eq(part.CanCollide, false, name .. " choca")
			end
		end)
	end,
	["se llega al portal y al cofre sin chocar con el balcón"] = function(t)
		withPit(PIT, function(_, slot)
			local decor = slot:FindFirstChild("Decor") :: Instance
			local solids = {}
			for _, d in decor:GetChildren() do
				if d:IsA("BasePart") and d.CanCollide then
					table.insert(solids, d)
				end
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = solids
			local center = PitLayout.finishCenter(SLOT, PIT)
			local portal = PitLayout.portalSpot(SLOT, PIT)
			for _, h in { 1, 3, 5 } do
				local from = center + Vector3.new(0, h, -11)
				t.eq(workspace:Raycast(from, portal + Vector3.new(0, h, 0) - from, params), nil, "algo tapa el portal a " .. h)
			end
			t.eq(workspace:Raycast(portal + Vector3.new(0, 9, 0), Vector3.new(0, -9.5, 0), params), nil, "el arco cae sobre el portal")
			local chest = PitLayout.chestSpot(SLOT, PIT, true)
			local from = center + Vector3.new(0, 2.5, -11)
			t.eq(workspace:Raycast(from, chest + Vector3.new(2.5, 1.7, 0) - from, params), nil, "algo tapa el cofre")
			local step = workspace:Raycast(center + Vector3.new(0, 4, -13.2), Vector3.new(0, -8, 0), params)
			t.truthy(step and step.Instance.Name == "Balcon_Escalera", "no hay escalón frente al balcón")
		end)
	end,
	["el remolino del portal se enciende solo cuando se abre el portal"] = function(t)
		withPit(PIT, function(_, slot)
			local water = (slot:FindFirstChild("Decor") :: Instance):FindFirstChild("Balcon_Velo") :: BasePart
			t.truthy(water, "falta el remolino")
			t.eq(water.Transparency, 1, "el remolino se ve antes de abrir el portal")
			t.truthy(PitService.openPortal(SLOT, 1, "Viajar"), "no se abrió el portal")
			t.eq(water.Transparency, 0, "el remolino no se encendió")
		end)
	end,
	["los columpios del kit siguen a su caja"] = function(t)
		t.truthy(ServerStorage:FindFirstChild("KitTemploEsmeralda"), "falta el kit en el place")
		withPit(PIT, function(parkour)
			local folder = parkour:FindFirstChild("TemploEsmeralda") :: Instance
			local steps = parkour:FindFirstChild("Plataformas") :: Instance
			-- las dos a la vez: la caja llega a su tope en un medio periodo y se queda ahí hasta que la mandan de vuelta
			local watch = {}
			for name in SWINGS do
				local piece = folder:FindFirstChild(name) :: BasePart
				local box = steps:FindFirstChild(name:sub(5)) :: BasePart
				t.truthy(piece and box, "falta " .. name)
				local d = piece.Position - box.Position
				table.insert(watch, { name = name, piece = piece, box = box, start = box.Position, rest = Vector3.new(d.X, 0, d.Z), worst = 0, moved = 0 })
			end
			for _ = 1, 25 do
				task.wait(0.1)
				for _, w in watch do
					local d = w.piece.Position - w.box.Position
					w.worst = math.max(w.worst, (Vector3.new(d.X, 0, d.Z) - w.rest).Magnitude)
					w.moved = math.max(w.moved, (w.box.Position - w.start).Magnitude)
				end
			end
			for _, w in watch do
				t.truthy(w.moved > 0.5, w.name .. ": la caja no se movió (" .. w.moved .. ")")
				t.truthy(w.worst < 0.1, w.name .. " se separa de su caja: " .. w.worst)
			end
		end)
	end,
	["las cuerdas van de la viga al columpio: seis tramos por columpio"] = function(t)
		withPit(PIT, function(parkour)
			local folder = parkour:FindFirstChild("TemploEsmeralda") :: Instance
			local arch = folder:FindFirstChild("Tem_Arco")
			for name in SWINGS do
				local piece = folder:FindFirstChild(name) :: BasePart
				local fixed, own = 0, 0
				for _, d in piece:GetChildren() do
					if d:IsA("Beam") then
						local a, b = d.Attachment0 :: Attachment, d.Attachment1 :: Attachment
						t.eq(b.Parent, piece, name .. ": la cuerda no llega al columpio")
						if a.Parent == arch then
							fixed += 1
							t.truthy(a.WorldPosition.Y > b.WorldPosition.Y, name .. ": la viga queda bajo el nudo")
						elseif a.Parent == piece then
							own += 1
						end
					end
				end
				t.eq(fixed, 2, name .. ": cuerdas a la viga")
				t.eq(own, 4, name .. ": cuerdas a las esquinas")
			end
		end)
	end,
	["la losa de jade se esconde al desvanecerse y vuelve, sin que se vea su caja"] = function(t)
		withPit(PIT, function(parkour)
			local folder = parkour:FindFirstChild("TemploEsmeralda") :: Instance
			local piece = folder:FindFirstChild("Tem_P6") :: BasePart
			local box = boxes(parkour)[6]
			t.eq(piece.Transparency, 0)
			ParkourService.touchVanishing(SLOT, 6)
			task.wait(P.VanishDelay + 0.3)
			t.eq(box.CanCollide, false, "la caja sigue chocando")
			t.eq(box.Transparency, 1, "se ve la caja al desvanecerse")
			t.eq(piece.Transparency, 1, "la losa no se escondió")
			task.wait(P.VanishSeconds + 0.3)
			t.eq(box.CanCollide, true, "la caja no volvió")
			t.eq(box.Transparency, 1, "se ve la caja al volver")
			t.eq(piece.Transparency, 0, "la losa no volvió")
		end)
	end,
}
