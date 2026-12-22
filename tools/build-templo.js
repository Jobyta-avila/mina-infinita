// Escribe tools/build-templo.luau: arma ServerStorage.KitTemploEsmeralda y ServerStorage.Modelos.SalaTemplo con el
// modelo importado de Templo_Kit.fbx y los lugares de Templo_Lugares.json (tools/blender-templo-esmeralda.py).
//   node tools/build-templo.js   (desde la carpeta juego; después, correr build-templo.luau en Studio, modo edición)
// Ids de los assets subidos por Open Cloud (se pasan así: node tools/build-templo.js <kit> <paleta> <mascara> <rugosidad> <metal>)
const fs = require('fs')
const { piezas, cajas, luces } = JSON.parse(fs.readFileSync('assets/models/Templo_Lugares.json', 'utf8'))
const [KIT_ID, PALETA, MASCARA, RUGOSIDAD, METAL] = process.argv.slice(2)
if (!METAL) throw new Error('faltan los ids: <kit> <paleta> <mascara> <rugosidad> <metal>')
const FIN = cajas.Tem_Meta
// Luces: se juntan las que están cerca para no pasar de once en la caverna y tres en el balcón (probado con las demás salas).
const L = (x, h, z, c, r, b) => ({ x, h, z, c, r, b })
const warm = [255, 204, 146]
const inRoom = ([x, , z]) => Math.abs(z - FIN[2]) < 13 && Math.abs(x - FIN[0]) < 13
const cave = [
  L(9.6, -9, 0.5, warm, 18, 0.9), L(-9.6, -9, 0.5, warm, 18, 0.9), // los braseros del inicio, uno por lado
  L(19.289, -1, 34.168, [255, 214, 160], 28, 1), // la cara del ídolo y sus dos braseros
  L(4, -30, 48, [80, 255, 150], 32, 0.5), L(-18, -30, 112, [80, 255, 150], 32, 0.5), // el resplandor del agua
  L(5, 0, 38, warm, 38, 0.8), L(-10, 1, 72, warm, 38, 0.8), L(-19, 4, 104, warm, 38, 0.8), // relleno cálido sobre la ruta
  ...luces.filter(l => !inRoom(l) && Math.abs(l[0]) > 20 && l[2] > 20 && !(l[0] > 20 && l[2] > 20 && l[2] < 60)).map(([x, h, z]) => L(x, h, z, warm, 16, 0.9)),
]
const roomL = luces.filter(inRoom).filter(l => !(l[0] > FIN[0] && l[2] > FIN[2] + 5)).map(([x, h, z, c, r, b]) => L(x, h, z, c, r, b))
const r3 = v => Math.round(v * 1000) / 1000
console.log(cave.length + ' luces en la caverna, ' + roomL.length + ' en el balcón')
const v = a => `Vector3.new(${a.join(', ')})`
const kit = Object.entries(piezas).filter(([k]) => k.startsWith("Tem_") && k !== "Tem_Cuerdas")
const sala = Object.entries(piezas).filter(([k]) => k.startsWith('Balcon_'))
const rows = list => list.map(([k, p]) => `\t${k} = { ${v(p.centro)}, ${v(p.medida)} },`).join('\n')
const stops = Object.entries(cajas).map(([k, [x, y, z, s]], i) => `\t${k} = { ${i}, Vector3.new(${x}, ${y}, ${z}), ${s} },`).join('\n')
const lightRow = (m, o) => `\t{ Vector3.new(${r3(m.x - o[0])}, ${r3(m.h - o[1])}, ${r3(m.z - o[2])}), Color3.fromRGB(${m.c.join(', ')}), ${r3(m.r)}, ${r3(m.b)} },`
const lights = cave.map(m => lightRow(m, [0, 0, 0])).join('\n')
const roomLights = roomL.map(m => lightRow(m, FIN)).join('\n')
fs.writeFileSync('tools/build-templo.luau', `--!nocheck
-- GENERADO por tools/build-templo.js: no editar a mano.
-- Arma ServerStorage.KitTemploEsmeralda (la caverna del parkour del Pozo 6) y ServerStorage.Modelos.SalaTemplo (el balcón
-- de la meta) con el modelo que trae insert_asset de Templo_Kit.fbx (asset ${KIT_ID}), puesto en ServerStorage con el
-- nombre KitTemploEsmeralda_Importado. Ver "Diseño técnico - Templo Esmeralda del Pozo 6".
-- Las piezas Tem_* llevan "Lugar" (su centro desde el origen del recorrido); las Balcon_* van respecto del centro de la meta.
-- Balcon_Velo (el remolino que llena el portal) queda invisible: PitService.openPortal la enciende.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA = "rbxassetid://${PALETA}", "rbxassetid://${MASCARA}"
local RUGOSIDAD, METAL = "rbxassetid://${RUGOSIDAD}", "rbxassetid://${METAL}"
local TINTE = Color3.fromRGB(236, 232, 230) -- neutro: oscurece apenas, sin teñir
local KIT = { -- centro y medida
${rows(kit)}
}
local SALA = { -- centro respecto del centro de la meta, y medida
${rows(sala)}
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
${stops}
}
local VIGA = Vector3.new(-15.305, 10.5, 0) -- entre las dos vigas de donde cuelgan los columpios
local LUCES = { -- posición desde el origen, color, alcance, brillo (juntas las que quedaban cerca)
${lights}
}
local LUCES_SALA = { -- posición desde el centro de la meta, color, alcance, brillo (el portal y los dos braseros)
${roomLights}
}
-- Piezas que chocan y con qué forma (el resto no choca)
local SOLIDAS = {
\tBalcon_Arco = Enum.CollisionFidelity.PreciseConvexDecomposition,
\tBalcon_Baranda = Enum.CollisionFidelity.PreciseConvexDecomposition,
\tBalcon_Escalera = Enum.CollisionFidelity.PreciseConvexDecomposition,
\tBalcon_Pedestal = Enum.CollisionFidelity.Box,
}
local imported = SS:FindFirstChild("KitTemploEsmeralda_Importado")
assert(imported, "falta ServerStorage.KitTemploEsmeralda_Importado")
assert(not SS:FindFirstChild("KitTemploEsmeralda"), "ya hay un KitTemploEsmeralda: guárdalo con otro nombre primero")
assert(not SS.Modelos:FindFirstChild("SalaTemplo"), "ya hay una SalaTemplo: guárdala con otro nombre primero")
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
\tskin.ColorMap, skin.RoughnessMap, skin.MetalnessMap = PALETA, RUGOSIDAD, METAL
\tskin.EmissiveMaskContent = Content.fromUri(MASCARA)
\tskin.EmissiveStrength = 1.4
\tskin.Color = TINTE
\tskin.Parent = part
\treturn part
end
local kit = Instance.new("Folder")
kit.Name = "KitTemploEsmeralda"
for name, spec in KIT do
\tlocal part = piece(name, spec)
\tif part then
\t\tpart:SetAttribute("Lugar", spec[1])
\t	if name == "Tem_P8" or name == "Tem_P9" then
\t		part:SetAttribute("Viga", VIGA)
\t	end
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
room.Name = "SalaTemplo"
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
-- luces del balcón, en el arco
local function addLight(holder, at, color, range, brightness)
\tlocal a = Instance.new("Attachment")
\ta.Name = "Luz"
\ta.Position = holder.CFrame:PointToObjectSpace(at)
\tlocal l = Instance.new("PointLight")
\tl.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
\tl.Parent = a
\ta.Parent = holder
end
for _, l in LUCES_SALA do
\taddLight(room.Balcon_Arco, l[1], l[2], l[3], l[4])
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
return #kit:GetChildren() .. " piezas en KitTemploEsmeralda, " .. (#room:GetChildren() - 1) .. " en SalaTemplo"
`)
