--!nocheck
-- GENERADO por tools/build-encantada.js: no editar a mano.
-- Arma ServerStorage.KitGeodaEncantada (la caverna del parkour del Pozo 2) y ServerStorage.Modelos.SalaSantuario (el
-- santuario de la meta) con el modelo que trae insert_asset de Encantada_Kit.fbx (asset 117832674148982), puesto en
-- ServerStorage con el nombre KitGeodaEncantada_Importado. Ver "Diseño técnico - Geoda Encantada del Pozo 2".
-- Las piezas Enc_* llevan "Lugar" (su centro desde el origen del recorrido); las Santuario_* van respecto del centro de la meta.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA, RUGOSIDAD = "rbxassetid://117617643752951", "rbxassetid://91998808004502", "rbxassetid://75966013600000"
local TINTE = Color3.fromRGB(235, 228, 240) -- la paleta se oscurece apenas (el importador la aclara)
local KIT = { -- centro y medida
	Enc_Inicio = { Vector3.new(-0.1378, -33.6569, 0.123), Vector3.new(28.554, 36.278, 28.166) },
	Enc_InicioMuro = { Vector3.new(0, -21.75, -13.6116), Vector3.new(30, 44.5, 7.189) },
	Enc_P1 = { Vector3.new(-6.007, -24.6267, 19.974), Vector3.new(11.511, 20.2, 11.599) },
	Enc_P2 = { Vector3.new(-16.5646, -21.8008, 32.0218), Vector3.new(11.477, 18.701, 10.464) },
	Enc_P3 = { Vector3.new(-9.2441, -19.7908, 44.9061), Vector3.new(11.493, 18.676, 12.016) },
	Enc_P4 = { Vector3.new(2.9386, -17.0804, 56.0061), Vector3.new(10.056, 17.219, 10.636) },
	Enc_P5 = { Vector3.new(14.1146, -15.0616, 67.5638), Vector3.new(9.666, 17.142, 9.724) },
	Enc_P6 = { Vector3.new(4.4528, -11.4658, 78.9376), Vector3.new(9.403, 14.916, 8.353) },
	Enc_P7 = { Vector3.new(-5.0755, -8.6492, 88.0455), Vector3.new(7.658, 14.066, 7.868) },
	Enc_P8 = { Vector3.new(-12.8947, -4.6055, 97.0481), Vector3.new(7.844, 8.311, 6.872) },
	Enc_P9 = { Vector3.new(-18.9595, -2.8615, 103.7615), Vector3.new(7.728, 7.823, 7.298) },
	Enc_P10 = { Vector3.new(-24.7902, -1.2739, 110.869), Vector3.new(8.253, 7.648, 6.96) },
	Enc_Meta = { Vector3.new(-26.8468, -17.4423, 128.3236), Vector3.new(29.509, 42.985, 30.215) },
	Enc_PuenteRestos = { Vector3.new(-12.3818, -8.0885, 96.997), Vector3.new(6.441, 4.587, 8.327) },
	Enc_Chimenea = { Vector3.new(-0.1725, 24.7332, 0.0079), Vector3.new(60.777, 60.378, 63.54) },
	Enc_CristalGigante = { Vector3.new(31.425, -45.4048, 62.0134), Vector3.new(28.73, 137.19, 30.202) },
	Enc_CristalesInicio = { Vector3.new(6.6098, -68.4248, 14.7619), Vector3.new(77.415, 91.15, 20.926) },
	Enc_Pilares = { Vector3.new(-9.9983, -63.3437, 87.2727), Vector3.new(95.173, 101.313, 140.644) },
	Enc_PilaresHondos = { Vector3.new(-5.9399, -81.3759, 94.6295), Vector3.new(105.235, 65.248, 142.207) },
	Enc_Pared_01 = { Vector3.new(-27.824, -38, -26.2391), Vector3.new(58.674, 148, 14.352) },
	Enc_Pared_02 = { Vector3.new(19.5199, -38, -21.706), Vector3.new(36.014, 148, 19.463) },
	Enc_Pared_03 = { Vector3.new(30.8002, -38, 18.2821), Vector3.new(19.6, 148, 60.513) },
	Enc_Pared_04 = { Vector3.new(33.3388, -38, 78.7949), Vector3.new(7.266, 148, 60.513) },
	Enc_Pared_05 = { Vector3.new(30.7483, -38, 134.1614), Vector3.new(15.611, 148, 50.22) },
	Enc_Pared_06 = { Vector3.new(8.3794, -38, 155.5903), Vector3.new(57.784, 148, 10.457) },
	Enc_Pared_07 = { Vector3.new(-38.2698, -38, 149.8504), Vector3.new(35.514, 148, 19.752) },
	Enc_Pared_08 = { Vector3.new(-51.8979, -37.8674, 109.718), Vector3.new(11.188, 148.265, 60.513) },
	Enc_Pared_09 = { Vector3.new(-48.7168, -38, 49.2051), Vector3.new(21.2, 148, 60.513) },
	Enc_Pared_10 = { Vector3.new(-48.3597, -38, -6.606), Vector3.new(17.602, 148, 51.109) },
	Enc_Boveda_1 = { Vector3.new(-8.45, 36.029, -3.2049), Vector3.new(104.9, 19.048, 69.59) },
	Enc_Boveda_2 = { Vector3.new(-8.45, 34.7636, 64.0293), Vector3.new(104.9, 21.756, 71.07) },
	Enc_Boveda_3 = { Vector3.new(-8.45, 35.2774, 131.15), Vector3.new(104.9, 22.15, 69.7) },
}
local SALA = { -- centro respecto del centro de la meta, y medida
	Santuario_Arco = { Vector3.new(0.0105, 8.8401, 7.0031), Vector3.new(17.31, 17.719, 3.633) },
	Santuario_Altar = { Vector3.new(-9.575, 0.3942, 0), Vector3.new(4.85, 0.912, 5.2) },
	Santuario_Adornos = { Vector3.new(0.7569, -0.8502, -0.3841), Vector3.new(30.942, 7.946, 31.845) },
	Santuario_Columna_1 = { Vector3.new(10.598, 4.8644, 10.5975), Vector3.new(2.735, 9.76, 2.731) },
	Santuario_Columna_2 = { Vector3.new(-10.6045, 3.1814, 10.5972), Vector3.new(2.721, 6.368, 2.727) },
	Santuario_Columna_3 = { Vector3.new(10.6111, 1.775, -10.5888), Vector3.new(2.739, 3.562, 2.701) },
	Santuario_Columna_4 = { Vector3.new(-10.5998, 1.0476, -10.5977), Vector3.new(2.73, 2.13, 2.73) },
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
	Enc_Inicio = { 0, Vector3.new(0, -16, 0), 24 },
	Enc_P1 = { 1, Vector3.new(-6, -15, 20), 10 },
	Enc_P2 = { 2, Vector3.new(-17, -13, 32), 9 },
	Enc_P3 = { 3, Vector3.new(-9, -11, 45), 9 },
	Enc_P4 = { 4, Vector3.new(3, -9, 56), 8 },
	Enc_P5 = { 5, Vector3.new(14, -7, 67.5), 8 },
	Enc_P6 = { 6, Vector3.new(5, -4.5, 79), 6.5 },
	Enc_P7 = { 7, Vector3.new(-5, -2, 88), 6 },
	Enc_P8 = { 8, Vector3.new(-13, -0.5, 97), 4.5 },
	Enc_P9 = { 9, Vector3.new(-19, 1, 104), 4.5 },
	Enc_P10 = { 10, Vector3.new(-25, 2.5, 111), 4.5 },
	Enc_Meta = { 11, Vector3.new(-27, 4, 128), 24 },
}
local LUCES = { -- posición desde el origen, color, alcance, brillo
	{ Vector3.new(25, 2, 62), Color3.fromRGB(190, 120, 255), 34, 0.9 },
	{ Vector3.new(27, -30, 58), Color3.fromRGB(168, 85, 247), 26, 0.7 },
	{ Vector3.new(0, -6, 0), Color3.fromRGB(210, 170, 255), 30, 0.5 },
	{ Vector3.new(-17, -16, 32), Color3.fromRGB(101, 245, 237), 16, 0.6 },
	{ Vector3.new(14, -10, 67.5), Color3.fromRGB(190, 120, 255), 18, 0.6 },
	{ Vector3.new(-19, -1, 104), Color3.fromRGB(216, 164, 255), 18, 0.7 },
}
-- Piezas que chocan y con qué forma (el resto no choca)
local SOLIDAS = {
	Santuario_Arco = Enum.CollisionFidelity.PreciseConvexDecomposition,
	Santuario_Altar = Enum.CollisionFidelity.Box,
	Santuario_Columna_1 = Enum.CollisionFidelity.Hull,
	Santuario_Columna_2 = Enum.CollisionFidelity.Hull,
	Santuario_Columna_3 = Enum.CollisionFidelity.Hull,
	Santuario_Columna_4 = Enum.CollisionFidelity.Hull,
}
local imported = SS:FindFirstChild("KitGeodaEncantada_Importado")
assert(imported, "falta ServerStorage.KitGeodaEncantada_Importado")
assert(not SS:FindFirstChild("KitGeodaEncantada"), "ya hay un KitGeodaEncantada: guárdalo con otro nombre primero")
assert(not SS.Modelos:FindFirstChild("SalaSantuario"), "ya hay una SalaSantuario: guárdala con otro nombre primero")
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
	skin.ColorMap, skin.RoughnessMap = PALETA, RUGOSIDAD
	skin.EmissiveMaskContent = Content.fromUri(MASCARA)
	skin.EmissiveStrength = 1.4
	skin.Color = TINTE
	skin.Parent = part
	return part
end
local kit = Instance.new("Folder")
kit.Name = "KitGeodaEncantada"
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
room.Name = "SalaSantuario"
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
-- luz dorada sobre el cofre y turquesa en la clave del arco (el cofre va en PitLayout.chestSpot, el portal en portalSpot)
local function addLight(holder, at, color, range, brightness)
	local a = Instance.new("Attachment")
	a.Name = "Luz"
	a.Position = holder.CFrame:PointToObjectSpace(at)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = a
	a.Parent = holder
end
addLight(room.Santuario_Altar, Vector3.new(-10.3, 3.2, 0), Color3.fromRGB(255, 196, 92), 16, 1.6)
addLight(room.Santuario_Arco, Vector3.new(0, 15, 5.4), Color3.fromRGB(85, 245, 255), 18, 0.9)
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
ga.Position = room.Santuario_Altar.CFrame:PointToObjectSpace(Vector3.new(-10.3, 1.2, 0))
glow.Parent = ga
ga.Parent = room.Santuario_Altar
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
return #kit:GetChildren() .. " piezas en KitGeodaEncantada, " .. (#room:GetChildren() - 1) .. " en SalaSantuario"
