// Arma ServerStorage.EntradaSierra01 (entrada del Pozo 1) con el kit importado de Entrada1_Kit.fbx y los lugares de
// Entrada1_Lugares.json (tools/pozo01-cantera.py). La entrada anterior queda en ServerStorage.Respaldo_EntradaCantera.
//   node tools/build-entrada1.js <archivo.luau>   (desde la carpeta juego)
// El archivo es un ModuleScript: se corre una vez en Studio, en modo edición, con require(modulo)().
// Antes tiene que existir ServerStorage.KitEntrada1 (asset 86027307584752).
const fs = require('fs')
const out = process.argv[2]
if (!out) throw new Error('falta el archivo de salida')
const data = fs.readFileSync('assets/models/Entrada1_Lugares.json', 'utf8')
fs.writeFileSync(out, `--!nonstrict
local SS = game:GetService("ServerStorage")
local DATA = game:GetService("HttpService"):JSONDecode([==[${data}]==])
local id = function(n) return "rbxassetid://" .. n end
-- color, rugosidad, brillo y tinte de cada paleta: las mismas del spawn
local PALETAS = {
	Puestos = { id(125314298162103), id(128510273316175), id(99767048379627), Color3.new(0.8, 0.75, 0.74) },
	Jardin = { id(112761989406462), id(107930553562078), id(99257283314179), Color3.new(0.8, 0.72, 0.67) },
	Canon = { id(129873052916426), id(111835210650916), id(72953847945533), Color3.new(1, 1, 1) },
	Montanas = { id(105410111120231), id(111835210650916), nil, Color3.new(1, 1, 1) },
	Arboles = { id(124938888502878), id(129578848434451), id(108353379416500), Color3.new(0.9, 0.92, 0.78) },
}
-- una pieza del lugar por paleta, para copiar su SurfaceAppearance
local function sample(color)
	for _, root in { workspace, SS } do
		for _, d in root:GetDescendants() do
			if d:IsA("SurfaceAppearance") and d.ColorMap == color then return d end
		end
	end
	error("no hay ninguna pieza con la paleta " .. color)
end
local function quiet(part)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
end
return function()
	local old = SS:FindFirstChild("EntradaSierra01")
	local backup = SS:FindFirstChild("Respaldo_EntradaCantera")
	if not backup then
		backup = old:Clone()
		backup.Name = "Respaldo_EntradaCantera"
		backup.Parent = SS
	end
	local kit = {}
	for _, d in SS.KitEntrada1:GetDescendants() do
		if d:IsA("MeshPart") then kit[(d.Name:gsub("%.%d+$", ""))] = d end
	end
	local looks = {}
	for name, p in PALETAS do looks[name] = sample(p[1]) end
	local scene = Instance.new("Model")
	scene.Name = "EntradaSierra01"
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
			quiet(part)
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
			look.Color = p[4]
			look.Parent = part
			count += 1
		end
	end
	-- la boca de piedra se encoge un poco para quedar delante de la pared lisa del pozo (cara interior a 13)
	scene.P1_Brocal.Size *= Vector3.new(0.96, 1, 0.96)
	-- el tablado sube apenas: la pared lisa del pozo termina a la misma altura y asomaba entre los tablones
	scene.P1_Tablado.Position += Vector3.new(0, 0.08, 0)
	-- pasto del spawn, alrededor de la plataforma
	for i, b in { { 0, -40, 120, 40 }, { 0, 40, 120, 40 }, { -40, 0, 40, 40 }, { 40, 0, 40, 40 } } do
		local grass = Instance.new("Part")
		grass.Name = "Pasto" .. i
		quiet(grass)
		grass.Size = Vector3.new(b[3], 1, b[4])
		grass.CFrame = CFrame.new(b[1], -0.62, b[2])
		grass.Material = Enum.Material.Grass
		grass.Color = Color3.new(0.305882, 0.541176, 0.27451)
		grass.TopSurface, grass.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		grass.Parent = scene
	end
	-- se conservan las letras y el vagón de gemas
	for _, name in { "Text109", "Text110", "Camp113" } do
		backup[name]:Clone().Parent = scene
	end
	scene.Text109.Material, scene.Text110.Material = Enum.Material.SmoothPlastic, Enum.Material.SmoothPlastic -- en neón se veían blancas
	if old then old:Destroy() end
	local meshes = 0
	for _ in kit do meshes += 1 end
	return ("piezas %d, mallas %d, desproporción máxima %.4f, total %d"):format(count, meshes, worst, #scene:GetChildren())
end
`)
