-- Geoda Encantada del parkour del Pozo 2 (ver "Diseño técnico - Geoda Encantada del Pozo 2").
-- Necesita ServerStorage.KitGeodaEncantada y Modelos.SalaSantuario en el place (tools/build-encantada.luau).
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local PitLayout = require(Shared.PitLayout)
local ParkourCourses = require(Shared.ParkourCourses)
local PitService = require(ServerScriptService.Server.PitService)

local SLOT = 15
local P = Config.Parkour
local LIFT = 0.05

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
	local n = #ParkourCourses[2].platforms
	for i = 1, n do
		out[i] = steps:FindFirstChild("P" .. i) :: BasePart
	end
	out[n + 1] = parkour:FindFirstChild("Meta") :: BasePart
	return out
end

local function stopName(i: number, n: number): string
	return if i == 0 then "Enc_Inicio" elseif i == n + 1 then "Enc_Meta" else "Enc_P" .. i
end

return {
	["solo el Pozo 2 usa la Geoda Encantada, con su santuario"] = function(t)
		t.eq(Config.Pits[2].parkourTheme, "Encantada")
		t.eq(Config.Pits[2].decorTemplate, "SalaSantuario")
		for i, def in Config.Pits do
			if i ~= 2 then
				t.truthy(def.parkourTheme ~= "Encantada", "Pozo " .. i)
			end
		end
	end,
	["el recorrido sube en zigzag hasta el santuario, bajo la bóveda"] = function(t)
		local c = ParkourCourses[2]
		t.eq(c.handTuned, true)
		t.eq(c.roof, 48)
		t.eq(#c.platforms, 10)
		local y, side = -P.StartDrop, 0
		local turns = 0
		for i, p in c.platforms do
			t.truthy(p.y >= y, "la plataforma " .. i .. " baja")
			t.eq(p.kind, "Static")
			if i > 1 then
				local s = math.sign(p.x - c.platforms[i - 1].x)
				if s ~= 0 and s ~= side then
					turns += 1
					side = s
				end
			end
			y = p.y
		end
		t.truthy(turns >= 3, "no zigzaguea: " .. turns)
		t.truthy(c.finish.y - -P.StartDrop >= 15, "sube poco")
		t.truthy(c.finish.y + 16 + 18 < c.roof, "el santuario no entra bajo la bóveda")
	end,
	["el kit calza: piezas en su lugar, cajas invisibles que siguen chocando"] = function(t)
		t.truthy(ServerStorage:FindFirstChild("KitGeodaEncantada"), "falta el kit en el place")
		withPit(2, function(parkour)
			local folder = parkour:FindFirstChild("GeodaEncantada") :: Instance
			t.truthy(folder, "no se vistió")
			local n = #ParkourCourses[2].platforms
			local list = boxes(parkour)
			for i = 0, n + 1 do
				local box = list[i]
				t.eq(box.Transparency, 1, "la caja " .. i .. " se ve")
				t.eq(box.CanCollide, true, "la caja " .. i .. " no choca")
				local piece = folder:FindFirstChild(stopName(i, n)) :: BasePart
				t.truthy(piece, "falta " .. stopName(i, n))
				-- la cara de arriba de la pieza queda apenas sobre la caja y la cubre (los guijarros del borde, que no chocan,
				-- asoman hasta medio stud); que no se hunda ni flote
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
		withPit(2, function(parkour)
			local folder = parkour:FindFirstChild("GeodaEncantada") :: Instance
			local count = 0
			for _, d in folder:GetDescendants() do
				if d:IsA("BasePart") then
					count += 1
					t.eq(d.Anchored, true, d.Name)
					t.eq(d.CanTouch, false, d.Name)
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
	["la barrera queda detrás del inicio, sin quitarle piso"] = function(t)
		withPit(2, function(parkour)
			local wall = parkour:FindFirstChild("BarreraInicio", true) :: BasePart
			local start = parkour:FindFirstChild("Inicio") :: BasePart
			local front = wall.Position.Z + wall.Size.Z / 2
			local edge = start.Position.Z - start.Size.Z / 2
			t.truthy(front <= edge - 0.5, "la barrera pisa el inicio")
			t.truthy(front >= edge - 1, "la barrera queda lejos del borde")
			t.truthy(wall.Size.X >= start.Size.X, "más angosta que el inicio")
			t.truthy(wall.Position.Y - wall.Size.Y / 2 < start.Position.Y, "no baja hasta el inicio")
		end)
	end,
	["el techo de la caverna sube a la bóveda y las paredes se alejan"] = function(t)
		withPit(2, function(parkour)
			local origin = PitLayout.courseOrigin(SLOT)
			local cavern = parkour:FindFirstChild("Caverna") :: Instance
			local roof = (cavern:FindFirstChild("TechoNorte") :: BasePart).Position.Y
			t.near(roof, origin.Y + ParkourCourses[2].roof + 1, 0.01)
			local west = cavern:FindFirstChild("ParedOeste") :: BasePart
			local east = cavern:FindFirstChild("ParedEste") :: BasePart
			t.truthy(east.Position.X - west.Position.X >= 95, "la cámara es angosta")
		end)
	end,
	["pocas luces y partículas, sin neón; los efectos quedan dentro de la sala"] = function(t)
		withPit(2, function(parkour, slot)
			local lights, emitters, neon = 0, 0, 0
			for _, d in parkour:GetDescendants() do
				if d:IsA("PointLight") then
					lights += 1
				elseif d:IsA("ParticleEmitter") then
					emitters += 1
				elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
					neon += 1
				end
			end
			t.truthy(lights <= 8, "luces en la caverna: " .. lights)
			t.truthy(emitters <= 4, "partículas en la caverna: " .. emitters)
			t.eq(neon, 0)
			local decor = slot:FindFirstChild("Decor") :: Instance
			local roomLights = 0
			for _, d in decor:GetDescendants() do
				if d:IsA("PointLight") then
					roomLights += 1
				end
			end
			t.truthy(roomLights <= 3, "luces en el santuario: " .. roomLights)
		end)
	end,
	["el santuario: arco sobre el portal, altar del cofre y columnas que chocan"] = function(t)
		t.truthy(ServerStorage.Modelos:FindFirstChild("SalaSantuario"), "falta la plantilla en el place")
		withPit(2, function(_, slot)
			local decor = slot:FindFirstChild("Decor") :: Instance
			local arch = decor:FindFirstChild("Santuario_Arco") :: BasePart
			local altar = decor:FindFirstChild("Santuario_Altar") :: BasePart
			t.truthy(arch and altar, "faltan piezas")
			local portal = PitLayout.portalSpot(SLOT, 2)
			t.near(arch.Position.X, portal.X, 0.2)
			t.near(arch.Position.Z, portal.Z, 0.2)
			t.eq(arch.CanCollide, true)
			local chest = PitLayout.chestSpot(SLOT, 2, true)
			t.near(altar.Position.Y + altar.Size.Y / 2, chest.Y, 0.15)
			for k = 1, 4 do
				local column = decor:FindFirstChild("Santuario_Columna_" .. k) :: BasePart
				t.truthy(column and column.CanCollide, "columna " .. k)
			end
		end)
	end,
	["se llega al portal y al cofre sin chocar con el santuario"] = function(t)
		withPit(2, function(_, slot)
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
			local center = PitLayout.finishCenter(SLOT, 2)
			local portal = PitLayout.portalSpot(SLOT, 2)
			for _, h in { 1, 3, 5 } do
				local from = center + Vector3.new(0, h, -11)
				t.eq(workspace:Raycast(from, portal + Vector3.new(0, h, 0) - from, params), nil, "algo tapa el portal a " .. h)
			end
			local down = workspace:Raycast(portal + Vector3.new(0, 9, 0), Vector3.new(0, -9.5, 0), params)
			t.eq(down, nil, "el arco cae sobre el portal")
			local chest = PitLayout.chestSpot(SLOT, 2, true)
			local from = center + Vector3.new(0, 2.5, -11)
			local hit = workspace:Raycast(from, chest + Vector3.new(2.5, 1.7, 0) - from, params)
			t.eq(hit, nil, "algo tapa el cofre")
		end)
	end,
	["el Pozo 1 sigue con su techo al ras y sin la geoda encantada"] = function(t)
		withPit(1, function(parkour)
			t.eq(parkour:FindFirstChild("GeodaEncantada"), nil)
			local origin = PitLayout.courseOrigin(SLOT)
			local roof = (parkour.Caverna:FindFirstChild("TechoNorte") :: BasePart).Position.Y
			t.near(roof, origin.Y + 1, 0.01)
		end)
	end,
	["sin el kit: niebla y cajas visibles"] = function(t)
		local kit = ServerStorage:FindFirstChild("KitGeodaEncantada")
		if kit then
			kit.Parent = nil
		end
		local ok, err = pcall(withPit, 2, function(parkour)
			local folder = parkour:FindFirstChild("GeodaEncantada") :: Instance
			t.eq(folder:FindFirstChild("Enc_Inicio"), nil)
			t.truthy(folder:FindFirstChild("NieblaHonda"))
			for i, box in boxes(parkour) do
				t.eq(box.Transparency, 0, "la caja " .. i .. " no se ve")
			end
		end)
		if kit then
			kit.Parent = ServerStorage
		end
		if not ok then
			error(err, 0)
		end
	end,
}
