// Escribe tools/build-via.luau: arma ServerStorage.KitVia con el modelo importado de Via_Kit.fbx y los lugares de Via_Lugares.json.
//   node tools/build-via.js   (desde la carpeta juego; después, correr build-via.luau en Studio, modo edición)
const fs = require('fs')
const { piezas, cajas, faroles } = JSON.parse(fs.readFileSync('assets/models/Via_Lugares.json', 'utf8'))
const rows = Object.entries(piezas).map(([k, v]) => `\t${k} = { Vector3.new(${v.centro.join(', ')}), Vector3.new(${v.medida.join(', ')}) },`)
const stops = Object.entries(cajas).map(([k, [x, y, z, s]], i) => `\t${k} = { ${i}, Vector3.new(${x}, ${y}, ${z}), ${s} },`)
const lamps = faroles.map(p => `\tVector3.new(${p.join(', ')}),`)
fs.writeFileSync('tools/build-via.luau', `--!nocheck
-- GENERADO por tools/build-via.js: no editar a mano.
-- Arma ServerStorage.KitVia (mina abandonada del parkour del Pozo 1) con el modelo que trae insert_asset de Via_Kit.fbx,
-- puesto en ServerStorage con el nombre KitVia_Importado. Ver "Diseño técnico - Vía rota del parkour del Pozo 1".
-- Cada pieza lleva "Lugar": dónde va su centro respecto del origen del recorrido. No se giran.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA, RUGOSIDAD = "rbxassetid://119513409362493", "rbxassetid://118760471736692", "rbxassetid://122937326239908"
local PIEZAS = { -- centro y medida
${rows.join('\n')}
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
${stops.join('\n')}
}
local FAROLES = {
${lamps.join('\n')}
}
local imported = SS:FindFirstChild("KitVia_Importado")
assert(imported, "falta ServerStorage.KitVia_Importado")
assert(not SS:FindFirstChild("KitVia"), "ya hay un KitVia: guárdalo con otro nombre primero")
imported:PivotTo(CFrame.new()) -- insert_asset lo gira hacia la cámara
local kit = Instance.new("Folder")
kit.Name = "KitVia"
local problems = {}
for name, spec in PIEZAS do
\tlocal source = imported:FindFirstChild(name, true)
\tif not source or (source.Size - spec[2]).Magnitude > 0.05 or select(2, source.CFrame:ToAxisAngle()) > 0.001 then
\t\ttable.insert(problems, name .. (if source then " con otra medida o girada" else " falta"))
\t\tcontinue
\tend
\tlocal part = source:Clone()
\tpart:ClearAllChildren()
\tpart.Name = name
\tpart.CFrame = CFrame.new(spec[1])
\tpart.PivotOffset = CFrame.identity
\tpart.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
\tpart.Material, part.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
\tpart.CastShadow = true
\tpart:SetAttribute("Lugar", spec[1])
\tlocal stop = CAJAS[name]
\tif stop then
\t\tpart:SetAttribute("Para", stop[1])
\t\tpart:SetAttribute("Caja", stop[2])
\t\tpart:SetAttribute("Lado", stop[3])
\tend
\tlocal skin = Instance.new("SurfaceAppearance")
\tskin.ColorMap, skin.RoughnessMap = PALETA, RUGOSIDAD
\tskin.EmissiveMaskContent = Content.fromUri(MASCARA)
\tskin.Color = Color3.fromRGB(214, 206, 206)
\tskin.Parent = part
\tpart.Parent = kit
end
for i, spot in FAROLES do
\tkit:SetAttribute("Farol" .. i, spot)
end
assert(#problems == 0, table.concat(problems, "; "))
kit.Parent = SS
for _, part in kit:GetChildren() do
\tpart.CollisionFidelity = Enum.CollisionFidelity.Box -- solo se aplica con la pieza ya dentro del place
\tpart.RenderFidelity = Enum.RenderFidelity.Precise -- de lejos no se le borran tablas ni rieles
end
imported:Destroy()
return #kit:GetChildren() .. " piezas en KitVia"
`)
