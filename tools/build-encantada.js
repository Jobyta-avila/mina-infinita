// Escribe tools/build-encantada.luau: arma ServerStorage.KitGeodaEncantada y ServerStorage.Modelos.SalaSantuario con el
// modelo importado de Encantada_Kit.fbx y los lugares de Encantada_Lugares.json.
//   node tools/build-encantada.js   (desde la carpeta juego; después, correr build-encantada.luau en Studio, modo edición)
const fs = require('fs')
const { piezas, cajas, luces } = JSON.parse(fs.readFileSync('assets/models/Encantada_Lugares.json', 'utf8'))
const v = a => `Vector3.new(${a.join(', ')})`
const kit = Object.entries(piezas).filter(([k]) => k.startsWith('Enc_'))
const sala = Object.entries(piezas).filter(([k]) => k.startsWith('Santuario_'))
const rows = list => list.map(([k, p]) => `\t${k} = { ${v(p.centro)}, ${v(p.medida)} },`).join('\n')
const stops = Object.entries(cajas).map(([k, [x, y, z, s]], i) => `\t${k} = { ${i}, Vector3.new(${x}, ${y}, ${z}), ${s} },`).join('\n')
const lights = luces.map(([x, h, z, c, r, b]) => `\t{ Vector3.new(${x}, ${h}, ${z}), Color3.fromRGB(${c.join(', ')}), ${r}, ${b} },`).join('\n')
fs.writeFileSync('tools/build-encantada.luau', `--!nocheck
-- GENERADO por tools/build-encantada.js: no editar a mano.
-- Arma ServerStorage.KitGeodaEncantada (la caverna del parkour del Pozo 2) y ServerStorage.Modelos.SalaSantuario (el
-- santuario de la meta) con el modelo que trae insert_asset de Encantada_Kit.fbx (asset 117832674148982), puesto en
-- ServerStorage con el nombre KitGeodaEncantada_Importado. Ver "Diseño técnico - Geoda Encantada del Pozo 2".
-- Las piezas Enc_* llevan "Lugar" (su centro desde el origen del recorrido); las Santuario_* van respecto del centro de la meta.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA, RUGOSIDAD = "rbxassetid://117617643752951", "rbxassetid://91998808004502", "rbxassetid://75966013600000"
local TINTE = Color3.fromRGB(235, 228, 240) -- la paleta se oscurece apenas (el importador la aclara)
local KIT = { -- centro y medida
${rows(kit)}
}
local SALA = { -- centro respecto del centro de la meta, y medida
${rows(sala)}
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
${stops}
}
local LUCES = { -- posición desde el origen, color, alcance, brillo
${lights}
}
-- Piezas que chocan y con qué forma (el resto no choca)
local SOLIDAS = {
\tSantuario_Arco = Enum.CollisionFidelity.PreciseConvexDecomposition,
\tSantuario_Altar = Enum.CollisionFidelity.Box,
\tSantuario_Columna_1 = Enum.CollisionFidelity.Hull,
\tSantuario_Columna_2 = Enum.CollisionFidelity.Hull,
\tSantuario_Columna_3 = Enum.CollisionFidelity.Hull,
\tSantuario_Columna_4 = Enum.CollisionFidelity.Hull,
}
local imported = SS:FindFirstChild("KitGeodaEncantada_Importado")
assert(imported, "falta ServerStorage.KitGeodaEncantada_Importado")
assert(not SS:FindFirstChild("KitGeodaEncantada"), "ya hay un KitGeodaEncantada: guárdalo con otro nombre primero")
assert(not SS.Modelos:FindFirstChild("SalaSantuario"), "ya hay una SalaSantuario: guárdala con otro nombre primero")
imported:PivotTo(CFrame.new()) -- insert_asset lo gira hacia la cámara
local problems = {}
local function piece(name, spec)
\tlocal source = imported:FindFirstChild(name, true)
\tif not source or (source.Size - spec[2]).Magnitude > 0.05 or select(2, source.CFrame:ToAxisAngle()) > 0.001 then
\t\ttable.insert(problems, name .. (if source then " con otra medida o girada" else " falta"))
\t\treturn nil
\tend
\tlocal part = source:Clone()
\tpart:ClearAllChildren()
\tpart.Name = name
\tpart.CFrame = CFrame.new(spec[1])
\tpart.PivotOffset = CFrame.identity
\tlocal solid = SOLIDAS[name] ~= nil
\tpart.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, solid, solid, false
\tpart.Material, part.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
\tpart.CastShadow = false
\tpart:SetAttribute("Unbreakable", true)
\tlocal skin = Instance.new("SurfaceAppearance")
\tskin.ColorMap, skin.RoughnessMap = PALETA, RUGOSIDAD
\tskin.EmissiveMaskContent = Content.fromUri(MASCARA)
\tskin.EmissiveStrength = 1.4
\tskin.Color = TINTE
\tskin.Parent = part
\treturn part
end
local kit = Instance.new("Folder")
kit.Name = "KitGeodaEncantada"
for name, spec in KIT do
\tlocal part = piece(name, spec)
\tif part then
\t\tpart:SetAttribute("Lugar", spec[1])
\t\tlocal stop = CAJAS[name]
\t\tif stop then
\t\t\tpart:SetAttribute("Para", stop[1])
\t\t\tpart:SetAttribute("Caja", stop[2])
\t\t\tpart:SetAttribute("Lado", stop[3])
\t\tend
\t\tpart.Parent = kit
\tend
end
for i, l in LUCES do
\tkit:SetAttribute("Luz" .. i, l[1])
\tkit:SetAttribute("LuzColor" .. i, l[2])
\tkit:SetAttribute("LuzAlcance" .. i, l[3])
\tkit:SetAttribute("LuzBrillo" .. i, l[4])
end
local room = Instance.new("Model")
room.Name = "SalaSantuario"
local anchor = Instance.new("Part")
anchor.Name, anchor.Size, anchor.CFrame, anchor.Transparency = "Ancla", Vector3.one, CFrame.identity, 1
anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
anchor.Parent = room
room.PrimaryPart = anchor
for name, spec in SALA do
\tlocal part = piece(name, spec)
\tif part then
\t\tpart.Parent = room
\tend
end
assert(#problems == 0, table.concat(problems, "; "))
-- luz dorada sobre el cofre y turquesa en la clave del arco (el cofre va en PitLayout.chestSpot, el portal en portalSpot)
local function addLight(holder, at, color, range, brightness)
\tlocal a = Instance.new("Attachment")
\ta.Name = "Luz"
\ta.Position = holder.CFrame:PointToObjectSpace(at)
\tlocal l = Instance.new("PointLight")
\tl.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
\tl.Parent = a
\ta.Parent = holder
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
\tpart.CollisionFidelity = SOLIDAS[part.Name] or Enum.CollisionFidelity.Box -- solo se aplica con la pieza dentro del place
\tpart.RenderFidelity = Enum.RenderFidelity.Precise
end
for _, part in room:GetChildren() do
\tif part:IsA("MeshPart") then
\t\tpart.CollisionFidelity = SOLIDAS[part.Name] or Enum.CollisionFidelity.Box
\t\tpart.RenderFidelity = Enum.RenderFidelity.Precise
\tend
end
imported:Destroy()
return #kit:GetChildren() .. " piezas en KitGeodaEncantada, " .. (#room:GetChildren() - 1) .. " en SalaSantuario"
`)
