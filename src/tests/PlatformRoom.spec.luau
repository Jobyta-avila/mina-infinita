--!strict
-- Recinto de la plataforma: nadie salta hacia afuera y desde arriba no se ve nada de lo de alrededor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local PitLayout = require(ReplicatedStorage.Shared.PitLayout)
local PitService = require(ServerScriptService.Server.PitService)

local SLOT = 15
-- Los pozos 1 a 6 cambian la cueva por su escena de entrada (ver "Diseño técnico - Entradas de los pozos 1 a 5");
-- el 7 aún usa el recinto estándar.
local STANDARD_PIT = 7

local function withSlot(fn: (Instance) -> (), pit: number?)
	local function reset()
		PitService.clear(SLOT)
		local pits = workspace:FindFirstChild("Pits")
		local existing = pits and pits:FindFirstChild("Slot_" .. SLOT)
		if existing then
			existing:Destroy()
		end
	end
	reset()
	PitService.build(SLOT, 1, pit or 1, 1, 1)
	local ok, err = pcall(fn, (workspace :: any).Pits["Slot_" .. SLOT].Structure)
	reset()
	if not ok then
		error(err, 0)
	end
end

-- Lanza rayos en todas las direcciones hasta `maxPitch` grados hacia arriba; cada uno debe chocar con algo visible
-- de la estructura o caer por la boca del pozo.
local function lookAround(t: any, structure: Instance, eye: Vector3, maxPitch: number, label: string?)
	local visible: { Instance } = {}
	for _, d in structure:GetDescendants() do
		-- el freno de la cámara es opaco para Roblox, pero no se dibuja
		if d:IsA("BasePart") and d.Transparency < 1 and d.Name ~= "FrenoCamara" then
			table.insert(visible, d)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = visible
	local origin = PitLayout.slotOrigin(SLOT)
	for yaw = 0, 350, 10 do
		for pitch = -80, maxPitch, 10 do
			local dir = (CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, 0)).LookVector
			local hit = workspace:Raycast(eye, dir * 400, params)
			-- por la boca se mira hacia dentro del pozo: ahí solo hay bloques
			local down = origin.Y - eye.Y
			local mouth = eye + dir * (if dir.Y < 0 then down / dir.Y else 0)
			local inMouth = dir.Y < 0 and math.max(math.abs(mouth.X - origin.X), math.abs(mouth.Z - origin.Z)) < 13
			t.truthy(hit ~= nil or inMouth, (if label then label .. ": " else "") .. "se ve afuera: giro " .. yaw .. ", inclinación " .. pitch)
		end
	end
end

return {
	["la barrera detiene un salto sobre la baranda en toda la vuelta"] = function(t)
		withSlot(function(structure)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { structure:FindFirstChild("Recinto") :: Instance }
			local deck = PitLayout.slotOrigin(SLOT) + Vector3.new(0, Config.Pit.PlatformHeight, 0)
			for angle = 0, 355, 5 do
				local dir = Vector3.new(math.cos(math.rad(angle)), 0, math.sin(math.rad(angle)))
				for _, height in { 1, 4.5, Config.Parkour.JumpHeight + 4, Config.Parkour.JumpHeight + 10 } do
					local hit = workspace:Raycast(deck + Vector3.new(0, height, 0), dir * 60, params)
					t.truthy(hit and hit.Instance.Name == "Barrera", "hueco a " .. angle .. "° y " .. height)
				end
			end
		end)
	end,
	["desde la plataforma del recinto estándar, toda mirada termina en roca"] = function(t)
		withSlot(function(structure)
			t.truthy((structure:FindFirstChild("Recinto") :: Instance):FindFirstChildOfClass("Model") == nil, "el pozo de prueba tiene escena de entrada")
			local origin = PitLayout.slotOrigin(SLOT)
			local far = Config.PlatformRoom.HalfWidth - 3
			for _, eye in { PitLayout.platformPosition(SLOT), origin + Vector3.new(far, 30, far), origin + Vector3.new(-far, 5, 0) } do
				lookAround(t, structure, eye, 80)
			end
		end, STANDARD_PIT)
	end,
	-- Las entradas tienen cielo abierto a propósito: lo que no debe verse es el spawn ni los pozos vecinos,
	-- así que se mira del horizonte hacia abajo, desde la plataforma y con la cámara alejada al máximo (22 studs).
	["en las entradas de los pozos 1 a 6, las montañas tapan el horizonte"] = function(t)
		for pit = 1, 6 do
			withSlot(function(structure)
				local scene = (structure:FindFirstChild("Recinto") :: Instance):FindFirstChildOfClass("Model")
				if not scene then
					return -- ese pozo aún no tiene plantilla en ServerStorage: usa el recinto estándar
				end
				-- las piezas de la escena no reciben rayos (CanQuery apagado); se encienden solo para medir
				for _, d in scene:GetDescendants() do
					if d:IsA("BasePart") then
						d.CanQuery = true
					end
				end
				local eye = PitLayout.platformPosition(SLOT)
				for _, offset in { Vector3.zero, Vector3.new(22, 8, 0), Vector3.new(-22, 8, 0), Vector3.new(0, 8, 22), Vector3.new(0, 8, -22) } do
					lookAround(t, structure, eye + offset, 0, scene.Name)
				end
			end, pit)
		end
	end,
	["la entrada del Pozo 1 esconde la plataforma común sin quitarle el choque, y otro pozo la recupera"] = function(t)
		withSlot(function(structure)
			local template = game:GetService("ServerStorage"):FindFirstChild("EntradaSierra01")
			if not template or template:GetAttribute("PlataformaPropia") ~= true then
				return -- el lugar aún tiene la entrada vieja, que usa la plataforma común
			end
			local function visible(): (number, number)
				local platform = structure:FindFirstChild("Plataforma") :: Instance
				local parts = platform:GetDescendants()
				table.insert(parts, platform)
				-- también los paneles por encima de la primera capa, que taparían la boca de piedra
				local floorY = PitLayout.slotOrigin(SLOT).Y
				local panels = structure:FindFirstChild("Paneles")
				for _, part in (if panels then panels:GetDescendants() else {}) do
					if part:IsA("BasePart") and part.Name ~= "Esquina" and part.Position.Y > floorY then
						table.insert(parts, part)
					end
				end
				local seen, solid = 0, 0
				for _, part in parts do
					if part:IsA("BasePart") then
						seen += if part.Transparency < 1 then 1 else 0
						solid += if part.CanCollide then 1 else 0
					end
				end
				return seen, solid
			end
			local seen, solid = visible()
			t.eq(seen, 0, "se ven la plataforma o los paneles comunes debajo de los nuevos")
			t.truthy(solid > 0, "la plataforma perdió el choque")
			PitService.build(SLOT, 1, STANDARD_PIT, 1, 1)
			seen = visible()
			t.truthy(seen > 0, "el pozo siguiente quedó sin plataforma")
		end)
	end,
	-- La cámara de Roblox solo se detiene ante piezas opacas con choque. Con los paneles escondidos llegaba hasta la
	-- pared lisa y quedaba detrás de las vigas del brocal: casi toda la pantalla café.
	["en las entradas propias, la cámara se detiene delante de las vigas del brocal"] = function(t)
		for pit = 1, 6 do
			withSlot(function(structure)
				local scene = (structure:FindFirstChild("Recinto") :: Instance):FindFirstChildOfClass("Model")
				if not scene then
					return
				end
				local stops: { Instance } = {}
				for _, d in structure:GetDescendants() do
					if d:IsA("BasePart") and d.CanCollide and d.Transparency < 0.25 then
						table.insert(stops, d)
					end
				end
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Include
				params.FilterDescendantsInstances = stops
				local face = 11.5 -- las vigas del brocal asoman hasta 11.52 del centro (medido en su malla)
				for _, height in { 1, 6, 11 } do
					for _, side in { -9, 0, 9 } do
						for _, out in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
							local from = PitLayout.slotOrigin(SLOT) + Vector3.new(out.Z * side, height, out.X * side)
							local hit = workspace:Raycast(from, out * 40, params)
							t.truthy(hit, scene.Name .. ": nada frena la cámara")
							t.near((hit :: RaycastResult).Distance, face, 0.05, scene.Name .. " a " .. height)
						end
					end
				end
			end, pit)
		end
	end,
	["el freno de la cámara no se ve ni estorba a la mira del pico"] = function(t)
		withSlot(function(structure)
			local found = 0
			for _, d in structure:GetDescendants() do
				if d.Name == "FrenoCamara" then
					found += 1
					local mesh = d:FindFirstChildOfClass("SpecialMesh")
					t.truthy(mesh and mesh.Scale == Vector3.zero, "se dibujaría")
					t.truthy(d:HasTag(Config.PlatformRoom.BarrierTag), "taparía la mira")
				end
			end
			t.eq(found, 4)
			PitService.build(SLOT, 1, STANDARD_PIT, 1, 1)
			t.eq(structure:FindFirstChild("FrenoCamara", true), nil, "el pozo siguiente ya tiene sus paneles")
		end, 1)
	end,
	["el recinto no tapa el sol ni se sale de su espacio"] = function(t)
		for _, pit in { 1, STANDARD_PIT } do
			withSlot(function(structure)
				for _, part in (structure:FindFirstChild("Recinto") :: Instance):GetDescendants() do
					if part:IsA("BasePart") then
						t.eq(part.CastShadow, false, part:GetFullName())
					end
				end
			end, pit)
		end
		t.truthy(Config.PlatformRoom.HalfWidth * 2 + 8 < Config.Pit.SlotSpacing, "choca con el vecino")
	end,
}
