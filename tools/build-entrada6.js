// Arma ServerStorage.EntradaRuinas06 (entrada del Pozo 6) con el kit importado de Entrada6_Kit.fbx, los lugares de
// Entrada6_Lugares.json y las luces de Entrada6_Luces.json (tools/pozo06-templo.py). El Pozo 6 no tenía entrada propia.
//   node tools/build-entrada6.js <archivo.luau>   (desde la carpeta juego)
// El archivo es un ModuleScript: se corre una vez en Studio, en modo edición, con require(modulo)().
// Antes tiene que existir ServerStorage.KitEntrada6 (asset 135894336693750). La espuma y los dos sonidos salen de
// ServerStorage.EntradaCristalina02.
const fs = require('fs')
const out = process.argv[2]
if (!out) throw new Error('falta el archivo de salida')
const data = fs.readFileSync('assets/models/Entrada6_Lugares.json', 'utf8')
const lights = fs.readFileSync('assets/models/Entrada6_Luces.json', 'utf8')
fs.writeFileSync(out, `--!nonstrict
local SS = game:GetService("ServerStorage")
local Http = game:GetService("HttpService")
local DATA = Http:JSONDecode([==[${data}]==])
local LUCES = Http:JSONDecode([==[${lights}]==]) -- x, y, z de Blender, color, alcance, brillo
local id = function(n) return "rbxassetid://" .. n end
local BRILLO, BRILLO_AGUA = 1.4, 0.3
local TINTE = Color3.fromRGB(236, 232, 230) -- el del parkour
local function skin(part)
	local look = Instance.new("SurfaceAppearance")
	look.ColorMap, look.RoughnessMap, look.MetalnessMap = id(84027925057581), id(119046496052571), id(103025861188457)
	look.EmissiveMaskContent = Content.fromUri(id(109407964798342))
	look.EmissiveStrength = if part.Name == "P6_Cascada" or part.Name == "P6_Estanque" then BRILLO_AGUA else BRILLO
	look.Color = TINTE
	look.Parent = part
end
return function()
	local kit = {}
	for _, d in SS.KitEntrada6:GetDescendants() do
		if d:IsA("MeshPart") then kit[(d.Name:gsub("%.%d+$", ""))] = d end
	end
	local scene = Instance.new("Model")
	scene.Name = "EntradaRuinas06"
	scene.WorldPivot = CFrame.new()
	scene:SetAttribute("PlataformaPropia", true)
	scene.Parent = SS
	local count, worst = 0, 0
	for name, entry in DATA do
		local source = assert(kit[name], "falta en el kit: " .. name)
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
			skin(part)
			count += 1
		end
	end
	-- mismos ajustes que en las otras entradas: la boca queda delante de la pared lisa y el tablado la tapa
	scene.P6_Brocal.Size *= Vector3.new(0.96, 1, 0.96)
	scene.P6_Tablado.Position += Vector3.new(0, 0.08, 0)
	scene.P6_Rombos.Position += Vector3.new(0, 0.1, 0)

	local function holder(name, position, size)
		local part = Instance.new("Part")
		part.Name, part.Size, part.Position, part.Transparency = name, size or Vector3.one * 0.2, position, 1
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Parent = scene
		return part
	end
	for _, l in LUCES do
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(l[4][1], l[4][2], l[4][3]), l[5], l[6], false
		if l[2] < -29 and math.abs(l[1]) < 8 then light.Brightness *= 0.35 end -- la piedra del sol se veía quemada
		if l[1] < -32 then light.Brightness *= 0.7 end -- y la cascada
		light.Parent = holder("Luz", Vector3.new(l[1], l[3], -l[2]))
	end
	-- agua: espuma y sonido de la cascada del Pozo 2
	local cave = SS.EntradaCristalina02
	for name, position in {
		Salto1 = Vector3.new(-32.4, 18.2, -30.1), Salto2 = Vector3.new(-32.6, 9, -23.9), Rocio2 = Vector3.new(-32.6, 0.6, -21.8), Goteo = Vector3.new(18, 8, 14),
	} do
		local part = cave[name]:Clone()
		part.Position = position
		part.Parent = scene
		for _, d in part:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				d.Color = ColorSequence.new(Color3.fromRGB(190, 255, 225))
				d.Rate *= 0.6
			end
		end
	end
	-- destellos en los cristales y el tesoro, chispas doradas en los braseros y luciérnagas verdes en el aire
	local function sparks(part, color, rate, size, life, speed)
		local e = Instance.new("ParticleEmitter")
		e.Name = "Chispas"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(color)
		e.LightEmission, e.LightInfluence = 1, 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, size), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime, e.Rate, e.Speed, e.SpreadAngle = NumberRange.new(life * 0.7, life), rate, NumberRange.new(speed * 0.5, speed), Vector2.new(30, 30)
		e.Shape = Enum.ParticleEmitterShape.Box
		e.Enabled = false -- los enciende EfectosRuinas al acercarse
		e.Parent = part
	end
	local green, gold = Color3.fromRGB(110, 255, 170), Color3.fromRGB(255, 214, 120)
	for _, c in DATA.P6_Brasero.copias do
		sparks(holder("Chispa", Vector3.new(c[4], c[5] + c[2] / 2 - 0.4, c[6]), Vector3.new(1.4, 0.2, 1.4)), gold, 2.5, 0.28, 2, 1.6)
	end
	sparks(holder("Chispa", Vector3.new(0, 8, -40), Vector3.new(5, 5, 5)), green, 6, 0.35, 1.8, 0.8)
	sparks(holder("Chispa", Vector3.new(-32.6, 5, -1), Vector3.new(5, 1.5, 4)), green, 3, 0.35, 1.6, 0.6)
	sparks(holder("Chispa", Vector3.new(29.2, 6, -6.9), Vector3.new(3.5, 1, 4)), green, 2, 0.35, 1.6, 0.6)
	sparks(holder("Luciernagas", Vector3.new(0, 8, 0), Vector3.new(60, 12, 60)), green, 7, 0.3, 6, 0.7)
	-- haz de luz sobre la esmeralda de la sala
	local top, bottom = holder("HazArriba", Vector3.new(6, 24.5, -39.6)), holder("HazAbajo", Vector3.new(0, 2, -40.4))
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = top, bottom
	local beam = Instance.new("Beam")
	beam.Name = "Haz"
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Width0, beam.Width1, beam.FaceCamera, beam.Segments = 3, 7.5, true, 1
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 226, 160))
	beam.LightEmission, beam.LightInfluence = 0.6, 0
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 0.92) })
	beam.Parent = top
	return ("piezas %d, desproporción máxima %.4f, total %d"):format(count, worst, #scene:GetChildren())
end
`)
