-- Calzada Volcánica del parkour del Pozo 4 (ver "Diseño técnico - Calzada Volcánica del Pozo 4").
-- Columnas de basalto sobre un lago de lava, dos balsas que se mueven y un balcón al fondo.
-- El kit (ServerStorage.KitCalzadaVolcanica) y el balcón (Modelos.SalaCalzada) viven en el place (tools/build-calzada.luau).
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
local PIT = 4
local P = Config.Parkour
local E = Config.ParkourCalzada

-- La tabla del diseño: x, y, z, lado, vaivén en X, periodo (tools/curso-calzada.js).
local DESIGN = {
	{ 7.02, -17, 20.07, 7 },
	{ -1.79, -16, 31.08, 7 },
	{ -13, -14.5, 36.12, 6.5 },
	{ -16.48, -16, 47.72, 6.5 },
	{ -5.5, -14.5, 53.76, 6 },
	{ -0.45, -20.5, 64.99, 6, 2.2, 4.4 },
	{ 5.63, -17, 75.12, 5.5 },
	{ 0.49, -15, 85.39, 5.5 },
	{ -9.67, -13, 90.47, 5 },
	{ -13.73, -11.5, 100.62, 5 },
	{ -12.63, -20.5, 111.58, 5.5, 2.2, 4 },
	{ -6.27, -17, 120.66, 5 },
	{ 3.31, -14.5, 126.41, 4.5 },
	{ 5.22, -12, 135.97, 4.5 },
}
local KILL_Y = -23 -- relativo al origen del recorrido: justo bajo la superficie de la lava (-22)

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

-- Arma el Pozo 4 sin el kit (lo saca un momento del place si está).
local function withoutKit(fn: (Instance) -> ())
	local kit = ServerStorage:FindFirstChild("KitCalzadaVolcanica")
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
	["solo el Pozo 4 usa la Calzada Volcánica"] = function(t)
		t.eq(Config.Pits[PIT].parkourTheme, "Calzada")
		for i, def in Config.Pits do
			if i ~= PIT then
				t.truthy(def.parkourTheme ~= "Calzada", "Pozo " .. i)
			end
		end
	end,
	["el recorrido es el de la tabla: 14 plataformas, balsas en 6 y 11, killDepth 7, pasa validate"] = function(t)
		local c = ParkourCourses[PIT]
		t.eq(c.handTuned, true)
		t.eq(c.roof, 48)
		t.eq(c.killDepth, 7)
		t.eq(#c.platforms, #DESIGN)
		for i, p in c.platforms do
			local d = DESIGN[i]
			t.near(p.x, d[1], 0.01, "x de " .. i)
			t.near(p.y, d[2], 0.01, "y de " .. i)
			t.near(p.z, d[3], 0.01, "z de " .. i)
			t.near(p.size, d[4], 0.01, "lado de " .. i)
			if d[5] then
				t.eq(p.kind, "Moving", "la " .. i .. " es balsa")
				t.near(p.ax, d[5], 0.01, "vaivén de " .. i)
				t.eq(p.az, 0)
				t.near(p.period, d[6], 0.01, "periodo de " .. i)
				t.truthy(p.y > E.LavaY, "la balsa " .. i .. " se hunde en la lava")
			else
				t.eq(p.kind, "Static", "la " .. i .. " es columna")
			end
		end
		t.near(c.finish.x, -4.24, 0.01)
		t.near(c.finish.y, -9.5, 0.01)
		t.near(c.finish.z, 154.88, 0.01)
		t.near(c.minTime, 4.04, 0.001)
		local ok, errs = ParkourGen.validate(c)
		t.truthy(ok, table.concat(errs, " | "))
		t.near(c.minTime, math.floor(math.max(0.9 * ParkourGen.pathLength(c) / P.WalkSpeed, 0.5) * 100 + 0.5) / 100, 0.001)
		t.near(-P.StartDrop - ParkourGen.killDepthOf(c), KILL_Y, 0.001)
		t.eq(E.LavaY, -22)
	end,
	["sin killDepth, los demás recorridos caen a 30 bajo el inicio"] = function(t)
		for _, pit in { 1, 2, 3, 5 } do
			local c = ParkourCourses[pit]
			t.eq(c.killDepth, nil, "Pozo " .. pit)
			t.eq(ParkourGen.killDepthOf(c), P.KillDepth, "Pozo " .. pit)
		end
		t.eq(P.KillDepth, 30)
	end,
	["caer en la lava devuelve al inicio, con o sin intento"] = function(t)
		withPit(PIT, function()
			local origin = PitLayout.courseOrigin(SLOT)
			local lava = origin + Vector3.new(DESIGN[6][1], KILL_Y - 0.5, DESIGN[6][3])
			local above = origin + Vector3.new(DESIGN[6][1], KILL_Y + 0.5, DESIGN[6][3])
			local run = ParkourService.runFor(SLOT) :: ParkourRun.Run
			ParkourRun.reset(run)
			run.phase = "Running"
			run.startT = 0
			t.eq(ParkourRun.sample(run, above, 1), nil, "sobre la línea todavía no cae")
			t.eq(ParkourRun.sample(run, lava, 1.1), "Fell", "con intento")
			ParkourRun.reset(run)
			t.eq(ParkourRun.sample(run, lava, 2), "Lost", "sin intento")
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
	["la lava se ve, no choca y queda en su altura"] = function(t)
		withPit(PIT, function(parkour)
			local origin = PitLayout.courseOrigin(SLOT)
			local folder = parkour:FindFirstChild("CalzadaVolcanica") :: Instance
			t.truthy(folder, "no se vistió")
			local lava = folder:FindFirstChild("Lava") :: BasePart
			t.truthy(lava, "falta la lava")
			t.near(lava.Position.Y + lava.Size.Y / 2, origin.Y + E.LavaY, 0.05)
			t.eq(lava.CanCollide, false)
			t.eq(lava.CanTouch, false)
			t.eq(lava.CanQuery, false)
			t.truthy(lava.Transparency < 0.5, "la lava no se ve")
			t.truthy(lava.Material ~= Enum.Material.Neon, "la lava usa Neon")
		end)
	end,
	["la barrera queda detrás del inicio, sin quitarle piso"] = function(t)
		if not ServerStorage:FindFirstChild("KitCalzadaVolcanica") then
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
	["sin el kit: lava y cajas visibles"] = function(t)
		withoutKit(function(parkour)
			local folder = parkour:FindFirstChild("CalzadaVolcanica") :: Instance
			t.truthy(folder, "no se vistió")
			t.eq(folder:FindFirstChild("Cal_Inicio"), nil)
			t.truthy(folder:FindFirstChild("Lava"))
			for i, box in boxes(parkour) do
				t.truthy(box.Transparency < 1, "la caja " .. i .. " no se ve")
			end
		end)
	end,
}
