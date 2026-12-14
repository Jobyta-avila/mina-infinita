--!strict
-- Geoda (tema "Geoda", el del Pozo 2): viste la caverna del parkour y la sala del fondo con el kit de Blender
-- (ServerStorage.KitGeoda, de tools/blender-geoda.py). Ver "Diseño técnico - Geoda del Pozo 2".
-- Solo agrega piezas que no chocan: las cajas donde se pisa siguen siendo las mismas, ahora invisibles.
-- Sin el kit en el place, solo pone la niebla y pinta la pizarra.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Kit = require(script.Parent.ParkourKit)

local P = Config.Parkour
local G = Config.ParkourGeoda

local ParkourGeoda = {}

local BLOCK = 8 -- huella de las rocas del kit
local SLAB = 24 -- huella de la losa del inicio
local PANEL_H = 16
local LIFT = 0.05 -- la pieza visible queda apenas sobre la caja: no parpadea con ella
local CLUSTER_GAP = 6 -- ningún racimo más cerca que esto (en planta) de donde se pisa
local WALL_STEP = 26 -- un racimo de pared cada tanto, a lo largo
local ROOF_STEP = 30
local SHAFT = 14 -- medio hueco del pozo en el techo, más un borde: ahí no cuelga nada
local GIANTS = 5
local LIGHT_RANGE = 14
local LIGHT_BRIGHTNESS = 0.9
local ARCH_SCALE = 0.8 -- el arco mide 18 y la sala 16 de alto

-- Roca del kit para la plataforma i de n: cuarzo, amatista y esmeralda por tercios.
function ParkourGeoda.tierOf(i: number, n: number): string
	local third = math.ceil(n / 3)
	if i <= third then
		return "Geo_RocaCuarzo"
	elseif i <= n - math.floor(n / 3) then
		return "Geo_RocaAmatista"
	end
	return "Geo_RocaEsmeralda"
end

local GEMS = { G.Quartz, G.Amethyst, G.Emerald }
local TIER_GEM = { Geo_RocaCuarzo = G.Quartz, Geo_RocaAmatista = G.Amethyst, Geo_RocaEsmeralda = G.Emerald }

-- Mineral del tramo más cercano a una posición a lo largo del recorrido (0 = inicio, 1 = meta).
local function gemAt(t: number): number
	return math.clamp(math.floor(t * 3) + 1, 1, 3)
end

-- Facetas visibles: liso y algo transparente (no neón).
local function crystalLook(model: Instance)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Cristal") then
			d.Material = Enum.Material.SmoothPlastic
			d.Transparency = G.CrystalTransparency
			d.Reflectance = 0.1
			d.CastShadow = false
		end
	end
end

-- Pinta un racimo: la malla A (la principal) y la B (la hija "_CrystalB").
function ParkourGeoda.paintCluster(model: Instance, a: Color3, b: Color3)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Cristal") then
			d.Color = if string.sub(d.Name, -9) == "_CrystalB" then b else a
		end
	end
end

local function place(kit: Instance, name: string, cf: CFrame, scale: number, parent: Instance): Model?
	local model = Kit.place(kit, name, cf, scale, parent)
	if model then
		crystalLook(model)
	end
	return model
end

-- Luz suave en el cristal más grande de la pieza.
local function glow(model: Model, color: Color3)
	local best: BasePart? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Cristal") and (not best or d.Size.Magnitude > best.Size.Magnitude) then
			best = d
		end
	end
	if best then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = LIGHT_RANGE
		light.Brightness = LIGHT_BRIGHTNESS
		light.Shadows = false
		light.Parent = best
	end
end

-- Otro mineral, distinto de `first`, elegido con `rng`.
local function otherGem(first: number, rng: Random): number
	local k = rng:NextInteger(1, 2)
	return if k >= first then k + 1 else k
end

-- Viste la caverna: `pieces` son las cajas (0 = inicio, 1..n = plataformas, n + 1 = meta).
function ParkourGeoda.dress(parkour: Instance, origin: Vector3, box: Kit.Box, pieces: { [number]: BasePart }, kit: Instance?)
	local folder = Instance.new("Folder")
	folder.Name = "Geoda"
	Kit.fog(origin, box, G.FogHeight, G.FogColor, folder)
	Kit.paintCavern(parkour, G.WallColor, G.WallColor, G.FloorColor)
	local n = #pieces - 1
	local finish = pieces[n + 1]
	finish.Color = G.RoomFloorColor
	finish.Material = Enum.Material.Slate
	if kit then
		local boxes = Kit.boxList(pieces)
		local rng = Random.new(math.floor(origin.X * 7 + origin.Z))
		local lights = 0
		local function light(model: Model?, color: Color3)
			if model and lights < G.MaxLights then
				lights += 1
				glow(model, color)
			end
		end
		-- inicio
		local start = pieces[0]
		local startTop = start.Position + Vector3.new(0, start.Size.Y / 2 + LIFT, 0)
		local slab = place(kit, "Geo_LosaPizarra", CFrame.new(startTop), start.Size.X / SLAB, folder)
		if slab then
			start.Transparency = 1
			light(slab, G.Quartz)
		end
		-- rocas flotantes
		for i = 1, n do
			local part = pieces[i]
			local name = ParkourGeoda.tierOf(i, n)
			local top = part.Position + Vector3.new(0, part.Size.Y / 2 + LIFT, 0)
			local cf = CFrame.new(top) * CFrame.Angles(0, (i % 4) * math.pi / 2 + rng:NextNumber(-0.3, 0.3), 0)
			local model = place(kit, name, cf, part.Size.X / BLOCK, folder)
			if model then
				model:SetAttribute("Para", i)
				part.Transparency = 1
				if i % 2 == 1 then
					light(model, TIER_GEM[name])
				end
			end
		end
		-- paredes de pizarra: una fila al 1,5 desde el techo y otra al doble debajo (paneles grandes: pocas piezas)
		local topY = origin.Y - P.StartDrop
		local ceiling = origin.Y
		Kit.panelRow(kit, "Geo_ParedPizarra", origin, box, ceiling - PANEL_H * 1.5 / 2, 1.5, folder)
		Kit.panelRow(kit, "Geo_ParedPizarra", origin, box, ceiling - PANEL_H * 1.5 - PANEL_H, 2, folder)
		local depth = box.maxZ - box.minZ
		local function along(z: number): number
			return (z - origin.Z - box.minZ) / depth
		end
		-- racimos en las paredes, a distintas alturas y giros; el color sigue al tramo más cercano
		for _, w in Kit.walls(origin, box) do
			local length = (w.b - w.a).Magnitude
			local k = WALL_STEP / 2 + rng:NextNumber(0, 4)
			while k < length - 3 do
				local spot = w.a:Lerp(w.b, k / length)
				if Kit.gapToBoxes(spot.X, spot.Z, boxes) >= CLUSTER_GAP then
					local pos = Vector3.new(spot.X, topY + rng:NextNumber(-22, 4), spot.Z) + w.inward * 0.3
					local cf = CFrame.lookAt(pos, pos + w.inward) * CFrame.Angles(0, 0, rng:NextNumber(0, 2 * math.pi))
					local m = place(kit, "Geo_RacimoPared", cf, rng:NextNumber(1.4, 2.4), folder)
					if m then
						local a = gemAt(along(spot.Z))
						ParkourGeoda.paintCluster(m, GEMS[a], GEMS[otherGem(a, rng)])
					end
				end
				k += WALL_STEP + rng:NextNumber(-3, 3)
			end
		end
		-- racimos colgando del techo, lejos del hueco del pozo y de donde se pisa
		local x = box.minX + ROOF_STEP / 2
		while x < box.maxX do
			local z = box.minZ + ROOF_STEP / 2
			while z < box.maxZ do
				local px, pz = x + rng:NextNumber(-5, 5), z + rng:NextNumber(-5, 5)
				local wx, wz = origin.X + px, origin.Z + pz
				local nearShaft = math.abs(px) < SHAFT and math.abs(pz) < SHAFT
				if not nearShaft and Kit.gapToBoxes(wx, wz, boxes) >= CLUSTER_GAP then
					local cf = CFrame.new(wx, origin.Y, wz) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
					local m = place(kit, "Geo_RacimoTecho", cf, rng:NextNumber(1, 1.5), folder)
					if m then
						local a = gemAt(along(wz))
						ParkourGeoda.paintCluster(m, GEMS[a], GEMS[otherGem(a, rng)])
					end
				end
				z += ROOF_STEP
			end
			x += ROOF_STEP
		end
		-- cristales gigantes que brillan en el fondo, a lo largo del recorrido
		for g = 1, GIANTS do
			local t = (g - 0.5) / GIANTS
			local pz = box.minZ + 8 + (depth - 16) * t
			local px = math.clamp(rng:NextNumber(-1, 1) * (box.maxX - box.minX) * 0.3 + (box.minX + box.maxX) / 2, box.minX + 8, box.maxX - 8)
			local cf = CFrame.new(origin + Vector3.new(px, box.floorTop, pz)) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
			local m = place(kit, "Geo_CristalGigante", cf, rng:NextNumber(1.6, 2.3), folder)
			if m then
				local a = gemAt(t)
				ParkourGeoda.paintCluster(m, GEMS[a], GEMS[otherGem(a, rng)])
				light(m, GEMS[a])
			end
		end
	end
	folder.Parent = parkour
end

-- Viste la sala del fondo (la carpeta Decor): cambia los racimos clonados de la plantilla por racimos del kit, cada
-- uno con otro giro, tamaño, altura y par de colores, y enmarca el portal con el arco.
function ParkourGeoda.dressRoom(decor: Instance, portalSpot: Vector3?, kit: Instance?, seed: number)
	if not kit then
		return
	end
	local rng = Random.new(seed)
	local combos = { { 3, 1 }, { 2, 1 }, { 3, 2 }, { 1, 2 }, { 2, 3 }, { 1, 3 } }
	local used: { [string]: boolean } = {}
	local k = 0
	for _, old in decor:GetChildren() do
		if old.Name ~= "Sala_CrystalCluster" then
			continue
		end
		local cf, size
		if old:IsA("Model") then
			cf, size = old:GetBoundingBox()
		elseif old:IsA("BasePart") then
			cf, size = old.CFrame, old.Size
		else
			continue
		end
		k += 1
		local floorY = cf.Position.Y - size.Y / 2
		local scale, yaw
		repeat -- ningún par giro-tamaño repetido
			scale = math.round(rng:NextNumber(0.9, 1.5) * 100) / 100
			yaw = math.round(rng:NextNumber(-math.pi, math.pi) * 100) / 100
		until not used[yaw .. "/" .. scale]
		used[yaw .. "/" .. scale] = true
		local sink = rng:NextNumber(0, 0.6)
		local name = if k % 2 == 1 then "Geo_RacimoSueloA" else "Geo_RacimoSueloB"
		local pos = Vector3.new(cf.Position.X, floorY - sink, cf.Position.Z)
		local m = place(kit, name, CFrame.new(pos) * CFrame.Angles(0, yaw, 0), scale, decor)
		if m then
			local combo = combos[(k - 1) % #combos + 1]
			ParkourGeoda.paintCluster(m, GEMS[combo[1]], GEMS[combo[2]])
		end
		old:Destroy()
	end
	if portalSpot then
		place(kit, "Geo_Arco", CFrame.new(portalSpot), ARCH_SCALE, decor)
	end
end

return ParkourGeoda
