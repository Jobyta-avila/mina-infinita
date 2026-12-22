// Arma ServerStorage.EntradaVolcan04 (entrada del Pozo 4) con el kit importado de Entrada4_Kit.fbx y los lugares de
// Entrada4_Lugares.json (tools/pozo04-fragua.py). La entrada anterior queda en ServerStorage.Respaldo_EntradaVolcan.
//   node tools/build-entrada4.js <archivo.luau>   (desde la carpeta juego)
// El archivo es un ModuleScript: se corre una vez en Studio, en modo edición, con require(modulo)().
// Antes tiene que existir ServerStorage.KitEntrada4 (asset 122511551841162).
const fs = require('fs')
const out = process.argv[2]
if (!out) throw new Error('falta el archivo de salida')
const data = fs.readFileSync('assets/models/Entrada4_Lugares.json', 'utf8')
fs.writeFileSync(out, `--!nonstrict
local SS = game:GetService("ServerStorage")
local DATA = game:GetService("HttpService"):JSONDecode([==[${data}]==])
local id = function(n) return "rbxassetid://" .. n end
-- color, rugosidad y tinte de cada paleta: las dos del spawn y la de esta entrada
local PALETAS = {
	Puestos = { id(125314298162103), id(128510273316175), Color3.new(0.8, 0.75, 0.74) },
	Jardin = { id(112761989406462), id(107930553562078), Color3.new(0.8, 0.72, 0.67) },
	Basalto = { id(74665284960549), id(131210794076138), Color3.new(0.92, 0.88, 0.9), id(128458678248527) },
}
local BRILLO = 0.8
-- letras, luces, sonidos y brillos: los que ya estaban
local GUARDAR = { "AurMarfilNCLEOVOLCNIC", "AurMarfilPOZO04", "Calor", "Colada1", "Colada2", "Ascuas", "Fragua", "Carga", "Brasas", "Burbujeo", "Fuego", "Retumbo" }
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
	local old = SS:FindFirstChild("EntradaVolcan04")
	local backup = SS:FindFirstChild("Respaldo_EntradaVolcan")
	if not backup then
		backup = old:Clone()
		backup.Name = "Respaldo_EntradaVolcan"
		backup.Parent = SS
	end
	local kit = {}
	for _, d in SS.KitEntrada4:GetDescendants() do
		if d:IsA("MeshPart") then kit[(d.Name:gsub("%.%d+$", ""))] = d end
	end
	local looks = {}
	for name, p in PALETAS do looks[name] = sample(if p[4] then PALETAS.Puestos[1] else p[1]) end
	local scene = Instance.new("Model")
	scene.Name = "EntradaVolcan04"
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
	scene.P4_Brocal.Size *= Vector3.new(0.96, 1, 0.96)
	scene.P4_Tablado.Position += Vector3.new(0, 0.08, 0)
	local kept = 0
	for _, item in backup:GetChildren() do
		if table.find(GUARDAR, item.Name) then
			item:Clone().Parent = scene
			kept += 1
		end
	end
	for _, name in { "AurMarfilNCLEOVOLCNIC", "AurMarfilPOZO04" } do
		scene[name].Material = Enum.Material.SmoothPlastic -- en neón se veían blancas
	end
	-- luces, chispas y sonidos, sobre la lava, la forja y el vagón nuevos
	scene.Colada1.Position = Vector3.new(-34.5, 20.4, -29)
	scene.Colada2.Position = Vector3.new(-32, 10.6, -22.7)
	scene.Fragua.Position = Vector3.new(-33.9, 1.9, -4.3)
	scene.Carga.Position = Vector3.new(29, 4.9, -6.6)
	scene.Burbujeo.Position = Vector3.new(-32, 1, -17.5)
	scene.Fuego.Position = Vector3.new(-33.9, 2, -4)
	local move = {
		{ "Ascuas", Vector3.new(-32, 11.5, -23.2), Vector3.new(-34.5, 11.7, -28.8) },
		{ "Ascuas", Vector3.new(-27, 0.8, -15.2), Vector3.new(-32, 0.9, -22.4) },
		{ "Calor", Vector3.new(-32, 14, -21), Vector3.new(-34, 14, -26), 1.3 },
		{ "Calor", Vector3.new(-27, 3, -14), Vector3.new(-32, 7, -14), 0.75 },
		{ "Calor", Vector3.new(-29, 3, -1), Vector3.new(-31.5, 4, -1.5), 1.2 },
		{ "Calor", Vector3.new(28, 5, -4), Vector3.new(29, 5.5, -6.6) },
	}
	for _, m in move do
		local hit
		for _, item in scene:GetChildren() do
			if item.Name == m[1] and (item.Position - m[2]).Magnitude < 0.2 then hit = item end
		end
		assert(hit, "no está " .. m[1] .. " en " .. tostring(m[2])).Position = m[3]
		if m[4] then hit.PointLight.Brightness = m[4] end
	end
	-- la lava grande ya recibe mucha luz: con el brillo de las demás piezas se veía blanca
	scene.P4_Lava.SurfaceAppearance.EmissiveStrength = 0.12
	scene.P4_ColadaFlujo.SurfaceAppearance.EmissiveStrength = 0.42
	local glow = scene.Calor:Clone() -- el crisol del fondo
	glow.Position = Vector3.new(0, 9, 34)
	glow.PointLight.Range, glow.PointLight.Brightness = 14, 1.2
	glow.Parent = scene
	if old then old:Destroy() end
	return ("piezas %d, conservadas %d de 20, desproporción máxima %.4f, total %d"):format(count, kept, worst, #scene:GetChildren())
end
`)
