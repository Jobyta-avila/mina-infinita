--!nocheck
-- GENERADO por tools/build-via.js: no editar a mano.
-- Arma ServerStorage.KitVia (mina abandonada del parkour del Pozo 1) con el modelo que trae insert_asset de Via_Kit.fbx,
-- puesto en ServerStorage con el nombre KitVia_Importado. Ver "Diseño técnico - Vía rota del parkour del Pozo 1".
-- Cada pieza lleva "Lugar": dónde va su centro respecto del origen del recorrido. No se giran.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA, RUGOSIDAD = "rbxassetid://119513409362493", "rbxassetid://118760471736692", "rbxassetid://122937326239908"
local PIEZAS = { -- centro y medida
	Via_Inicio = { Vector3.new(0.2368, -50.2774, 0.0769), Vector3.new(25.268, 69.175, 27.523) },
	Via_P1 = { Vector3.new(10.33, -49.9383, 19.92), Vector3.new(14.6, 68.217, 14.598) },
	Via_P2 = { Vector3.new(9.29, -49.9183, 31.82), Vector3.new(14.605, 68.257, 14.602) },
	Via_P3 = { Vector3.new(7.13, -42.6674, 43.76), Vector3.new(14.122, 82.758, 14.12) },
	Via_P4 = { Vector3.new(-2.1218, -50.0571, 55.4729), Vector3.new(15.686, 69.614, 14.435) },
	Via_P5 = { Vector3.new(-14.5958, -50.3277, 63.3516), Vector3.new(15.078, 68.715, 14.976) },
	Via_P6 = { Vector3.new(-25.9662, -50.4639, 70.3619), Vector3.new(14.173, 68.688, 14.92) },
	Via_P7 = { Vector3.new(-33.625, -50.067, 82.8826), Vector3.new(14.462, 69.334, 14.986) },
	Via_P8 = { Vector3.new(-29.2971, -49.9362, 94.398), Vector3.new(15.096, 69.952, 14.909) },
	Via_Meta = { Vector3.new(-29.2131, -50.3097, 114.0264), Vector3.new(26.729, 69.219, 27.03) },
	Via_Techo = { Vector3.new(-13.79, -1.3681, 57.145), Vector3.new(85.24, 6.276, 167.29) },
	Via_Faroles = { Vector3.new(-11.25, -5.825, 61.25), Vector3.new(66.232, 7.25, 91.5) },
	Via_Ruinas = { Vector3.new(-13.8175, -55.0283, 63.4297), Vector3.new(65.626, 58.037, 116.958) },
	Via_Vagoneta = { Vector3.new(-19.884, -16.5324, 32.4548), Vector3.new(5.719, 29.484, 6.341) },
	Via_Marco_1 = { Vector3.new(-13.6666, -13.9114, -19.2897), Vector3.new(78.306, 26.177, 2.157) },
	Via_Marco_2 = { Vector3.new(-13.6672, -13.9114, 16.7242), Vector3.new(78.31, 26.177, 2.171) },
	Via_Marco_3 = { Vector3.new(-13.6656, -13.9114, 33.8986), Vector3.new(78.306, 26.177, 2.01) },
	Via_Marco_4 = { Vector3.new(-13.6626, -13.9114, 52.0069), Vector3.new(78.309, 26.177, 2.309) },
	Via_Marco_5 = { Vector3.new(-13.6676, -13.9114, 69.9313), Vector3.new(78.31, 26.177, 2.542) },
	Via_Marco_6 = { Vector3.new(-13.6633, -13.9114, 87.9399), Vector3.new(78.306, 26.177, 2.295) },
	Via_Marco_7 = { Vector3.new(-13.6669, -13.9114, 105.9916), Vector3.new(78.306, 26.177, 2.559) },
	Via_Marco_8 = { Vector3.new(-13.6653, -13.9114, 125.1048), Vector3.new(78.316, 26.177, 2.142) },
	Via_Pared_01 = { Vector3.new(-37.2056, -41.6, -21.3758), Vector3.new(35.038, 84.8, 8.248) },
	Via_Pared_02 = { Vector3.new(0.8019, -41.6, -21.8742), Vector3.new(40.978, 84.8, 7.252) },
	Via_Pared_03 = { Vector3.new(23.1809, -41.6, -8.8321), Vector3.new(8.295, 84.8, 33.061) },
	Via_Pared_04 = { Vector3.new(23.5877, -41.6, 27.5066), Vector3.new(8.485, 84.8, 39.617) },
	Via_Pared_05 = { Vector3.new(24.4886, -41.6, 68.9726), Vector3.new(7.799, 84.8, 43.316) },
	Via_Pared_06 = { Vector3.new(24.0715, -41.6, 110.4678), Vector3.new(7.517, 84.8, 43.177) },
	Via_Pared_07 = { Vector3.new(9.4953, -41.6, 135.5918), Vector3.new(35.471, 84.8, 7.908) },
	Via_Pared_08 = { Vector3.new(-24.4063, -41.6, 136.4378), Vector3.new(41.421, 84.8, 7.981) },
	Via_Pared_09 = { Vector3.new(-50.2634, -41.6, 120.6773), Vector3.new(10.293, 84.8, 38.225) },
	Via_Pared_10 = { Vector3.new(-52.6992, -41.6, 83.3206), Vector3.new(6.878, 84.8, 36.488) },
	Via_Pared_11 = { Vector3.new(-52.0487, -41.6, 44.8463), Vector3.new(8.278, 84.8, 41.745) },
	Via_Pared_12 = { Vector3.new(-51.5973, -41.6, 3.2162), Vector3.new(7.625, 84.8, 41.515) },
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
	Via_Inicio = { 0, Vector3.new(0, -16, 0), 24 },
	Via_P1 = { 1, Vector3.new(10.33, -16.14, 19.92), 8 },
	Via_P2 = { 2, Vector3.new(9.29, -16.1, 31.82), 8 },
	Via_P3 = { 3, Vector3.new(7.13, -16.36, 43.76), 8 },
	Via_P4 = { 4, Vector3.new(-2.24, -15.56, 55.3), 8 },
	Via_P5 = { 5, Vector3.new(-14.24, -16.28, 63), 8 },
	Via_P6 = { 6, Vector3.new(-26.16, -16.43, 70.65), 8 },
	Via_P7 = { 7, Vector3.new(-33.34, -15.71, 82.45), 8 },
	Via_P8 = { 8, Vector3.new(-29.68, -15.27, 94.29), 8 },
	Via_Meta = { 9, Vector3.new(-29.91, -16.01, 114.29), 24 },
}
local FAROLES = {
	Vector3.new(21, -8, 16.5),
	Vector3.new(-5, -8.5, 34),
	Vector3.new(13.5, -8, 52),
	Vector3.new(-11, -8.5, 70),
	Vector3.new(-43.5, -8, 88),
	Vector3.new(-13.5, -8.5, 106),
}
local imported = SS:FindFirstChild("KitVia_Importado")
assert(imported, "falta ServerStorage.KitVia_Importado")
assert(not SS:FindFirstChild("KitVia"), "ya hay un KitVia: guárdalo con otro nombre primero")
imported:PivotTo(CFrame.new()) -- insert_asset lo gira hacia la cámara
local kit = Instance.new("Folder")
kit.Name = "KitVia"
local problems = {}
for name, spec in PIEZAS do
	local source = imported:FindFirstChild(name, true)
	if not source or (source.Size - spec[2]).Magnitude > 0.05 or select(2, source.CFrame:ToAxisAngle()) > 0.001 then
		table.insert(problems, name .. (if source then " con otra medida o girada" else " falta"))
		continue
	end
	local part = source:Clone()
	part:ClearAllChildren()
	part.Name = name
	part.CFrame = CFrame.new(spec[1])
	part.PivotOffset = CFrame.identity
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Material, part.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
	part.CastShadow = true
	part:SetAttribute("Lugar", spec[1])
	local stop = CAJAS[name]
	if stop then
		part:SetAttribute("Para", stop[1])
		part:SetAttribute("Caja", stop[2])
		part:SetAttribute("Lado", stop[3])
	end
	local skin = Instance.new("SurfaceAppearance")
	skin.ColorMap, skin.RoughnessMap = PALETA, RUGOSIDAD
	skin.EmissiveMaskContent = Content.fromUri(MASCARA)
	skin.Color = Color3.fromRGB(214, 206, 206)
	skin.Parent = part
	part.Parent = kit
end
for i, spot in FAROLES do
	kit:SetAttribute("Farol" .. i, spot)
end
assert(#problems == 0, table.concat(problems, "; "))
kit.Parent = SS
for _, part in kit:GetChildren() do
	part.CollisionFidelity = Enum.CollisionFidelity.Box -- solo se aplica con la pieza ya dentro del place
	part.RenderFidelity = Enum.RenderFidelity.Precise -- de lejos no se le borran tablas ni rieles
end
imported:Destroy()
return #kit:GetChildren() .. " piezas en KitVia"
