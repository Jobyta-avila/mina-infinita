--!nocheck
-- GENERADO por tools/build-boveda.js: no editar a mano.
-- Arma ServerStorage.KitBovedaAurea (la caverna del parkour del Pozo 3) y ServerStorage.Modelos.SalaBoveda (el balcón
-- de la meta) con el modelo que trae insert_asset de Boveda_Kit.fbx (asset 91424350067291), puesto en ServerStorage con el
-- nombre KitBovedaAurea_Importado. Ver "Diseño técnico - Bóveda Áurea del Pozo 3".
-- Las piezas Aur_* llevan "Lugar" (su centro desde el origen del recorrido); las Balcon_* van respecto del centro de la meta.
-- Balcon_Velo (la luz dorada que llena el arco) queda invisible: PitService.openPortal la enciende.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA = "rbxassetid://79618805644486", "rbxassetid://72656568989618"
local RUGOSIDAD, METAL = "rbxassetid://117739992363188", "rbxassetid://82161906041658"
local TINTE = Color3.fromRGB(232, 230, 228) -- neutro: oscurece apenas, sin teñir (la roca es gris a propósito)
local KIT = { -- centro y medida
	Aur_Inicio = { Vector3.new(0.1217, -30.6198, 0.0077), Vector3.new(26.765, 30.66, 27.169) },
	Aur_InicioMuro = { Vector3.new(0, -21.75, -13.6943), Vector3.new(30, 44.5, 6.885) },
	Aur_P1 = { Vector3.new(-7.3292, -22.7637, 20.1348), Vector3.new(11.062, 16.773, 11.124) },
	Aur_P2 = { Vector3.new(-19.2368, -20.6137, 29.9889), Vector3.new(9.711, 15.473, 9.783) },
	Aur_P3 = { Vector3.new(-28.7186, -19.1155, 41.2472), Vector3.new(9.9, 15.469, 9.982) },
	Aur_P4 = { Vector3.new(-25.5641, -16.964, 53.2644), Vector3.new(8.877, 14.172, 8.947) },
	Aur_P5 = { Vector3.new(-14.251, -15.9637, 61.1873), Vector3.new(9.323, 14.173, 8.91) },
	Aur_P6 = { Vector3.new(-2.759, -14.1377, 69.1), Vector3.new(8.655, 13.525, 8.63) },
	Aur_P7 = { Vector3.new(7.8031, -12.3137, 77.9662), Vector3.new(7.614, 12.873, 7.897) },
	Aur_P8 = { Vector3.new(12.6183, -10.8081, 88.8881), Vector3.new(7.741, 12.884, 8.107) },
	Aur_P9 = { Vector3.new(6.4199, -9.275, 99.7163), Vector3.new(7.271, 11.65, 7.313) },
	Aur_P10 = { Vector3.new(-3.5303, -7.45, 106.8825), Vector3.new(6.714, 11, 6.667) },
	Aur_P11 = { Vector3.new(-12.7237, -5.125, 114.6411), Vector3.new(6.483, 10.35, 6.214) },
	Aur_P12 = { Vector3.new(-15.2673, -3.125, 124.6327), Vector3.new(6.284, 10.35, 6.69) },
	Aur_Meta = { Vector3.new(-4.1245, -17.168, 142.826), Vector3.new(26.491, 42.464, 27.396) },
	Aur_Cadenas = { Vector3.new(-6.4214, -15.1073, 67.21), Vector3.new(36.363, 32.775, 109.359) },
	Aur_Columnas = { Vector3.new(-12.7734, -58.2204, 83.719), Vector3.new(44.797, 111.559, 93.599) },
	Aur_Chimenea = { Vector3.new(0.4578, 26.2563, -0.787), Vector3.new(62.742, 56.814, 63.074) },
	Aur_PilaresLejanos = { Vector3.new(-5.6797, -70.3302, 63.7399), Vector3.new(81.383, 87.34, 169.714) },
	Aur_FondoTesoro = { Vector3.new(-7.3528, -102.4083, 74.1558), Vector3.new(82.721, 18.085, 203.884) },
	Aur_Entrada = { Vector3.new(-0.2021, -9.998, -0.7424), Vector3.new(35.669, 17.396, 22.146) },
	Aur_Carreta = { Vector3.new(8, -14.775, -6.2), Vector3.new(6.57, 2.35, 4.328) },
	Aur_Repisas = { Vector3.new(-8.1041, -5.4098, 80.3109), Vector3.new(90.057, 25.138, 150.581) },
	Aur_Vigas = { Vector3.new(-8.1041, 8.3864, 80.0048), Vector3.new(93.077, 38.809, 137.731) },
	Aur_Braseros = { Vector3.new(-8.1041, -3.8102, 57), Vector3.new(80.129, 14.395, 101.252) },
	Aur_Techo = { Vector3.new(-8.1762, 24.667, 67.997), Vector3.new(88.555, 6.59, 131.039) },
	Aur_Pared_01 = { Vector3.new(-21.3449, -38, -27.0869), Vector3.new(63.239, 148, 10.625) },
	Aur_Pared_02 = { Vector3.new(19.1095, -38, -17.3763), Vector3.new(34.075, 148, 30.381) },
	Aur_Pared_03 = { Vector3.new(31.3749, -38, 25.2339), Vector3.new(9.675, 148, 73.228) },
	Aur_Pared_04 = { Vector3.new(30.9818, -38, 86.3556), Vector3.new(11.036, 148, 67.738) },
	Aur_Pared_05 = { Vector3.new(29.792, -38, 142.933), Vector3.new(11.972, 148, 62.528) },
	Aur_Pared_06 = { Vector3.new(5.079, -38, 168.9555), Vector3.new(60.997, 148, 11.137) },
	Aur_Pared_07 = { Vector3.new(-35.5407, -38, 159.6492), Vector3.new(33.902, 148, 28.35) },
	Aur_Pared_08 = { Vector3.new(-47.1766, -38, 117.7694), Vector3.new(11.587, 148, 73.27) },
	Aur_Pared_09 = { Vector3.new(-46.9354, -38, 56.5518), Vector3.new(12.639, 148, 67.298) },
	Aur_Pared_10 = { Vector3.new(-49.5495, -38, -1.2595), Vector3.new(7.242, 148, 61.667) },
	Aur_Boveda_1 = { Vector3.new(-8.45, 35.8469, -0.6969), Vector3.new(100.54, 18.114, 74.606) },
	Aur_Boveda_2 = { Vector3.new(-8.45, 35.806, 71.4148), Vector3.new(100.54, 20.7, 76.25) },
	Aur_Boveda_3 = { Vector3.new(-8.45, 33.8653, 143.5417), Vector3.new(100.54, 23.977, 74.277) },
}
local SALA = { -- centro respecto del centro de la meta, y medida
	Balcon_Baranda = { Vector3.new(0, 1.5914, 1.95), Vector3.new(24.04, 3.417, 20.14) },
	Balcon_Escalera = { Vector3.new(0, -1.825, -14.08), Vector3.new(9.34, 5.45, 4.28) },
	Balcon_Pedestal = { Vector3.new(-9.6, 0.405, 0), Vector3.new(4.9, 0.81, 5.3) },
	Balcon_Adornos = { Vector3.new(0.0399, 2.2624, -0.349), Vector3.new(23.29, 5.907, 21.702) },
	Balcon_Arco = { Vector3.new(0, 11.945, 7), Vector3.new(18, 23.89, 3.6) },
	Balcon_Velo = { Vector3.new(0, 8.77, 7), Vector3.new(11.7, 15.94, 0.12) },
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
	Aur_Inicio = { 0, Vector3.new(0, -16, 0), 24 },
	Aur_P1 = { 1, Vector3.new(-7.28, -15, 20), 9 },
	Aur_P2 = { 2, Vector3.new(-19.25, -13.5, 30.05), 8 },
	Aur_P3 = { 3, Vector3.new(-28.72, -12, 41.34), 8 },
	Aur_P4 = { 4, Vector3.new(-25.53, -10.5, 53.24), 7 },
	Aur_P5 = { 5, Vector3.new(-14.23, -9.5, 61.16), 7 },
	Aur_P6 = { 6, Vector3.new(-2.84, -8, 69.14), 6.5 },
	Aur_P7 = { 7, Vector3.new(7.69, -6.5, 77.98), 6 },
	Aur_P8 = { 8, Vector3.new(12.82, -5, 88.98), 6 },
	Aur_P9 = { 9, Vector3.new(6.52, -3.5, 99.9), 5.5 },
	Aur_P10 = { 10, Vector3.new(-3.6, -2, 106.98), 5 },
	Aur_P11 = { 11, Vector3.new(-12.84, 0, 114.73), 4.5 },
	Aur_P12 = { 12, Vector3.new(-15.49, 2, 124.63), 4.5 },
	Aur_Meta = { 13, Vector3.new(-4.65, 4, 142.68), 24 },
}
local LUCES = { -- posición desde el origen, color, alcance, brillo (cada farol con su brasero, juntos)
	{ Vector3.new(-11.4, -8.505, -0.5), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(11.3, -8.505, -2), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-46.042, -0.556, 10.1), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-45.043, 8.44, 52.4), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-41.42, 6.906, 92.1), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(-44.098, 16.178, 138.4), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(27.362, -2.993, 21.9), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(24.377, 5.856, 59.6), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(29.834, 5.829, 103.9), Color3.fromRGB(255, 196, 140), 16, 0.9 },
	{ Vector3.new(27.753, 15.524, 147.6), Color3.fromRGB(255, 196, 140), 16, 0.9 },
}
local LUCES_SALA = { -- posición desde el centro de la meta, color, alcance, brillo (el portal y los dos braseros)
	{ Vector3.new(9.4, 5.345, 9.2), Color3.fromRGB(255, 150, 60), 18, 1.5 },
	{ Vector3.new(-9.4, 5.345, 9.2), Color3.fromRGB(255, 150, 60), 18, 1.5 },
	{ Vector3.new(0, 7, 4.5), Color3.fromRGB(255, 204, 96), 26, 2.2 },
}
-- Piezas que chocan y con qué forma (el resto no choca)
local SOLIDAS = {
	Balcon_Arco = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Baranda = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Escalera = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Pedestal = Enum.CollisionFidelity.Box,
}
local imported = SS:FindFirstChild("KitBovedaAurea_Importado")
assert(imported, "falta ServerStorage.KitBovedaAurea_Importado")
assert(not SS:FindFirstChild("KitBovedaAurea"), "ya hay un KitBovedaAurea: guárdalo con otro nombre primero")
assert(not SS.Modelos:FindFirstChild("SalaBoveda"), "ya hay una SalaBoveda: guárdala con otro nombre primero")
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
kit.Name = "KitBovedaAurea"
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
room.Name = "SalaBoveda"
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
room.Balcon_Velo.Transparency = 1
local glow = Instance.new("ParticleEmitter") -- chispas doradas que suben del cofre
glow.Name = "ChispasDoradas"
glow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
glow.Color = ColorSequence.new(Color3.fromRGB(255, 214, 120))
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
return #kit:GetChildren() .. " piezas en KitBovedaAurea, " .. (#room:GetChildren() - 1) .. " en SalaBoveda"
