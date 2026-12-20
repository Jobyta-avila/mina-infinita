// Escribe tools/build-calzada.luau: arma ServerStorage.KitCalzadaVolcanica y ServerStorage.Modelos.SalaCalzada con el
// modelo importado de Calzada_Kit.fbx y los lugares de Calzada_Lugares.json (tools/blender-calzada-volcanica.py).
//   node tools/build-calzada.js   (desde la carpeta juego; después, correr build-calzada.luau en Studio, modo edición)
// Ids de los assets subidos por Open Cloud (se pasan así: node tools/build-calzada.js <kit> <paleta> <mascara> <rugosidad> <metal>)
const fs = require('fs')
const { piezas, cajas, luces } = JSON.parse(fs.readFileSync('assets/models/Calzada_Lugares.json', 'utf8'))
const [KIT_ID, PALETA, MASCARA, RUGOSIDAD, METAL] = process.argv.slice(2)
if (!METAL) throw new Error('faltan los ids: <kit> <paleta> <mascara> <rugosidad> <metal>')
const FIN = cajas.Cal_Meta
// Luces: el farol y el brasero de una misma repisa se juntan en una; las de relleno no van (la luz ambiente es la del
// pozo); los faroles de pie del balcón tampoco (lo alumbra el portal). Las del balcón (z cerca de la meta) van a la sala.
const merged = []
for (const [x, h, z, c, r, b] of luces) {
  if (r > 40) continue
  const near = merged.find(m => Math.hypot(m.x - x, m.h - h, m.z - z) < 9.5 && !m.room)
  const room = Math.abs(z - FIN[2]) < 13 && Math.abs(x - FIN[0]) < 13
  if (room && b <= 1 && r <= 16) continue
  if (near && !room) {
    const d = Math.hypot(near.x - x, near.h - h, near.z - z)
    near.x = (near.x + x) / 2; near.h = (near.h + h) / 2; near.z = (near.z + z) / 2
    near.c = near.c.map((v, k) => Math.round((v + c[k]) / 2)); near.r = Math.max(near.r, r) + d / 2; near.b = Math.max(near.b, b) * 1.1
  } else merged.push({ x, h, z, c: [...c], r, b, room })
}
// los dos del inicio de cada lado (farol de la entrada y brasero de la roca) también se juntan
const start = merged.filter(m => !m.room && m.z < 12 && Math.abs(m.x) < 20)
for (const side of [-1, 1]) {
  const pair = start.filter(m => Math.sign(m.x) === side)
  if (pair.length === 2) {
    const [a, b] = pair
    a.x = (a.x + b.x) / 2; a.h = (a.h + b.h) / 2; a.z = (a.z + b.z) / 2; a.r = Math.max(a.r, b.r) + 6; a.b = Math.max(a.b, b.b)
    a.c = a.c.map((v, k) => Math.round((v + b.c[k]) / 2)); merged.splice(merged.indexOf(b), 1)
  }
}
const cave = merged.filter(m => !m.room), roomL = merged.filter(m => m.room)
// En Roblox una PointLight cálida y grande tiñe toda la roca de naranja (probado en Play 2026-12-20): las de la caverna
// quedan cortas, suaves y menos saturadas, para que la roca siga gris y cada farol deje su charco de luz.
for (const m of cave) { m.c = [255, 196, 140]; m.r = 16; m.b = 0.9 }
const r3 = v => Math.round(v * 1000) / 1000
console.log(cave.length + ' luces en la caverna, ' + roomL.length + ' en el balcón')
const v = a => `Vector3.new(${a.join(', ')})`
const kit = Object.entries(piezas).filter(([k]) => k.startsWith("Cal_"))
const sala = Object.entries(piezas).filter(([k]) => k.startsWith('Balcon_'))
const rows = list => list.map(([k, p]) => `\t${k} = { ${v(p.centro)}, ${v(p.medida)} },`).join('\n')
const stops = Object.entries(cajas).map(([k, [x, y, z, s]], i) => `\t${k} = { ${i}, Vector3.new(${x}, ${y}, ${z}), ${s} },`).join('\n')
const lightRow = (m, o) => `\t{ Vector3.new(${r3(m.x - o[0])}, ${r3(m.h - o[1])}, ${r3(m.z - o[2])}), Color3.fromRGB(${m.c.join(', ')}), ${r3(m.r)}, ${r3(m.b)} },`
const lights = cave.map(m => lightRow(m, [0, 0, 0])).join('\n')
const roomLights = roomL.map(m => lightRow(m, FIN)).join('\n')
fs.writeFileSync('tools/build-calzada.luau', `--!nocheck
-- GENERADO por tools/build-calzada.js: no editar a mano.
-- Arma ServerStorage.KitCalzadaVolcanica (la caverna del parkour del Pozo 4) y ServerStorage.Modelos.SalaCalzada (el balcón
-- de la meta) con el modelo que trae insert_asset de Calzada_Kit.fbx (asset ${KIT_ID}), puesto en ServerStorage con el
-- nombre KitCalzadaVolcanica_Importado. Ver "Diseño técnico - Calzada Volcánica del Pozo 4".
-- Las piezas Cal_* llevan "Lugar" (su centro desde el origen del recorrido); las Balcon_* van respecto del centro de la meta.
-- Balcon_Lava (la lava que llena el arco) queda invisible: PitService.openPortal la enciende.
local SS = game:GetService("ServerStorage")
local PALETA, MASCARA = "rbxassetid://${PALETA}", "rbxassetid://${MASCARA}"
local RUGOSIDAD, METAL = "rbxassetid://${RUGOSIDAD}", "rbxassetid://${METAL}"
local TINTE = Color3.fromRGB(232, 230, 228) -- neutro: oscurece apenas, sin teñir (la roca es gris a propósito)
local KIT = { -- centro y medida
${rows(kit)}
}
local SALA = { -- centro respecto del centro de la meta, y medida
${rows(sala)}
}
local CAJAS = { -- índice de la caja donde se pisa, centro de su cara de arriba y lado
${stops}
}
local LUCES = { -- posición desde el origen, color, alcance, brillo (cada farol con su brasero, juntos)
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
local imported = SS:FindFirstChild("KitCalzadaVolcanica_Importado")
assert(imported, "falta ServerStorage.KitCalzadaVolcanica_Importado")
assert(not SS:FindFirstChild("KitCalzadaVolcanica"), "ya hay un KitCalzadaVolcanica: guárdalo con otro nombre primero")
assert(not SS.Modelos:FindFirstChild("SalaCalzada"), "ya hay una SalaCalzada: guárdala con otro nombre primero")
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
kit.Name = "KitCalzadaVolcanica"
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
room.Name = "SalaCalzada"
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
return #kit:GetChildren() .. " piezas en KitCalzadaVolcanica, " .. (#room:GetChildren() - 1) .. " en SalaCalzada"
`)
