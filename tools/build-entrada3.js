// Arma ServerStorage.EntradaAurea03 (entrada del Pozo 3) con el kit importado de Entrada3_Kit.fbx y los lugares de
// Entrada3_Lugares.json (tools/pozo03-camara.py). La entrada anterior queda en ServerStorage.Respaldo_EntradaAurea.
//   node tools/build-entrada3.js <archivo.luau>   (desde la carpeta juego)
// El archivo es un ModuleScript: se corre una vez en Studio, en modo edición, con require(modulo)().
// Antes tiene que existir ServerStorage.KitEntrada3 (asset 90781225782035).
const fs = require('fs')
const out = process.argv[2]
if (!out) throw new Error('falta el archivo de salida')
const data = fs.readFileSync('assets/models/Entrada3_Lugares.json', 'utf8')
fs.writeFileSync(out, `--!nonstrict
local SS = game:GetService("ServerStorage")
local DATA = game:GetService("HttpService"):JSONDecode([==[${data}]==])
local id = function(n) return "rbxassetid://" .. n end
-- color, rugosidad y tinte de cada paleta: las dos del spawn y la de esta entrada
local PALETAS = {
	Puestos = { id(125314298162103), id(128510273316175), Color3.new(0.8, 0.75, 0.74) },
	Jardin = { id(112761989406462), id(107930553562078), Color3.new(0.8, 0.72, 0.67) },
	Camara = { id(136050512823475), id(102610173670746), Color3.new(0.92, 0.88, 0.86), id(99989535111980) },
}
local BRILLO = 0.8
-- letras, luces, sonidos y brillos: los que ya estaban
local GUARDAR = { "AurMarfilCMARAUREA", "AurMarfilPOZO03", "Monedas", "Martillo", "Lingotes", "Motas", "Farol" }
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
	local old = SS:FindFirstChild("EntradaAurea03")
	local backup = SS:FindFirstChild("Respaldo_EntradaAurea")
	if not backup then
		backup = old:Clone()
		backup.Name = "Respaldo_EntradaAurea"
		backup.Parent = SS
	end
	local kit = {}
	for _, d in SS.KitEntrada3:GetDescendants() do
		if d:IsA("MeshPart") then kit[(d.Name:gsub("%.%d+$", ""))] = d end
	end
	local looks = {}
	for name, p in PALETAS do looks[name] = sample(if p[4] then PALETAS.Puestos[1] else p[1]) end
	local scene = Instance.new("Model")
	scene.Name = "EntradaAurea03"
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
	scene.P3_Brocal.Size *= Vector3.new(0.96, 1, 0.96)
	scene.P3_Tablado.Position += Vector3.new(0, 0.08, 0)
	local kept = 0
	for _, item in backup:GetChildren() do
		if table.find(GUARDAR, item.Name) then
			item:Clone().Parent = scene
			kept += 1
		end
	end
	for _, name in { "AurMarfilCMARAUREA", "AurMarfilPOZO03" } do
		scene[name].Material = Enum.Material.SmoothPlastic -- en neón se veían blancas
	end
	-- los brillos y el tintineo, sobre las pilas nuevas de la mesa y del vagón
	scene.Monedas.Position = Vector3.new(-29, 4, -2.4)
	local spots = { Vector3.new(-33.6, 4.6, -2.1), Vector3.new(-29, 4.4, -1.9), Vector3.new(-24.4, 4.6, -2.1), Vector3.new(29, 4.9, -6.6) }
	for _, item in scene:GetChildren() do
		if item.Name == "Lingotes" then item.Position = table.remove(spots, 1) end
	end
	if old then old:Destroy() end
	return ("piezas %d, conservadas %d de 22, desproporción máxima %.4f, total %d"):format(count, kept, worst, #scene:GetChildren())
end
`)
