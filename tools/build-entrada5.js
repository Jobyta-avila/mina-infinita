// Arma ServerStorage.EntradaGlaciar05 (entrada del Pozo 5) con el kit importado de Entrada5_Kit.fbx y los lugares de
// Entrada5_Lugares.json (tools/pozo05-iglu.py). La entrada anterior queda en ServerStorage.Respaldo_EntradaGlaciar.
//   node tools/build-entrada5.js <archivo.luau>   (desde la carpeta juego)
// El archivo es un ModuleScript: se corre una vez en Studio, en modo edición, con require(modulo)().
// Antes tiene que existir ServerStorage.KitEntrada5 (asset 96454865544455).
const fs = require('fs')
const out = process.argv[2]
if (!out) throw new Error('falta el archivo de salida')
const data = fs.readFileSync('assets/models/Entrada5_Lugares.json', 'utf8')
fs.writeFileSync(out, `--!nonstrict
local SS = game:GetService("ServerStorage")
local DATA = game:GetService("HttpService"):JSONDecode([==[${data}]==])
local id = function(n) return "rbxassetid://" .. n end
-- color, rugosidad y tinte de cada paleta: las dos del spawn y la de esta entrada
local PALETAS = {
	Puestos = { id(125314298162103), id(128510273316175), Color3.new(0.8, 0.75, 0.74) },
	Jardin = { id(112761989406462), id(107930553562078), Color3.new(0.8, 0.72, 0.67) },
	Abisal = { id(104614666022191), id(140233022970461), Color3.new(0.88, 0.9, 0.92), id(71172840527019) },
}
local BRILLO = 0.8
-- letras, luces, sonidos y brillos: los que ya estaban
local GUARDAR = { "AurBlancoGLACIARABISA", "AurBlancoPOZO05", "Nieve", "Neblina", "Destello", "Luz", "Ventisca", "Viento" }
-- una pieza del lugar por paleta, para copiar su SurfaceAppearance
local function sample(color)
	for _, root in { SS, workspace } do
		for _, d in root:GetDescendants() do
			if d:IsA("SurfaceAppearance") and d.ColorMap == color then return d end
		end
	end
	error("no hay ninguna pieza con la paleta " .. color)
end
return function()
	local old = SS:FindFirstChild("EntradaGlaciar05")
	local backup = SS:FindFirstChild("Respaldo_EntradaGlaciar")
	if not backup then
		backup = old:Clone()
		backup.Name = "Respaldo_EntradaGlaciar"
		backup.Parent = SS
	end
	local kit = {}
	for _, d in SS.KitEntrada5:GetDescendants() do
		if d:IsA("MeshPart") then kit[(d.Name:gsub("%.%d+$", ""))] = d end
	end
	local looks = {}
	for name, p in PALETAS do looks[name] = sample(if p[4] then PALETAS.Puestos[1] else p[1]) end
	local scene = Instance.new("Model")
	scene.Name = "EntradaGlaciar05"
	scene.WorldPivot = CFrame.new()
	scene:SetAttribute("PlataformaPropia", true)
	scene.Parent = SS
	local count, worst = 0, 0
	for name, entry in DATA do
		local source = assert(kit[name], "falta en el kit: " .. name)
		local p = PALETAS[entry.paleta]
		for _, c in entry.copias do
			local part = source:Clone()
			part:ClearAllChildren()
			part.Name = name
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
			part.Color = Color3.new(1, 1, 1)
			part.Material = Enum.Material.SmoothPlastic
			local size = Vector3.new(c[1], c[2], c[3])
			local ratio = size / source.Size
			worst = math.max(worst, (ratio - Vector3.one * ratio.Y).Magnitude / ratio.Y)
			part.Size = size
			-- el importador deja cada malla girada media vuelta
			part.CFrame = CFrame.new(c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12], c[13], c[14], c[15]) * CFrame.Angles(0, math.pi, 0)
			part.Parent = scene
			part.CollisionFidelity = Enum.CollisionFidelity.Box
			local look = looks[entry.paleta]:Clone()
			look.Name = "SurfaceAppearance"
			look.RoughnessMap = p[2]
			look.Color = p[3]
			if p[4] then
				look.ColorMap = p[1]
				look.EmissiveMaskContent = Content.fromUri(p[4])
				look.EmissiveStrength = BRILLO
			end
			look.Parent = part
			count += 1
		end
	end
	-- mismos ajustes que en el Pozo 1: la boca queda delante de la pared lisa y el tablado la tapa
	scene.P5_Brocal.Size *= Vector3.new(0.96, 1, 0.96)
	scene.P5_Tablado.Position += Vector3.new(0, 0.08, 0)
	local kept = 0
	for _, item in backup:GetChildren() do
		if table.find(GUARDAR, item.Name) then
			item:Clone().Parent = scene
			kept += 1
		end
	end
	-- letras: al letrero nuevo, con el color de las otras entradas (en neón se veían blancas)
	for name, place in { AurBlancoGLACIARABISA = { 12.14, 18.4 / 19.6 }, AurBlancoPOZO05 = { 9.32, 1 } } do
		local text = scene[name]
		text.Material, text.Color = Enum.Material.SmoothPlastic, Color3.new(1, 0.871, 0.655)
		text.Size *= Vector3.new(place[2], place[2], 1)
		text.Position = Vector3.new(text.Position.X, place[1], -19)
	end
	-- destellos, neblina y luces, sobre los cristales, la laguna y la fogata nuevos
	local move = {
		{ "Neblina", Vector3.new(-29, 1, -13), Vector3.new(-32.6, 1, -16) },
		{ "Destello", Vector3.new(-23, 2, -13), Vector3.new(-32.2, 3, 16.6) },
		{ "Destello", Vector3.new(-19, 10, -30), Vector3.new(-18.8, 12, -31) },
		{ "Destello", Vector3.new(-18, 3, -24), Vector3.new(-33.5, 15.5, -25) },
		{ "Destello", Vector3.new(18, 3, -24), Vector3.new(-33.4, 6, -19.6) },
		{ "Destello", Vector3.new(20, 15, -29), Vector3.new(18.8, 12, -31) },
		{ "Destello", Vector3.new(35, 2, -17), Vector3.new(33, 3, 13.4) },
		{ "Destello", Vector3.new(39, 10, -9), Vector3.new(37, 2.6, -23.4) },
		{ "Destello", Vector3.new(28.4, 4.4, -4), Vector3.new(29, 4.8, -6.6) },
		{ "Destello", Vector3.new(-25, 3.5, 2), Vector3.new(-35.4, 3.9, 2.9) },
		{ "Destello", Vector3.new(-40, 17, -15), Vector3.new(0, 19, -18.6) },
		{ "Luz", Vector3.new(-29, 5, -13), Vector3.new(-32, 7, -13), 0.9 },
		{ "Luz", Vector3.new(-30, 14, -18), Vector3.new(-33, 17, -18.5), 0.9 },
		{ "Luz", Vector3.new(-29, 3, -4), Vector3.new(-27.4, 3.4, -1.6) },
	}
	local found = {}
	for i, m in move do
		for _, item in scene:GetChildren() do
			if item.Name == m[1] and (item.Position - m[2]).Magnitude < 0.2 then found[i] = item end
		end
		assert(found[i], "no está " .. m[1] .. " en " .. tostring(m[2]))
	end
	for i, m in move do
		found[i].Position = m[3]
		if m[4] then found[i].PointLight.Brightness = m[4] end
	end
	scene.P5_Cascada.SurfaceAppearance.EmissiveStrength = 0.4 -- con el brillo de las demás se veía quemada
	local glow = found[#move]:Clone() -- el iglú
	glow.Position = Vector3.new(0, 3.5, 30.5)
	glow.PointLight.Range = 13
	glow.Parent = scene
	if old then old:Destroy() end
	return ("piezas %d, conservadas %d de 27, desproporción máxima %.4f, total %d"):format(count, kept, worst, #scene:GetChildren())
end
`)
