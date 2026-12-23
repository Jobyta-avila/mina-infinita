--!strict
-- Arte de la sala de Brumito: viste las cajas de BossArena con el kit de Blender (ServerStorage.KitSalaBrumito_v2, de
-- tools/blender-sala-brumito-v2.py). Lo que se pisa y se choca no cambia: el kit no choca ni se apunta.
-- Sin kit queda la sala sencilla.

local BossRoom = {}

BossRoom.KIT = "KitSalaBrumito_v2"

local SIDE_MID, SIDE_END, HALF = 50, 64, 12 -- centro y fondo de la repisa y del balcón, y su medio ancho
local BED = -0.6 -- fondo de los surcos del suelo
local SHADE_TOP = 0.09 -- sombras de los témpanos, sobre la cara de arriba de las placas
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- Colores de las cajas que quedan de fondo
local COLORS: { [string]: Color3 } = {
	Pared = Color3.fromRGB(26, 38, 66),
	Techo = Color3.fromRGB(16, 24, 46),
	Inicio = Color3.fromRGB(34, 52, 88),
	Meta = Color3.fromRGB(206, 222, 240),
}
local BED_COLOR = Color3.fromRGB(12, 20, 42)
local SHADE_COLOR = Color3.fromRGB(5, 9, 22)
local ICE_WALL = Color3.fromRGB(135, 180, 215) -- el hielo del balcón: sin competir con el jefe
local GLOW = Color3.fromRGB(0, 225, 210) -- anillo de la base del jefe
local ROCK_TINT = Color3.fromRGB(255, 232, 205) -- acerca la roca al gris pizarra: la luz fría la pone muy azul
local LAMP_BRIGHTNESS, LAMP_COLOR = 0.36, Color3.fromRGB(220, 232, 255) -- luz fría de ambiente, repartida
-- Dos acentos: uno frente al jefe y su núcleo, otro que separa el arco del fondo
local ACCENTS = {
	{ at = Vector3.new(0, 24, -20), color = Color3.fromRGB(195, 228, 255), range = 26, brightness = 0.35 },
	{ at = Vector3.new(0, 24, 24), color = Color3.fromRGB(195, 228, 255), range = 28, brightness = 0.7 },
}

local function ghost(p: BasePart)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false -- bajo tierra no hay sol: solo costaría fluidez
	p:SetAttribute("Unbreakable", true)
end

local function piece(kit: Instance, name: string): BasePart?
	local found = kit:FindFirstChild(name)
	if not found or not found:IsA("BasePart") then
		return nil
	end
	local p = found:Clone()
	ghost(p)
	return p
end

local function cylinder(name: string, diameter: number, height: number, top: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(height, diameter, diameter)
	p.CFrame = CFrame.new(top - Vector3.new(0, height / 2, 0)) * UPRIGHT
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	return p
end

-- El suelo que se pisa queda invisible y en su sitio; se ven las placas y, en los surcos, este fondo opaco. Choca para
-- frenar la cámara, que atraviesa lo invisible.
local function groove(folder: Instance, center: Vector3)
	local floor = folder:FindFirstChild("Suelo")
	if not floor or not floor:IsA("BasePart") then
		return
	end
	floor.Transparency = 1
	local bed = cylinder("SueloFondo", floor.Size.Y, 3, center + Vector3.new(0, BED, 0), BED_COLOR)
	bed.CastShadow = false
	bed:SetAttribute("Unbreakable", true)
	bed.Parent = folder
end

local function relight(folder: Instance, center: Vector3)
	for _, lamp in folder:GetChildren() do
		local light = lamp.Name == "Luz" and lamp:FindFirstChildOfClass("PointLight")
		if light then
			light.Brightness = LAMP_BRIGHTNESS
			light.Color = LAMP_COLOR
		end
	end
	for _, a in ACCENTS do
		local p = cylinder("Acento", 1, 1, center + a.at, a.color)
		ghost(p)
		p.Transparency = 1
		local light = Instance.new("PointLight")
		light.Color = a.color
		light.Range = a.range
		light.Brightness = a.brightness
		light.Parent = p
		p.Parent = folder
	end
end

-- Coloca el arte de la sala dentro de "folder". Devuelve cuántas piezas puso.
function BossRoom.dress(folder: Instance, center: Vector3, kit: Instance?): number
	if not kit then
		return 0
	end
	local art = Instance.new("Folder")
	art.Name = "Sala"
	local function put(name: string, turn: number, at: Vector3)
		local p = piece(kit, name)
		if p then
			p.Anchored = true
			p:PivotTo(CFrame.new(center + at) * CFrame.Angles(0, math.rad(turn), 0))
			p.Parent = art
		end
	end
	for _, name in { "Arena", "Anillo", "Arco", "Marco", "Repisa" } do
		put(name, 0, Vector3.zero)
	end
	for quarter = 1, 4 do
		for _, name in { "Pared_", "Techo_", "Racimos_" } do
			put(name .. quarter, 0, Vector3.zero)
		end
	end
	-- roca de los costados y del fondo: en la repisa (−Z) y en el balcón (+Z)
	for _, side in { -1, 1 } do
		put("Lateral", 0, Vector3.new(HALF, 0, side * SIDE_MID))
		put("Lateral", 180, Vector3.new(-HALF, 0, side * SIDE_MID))
		put("Fondo", -90 * side, Vector3.new(0, 0, side * SIDE_END))
	end
	for _, p in art:GetChildren() do
		local mesh = p :: BasePart
		if mesh.Name == "Anillo" then
			mesh.Material = Enum.Material.Neon
			mesh.Color = GLOW
		elseif mesh.Name == "Lateral" or mesh.Name == "Fondo" or string.match(mesh.Name, "^Pared_") or string.match(mesh.Name, "^Techo_") then
			mesh.Color = ROCK_TINT
		end
	end
	local ice = folder:FindFirstChild("Hielo")
	if ice and ice:IsA("BasePart") then
		ice.Color = ICE_WALL
	end
	for _, p in folder:GetChildren() do
		local color = COLORS[p.Name]
		if color and p:IsA("BasePart") then
			p.Color = color
			p.Material = Enum.Material.SmoothPlastic
		end
	end
	groove(folder, center)
	relight(folder, center)
	art.Parent = folder
	return #art:GetChildren()
end

-- Une una pieza que solo se ve a la plataforma: la sigue si se mueve.
local function attach(p: BasePart, step: BasePart)
	p.Massless = true
	p.Anchored = false
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = step
	weld.Part1 = p
	weld.Parent = p
	p.Parent = step
end

-- Viste una plataforma redonda (cilindro acostado: el ancho es Size.Y) con su témpano ("Fija", "Movil" o "Final") y le
-- pone su sombra en el suelo (altura floorY), para calcular el salto.
function BossRoom.skin(step: BasePart, kind: string, kit: Instance?, floorY: number)
	local skin = kit and piece(kit, "Plataforma_" .. kind)
	if not skin then
		return
	end
	local grow = step.Size.Y / skin.Size.X
	local offset = skin.PivotOffset
	skin.Size *= grow
	skin.PivotOffset = CFrame.new(offset.Position * grow) * offset.Rotation
	skin:PivotTo(CFrame.new(step.Position + Vector3.new(0, step.Size.X / 2, 0)))
	skin.Name = "Piel"
	skin:SetAttribute("Kind", kind)
	step.Transparency = 1
	attach(skin, step)

	local shade = cylinder("Sombra", step.Size.Y, 0.05, Vector3.new(step.Position.X, floorY + SHADE_TOP, step.Position.Z), SHADE_COLOR)
	shade.Transparency = 0.35
	ghost(shade)
	attach(shade, step)
end

return BossRoom
