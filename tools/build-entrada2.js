// Arma ServerStorage.EntradaCristalina02 (entrada del Pozo 2) con el kit importado de Entrada2_Kit.fbx y los lugares de
// Entrada2_Lugares.json (tools/pozo02-geoda.py). La entrada anterior queda en ServerStorage.Respaldo_EntradaCristalina.
//   node tools/build-entrada2.js <archivo.luau>   (desde la carpeta juego)
// El archivo es un ModuleScript: se corre una vez en Studio, en modo edición, con require(modulo)().
// Antes tiene que existir ServerStorage.KitEntrada2 (asset 82764411871237).
const fs = require('fs')
const out = process.argv[2]
if (!out) throw new Error('falta el archivo de salida')
const data = fs.readFileSync('assets/models/Entrada2_Lugares.json', 'utf8')
fs.writeFileSync(out, `--!nonstrict
local SS = game:GetService("ServerStorage")
local DATA = game:GetService("HttpService"):JSONDecode([==[${data}]==])
local id = function(n) return "rbxassetid://" .. n end
-- color, rugosidad y tinte de cada paleta: las mismas del spawn y de la Geoda Encantada
local PALETAS = {
	Puestos = { id(125314298162103), id(128510273316175), Color3.new(0.8, 0.75, 0.74) },
	Jardin = { id(112761989406462), id(107930553562078), Color3.new(0.8, 0.72, 0.67) },
	Encantada = { id(117617643752951), id(75966013600000), Color3.new(0.9216, 0.8941, 0.9412) },
}
-- agua, letras, vagón y efectos: los que ya estaban
local GUARDAR = { "GeoAgua0", "GeoAgua1", "GeoAgua2", "GeoAgua3", "GeoEspuma", "GeoLaguna", "GeoMarfilCAVERNACRIST", "GeoMarfilPOZO02",
	"GeoEntornoMatVagonGema", "Salto1", "Rocio1", "Salto2", "Rocio2", "Goteo", "Destellos", "LuzFarol", "LuzTunel", "LuzMesa" }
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
	local old = SS:FindFirstChild("EntradaCristalina02")
	local backup = SS:FindFirstChild("Respaldo_EntradaCristalina")
	if not backup then
		backup = old:Clone()
		backup.Name = "Respaldo_EntradaCristalina"
		backup.Parent = SS
	end
	local kit = {}
	for _, d in SS.KitEntrada2:GetDescendants() do
		if d:IsA("MeshPart") then kit[(d.Name:gsub("%.%d+$", ""))] = d end
	end
	local looks = {}
	for name, p in PALETAS do looks[name] = sample(p[1]) end
	local scene = Instance.new("Model")
	scene.Name = "EntradaCristalina02"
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
			look.Parent = part
			count += 1
		end
	end
	-- mismos ajustes que en el Pozo 1: la boca queda delante de la pared lisa y el tablado la tapa
	scene.P2_Brocal.Size *= Vector3.new(0.96, 1, 0.96)
	scene.P2_Tablado.Position += Vector3.new(0, 0.08, 0)
	local kept = 0
	for _, item in backup:GetChildren() do
		if table.find(GUARDAR, item.Name) then
			item:Clone().Parent = scene
			kept += 1
		end
	end
	for _, name in { "GeoMarfilCAVERNACRIST", "GeoMarfilPOZO02" } do
		scene[name].Material = Enum.Material.SmoothPlastic -- en neón se veían blancas
	end
	-- las amatistas gigantes tienen la luz morada encima y se quemaban a blanco
	scene.P2_Gigantes.SurfaceAppearance.EmissiveStrength = 0.45
	for _, item in scene:GetChildren() do
		local light = item.Name == "Destellos" and item:FindFirstChildWhichIsA("Light")
		if light then light.Brightness = 1 end
	end
	if old then old:Destroy() end
	return ("piezas %d, conservadas %d de 20, desproporción máxima %.4f, total %d"):format(count, kept, worst, #scene:GetChildren())
end
`)
