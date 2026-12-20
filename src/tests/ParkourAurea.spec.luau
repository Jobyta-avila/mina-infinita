-- Bóveda Áurea del parkour del Pozo 3 (ver "Diseño técnico - Bóveda Áurea del Pozo 3").
-- El kit (ServerStorage.KitBovedaAurea) y el balcón (Modelos.SalaBoveda) viven en el place (tools/build-boveda.luau).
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
local P = Config.Parkour

-- La tabla del diseño: x, y, z, lado.
local DESIGN = {
	{ -7.28, -15, 20, 9 },
	{ -19.25, -13.5, 30.05, 8 },
	{ -28.72, -12, 41.34, 8 },
	{ -25.53, -10.5, 53.24, 7 },
	{ -14.23, -9.5, 61.16, 7 },
	{ -2.84, -8, 69.14, 6.5 },
	{ 7.69, -6.5, 77.98, 6 },
	{ 12.82, -5, 88.98, 6 },
	{ 6.52, -3.5, 99.9, 5.5 },
	{ -3.6, -2, 106.98, 5 },
	{ -12.84, 0, 114.73, 4.5 },
	{ -15.49, 2, 124.63, 4.5 },
}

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
	local n = #ParkourCourses[3].platforms
	for i = 1, n do
		out[i] = steps:FindFirstChild("P" .. i) :: BasePart
	end
	out[n + 1] = parkour:FindFirstChild("Meta") :: BasePart
	return out
end

-- Arma el Pozo 3 sin el kit (lo saca un momento del place si está).
local function withoutKit(fn: (Instance) -> ())
	local kit = ServerStorage:FindFirstChild("KitBovedaAurea")
	if kit then
		kit.Parent = nil
	end
	local ok, err = pcall(withPit, 3, fn)
	if kit then
		kit.Parent = ServerStorage
	end
	if not ok then
		error(err, 0)
	end
end

return {
	["solo el Pozo 3 usa la Bóveda Áurea"] = function(t)
		t.eq(Config.Pits[3].parkourTheme, "Aurea")
		for i, def in Config.Pits do
			if i ~= 3 then
				t.truthy(def.parkourTheme ~= "Aurea", "Pozo " .. i)
			end
		end
	end,
	["el recorrido sube en zigzag hasta el balcón, bajo la bóveda"] = function(t)
		local c = ParkourCourses[3]
		t.eq(c.handTuned, true)
		t.eq(c.roof, 48)
		t.eq(#c.platforms, #DESIGN)
		local y = -P.StartDrop
		for i, p in c.platforms do
			local d = DESIGN[i]
			t.near(p.x, d[1], 0.01, "x de " .. i)
			t.near(p.y, d[2], 0.01, "y de " .. i)
			t.near(p.z, d[3], 0.01, "z de " .. i)
			t.near(p.size, d[4], 0.01, "lado de " .. i)
			t.eq(p.kind, "Static")
			t.truthy(p.y > y, "la plataforma " .. i .. " no sube")
			y = p.y
		end
		t.near(c.finish.x, -4.65, 0.01)
		t.near(c.finish.y, 4, 0.01)
		t.near(c.finish.z, 142.68, 0.01)
		local ok, errs = ParkourGen.validate(c)
		t.truthy(ok, table.concat(errs, " | "))
		t.near(c.minTime, math.floor(math.max(0.9 * ParkourGen.pathLength(c) / P.WalkSpeed, 0.5) * 100 + 0.5) / 100, 0.001)
	end,
	["la barrera queda detrás del inicio, sin quitarle piso"] = function(t)
		if not ServerStorage:FindFirstChild("KitBovedaAurea") then
			return -- sin kit no hay barrera; la prueba del kit en el place avisa que falta
		end
		withPit(3, function(parkour)
			local wall = parkour:FindFirstChild("BarreraInicio", true) :: BasePart
			local start = parkour:FindFirstChild("Inicio") :: BasePart
			t.truthy(wall, "falta la barrera")
			local front = wall.Position.Z + wall.Size.Z / 2
			local edge = start.Position.Z - start.Size.Z / 2
			t.truthy(front <= edge - 0.5, "la barrera pisa el inicio")
			t.truthy(front >= edge - 1, "la barrera queda lejos del borde")
			t.truthy(wall.Size.X >= start.Size.X, "más angosta que el inicio")
		end)
	end,
	["el techo de la caverna sube a la bóveda y las paredes se alejan"] = function(t)
		withPit(3, function(parkour)
			local origin = PitLayout.courseOrigin(SLOT)
			local cavern = parkour:FindFirstChild("Caverna") :: Instance
			local roof = (cavern:FindFirstChild("TechoNorte") :: BasePart).Position.Y
			t.near(roof, origin.Y + ParkourCourses[3].roof + 1, 0.01)
			-- las paredes quedan a Margin (24) de la isla más a cada lado, no a las 16 de las demás cavernas
			local c = ParkourCourses[3]
			local minX, maxX = c.finish.x - P.EndSize / 2, c.finish.x + P.EndSize / 2
			for _, p in c.platforms do
				minX, maxX = math.min(minX, p.x - p.size / 2), math.max(maxX, p.x + p.size / 2)
			end
			local west = cavern:FindFirstChild("ParedOeste") :: BasePart
			local east = cavern:FindFirstChild("ParedEste") :: BasePart
			local inner = { west = west.Position.X + west.Size.X / 2 - origin.X, east = east.Position.X - east.Size.X / 2 - origin.X }
			t.truthy(minX - inner.west >= Config.ParkourAurea.Margin - west.Size.X - 0.01, "pared oeste cerca: " .. (minX - inner.west))
			t.truthy(inner.east - maxX >= Config.ParkourAurea.Margin - east.Size.X - 0.01, "pared este cerca: " .. (inner.east - maxX))
		end)
	end,
	["sin el kit: niebla y cajas visibles"] = function(t)
		withoutKit(function(parkour)
			local folder = parkour:FindFirstChild("BovedaAurea") :: Instance
			t.truthy(folder, "no se vistió")
			t.eq(folder:FindFirstChild("Aur_Inicio"), nil)
			t.truthy(folder:FindFirstChild("NieblaHonda"))
			for i, box in boxes(parkour) do
				t.truthy(box.Transparency < 1, "la caja " .. i .. " no se ve")
			end
		end)
	end,
	["caer al fondo de la bóveda devuelve al inicio, con o sin intento"] = function(t)
		withPit(3, function(parkour)
			local floor = (parkour:FindFirstChild("Caverna") :: Instance):FindFirstChild("SueloCaida") :: BasePart
			local bottom = floor.Position + Vector3.new(0, floor.Size.Y / 2 + 3, 0)
			local run = ParkourService.runFor(SLOT) :: ParkourRun.Run
			t.eq(ParkourRun.sample(run, bottom, 1), "Lost", "sin intento")
			ParkourRun.reset(run)
			run.phase = "Running"
			run.startT = 0
			t.eq(ParkourRun.sample(run, bottom, 2), "Fell", "con intento")
		end)
	end,
}
