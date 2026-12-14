--!strict
-- Foso del parkour (tema "Foso", el del Pozo 1): viste la caverna con el kit de Blender (ServerStorage.KitFoso, de
-- tools/blender-foso.py). Ver "Diseño técnico - Foso del parkour del Pozo 1".
-- Solo agrega piezas que no chocan: las cajas donde se pisa siguen siendo las mismas, ahora invisibles.
-- Sin el kit en el place, solo pone la niebla.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Kit = require(script.Parent.ParkourKit)

local P = Config.Parkour
local F = Config.ParkourFoso

local ParkourFoso = {}

export type Box = Kit.Box

local BLOCK = 8 -- huella de las plataformas del kit
local SLAB = 24 -- huella de la losa del inicio
local CHAIN = 4 -- largo de un tramo de cadena
local CHAIN_CORNER = 3.6 -- argollas del tablón, en esquinas opuestas
local PANEL_H = 16 -- alto de los paneles de pared
local ROOT_GAP = 6 -- ninguna raíz más cerca que esto (en planta) de donde se pisa
local ROOT_STEP = 18
local MAX_ROOTS = 10
local RUBBLE_STEP = 48
local LIFT = 0.05 -- la pieza visible queda apenas sobre la caja: no parpadea con ella
local WALL_COLOR = Color3.fromRGB(86, 86, 94)
local FOG_COLOR = Color3.fromRGB(26, 24, 30)

-- Pieza del kit para la plataforma i de n: inicio (tablones y musgo alternados), medio (cobre) y final (hierro).
function ParkourFoso.tierOf(i: number, n: number): string
	local third = math.ceil(n / 3)
	if i <= third then
		return if i % 2 == 1 then "Foso_Tablon" else "Foso_BloqueMusgo"
	elseif i <= n - math.floor(n / 3) then
		return "Foso_BloqueCobre"
	end
	return "Foso_BloqueHierro"
end

local place = Kit.place
local gapToBoxes = Kit.gapToBoxes
local walls = Kit.walls

-- Viste la caverna: `pieces` son las cajas (0 = inicio, 1..n = plataformas, n + 1 = meta).
function ParkourFoso.dress(parkour: Instance, origin: Vector3, box: Box, pieces: { [number]: BasePart }, kit: Instance?)
	local folder = Instance.new("Folder")
	folder.Name = "Foso"
	Kit.fog(origin, box, F.FogHeight, FOG_COLOR, folder)
	if kit then
		local n = #pieces - 1
		local boxes = {}
		for i = 0, n + 1 do
			table.insert(boxes, pieces[i])
		end
		local ceiling = origin.Y
		-- inicio
		local start = pieces[0]
		local startTop = start.Position + Vector3.new(0, start.Size.Y / 2 + LIFT, 0)
		if place(kit, "Foso_LosaMusgo", CFrame.new(startTop), start.Size.X / SLAB, folder) then
			start.Transparency = 1
		end
		-- plataformas
		for i = 1, n do
			local part = pieces[i]
			local name = ParkourFoso.tierOf(i, n)
			local scale = part.Size.X / BLOCK
			local top = part.Position + Vector3.new(0, part.Size.Y / 2 + LIFT, 0)
			local turn = if name == "Foso_Tablon" then 0 else (i % 4) * math.pi / 2
			local model = place(kit, name, CFrame.new(top) * CFrame.Angles(0, turn, 0), scale, folder)
			if model then
				model:SetAttribute("Para", i)
				part.Transparency = 1
			end
			if model and name == "Foso_Tablon" then
				for _, corner in { Vector3.new(-CHAIN_CORNER, 0, CHAIN_CORNER), Vector3.new(CHAIN_CORNER, 0, -CHAIN_CORNER) } do
					local y = top.Y + 0.2 + CHAIN / 2
					while y - CHAIN / 2 < ceiling do
						local link = place(kit, "Foso_Cadena", CFrame.new(top.X + corner.X * scale, y, top.Z + corner.Z * scale), 1, folder)
						if link then
							link:SetAttribute("Cadena", i)
						end
						y += CHAIN
					end
				end
			end
		end
		-- paredes: tierra arriba, piedra abajo, y piedra al doble hasta la niebla
		local topY = origin.Y - P.StartDrop
		Kit.panelRow(kit, "Foso_ParedTierra", origin, box, topY - F.EarthBand / 2, 1, folder)
		Kit.panelRow(kit, "Foso_ParedPiedra", origin, box, topY - F.EarthBand - PANEL_H / 2, 1, folder)
		Kit.panelRow(kit, "Foso_ParedPiedra", origin, box, topY - F.EarthBand - PANEL_H - PANEL_H, 2, folder)
		Kit.paintCavern(parkour, WALL_COLOR)
		-- raíces colgando de la franja de tierra, lejos de donde se pisa
		-- cada pared se lleva su parte, repartida a lo largo
		local sides = walls(origin, box)
		local quota = math.ceil(MAX_ROOTS / #sides)
		for _, w in sides do
			local length = (w.b - w.a).Magnitude
			local spots = {}
			local k = ROOT_STEP / 2
			while k < length do
				local spot = w.a:Lerp(w.b, k / length)
				if gapToBoxes(spot.X, spot.Z, boxes) >= ROOT_GAP then
					table.insert(spots, spot)
				end
				k += ROOT_STEP
			end
			local take = math.min(quota, #spots)
			for j = 1, take do
				local spot = spots[math.floor((j - 0.5) * #spots / take) + 1]
				local pos = Vector3.new(spot.X, topY - 1, spot.Z)
				place(kit, "Foso_Raiz", CFrame.lookAt(pos, pos + w.inward), 1, folder)
			end
		end
		-- escombros en el fondo
		local rng = Random.new(math.floor(origin.X + origin.Z))
		local x = box.minX + RUBBLE_STEP / 2
		while x < box.maxX do
			local z = box.minZ + RUBBLE_STEP / 2
			while z < box.maxZ do
				local px = math.clamp(x + rng:NextNumber(-8, 8), box.minX + 6, box.maxX - 6)
				local pz = math.clamp(z + rng:NextNumber(-8, 8), box.minZ + 6, box.maxZ - 6)
				local cf = CFrame.new(origin + Vector3.new(px, box.floorTop, pz)) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
				place(kit, "Foso_Escombros", cf, rng:NextNumber(1, 1.6), folder)
				z += RUBBLE_STEP
			end
			x += RUBBLE_STEP
		end
	end
	folder.Parent = parkour
end

return ParkourFoso
