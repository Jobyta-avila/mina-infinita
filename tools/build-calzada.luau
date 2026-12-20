--!nocheck
-- GENERADO por tools/build-calzada.js: no editar a mano.
-- Arma ServerStorage.KitCalzadaVolcanica (la caverna del parkour del Pozo 4) y ServerStorage.Modelos.SalaCalzada (el balcón
-- de la meta) con el modelo que trae insert_asset de Calzada_Kit.fbx (asset 103678075981201), puesto en ServerStorage con el
-- nombre KitCalzadaVolcanica_Importado. Ver "Diseño técnico - Calzada Volcánica del Pozo 4".
-- Las piezas Cal_* llevan "Lugar" (su centro desde el origen del recorrido); las Balcon_* van respecto del centro de la meta.
-- Balcon_Lava (la lava que llena el arco) queda invisible: PitService.openPortal la enciende.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA = "rbxassetid://90807476463726", "rbxassetid://105480914324001"
local RUGOSIDAD, METAL = "rbxassetid://106845146465527", "rbxassetid://123488149855422"
local TINTE = Color3.fromRGB(232, 230, 228) -- neutro: oscurece apenas, sin teñir (la roca es gris a propósito)
local KIT = { -- centro y medida
	Cal_Inicio = { Vector3.new(-0.16, -20.209, 0.024), Vector3.new(25.363, 8.582, 25.541) },
	Cal_InicioMuro = { Vector3.new(0, -12.25, -13.5526), Vector3.new(30, 25.5, 1.905) },
	Cal_Entrada = { Vector3.new(0, -9.1567, -9.3276), Vector3.new(26.8, 13.645, 4.68) },
	Cal_P1 = { Vector3.new(6.8942, -20.709, 20.1674), Vector3.new(8.322, 7.582, 8.36) },
	Cal_P2 = { Vector3.new(-1.8101, -20.209, 30.8752), Vector3.new(8.566, 8.582, 8.08) },
	Cal_P3 = { Vector3.new(-12.9486, -19.459, 36.0119), Vector3.new(7.503, 10.082, 7.529) },
	Cal_P4 = { Vector3.new(-16.3316, -20.209, 47.8926), Vector3.new(7.916, 8.582, 7.68) },
	Cal_P5 = { Vector3.new(-5.4084, -19.459, 53.9626), Vector3.new(7.579, 10.082, 7.35) },
	Cal_P6 = { Vector3.new(-0.3871, -21.5025, 65.033), Vector3.new(11.07, 2.195, 10.459) },
	Cal_P7 = { Vector3.new(5.6775, -20.709, 75.2217), Vector3.new(6.379, 7.582, 6.759) },
	Cal_P8 = { Vector3.new(0.4717, -19.709, 85.5314), Vector3.new(6.919, 9.582, 6.691) },
	Cal_P9 = { Vector3.new(-9.7033, -18.709, 90.6031), Vector3.new(6.454, 11.582, 6.282) },
	Cal_P10 = { Vector3.new(-13.6811, -17.959, 100.6143), Vector3.new(6.043, 13.082, 5.956) },
	Cal_P11 = { Vector3.new(-12.4442, -21.5025, 111.6842), Vector3.new(10.401, 2.195, 11.055) },
	Cal_P12 = { Vector3.new(-6.2595, -20.709, 120.8542), Vector3.new(5.855, 7.582, 6.265) },
	Cal_P13 = { Vector3.new(3.2744, -19.459, 126.3372), Vector3.new(6.176, 10.082, 5.902) },
	Cal_P14 = { Vector3.new(5.3809, -18.209, 136.0924), Vector3.new(5.75, 12.582, 5.841) },
	Cal_Meta = { Vector3.new(-4.324, -16.4675, 155.1919), Vector3.new(30.1, 14.065, 29.004) },
	Cal_Chimenea = { Vector3.new(0.2828, 26.3694, -0.2407), Vector3.new(62.596, 56.469, 59.23) },
	Cal_Repisas = { Vector3.new(-3.3333, -11.35, 86.2319), Vector3.new(72.881, 24.3, 156.596) },
	Cal_Marcos = { Vector3.new(-3.3328, 0.8089, 86.0796), Vector3.new(67.28, 19.657, 155.078) },
	Cal_Columnas = { Vector3.new(-3.4964, -7.7488, 76.2255), Vector3.new(75.787, 31.502, 221.611) },
	Cal_Cascadas = { Vector3.new(-4.2375, -3.8665, 177.648), Vector3.new(45.154, 37.023, 9.734) },
	Cal_Lago = { Vector3.new(-5.1368, -21.6762, 20.7894), Vector3.new(81.115, 0.508, 118.345) },
	Cal_LagoB = { Vector3.new(-5.2636, -21.675, 134.7482), Vector3.new(80.921, 0.51, 113.545) },
	Cal_Pared_01 = { Vector3.new(-9.0938, 0.5, -29.1309), Vector3.new(61.26, 71, 6.677) },
	Cal_Pared_02 = { Vector3.new(22.1327, 0.5, -8.6766), Vector3.new(20.037, 71, 47.123) },
	Cal_Pared_03 = { Vector3.new(26.8015, 0.5, 41.6589), Vector3.new(10.514, 71, 69.98) },
	Cal_Pared_04 = { Vector3.new(26.2013, 0.5, 99.8634), Vector3.new(12.102, 71, 64.637) },
	Cal_Pared_05 = { Vector3.new(26.1362, 0.5, 155.0277), Vector3.new(12.751, 71, 63.549) },
	Cal_Pared_06 = { Vector3.new(0.0425, 0.5, 181.0557), Vector3.new(64.75, 71, 12.382) },
	Cal_Pared_07 = { Vector3.new(-31.8683, 0.5, 163.0872), Vector3.new(16.833, 71, 46.897) },
	Cal_Pared_08 = { Vector3.new(-34.3028, 0.5, 112.6299), Vector3.new(10.191, 71, 66.467) },
	Cal_Pared_09 = { Vector3.new(-33.37, 0.5, 54.7091), Vector3.new(11.881, 71, 71.582) },
	Cal_Pared_10 = { Vector3.new(-36.8271, 0.5, -1.3011), Vector3.new(7.055, 71, 61.18) },
	Cal_Boveda_1 = { Vector3.new(-3.865, 35.4715, 1.2561), Vector3.new(83.73, 20.122, 78.512) },
	Cal_Boveda_2 = { Vector3.new(-3.865, 36.2868, 77.4115), Vector3.new(83.73, 18.492, 80.318) },
	Cal_Boveda_3 = { Vector3.new(-3.865, 35.3336, 153.5809), Vector3.new(83.73, 19.233, 78.598) },
}
local SALA = { -- centro respecto del centro de la meta, y medida
	Balcon_Baranda = { Vector3.new(0, 1.5914, 1.95), Vector3.new(24.04, 3.417, 20.14) },
	Balcon_Escalera = { Vector3.new(0, -1.825, -14.08), Vector3.new(9.34, 5.45, 4.28) },
	Balcon_Pedestal = { Vector3.new(-9.6, 0.405, 0), Vector3.new(4.9, 0.81, 5.3) },
	Balcon_Adornos = { Vector3.new(0, 2.3151, 2.776), Vector3.new(21.404, 4.786, 15.452) },
	Balcon_Arco = { Vector3.new(0.082, 9.9654, 6.95), Vector3.new(21.284, 19.931, 3.9) },
	Balcon_Lava = { Vector3.new(0, 8.67, 7), Vector3.new(11.7, 15.74, 0.12) },
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
	Cal_Inicio = { 0, Vector3.new(0, -16, 0), 24 },
	Cal_P1 = { 1, Vector3.new(7.02, -17, 20.07), 7 },
	Cal_P2 = { 2, Vector3.new(-1.79, -16, 31.08), 7 },
	Cal_P3 = { 3, Vector3.new(-13, -14.5, 36.12), 6.5 },
	Cal_P4 = { 4, Vector3.new(-16.48, -16, 47.72), 6.5 },
	Cal_P5 = { 5, Vector3.new(-5.5, -14.5, 53.76), 6 },
	Cal_P6 = { 6, Vector3.new(-0.45, -20.5, 64.99), 6 },
	Cal_P7 = { 7, Vector3.new(5.63, -17, 75.12), 5.5 },
	Cal_P8 = { 8, Vector3.new(0.49, -15, 85.39), 5.5 },
	Cal_P9 = { 9, Vector3.new(-9.67, -13, 90.47), 5 },
	Cal_P10 = { 10, Vector3.new(-13.73, -11.5, 100.62), 5 },
	Cal_P11 = { 11, Vector3.new(-12.63, -20.5, 111.58), 5.5 },
	Cal_P12 = { 12, Vector3.new(-6.27, -17, 120.66), 5 },
	Cal_P13 = { 13, Vector3.new(3.31, -14.5, 126.41), 4.5 },
	Cal_P14 = { 14, Vector3.new(5.22, -12, 135.97), 4.5 },
	Cal_Meta = { 15, Vector3.new(-4.24, -9.5, 154.88), 24 },
}
local LUCES = { -- posición desde el origen, color, alcance, brillo (cada farol con su brasero, juntos)
	{ Vector3.new(12, -4.925, -7.123), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-12, -4.925, -7.123), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-31.491, 0.389, 9.941), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-32.231, 3.826, 62.124), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-31.607, 6.272, 96.208), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-32.617, 7.964, 144.052), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(24.204, 1.993, 38.148), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(24.908, 4.529, 72.216), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(25.95, 6.959, 121.875), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(20.494, 8.68, 153.781), Color3.fromRGB(255, 196, 140), 16, 0.9 },
}
local LUCES_SALA = { -- posición desde el centro de la meta, color, alcance, brillo (el portal y los dos braseros)
	{ Vector3.new(9.4, 5.345, 9.2), Color3.fromRGB(255, 160, 90), 16, 1.2 },
	{ Vector3.new(-9.4, 5.345, 9.2), Color3.fromRGB(255, 160, 90), 16, 1.2 },
	{ Vector3.new(0, 7, 4.5), Color3.fromRGB(255, 150, 70), 18, 1.3 },
}
-- Piezas que chocan y con qué forma (el resto no choca)
local SOLIDAS = {
	Balcon_Arco = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Baranda = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Escalera = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Pedestal = Enum.CollisionFidelity.Box,
}
local imported = SS:FindFirstChild("KitCalzadaVolcanica_Importado")
assert(imported, "falta ServerStorage.KitCalzadaVolcanica_Importado")
assert(not SS:FindFirstChild("KitCalzadaVolcanica"), "ya hay un KitCalzadaVolcanica: guárdalo con otro nombre primero")
assert(not SS.Modelos:FindFirstChild("SalaCalzada"), "ya hay una SalaCalzada: guárdala con otro nombre primero")
imported:PivotTo(CFrame.new()) -- insert_asset lo gira hacia la cámara
local problems = {}
local function piece(name, spec)
	local source = imported:FindFirstChild(name, true)
	if not source or (source.Size - spec[2]).Magnitude > 0.05 or select(2, source.CFrame:ToAxisAngle()) > 0.001 then
		table.insert(problems, name .. (if source then " con otra medida o girada" else " falta"))
		return nil
	end
	local part = source:Clone()
	part:ClearAllChildren()
	part.Name = name
	part.CFrame = CFrame.new(spec[1])
	part.PivotOffset = CFrame.identity
	local solid = SOLIDAS[name] ~= nil
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, solid, solid, false
	part.Material, part.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
	part.CastShadow = false
	part:SetAttribute("Unbreakable", true)
	local skin = Instance.new("SurfaceAppearance")
	skin.ColorMap, skin.RoughnessMap, skin.MetalnessMap = PALETA, RUGOSIDAD, METAL
	skin.EmissiveMaskContent = Content.fromUri(MASCARA)
	skin.EmissiveStrength = 1.4
	skin.Color = TINTE
	skin.Parent = part
	return part
end
local kit = Instance.new("Folder")
kit.Name = "KitCalzadaVolcanica"
for name, spec in KIT do
	local part = piece(name, spec)
	if part then
		part:SetAttribute("Lugar", spec[1])
		local stop = CAJAS[name]
		if stop then
			part:SetAttribute("Para", stop[1])
			part:SetAttribute("Caja", stop[2])
			part:SetAttribute("Lado", stop[3])
		end
		part.Parent = kit
	end
end
for i, l in LUCES do
	kit:SetAttribute("Luz" .. i, l[1])
	kit:SetAttribute("LuzColor" .. i, l[2])
	kit:SetAttribute("LuzAlcance" .. i, l[3])
	kit:SetAttribute("LuzBrillo" .. i, l[4])
end
local room = Instance.new("Model")
room.Name = "SalaCalzada"
local anchor = Instance.new("Part")
anchor.Name, anchor.Size, anchor.CFrame, anchor.Transparency = "Ancla", Vector3.one, CFrame.identity, 1
anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
anchor.Parent = room
room.PrimaryPart = anchor
for name, spec in SALA do
	local part = piece(name, spec)
	if part then
		part.Parent = room
	end
end
assert(#problems == 0, table.concat(problems, "; "))
-- luces del balcón, en el arco
local function addLight(holder, at, color, range, brightness)
	local a = Instance.new("Attachment")
	a.Name = "Luz"
	a.Position = holder.CFrame:PointToObjectSpace(at)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = a
	a.Parent = holder
end
for _, l in LUCES_SALA do
	addLight(room.Balcon_Arco, l[1], l[2], l[3], l[4])
end
room.Balcon_Lava.Transparency = 1
local glow = Instance.new("ParticleEmitter") -- chispas de lava que suben del cofre
glow.Name = "ChispasLava"
glow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
glow.Color = ColorSequence.new(Color3.fromRGB(255, 150, 60))
glow.LightEmission, glow.LightInfluence = 1, 0
glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.3), NumberSequenceKeypoint.new(1, 0) })
glow.Lifetime = NumberRange.new(1.5, 2.5)
glow.Rate = 6
glow.Speed = NumberRange.new(0.6, 1.4)
glow.SpreadAngle = Vector2.new(25, 25)
glow.Shape = Enum.ParticleEmitterShape.Box
local ga = Instance.new("Attachment")
ga.Name = "Chispas"
ga.Position = room.Balcon_Pedestal.CFrame:PointToObjectSpace(Vector3.new(-10.3, 1.2, 0))
glow.Parent = ga
ga.Parent = room.Balcon_Pedestal
kit.Parent = SS
room.Parent = SS.Modelos
for _, part in kit:GetChildren() do
	part.CollisionFidelity = SOLIDAS[part.Name] or Enum.CollisionFidelity.Box -- solo se aplica con la pieza dentro del place
	part.RenderFidelity = Enum.RenderFidelity.Precise
end
for _, part in room:GetChildren() do
	if part:IsA("MeshPart") then
		part.CollisionFidelity = SOLIDAS[part.Name] or Enum.CollisionFidelity.Box
		part.RenderFidelity = Enum.RenderFidelity.Precise
	end
end
imported:Destroy()
return #kit:GetChildren() .. " piezas en KitCalzadaVolcanica, " .. (#room:GetChildren() - 1) .. " en SalaCalzada"
