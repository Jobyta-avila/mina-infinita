--!nocheck
-- GENERADO por tools/build-templo.js: no editar a mano.
-- Arma ServerStorage.KitTemploEsmeralda (la caverna del parkour del Pozo 6) y ServerStorage.Modelos.SalaTemplo (el balcón
-- de la meta) con el modelo que trae insert_asset de Templo_Kit.fbx (asset 70769764114236), puesto en ServerStorage con el
-- nombre KitTemploEsmeralda_Importado. Ver "Diseño técnico - Templo Esmeralda del Pozo 6".
-- Las piezas Tem_* llevan "Lugar" (su centro desde el origen del recorrido); las Balcon_* van respecto del centro de la meta.
-- Balcon_Velo (el remolino que llena el portal) queda invisible: PitService.openPortal la enciende.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA = "rbxassetid://124762667262810", "rbxassetid://93023962006702"
local RUGOSIDAD, METAL = "rbxassetid://131958499920978", "rbxassetid://114984003368253"
local TINTE = Color3.fromRGB(236, 232, 230) -- neutro: oscurece apenas, sin teñir
local KIT = { -- centro y medida
	Tem_Inicio = { Vector3.new(-0.0697, -30.9433, -0.0103), Vector3.new(28.079, 30.187, 28.134) },
	Tem_InicioMuro = { Vector3.new(0, -8.0495, -13.7862), Vector3.new(30.4, 15.952, 5.006) },
	Tem_InicioAdornos = { Vector3.new(-0.1261, -14.0994, 1.3625), Vector3.new(29.742, 7.998, 22.733) },
	Tem_P1 = { Vector3.new(-4.87, -27.709, 19.49), Vector3.new(7, 24.582, 7) },
	Tem_P2 = { Vector3.new(3.39, -27.209, 29.2), Vector3.new(6.5, 25.582, 6.5) },
	Tem_P3 = { Vector3.new(13.1091, -26.459, 37.16), Vector3.new(6.838, 27.082, 6.5) },
	Tem_P4 = { Vector3.new(9.4, -25.709, 47.28), Vector3.new(6, 28.582, 6) },
	Tem_P5 = { Vector3.new(-1.17, -26.459, 52.04), Vector3.new(6, 27.082, 6) },
	Tem_P6 = { Vector3.new(-6.48, -12.39, 62.66), Vector3.new(7.54, 2.02, 7.54) },
	Tem_Base6 = { Vector3.new(-6.48, -26.75, 62.66), Vector3.new(6.373, 26.5, 6.373) },
	Tem_P7 = { Vector3.new(-17.38, -24.959, 68.65), Vector3.new(6, 30.082, 6) },
	Tem_P8 = { Vector3.new(-15.8, -11.37, 79.16), Vector3.new(5.69, 1.24, 6.05) },
	Tem_P9 = { Vector3.new(-14.81, -9.87, 89.06), Vector3.new(5.69, 1.24, 6.05) },
	Tem_P10 = { Vector3.new(-21.9661, -24.209, 96.89), Vector3.new(6.212, 31.582, 6) },
	Tem_P11 = { Vector3.new(-24.01, -8.39, 107.65), Vector3.new(7.04, 2.02, 7.04) },
	Tem_Base11 = { Vector3.new(-24.01, -24.75, 107.65), Vector3.new(5.882, 30.5, 5.882) },
	Tem_P12 = { Vector3.new(-13.68, -22.959, 114.88), Vector3.new(5.75, 34.082, 5.75) },
	Tem_P13 = { Vector3.new(-6.68, -23.709, 124.88), Vector3.new(5.5, 32.582, 5.5) },
	Tem_P14 = { Vector3.new(-11.51, -22.709, 134.55), Vector3.new(5.5, 34.582, 5.5) },
	Tem_Barra1 = { Vector3.new(0.3771, -17.1, 60.1772), Vector3.new(10.024, 1.4, 4.502) },
	Tem_Barra2 = { Vector3.new(-29.8864, -13.1, 104.6447), Vector3.new(8.765, 1.4, 5.188) },
	Tem_Barra3 = { Vector3.new(-12.302, -11.9, 125.5407), Vector3.new(8.776, 1.4, 2.06) },
	Tem_Arco = { Vector3.new(-15.1887, -12.1724, 84.11), Vector3.new(25.761, 55.655, 12.7) },
	Tem_Idolo = { Vector3.new(28.9389, -4.0701, 37.7568), Vector3.new(18.971, 21.978, 21.909) },
	Tem_IdoloRepisa = { Vector3.new(27.8713, -26.4238, 38.9387), Vector3.new(20.025, 37.771, 31.429) },
	Tem_Meta = { Vector3.new(-23, -25.4223, 153.71), Vector3.new(25.44, 43.974, 25.44) },
	Tem_Pilares = { Vector3.new(-11, -22.7148, 82.9), Vector3.new(76.6, 34.57, 143.6) },
	Tem_Chimenea = { Vector3.new(0.3004, 26.5472, -0.024), Vector3.new(63.625, 56.324, 60.29) },
	Tem_Cascadas1 = { Vector3.new(-5.1292, -19.5026, 57.9309), Vector3.new(95.387, 56.78, 58.307) },
	Tem_Cascadas2 = { Vector3.new(-5.3596, -15.197, 145.1636), Vector3.new(89.193, 56.171, 54.11) },
	Tem_Agua1 = { Vector3.new(-8.5, -37.9982, 22.99), Vector3.new(105, 0.494, 121.98) },
	Tem_Agua2 = { Vector3.new(-8.5, -38.0019, 137.3651), Vector3.new(105, 0.496, 114.27) },
	Tem_Boveda1 = { Vector3.new(-9.605, 35.3918, 20.3014), Vector3.new(102.59, 21.488, 116.603) },
	Tem_Boveda2 = { Vector3.new(-9.605, 35.0983, 133.6871), Vector3.new(102.59, 23.754, 116.046) },
	Tem_Plantas1 = { Vector3.new(16.4531, -8.1315, 75.9415), Vector3.new(35.755, 49.726, 213.018) },
	Tem_Plantas2 = { Vector3.new(-31.1404, -7.7068, 76.0449), Vector3.new(43.653, 52.863, 213.568) },
	Tem_Plantas3 = { Vector3.new(-9.8441, 27.9441, 101.5691), Vector3.new(82.417, 34.46, 147.489) },
	Tem_Pared_01 = { Vector3.new(-16.3015, -1.6693, -26.9957), Vector3.new(84.336, 80.661, 16.948) },
	Tem_Pared_02 = { Vector3.new(28.3934, -1.453, -2.5321), Vector3.new(19.07, 81.094, 64.084) },
	Tem_Pared_03 = { Vector3.new(29.3299, -1.7744, 69.7393), Vector3.new(14.739, 80.451, 85.275) },
	Tem_Pared_04 = { Vector3.new(28.8679, -1.7471, 146.1376), Vector3.new(15.231, 80.506, 78.131) },
	Tem_Pared_05 = { Vector3.new(-4.8019, -2, 178.8309), Vector3.new(80.75, 80, 15.654) },
	Tem_Pared_06 = { Vector3.new(-49.6012, -0.1111, 152.2725), Vector3.new(15.865, 83.778, 71.212) },
	Tem_Pared_07 = { Vector3.new(-47.9726, -2, 82.3063), Vector3.new(17.079, 80, 81.946) },
	Tem_Pared_08 = { Vector3.new(-49.0804, -2, 5.832), Vector3.new(14.963, 80, 74.592) },
}
local SALA = { -- centro respecto del centro de la meta, y medida
	Balcon_Baranda = { Vector3.new(0, 2.05, 1.85), Vector3.new(24.4, 4.1, 20.7) },
	Balcon_Escalera = { Vector3.new(0, -1.825, -14.08), Vector3.new(9.34, 5.45, 4.28) },
	Balcon_Pedestal = { Vector3.new(-9.6, 0.405, 0), Vector3.new(4.9, 0.81, 5.3) },
	Balcon_Adornos = { Vector3.new(-0.0521, 6.4991, 0.2024), Vector3.new(26.954, 14.202, 23.915) },
	Balcon_Arco = { Vector3.new(0, 8.2316, 6.9494), Vector3.new(19.8, 16.463, 4.501) },
	Balcon_Velo = { Vector3.new(0, 6.625, 7), Vector3.new(11.6, 11.45, 0.14) },
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
	Tem_Inicio = { 0, Vector3.new(0, -16, 0), 24 },
	Tem_P1 = { 1, Vector3.new(-4.87, -15.5, 19.49), 6 },
	Tem_P2 = { 2, Vector3.new(3.39, -14.5, 29.2), 5.5 },
	Tem_P3 = { 3, Vector3.new(12.94, -13, 37.16), 5.5 },
	Tem_P4 = { 4, Vector3.new(9.4, -11.5, 47.28), 5 },
	Tem_P5 = { 5, Vector3.new(-1.17, -13, 52.04), 5 },
	Tem_P6 = { 6, Vector3.new(-6.48, -11.5, 62.66), 6.5 },
	Tem_P7 = { 7, Vector3.new(-17.38, -10, 68.65), 5 },
	Tem_P8 = { 8, Vector3.new(-15.8, -11, 79.16), 4.75 },
	Tem_P9 = { 9, Vector3.new(-14.81, -9.5, 89.06), 4.75 },
	Tem_P10 = { 10, Vector3.new(-21.86, -8.5, 96.89), 5 },
	Tem_P11 = { 11, Vector3.new(-24.01, -7.5, 107.65), 6 },
	Tem_P12 = { 12, Vector3.new(-13.68, -6, 114.88), 4.75 },
	Tem_P13 = { 13, Vector3.new(-6.68, -7.5, 124.88), 4.5 },
	Tem_P14 = { 14, Vector3.new(-11.51, -5.5, 134.55), 4.5 },
	Tem_Meta = { 15, Vector3.new(-23, -3.5, 153.71), 24 },
}
local VIGA = Vector3.new(-15.305, 10.5, 0) -- entre las dos vigas de donde cuelgan los columpios
local LUCES = { -- posición desde el origen, color, alcance, brillo (juntas las que quedaban cerca)
	{ Vector3.new(9.6, -9, 0.5), Color3.fromRGB(255, 204, 146), 18, 0.9 },
	{ Vector3.new(-9.6, -9, 0.5), Color3.fromRGB(255, 204, 146), 18, 0.9 },
	{ Vector3.new(19.289, -1, 34.168), Color3.fromRGB(255, 214, 160), 28, 1 },
	{ Vector3.new(4, -30, 48), Color3.fromRGB(80, 255, 150), 32, 0.5 },
	{ Vector3.new(-18, -30, 112), Color3.fromRGB(80, 255, 150), 32, 0.5 },
	{ Vector3.new(5, 0, 38), Color3.fromRGB(255, 204, 146), 38, 0.8 },
	{ Vector3.new(-10, 1, 72), Color3.fromRGB(255, 204, 146), 38, 0.8 },
	{ Vector3.new(-19, 4, 104), Color3.fromRGB(255, 204, 146), 38, 0.8 },
	{ Vector3.new(21.037, -9.517, 173.548), Color3.fromRGB(255, 204, 146), 16, 0.9 },
	{ Vector3.new(-47.616, -9.517, 179.395), Color3.fromRGB(255, 204, 146), 16, 0.9 },
	{ Vector3.new(-43.939, -9.517, 105.882), Color3.fromRGB(255, 204, 146), 16, 0.9 },
}
local LUCES_SALA = { -- posición desde el centro de la meta, color, alcance, brillo (el portal y los dos braseros)
	{ Vector3.new(9.4, 5.322, 0.6), Color3.fromRGB(255, 200, 120), 16, 1 },
	{ Vector3.new(-9.4, 5.322, 9), Color3.fromRGB(255, 200, 120), 16, 1 },
	{ Vector3.new(0, 6, 1), Color3.fromRGB(110, 255, 160), 18, 0.8 },
}
-- Piezas que chocan y con qué forma (el resto no choca)
local SOLIDAS = {
	Balcon_Arco = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Baranda = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Escalera = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Balcon_Pedestal = Enum.CollisionFidelity.Box,
}
local imported = SS:FindFirstChild("KitTemploEsmeralda_Importado")
assert(imported, "falta ServerStorage.KitTemploEsmeralda_Importado")
assert(not SS:FindFirstChild("KitTemploEsmeralda"), "ya hay un KitTemploEsmeralda: guárdalo con otro nombre primero")
assert(not SS.Modelos:FindFirstChild("SalaTemplo"), "ya hay una SalaTemplo: guárdala con otro nombre primero")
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
kit.Name = "KitTemploEsmeralda"
for name, spec in KIT do
	local part = piece(name, spec)
	if part then
		part:SetAttribute("Lugar", spec[1])
		if name == "Tem_P8" or name == "Tem_P9" then
			part:SetAttribute("Viga", VIGA)
		end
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
room.Name = "SalaTemplo"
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
local glow = Instance.new("ParticleEmitter") -- chispas verdes que suben del cofre
glow.Name = "ChispasEsmeralda"
glow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
glow.Color = ColorSequence.new(Color3.fromRGB(110, 255, 170))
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
return #kit:GetChildren() .. " piezas en KitTemploEsmeralda, " .. (#room:GetChildren() - 1) .. " en SalaTemplo"
